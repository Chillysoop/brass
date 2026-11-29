extends SceneTree

const ArenaSim = preload("res://scripts/arena_sim.gd")
const Effects = preload("res://scripts/vanguard_mastery_effects.gd")

var failures: Array[String] = []


func _initialize() -> void:
	_check_counterweight()
	_check_counterweight_kill_and_reset()
	_check_shieldcast()
	_check_shieldcast_expiry_and_actual_guard()
	_check_shelter_reprisal()
	_check_lethal_shelter_block()
	_check_wardline()
	_check_wardline_spacing_and_solo()
	_check_overlapping_guard_windows()
	_check_lancer_routes()
	_check_line_geometry()
	_check_illegal_class()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Six Vanguard masteries passed actual resource, stored ownership, geometry, final-edge and non-recursion checks.")
	quit(0 if failures.is_empty() else 1)


func _check_counterweight() -> void:
	for start: int in [0, 8]:
		var sim := _fixture("warden", "counterweight", [[_tile("slam", start)]])
		var baseline := _fixture("warden", "", [[_tile("slam", start)]])
		var hero: Dictionary = sim.units[0]
		var fire := (start + int(ArenaSim.TILES.slam.width)) * ArenaSim.TICKS_PER_BEAT
		for arena: ArenaSim in [sim, baseline]:
			arena.units[0].guard = ArenaSim.MAX_GUARD
			_step_to(arena, fire - 2)
			arena._damage(arena.units[1], arena.units[0], 7, "enemy_attack")
			arena._damage(arena.units[1], arena.units[0], 8, "enemy_attack")
		_check(hero.guard == ArenaSim.MAX_GUARD - 15 and int(hero.get("vanguard_counter_bank", 0)) == 10,
			"Counterweight banks only actual absorption, caps at10, and never spends extra Guard.")
		hero.relics = ["flurry_spindle", "echo_prism"]
		_step_to(sim, fire - 1)
		_check(_events(sim, "counterweight", "hit").is_empty(), "Counterweight waits for the tile's exact right edge.")
		sim.step()
		_step_to(baseline, fire)
		var hits := _events(sim, "counterweight", "hit")
		_check(hits.size() == 1 and hits[0].tick == fire and hits[0].amount == 10 and not hits[0].critical,
			"Counterweight releases exactly10fixed damage at ordinary/final-slot endpoints, without a critical.")
		_check(sim.activations[0].damage == baseline.activations[0].damage + 10,
			"Counterweight credits the real triggering tile's damage ledger.")
		_check(int(hero.get("flurry_spindle_counts", {}).get(sim.units[1].id, 0)) == 1,
			"The fixed strike cannot manufacture a second flurry contact.")
		_check(_events(sim, "counterweight", "vanguard_mastery").size() == 2,
			"Counterweight emits one readiness and one release cue, not one body replay per block.")
		_check(sim.visual_cues.size() == baseline.visual_cues.size(),
			"A mastery cue does not add a duplicate native hero action.")


func _check_counterweight_kill_and_reset() -> void:
	var sim := _fixture("warden", "counterweight", [[_tile("slam", 0), _tile("slam", 4)]])
	var hero: Dictionary = sim.units[0]
	hero.guard = ArenaSim.MAX_GUARD
	sim.units[1].hp = 1
	sim.units[2].pos = Vector2(800, 260)
	_step_to(sim, 20)
	sim._damage(sim.units[1], hero, 10, "enemy_attack")
	_step_to(sim, 4 * ArenaSim.TICKS_PER_BEAT)
	_check(sim.units[1].hp == 0 and _events(sim, "counterweight", "hit").is_empty()
		and int(hero.get("vanguard_counter_bank", 0)) == 10,
		"A primary kill preserves Counterweight's bank for a later surviving target.")
	sim.units[2].pos = Vector2(420, 260)
	_step_to(sim, 8 * ArenaSim.TICKS_PER_BEAT)
	_check(_events(sim, "counterweight", "hit").size() == 1 and int(hero.get("vanguard_counter_bank", 0)) == 0,
		"The later wide primary spends the preserved bank once.")
	var expired := _fixture("warden", "counterweight", [[]])
	expired.units[0].guard = ArenaSim.MAX_GUARD
	_step_to(expired, 20)
	expired._damage(expired.units[1], expired.units[0], 10, "enemy_attack")
	_step_to(expired, ArenaSim.LOOP_TICKS + 1)
	expired._damage(expired.units[1], expired.units[0], 3, "enemy_attack")
	_check(expired.units[0].vanguard_counter_bank == 3, "Counterweight's bank resets at the new loop instead of accumulating indefinitely.")
	expired.start([[]], "solo", {"encounter": "opening", "heroes": [{"id": "warden", "mastery": "counterweight"}]})
	_check(not expired.units[0].has("vanguard_counter_bank"), "A fresh fight clears all old mastery state.")


