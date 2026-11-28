extends SceneTree

const ArenaSim = preload("res://scripts/arena_sim.gd")
const MobileTiles = preload("res://scripts/mobile_identity_tiles.gd")
const ShieldTiles = preload("res://scripts/shield_identity_tiles.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const BEAT := ArenaSim.TICKS_PER_BEAT

var failures: Array[String] = []


func _initialize() -> void:
	_check_families()
	_check_distinct_display_names()
	_check_endpoints()
	_check_running_lance()
	_check_turning_spear()
	_check_vaulting_spear()
	_check_banner_pierce()
	_check_measured_cut()
	_check_pursuit_point()
	_check_dueling_flourish()
	_check_victors_feint()
	_check_new_upgrade_rules()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Eight mobile class roots, 64 distinct forge stages, exact endpoints, movement and focused combat rules passed.")
	quit(0 if failures.is_empty() else 1)


func _check_distinct_display_names() -> void:
	var roots: Array = MobileTiles.SPECS.keys() + ShieldTiles.SPECS.keys()
	for field: String in ["label", "sequence_label"]:
		var names := {}
		for id: String in ArenaSim.TILES:
			var spec: Dictionary = ArenaSim.TILES[id]
			var text: String = spec.get("short_label", spec.label) if field == "sequence_label" else spec.label
			names.get_or_add(text, []).append(spec.get("family", id))
		for text: String in names:
			var families: Array = names[text]
			if not families.any(func(id: String): return id in roots):
				continue
			_check(families.all(func(id: String): return id == families[0]),
				"New identity %s '%s' must not identify different forge families." % [field, text])
	_check(ArenaSim.TILES.running_lance.label == "Running Lance"
		and ArenaSim.TILES.comet_charge_upgrade_rare_power.label == "Comet Lance"
		and ArenaSim.TILES.comet_charge_upgrade_rare_power.family == "comet_charge",
		"The Common Running Lance and the Rare Comet Lance have distinct names while preserving their IDs and forge roots.")


func _check_families() -> void:
	var names := {}
	for hero_id: String in MobileTiles.BY_CLASS:
		for id: String in MobileTiles.BY_CLASS[hero_id]:
			_check(id in ClassDecks.common(hero_id), "%s belongs to its owner's Common reward deck." % id)
			var other := "duelist" if hero_id == "lancer" else "lancer"
			_check(id not in ClassDecks.common(other), "%s remains exclusive to %s." % [id, hero_id])
			_check(ArenaSim.TILES.has(id) and ArenaSim.FORGE_FAMILIES.has(id), "%s is integrated into combat and forge." % id)
			if not ArenaSim.FORGE_FAMILIES.has(id):
				continue
			var tiers: Array = ArenaSim.FORGE_FAMILIES[id]
			_check(tiers.size() == 5 and tiers[0] == [id], "%s starts a five-tier forge family." % id)
			for tier in range(1, 5):
				_check(tiers[tier].size() == 2, "%s offers exactly two choices at tier %d." % [id, tier])
			for branch: String in ["power", "technique"]:
				var previous: Dictionary = ArenaSim.TILES[id]
				for rank in range(1, 5):
					var rarity: String = ["common", "uncommon", "rare", "epic", "legendary"][rank]
					var upgrade: String = "%s_upgrade_%s_%s" % [id, rarity, branch]
					var spec: Dictionary = ArenaSim.TILES[upgrade]
					var stage: Dictionary = MobileTiles.PATHS[id][branch].stages[rank - 1]
					var mechanical_change := false
					for key: String in stage.effects:
						if key not in ["damage", "range", "guard", "heal"] and previous.get(key) != spec.get(key):
							mechanical_change = true
					# A newly introduced Guard rule is also a mechanic, unlike raising existing Guard.
					if not previous.has("guard") and spec.has("guard"):
						mechanical_change = true
					_check(mechanical_change and spec.label == stage.name and not names.has(spec.label),
						"%s has a distinct name and a new combat rule." % upgrade)
					_check(spec.width == MobileTiles.SPECS[id].width and not spec.has("guard_spend"),
						"%s retains its timing and has no Guard cost." % upgrade)
					names[spec.label] = true
					previous = spec


func _check_endpoints() -> void:
	for hero_id: String in MobileTiles.BY_CLASS:
		for id: String in MobileTiles.BY_CLASS[hero_id]:
			var sim := _sim([[_tile(id, 0)]], [hero_id])
			var edge: int = ArenaSim.TILES[id].width * BEAT
			var origin: Vector2 = sim.units[0].pos
			_step_to(sim, edge - 1)
			_check(sim.activations.is_empty() and sim.units[1].hp == sim.units[1].max_hp
				and sim.units[0].pos == origin and sim.units[0].guard == 0,
				"%s does not release, move or grant Guard before the exact right edge." % id)
			sim.step()
			var hits := _events(sim, id, "hit", edge)
			_check(sim.activations.size() == 1 and not hits.is_empty() and hits[0].tick == edge,
				"%s releases its actual attack at the exact right edge." % id)


func _check_running_lance() -> void:
	var sim := _sim([[_tile("running_lance", 0)]], ["lancer"])
	sim.units[1].pos = Vector2(400, 260)
	sim.units[0].travel = 80.0
	sim.units[0].lance_travel = 80.0
	_step_to(sim, BEAT)
	var hits := _events(sim, "running_lance", "hit", BEAT)
	var spent := _events(sim, "running_lance", "lance_travel_spent", BEAT)
	_check(hits.size() == 1 and hits[0].amount == _critical_damage(hits[0], 5 + 5 + 6)
		and spent.size() == 1 and spent[0].amount == 5 and sim.units[0].travel == 0.0
		and sim.units[0].lance_travel == 0.0,
		"Running Lance spends accumulated movement, stacks with Lancer's passive and resets both spent bonuses.")


func _check_turning_spear() -> void:
	var sim := _sim([[_tile("turning_spear", 0), _tile("running_lance", 2)]], ["lancer"])
	_step_to(sim, 2 * BEAT)
	_check(_events(sim, "turning_spear", "lance_return_ready", 2 * BEAT).size() == 1
		and sim.units[0].has("lance_return"), "Turning Spear primes its charge only after a successful push.")
	# Keep the follow-up in reach while testing consumption independently of the impulse simulation.
	sim.units[1].impulse = Vector2.ZERO
	sim.units[1].pos = Vector2(350, 260)
	_step_to(sim, 3 * BEAT)
	var spent := _events(sim, "running_lance", "lance_return_spent", 3 * BEAT)
	_check(spent.size() == 1 and spent[0].amount == 7 and not sim.units[0].has("lance_return"),
		"A following Running Lance consumes Turning Spear's one-hit return bonus at its own right edge.")


func _check_vaulting_spear() -> void:
	var unprepared := _sim([[_tile("vaulting_spear", 0)]], ["lancer"])
	unprepared.units[1].pos = Vector2(420, 260)
	_step_to(unprepared, 3 * BEAT)
	_check(_events(unprepared, "vaulting_spear", "hit", 3 * BEAT).size() == 1,
		"Vaulting Spear's own charge cannot satisfy the requirement to have dashed earlier.")
	var sim := _sim([[_tile("vaulting_spear", 0)]], ["lancer"])
	sim.units[1].pos = Vector2(420, 260)
	sim.units[0].last_dash_tick = 1
	_step_to(sim, 3 * BEAT)
	var hits := _events(sim, "vaulting_spear", "hit", 3 * BEAT)
	var echo: Array = hits.filter(func(event: Dictionary): return event.get("dash_followup", false))
	_check(hits.size() == 2 and echo.size() == 1 and echo[0].amount == 6
		and not _events(sim, "vaulting_spear", "charge", 3 * BEAT).is_empty()
		and not _events(sim, "vaulting_spear", "retreat", 3 * BEAT).is_empty(),
		"Vaulting Spear curves in, rewards a prior dash with a separate hit, then visibly retreats.")


func _check_banner_pierce() -> void:
	for heroes: Array in [["lancer"], ["lancer", "warden"]]:
		var lanes: Array = [[_tile("banner_pierce", 0, "highest_hp")]]
		if heroes.size() > 1:
			lanes.append([])
		var sim := _sim(lanes, heroes)
		var target: Dictionary = sim.units[heroes.size()]
		target.pos = Vector2(480, 260)
		var near := _add_enemy(sim, Vector2(310, 312))
		near.hp = 100
		near.max_hp = 100
		if heroes.size() > 1:
			sim.units[1].pos = Vector2(140, 440)
		_step_to(sim, 4 * BEAT)
		_check(near.hp == 94 and target.hp < target.max_hp and sim.units[0].guard == 4,
			"Banner Pierce damages the actual approach path and grants its caster Guard in solo and party play.")
		if heroes.size() > 1:
			_check(sim.units[1].guard == 4, "Banner Pierce protects its living ally without requiring a synchronized tile.")


func _check_measured_cut() -> void:
	var sim := _sim([[_tile("measured_cut", 0), _tile("measured_cut", 1), _tile("measured_cut", 2, "farthest")]], ["duelist"])
	sim.units[1].pos = Vector2(290, 260)
	var other := _add_enemy(sim, Vector2(335, 260))
	_step_to(sim, 3 * BEAT)
	var first := _events(sim, "measured_cut", "hit", BEAT)
	var repeat := _events(sim, "measured_cut", "hit", 2 * BEAT)
	var switched := _events(sim, "measured_cut", "hit", 3 * BEAT)
	_check(first.size() == 1 and first[0].amount == _critical_damage(first[0], 5)
		and repeat.size() == 1 and repeat[0].amount == _critical_damage(repeat[0], 5 + 5 + 2)
		and switched.size() == 1 and switched[0].target == other.id and switched[0].amount == _critical_damage(switched[0], 5),
		"Measured Cut rewards a repeated target alongside Duelist's passive and resets naturally on a target switch.")


func _check_pursuit_point() -> void:
	var sim := _sim([[_tile("pursuit_point", 0)]], ["duelist"])
	sim.units[1].pos = Vector2(420, 260)
	sim.units[1].guard = 5
	_step_to(sim, 2 * BEAT)
	var hits := _events(sim, "pursuit_point", "hit", 2 * BEAT)
	_check(hits.size() == 1 and hits[0].blocked == 2 and hits[0].amount == _critical_damage(hits[0], 12) - 2
		and not _events(sim, "pursuit_point", "charge", 2 * BEAT).is_empty(),
		"Pursuit Point closes the gap and strips Guard before resolving its precision hit.")


func _check_dueling_flourish() -> void:
	var sim := _sim([[_tile("measured_cut", 0), _tile("dueling_flourish", 1)]], ["duelist"])
	sim.units[1].pos = Vector2(300, 260)
	var near := _add_enemy(sim, Vector2(335, 310))
	_step_to(sim, 4 * BEAT)
	var hits := _events(sim, "dueling_flourish", "hit", 4 * BEAT)
	var primary: Array = hits.filter(func(event: Dictionary): return event.target == sim.units[1].id)
	_check(primary.size() == 1 and primary[0].amount == _critical_damage(primary[0], 16 + 6 + 2)
		and near.hp < near.max_hp and sim.units[0].get("focus_target", "") == sim.units[1].id
		and sim.units[0].get("focus_streak", 0) == 1,
		"Dueling Flourish rewards the duel target, sweeps nearby enemies and preserves its primary-target focus.")


func _check_victors_feint() -> void:
	var sim := _sim([[_tile("victors_feint", 0), _tile("pursuit_point", 2)]], ["duelist"])
	sim.units[1].hp = 10
	var other := _add_enemy(sim, Vector2(380, 300))
	_step_to(sim, 2 * BEAT)
	_check(sim.units[1].hp == 0 and sim.units[0].has("duel_followup")
		and not _events(sim, "victors_feint", "retreat", 2 * BEAT).is_empty(),
		"Victor's Feint finishes a weakened enemy, creates distance and primes the next enemy's hit.")
	_step_to(sim, 4 * BEAT)
	var hits := _events(sim, "pursuit_point", "hit", 4 * BEAT)
	_check(hits.size() == 1 and hits[0].target == other.id and hits[0].amount == _critical_damage(hits[0], 12 + 8)
		and not sim.units[0].has("duel_followup"),
		"A following Pursuit Point carries the finishing bonus into a new duel exactly once.")


func _check_new_upgrade_rules() -> void:
	var id := "measured_cut_upgrade_legendary_technique"
	var sim := _sim([[_tile(id, 0)]], ["duelist"])
	sim.units[1].pos = Vector2(420, 260)
	_step_to(sim, BEAT)
	_check(not _events(sim, id, "charge", BEAT).is_empty() and sim.units[0].guard == 2
		and not _events(sim, id, "retreat", BEAT).is_empty(),
		"Measured Cut's Legendary footwork path changes the quick melee cut into a guarded rush and backstep.")
	var turning := "turning_spear_upgrade_legendary_technique"
	sim = _sim([[_tile(turning, 0)]], ["lancer"])
	var other := _add_enemy(sim, Vector2(350, 310))
	_step_to(sim, 2 * BEAT)
	_check(sim.units[0].guard == 8 and other.impulse.length() > 0.0
		and sim.units[1].has("arsenal_mark") and sim.units[0].has("lance_return"),
		"Turning Spear's Legendary support path combines self/solo-ally Guard, a Mark and a real group push.")


func _sim(lanes: Array, classes: Array) -> ArenaSim:
	var heroes: Array = []
	for id: String in classes:
		heroes.append({"id": id})
	var sim := ArenaSim.new()
	sim.start(lanes, "solo", {"encounter": "opening", "heroes": heroes})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		unit.impulse = Vector2.ZERO
		unit.pos = Vector2(200, 260) if unit.side == "hero" else Vector2(320, 260)
		unit.prev_pos = unit.pos
		if unit.side == "enemy":
			unit.hp = 220
			unit.max_hp = 220
	return sim


func _add_enemy(sim: ArenaSim, at: Vector2) -> Dictionary:
	sim._add_campaign_enemy("scout", at)
	var enemy: Dictionary = sim.units.back()
	enemy.speed = 0.0
	enemy.next_attack = 99999
	enemy.hp = 220
	enemy.max_hp = 220
	return enemy


func _tile(id: String, start: int, target := "nearest") -> Dictionary:
	return {"id": id, "start": start, "target": target}


func _step_to(sim: ArenaSim, edge: int) -> void:
	while sim.tick < edge and sim.outcome.is_empty():
		sim.step()


func _events(sim: ArenaSim, id: String, kind: String, edge: int) -> Array[Dictionary]:
	return sim.trace.filter(func(event: Dictionary): return event.tile == id and event.kind == kind and event.tick == edge)


func _critical_damage(hit: Dictionary, amount: int) -> int:
	return roundi(amount * ArenaSim.CRITICAL_DAMAGE_MULTIPLIER) if hit.get("critical", false) else amount


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