func _check_shieldcast() -> void:
	var guard_width := int(ArenaSim.TILES.guard.width)
	var sim := _fixture("warden", "shieldcast", [[_tile("guard", 0), _tile("bash", guard_width)]])
	var hero: Dictionary = sim.units[0]
	sim.units[1].pos = hero.pos + Vector2(float(ArenaSim.TILES.bash.range) + 70, 0)
	sim.units[2].pos = sim.units[1].pos + Vector2(100, 0)
	_step_to(sim, guard_width * ArenaSim.TICKS_PER_BEAT)
	_check(hero.has("vanguard_shieldcast") and not sim.target_for(0, "bash", "nearest").is_empty(),
		"An actual non-damaging Guard tile primes the next melee attack's extended reach.")
	var fire := (guard_width + int(ArenaSim.TILES.bash.width)) * ArenaSim.TICKS_PER_BEAT
	_step_to(sim, fire - 1)
	_check(_events(sim, "shieldcast", "hit").is_empty(), "Shieldcast's piercing hit never occurs during preparation.")
	sim.step()
	var hits := _events(sim, "shieldcast", "hit")
	_check(hits.size() == 1 and hits[0].amount == 6 and hits[0].tick == fire and not hits[0].critical,
		"Shieldcast releases one fixed6damage hit behind the primary at its exact endpoint.")
	_check(hits.size() == 1 and hits[0].tile == "guard" and hits[0].six_origin_order == sim.activations[0].order
		and sim.activations[0].damage == 6,
		"Shieldcast retains original Guard-tile source credit instead of borrowing the triggering Bash ledger.")
	_check(not hero.has("vanguard_shieldcast"), "The reach blessing is consumed by one landed melee primary.")


func _check_shieldcast_expiry_and_actual_guard() -> void:
	var capped := _fixture("warden", "shieldcast", [[_tile("guard", 0)]])
	capped.units[0].guard = ArenaSim.MAX_GUARD
	_step_to(capped, int(ArenaSim.TILES.guard.width) * ArenaSim.TICKS_PER_BEAT)
	_check(not capped.units[0].has("vanguard_shieldcast"), "A Guard tile that gains no actual Guard cannot prime Shieldcast.")
	var sim := _fixture("warden", "shieldcast", [[_tile("guard", 0), _tile("bash", 8)]])
	sim.units[1].pos = Vector2(500, 260)
	sim.units[2].pos = Vector2(600, 260)
	_step_to(sim, 10 * ArenaSim.TICKS_PER_BEAT)
	_check(_events(sim, "shieldcast", "hit").is_empty(), "Shieldcast expires after4beats; a distant late strike cannot use stale reach.")


func _check_shelter_reprisal() -> void:
	var width := int(ArenaSim.TILES.bastion_pulse.width)
	var sim := _fixture("bulwark", "shelter_reprisal", [
		[_tile("bastion_pulse", 0), _tile("bash", width), _tile("bash", width + 2)], []], ["bulwark", "warden"])
	_step_to(sim, width * ArenaSim.TICKS_PER_BEAT)
	var owner: Dictionary = sim.units[0]
	var ally: Dictionary = sim.units[1]
	_check(owner.get("vanguard_shelter_marks", {}).size() == 1 and ally.get("vanguard_shelter_marks", {}).size() == 1,
		"Every actual recipient of the first Guard tile receives Shelter Reprisal's finite protection.")
	sim._damage(sim.units[2], ally, 5, "enemy_attack")
	sim._damage(sim.units[2], owner, 8, "enemy_attack")
	_check(_events(sim, "shelter_reprisal", "vanguard_mastery").size() == 1,
		"Two protected heroes blocking enemy hits can prime only one reprisal per loop.")
	var fire := (width + 2) * ArenaSim.TICKS_PER_BEAT
	_step_to(sim, fire - 1)
	_check(_events(sim, "shelter_reprisal", "hit").is_empty(), "A protected ally's block does not deal immediate off-timeline damage.")
	sim.step()
	_step_to(sim, (width + 4) * ArenaSim.TICKS_PER_BEAT)
	var hits := _events(sim, "shelter_reprisal", "hit")
	_check(hits.size() == 1 and hits[0].amount == 8 and hits[0].tick == fire and hits[0].tile == "bastion_pulse"
		and not hits[0].critical and sim.activations[0].damage == 8,
		"Shelter Reprisal's fixed8damage follows a later primary, keeps original Guard ownership, and cannot repeat.")


func _check_wardline() -> void:
	var width := int(ArenaSim.TILES.bastion_pulse.width)
	var sim := _fixture("bulwark", "wardline", [
		[_tile("bastion_pulse", 0), _tile("jab", width + 2)],
		[_tile("jab", width)], [_tile("jab", width + 1)]], ["bulwark", "warden", "starshot"])
	_step_to(sim, width * ArenaSim.TICKS_PER_BEAT)
	_check(_events(sim, "wardline", "vanguard_mastery").size() == 3,
		"The first party Guard tile readies every one of its three actual recipients.")
	_step_to(sim, (width + 3) * ArenaSim.TICKS_PER_BEAT)
	var guards := _events(sim, "wardline", "guard")
	_check(guards.size() == 3 and guards.all(func(event: Dictionary): return event.amount == 4 and event.actor == sim.units[0].id),
		"Each protected hero's later primary relays4Guard once, retaining Bulwark as source.")
	_check(_events(sim, "wardline", "vanguard_mastery").size() == 6,
		"Wardline has three ready/three relay cues; bonus Guard cannot recursively create more marks.")
	_check(sim.activations[0].guard == 33,
		"The original party Guard tile receives21base plus12relayed Guard in its ledger.")
	for entry: Dictionary in sim.activations.slice(1):
		_check(entry.guard == 0, "The triggering ally's Jab does not steal the earlier protection tile's Guard credit.")
	var capped := _fixture("bulwark", "wardline", [[_tile("bastion_pulse", 0)], [], []], ["bulwark", "warden", "starshot"])
	capped.units[1].guard = ArenaSim.MAX_GUARD
	_step_to(capped, width * ArenaSim.TICKS_PER_BEAT)
	_check(not capped.units[1].has("vanguard_wardline_marks"), "A capped hero who receives no actual Guard is not marked.")


func _check_lethal_shelter_block() -> void:
	var width := int(ArenaSim.TILES.bastion_pulse.width)
	var sim := _fixture("bulwark", "shelter_reprisal", [
		[_tile("bastion_pulse", 0), _tile("bash", width)], []], ["bulwark", "warden"])
	_step_to(sim, width * ArenaSim.TICKS_PER_BEAT)
	var owner: Dictionary = sim.units[0]
	var carrier: Dictionary = sim.units[1]
	carrier.hp = 3
	# The earlier intercept has already been used. This real strike reaches the
	# protected ally, absorbs seven Guard and defeats them with the overflow.
	owner["bulwark_loop"] = sim._loop_index()
	var defender: Dictionary = sim._intercept_target(carrier)
	sim._damage(sim.units[2], defender, 20, "enemy_attack")
	_check(defender.id == carrier.id and carrier.hp == 0 and carrier.guard == 0
		and owner.has("vanguard_reprisal"),
		"An actual lethal-overflow block still readies the surviving protector's Shelter Reprisal.")
	_step_to(sim, (width + 2) * ArenaSim.TICKS_PER_BEAT)
	var hits := _events(sim, "shelter_reprisal", "hit")
	_check(hits.size() == 1 and hits[0].amount == 8 and hits[0].actor == owner.id
		and hits[0].six_origin_order == sim.activations[0].order and sim.activations[0].damage == 8,
		"The surviving Bulwark releases the lethal block's reprisal at its next primary, crediting the original protection tile.")
	var fallen := _fixture("warden", "counterweight", [[]])
	fallen.units[0].hp = 3
	fallen.units[0].guard = 7
	fallen._damage(fallen.units[1], fallen.units[0], 20, "enemy_attack")
	_check(fallen.units[0].hp == 0 and not fallen.units[0].has("vanguard_counter_bank"),
		"Removing the carrier-survival restriction does not let a fallen Counterweight owner bank or act.")


func _check_overlapping_guard_windows() -> void:
	var width := int(ArenaSim.TILES.bastion_pulse.width)
	for id: String in ["wardline", "shelter_reprisal"]:
		var sim := _fixture("bulwark", id, [
			[_tile("bastion_pulse", 0), _tile("bash", 6), _tile("bastion_pulse", 9)],
			[_tile("jab", 5)]], ["bulwark", "warden"])
		var owner: Dictionary = sim.units[0]
		var carrier: Dictionary = sim.units[1]
		owner.guard = ArenaSim.MAX_GUARD
		carrier.guard = ArenaSim.MAX_GUARD
		_step_to(sim, ArenaSim.LOOP_TICKS - 1)
		owner.guard = 0
		carrier.guard = 0
		sim.step()
		var key := "vanguard_wardline_marks" if id == "wardline" else "vanguard_shelter_marks"
		var prior: Dictionary = carrier.get(key, {}).get(owner.id, {}).duplicate()
		_check(not prior.is_empty() and prior.until == ArenaSim.LOOP_TICKS + 4 * ArenaSim.TICKS_PER_BEAT,
			"A capped early Guard tile leaves the late actual grant as the first source for%s." % id)
		var refresh_tick := ArenaSim.LOOP_TICKS + width * ArenaSim.TICKS_PER_BEAT
		_step_to(sim, refresh_tick)
		var refreshed: Dictionary = carrier.get(key, {}).get(owner.id, {})
		_check(not refreshed.is_empty() and refreshed.order != prior.order
			and refreshed.until == refresh_tick + 4 * ArenaSim.TICKS_PER_BEAT,
			"%s refreshes source and four-beat window from the next loop's first actual Guard tile even while the older mark is live." % id)
		# A second actual grant by this SAME source activation is legitimate
		# Guard, but cannot create another mark or extend that cast's window.
		var cue_count := _events(sim, id, "vanguard_mastery").size()
		sim._activation = refreshed.activation
		sim._guard_from_tile(owner, carrier, 1, "bastion_pulse")
		sim._activation = {}
		var repeated: Dictionary = carrier.get(key, {}).get(owner.id, {})
		_check(repeated.order == refreshed.order and repeated.until == refreshed.until
			and _events(sim, id, "vanguard_mastery").size() == cue_count,
			"%s suppresses repeated same-cast marks without suppressing a new loop's source." % id)
		# Restore the earlier pushed target so the later genuine primary lands.
		sim.units[2].pos = Vector2(410, 260)
		sim.units[2].impulse = Vector2.ZERO
		if id == "wardline":
			_step_to(sim, ArenaSim.LOOP_TICKS + 6 * ArenaSim.TICKS_PER_BEAT)
			var relays := _events(sim, id, "guard")
			_check(relays.size() == 1 and relays[0].six_origin_order == refreshed.order
				and relays[0].tick > prior.until,
				"Wardline's later real primary uses the refreshed source after the older window has expired.")
		else:
			_step_to(sim, ArenaSim.LOOP_TICKS + 5 * ArenaSim.TICKS_PER_BEAT)
			sim._damage(sim.units[2], carrier, 20, "enemy_attack")
			_step_to(sim, ArenaSim.LOOP_TICKS + 8 * ArenaSim.TICKS_PER_BEAT)
			var hits := _events(sim, id, "hit")
			_check(hits.size() == 1 and hits[0].six_origin_order == refreshed.order
				and hits[0].tick > prior.until,
				"Shelter Reprisal blocks and releases from the new protection source after the older window expired.")


func _check_wardline_spacing_and_solo() -> void:
	var width := int(ArenaSim.TILES.bastion_pulse.width)
	var solo := _fixture("bulwark", "wardline", [[_tile("bastion_pulse", 0), _tile("jab", width)]])
	_step_to(solo, (width + 1) * ArenaSim.TICKS_PER_BEAT)
	var solo_guards := _events(solo, "wardline", "guard")
	_check(solo_guards.size() == 1 and solo_guards[0].target == solo.units[0].id,
		"A truly solo Bulwark can relay Wardline to itself.")
	var spaced := _fixture("bulwark", "wardline", [[_tile("bastion_pulse", 0)], [_tile("jab", width)]], ["bulwark", "warden"])
	spaced.units[0].pos = Vector2(100, 260)
	spaced.units[1].pos = Vector2(700, 260)
	spaced.units[2].pos = Vector2(800, 260)
	spaced.units[3].pos = Vector2(900, 260)
	_step_to(spaced, (width + 1) * ArenaSim.TICKS_PER_BEAT)
	_check(_events(spaced, "wardline", "guard").is_empty(),
		"An out-of-range ally does not silently turn a party Wardline into self-Guard.")


func _check_lancer_routes() -> void:
	for id: String in ["farpoint", "escort_pennant"]:
		for tile_id: String in ["phalanx_charge", "vaulting_spear"]:
			for start: int in [0, 9]:
				var sim := _lancer(id, tile_id, start)
				var fire := (start + int(ArenaSim.TILES[tile_id].width)) * ArenaSim.TICKS_PER_BEAT
				_step_to(sim, fire - 1)
				_check(_events(sim, id, "vanguard_mastery").is_empty(), "Lancer mastery effects wait for charge contact, including the last tile.")
				sim.step()
				var cues := _events(sim, id, "vanguard_mastery")
				_check(cues.size() == 1 and cues[0].tick == fire and Effects._route_length(cues[0].mastery_path) >= 90,
					"%s recognizes the actual%sroute, including charge carry or a later backstep." % [id, tile_id])
				if id == "farpoint":
					var hits := _events(sim, id, "hit")
					_check(hits.size() == 1 and hits[0].amount == 7 and not hits[0].critical,
						"Farpoint pierces exactly one other foe for fixed7damage.")
				else:
					var guards := _events(sim, id, "guard")
					_check(guards.size() == 2 and guards.all(func(event: Dictionary): return event.amount == 6),
						"Escort Pennant grants6Guard to the Lancer and route ally, excluding the distant ally.")
		var short := _fixture("lancer", id, [[_tile("running_lance", 0)]])
		short.units[0].pos = Vector2(350, 260)
		short.units[1].pos = Vector2(430, 260)
		short.units[2].pos = Vector2(520, 260)
		_step_to(short, ArenaSim.TICKS_PER_BEAT)
		_check(_events(short, id, "vanguard_mastery").is_empty(), "A short dash cannot pretend to be a90-unit charge.")
		var teleport := _fixture("lancer", id, [[_tile("blink", 0)]])
		teleport.units[1].pos = Vector2(650, 260)
		teleport.units[2].pos = Vector2(750, 260)
		_step_to(teleport, int(ArenaSim.TILES.blink.width) * ArenaSim.TICKS_PER_BEAT)
		_check(_events(teleport, id, "vanguard_mastery").is_empty(), "A teleport cannot masquerade as physical charge travel.")


func _check_line_geometry() -> void:
	var sim := _fixture("lancer", "farpoint", [[]])
	var primary: Dictionary = sim.units[1]
	primary.pos = Vector2(500, 260)
	var other: Dictionary = sim.units[2]
	other.pos = Vector2(650, 290)
	_check(Effects._behind(sim, sim.units[0], primary, Vector2(400, 260), primary.pos).get("id") == other.id,
		"A foe150along and30side is inside the stated line even though radial distance exceeds150.")
	for point: Vector2 in [Vector2(651, 260), Vector2(500, 300), Vector2(490, 260), Vector2(600, 370)]:
		other.pos = point
		_check(Effects._behind(sim, sim.units[0], primary, Vector2(400, 260), primary.pos).is_empty(),
			"Piercing excludes an enemy beyond the endpoint, abreast, behind the origin or outside its body-width band.")


func _check_illegal_class() -> void:
	var sim := _fixture("duelist", "counterweight", [[_tile("slam", 0)]])
	sim.units[0].guard = ArenaSim.MAX_GUARD
	_step_to(sim, 20)
	sim._damage(sim.units[1], sim.units[0], 10, "enemy_attack")
	_step_to(sim, 4 * ArenaSim.TICKS_PER_BEAT)
	_check(not sim.units[0].has("mastery") and _events(sim, "counterweight", "vanguard_mastery").is_empty(),
		"An old/invalid save cannot apply a Warden mastery to a different class.")


func _lancer(id: String, tile_id: String, start: int) -> ArenaSim:
	var sim := _fixture("lancer", id, [[_tile(tile_id, start)], [], []], ["lancer", "warden", "starshot"])
	sim.units[0].pos = Vector2(200, 260)
	sim.units[1].pos = Vector2(315, 325)
	sim.units[2].pos = Vector2(280, 450)
	sim.units[3].pos = Vector2(500, 260)
	sim.units[4].pos = Vector2(620, 260)
	if tile_id == "vaulting_spear":
		sim.units[1].pos = Vector2(315, 390)
		# The curved approach strikes from below/right, so its through-line exits
		# above/left. Use the existing legal high-HP targeting rule for that foe.
		sim.units[3].hp = 2000
		sim.units[3].max_hp = 2000
		sim.units[4].pos = Vector2(445, 177)
		sim._lanes[0][0].target = "highest_hp"
	return sim


func _fixture(hero_id: String, mastery: String, lanes: Array, classes: Array = []) -> ArenaSim:
	var heroes: Array = []
	for index in range(lanes.size()):
		var id: String = classes[index] if index < classes.size() else hero_id
		heroes.append({"id": id, "mastery": mastery if index == 0 else ""})
	var sim := ArenaSim.new()
	sim.start(lanes, "solo", {"encounter": "battle", "seed": 41, "heroes": heroes, "formation": [
		{"id": "recruit", "x": 410.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0},
		{"id": "scout", "x": 525.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0}]})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		unit.guard = 0
		unit.hp = 1000
		unit.max_hp = 1000
		unit.impulse = Vector2.ZERO
		unit.velocity = Vector2.ZERO
	sim.units[0].pos = Vector2(300, 260)
	if lanes.size() >= 2:
		sim.units[1].pos = Vector2(340, 220)
	if lanes.size() >= 3:
		sim.units[2].pos = Vector2(340, 300)
	return sim


func _events(sim: ArenaSim, id: String, kind: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == kind and event.get("vanguard_mastery", "") == id)


func _tile(id: String, start: int) -> Dictionary:
	return {"id": id, "start": start, "target": "nearest"}


func _step_to(sim: ArenaSim, until: int) -> void:
	while sim.tick < until and sim.outcome.is_empty():
		sim.step()


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures.append(message)
