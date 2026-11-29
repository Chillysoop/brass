extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Tiles = preload("res://scripts/stellar_cinder_tiles.gd")
const Masteries = preload("res://scripts/class_masteries.gd")
const Artifice = preload("res://scripts/artifice_specialties.gd")
const BEAT := Sim.TICKS_PER_BEAT
var failures: Array[String] = []


func _initialize() -> void:
	_check_catalog_and_edges()
	_check_volley_and_kills()
	_check_bounces_and_fan()
	_check_critical_followups()
	_check_burn_networks()
	_check_dash_and_pyre()
	_check_starshot_masteries()
	_check_cinder_masteries()
	_check_party_reset()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Eight Starshot/Cinder roots and72forms passed exact endpoints, real secondary contacts, critical policy, Burn preservation, movement, all4masteries, party and reset checks.")
	quit(0 if failures.is_empty() else 1)


func _check_catalog_and_edges() -> void:
	var forms := 0
	for root_id: String in Tiles.ROOTS:
		_check(Sim.TILES.has(root_id) and Sim.FORGE_FAMILIES.has(root_id), "%s registers its Common and forge." % root_id)
		var tiers: Array = Sim.FORGE_FAMILIES[root_id]
		_check(tiers.map(func(tier: Array): return tier.size()) == [1, 2, 2, 2, 2], "%s retains shared1-2-2-2-2 choices." % root_id)
		var names := {}
		for tier: Array in tiers:
			for id: String in tier:
				forms += 1
				var spec: Dictionary = Sim.TILES[id]
				_check(not names.has(spec.label), "%s gives every rarity a distinct name." % root_id)
				names[spec.label] = true
				for start in [0, Sim.BEATS - int(spec.width)]:
					var sim := _sim([[_tile(id, start)]], [_owner(root_id)])
					var end: int = (start + int(spec.width)) * BEAT
					var origin: Vector2 = sim.units[0].pos
					_step_to(sim, end - 1)
					_check(_hits(sim, id).is_empty() and _ignitions(sim, id).is_empty() and sim.units[0].pos == origin,
						"%s has no early damage, ignition, or movement before its endpoint%d." % [id, end])
					sim.step()
					var hits := _hits(sim, id)
					_check(not hits.is_empty() and hits.all(func(hit: Dictionary): return hit.tick == end), "%s resolves all opening contacts on its exact edge." % id)
					var total := 0
					for hit: Dictionary in hits:
						total += int(hit.amount)
					_check(sim.activations.size() == 1 and sim.activations[0].damage == total, "%s accounts real damage exactly once." % id)
					for hit: Dictionary in hits:
						if hit.get("stellar_secondary", false):
							_check(not hit.critical, "%s fixed secondary contacts never roll criticals." % id)
					var miss := _sim([[_tile(id, start)]], [_owner(root_id)])
					miss.units[0].pos = Vector2(50, 50)
					miss.units[1].pos = Vector2(950, 470)
					_step_to(miss, end)
					_check(_hits(miss, id).is_empty() and _ignitions(miss, id).is_empty() and miss.activations[0].status == "miss",
						"%s misses create no phantom secondary contacts or ignitions." % id)
	_check(forms == 72, "The eight roots have exactly72Common-through-Legendary forms.")


func _check_volley_and_kills() -> void:
	for hp in [1, 13, 10000]:
		var sim := _sim([[_tile("slipstream_volley", 9)]], ["starshot"])
		sim.units[1].hp = hp
		_step_to(sim, Sim.LOOP_TICKS)
		var hits := _hits(sim, "slipstream_volley")
		var expected := 1 if hp == 1 else 2 if hp == 13 else 3
		_check(hits.size() == expected and sim.visual_cues[0].volley_hits_landed == expected,
			"A volley against%dHP reports only its actual landed rounds." % hp)
		for index in range(1, hits.size()):
			_check(hits[index].volley_index == index + 1 and not hits[index].critical and hits[index].amount <= 6,
				"Extra rounds are fixed, ordered, noncritical contacts and stop at death.")
	var guard := _sim([[_tile("slipstream_volley", 0)]], ["duelist"])
	guard.units[1].guard = 12
	guard.units[0].focus_target = guard.units[1].id
	guard.units[0].focus_streak = 1
	_step_to(guard, 3 * BEAT)
	var impacts := _hits(guard, "slipstream_volley")
	_check(impacts.size() == 3 and guard.units[0].focus_streak == 2 and impacts[2].amount == 6,
		"A cross-class volley advances Duelist focus once and spends Guard separately for each fixed round.")
	_check(guard.units[1].guard == 0 and impacts[0].blocked + impacts[1].blocked == 12,
		"Remaining Guard is depleted by real volley contacts, without a second damage packet.")


func _check_bounces_and_fan() -> void:
	var chain := _sim([[_tile("ricochet_round_upgrade_legendary_power", 0)]], ["starshot"])
	_add_enemy(chain, Vector2(600, 260))
	_add_enemy(chain, Vector2(780, 260))
	_add_enemy(chain, Vector2(950, 260))
	_step_to(chain, 2 * BEAT)
	var bounces := _hits(chain, "ricochet_round_upgrade_legendary_power").filter(func(hit: Dictionary): return hit.get("ricochet", false))
	var visited := {}
	for bounce: Dictionary in bounces:
		_check(not visited.has(bounce.target) and bounce.amount == 12 and not bounce.critical,
			"Ricochets visit each other enemy once with their fixed damage.")
		visited[bounce.target] = true
	_check(bounces.size() == 3, "Three authored ricochets can extend beyond the initial shot's reach through a valid chain.")
	var fan := _sim([[_tile("comet_fan", 0)]], ["starshot"])
	var ahead := _add_enemy(fan, Vector2(470, 300))
	var behind := _add_enemy(fan, Vector2(280, 265))
	# The main target is deliberately fixed while the cone checks other foes.
	fan._lanes[0][0].target = "highest_hp"
	fan.units[1].hp = 11000
	fan.units[1].max_hp = 11000
	_step_to(fan, 3 * BEAT)
	var spread := _hits(fan, "comet_fan").filter(func(hit: Dictionary): return hit.get("stellar_fan", false))
	_check(spread.size() == 1 and spread[0].target == ahead.id and behind.hp == 10000,
		"Comet Fan reaches a real forward neighbor and excludes a nearby enemy behind the shooter.")


func _check_critical_followups() -> void:
	var seed_value := _critical_seed("comet_fan")
	var critical := _sim([[_tile("comet_fan", 0)]], ["starshot"], seed_value)
	_step_to(critical, 3 * BEAT)
	var hits := _hits(critical, "comet_fan")
	_check(hits.size() == 2 and hits[0].critical and hits[1].get("critical_followup", false)
		and hits[1].amount == 6 and not hits[1].critical, "A true primary critical creates exactly one fixed noncritical follow-up at the same endpoint.")
	var killed := _sim([[_tile("comet_fan", 0)]], ["starshot"], seed_value)
	killed.units[1].hp = 1
	_step_to(killed, 3 * BEAT)
	_check(_hits(killed, "comet_fan").size() == 1, "A primary critical kill does not shoot a dead target again.")
	var retarget := _sim([[_tile("killshot_upgrade_epic_power", 0)]], ["starshot"], _critical_seed("killshot_upgrade_epic_power"))
	retarget.units[1].hp = 1
	var next := _add_enemy(retarget, Vector2(600, 260))
	retarget._lanes[0][0].target = "lowest_hp"
	_step_to(retarget, 5 * BEAT)
	var follow := _hits(retarget, "killshot_upgrade_epic_power").filter(func(hit: Dictionary): return hit.get("critical_retarget", false))
	_check(follow.size() == 1 and follow[0].target == next.id and follow[0].amount == 14 and not follow[0].critical,
		"A critical finisher retargets one surviving enemy without recursive criticals or new primary bonuses.")
	var repeat := _sim([[_tile("comet_fan", 0)]], ["starshot"], seed_value)
	_step_to(repeat, 3 * BEAT)
	_check(_hits(repeat, "comet_fan") == hits, "The same seed reproduces primary criticals and fixed secondary packets exactly.")


func _check_burn_networks() -> void:
	var chain := _sim([[_tile("ember_chain", 0)]], ["cinder_mage"])
	_pause_burn(chain, chain.units[1])
	var first: Dictionary = chain.units[1].ember_burns[chain.units[0].id].duplicate()
	_add_enemy(chain, Vector2(550, 260))
	_add_enemy(chain, Vector2(680, 260))
	_add_enemy(chain, Vector2(810, 260))
	_step_to(chain, 2 * BEAT)
	var sparks := _hits(chain, "ember_chain").filter(func(hit: Dictionary): return hit.get("ember_chain", false))
	_check(sparks.size() == 3 and sparks.all(func(hit: Dictionary): return hit.amount == 6 and not hit.critical),
		"An already burning opening target adds one real ignition-chain jump with fixed damage.")
	_check(chain.units[1].ember_burns[chain.units[0].id] == first,
		"A stronger preexisting Burn is preserved rather than consumed or downgraded by the new chain.")
	_check(sparks.all(func(hit: Dictionary): return Artifice.is_burning(chain._find_unit(hit.target))),
		"Each surviving chain target receives a real Burn status at the tile endpoint.")
	var plain := _sim([[_tile("ember_chain", 0)]], ["cinder_mage"])
	_add_enemy(plain, Vector2(550, 260))
	_add_enemy(plain, Vector2(680, 260))
	_add_enemy(plain, Vector2(810, 260))
	_step_to(plain, 2 * BEAT)
	_check(_hits(plain, "ember_chain").filter(func(hit: Dictionary): return hit.get("ember_chain", false)).size() == 2,
		"The tile's own newly applied Burn does not retroactively add the already-burning jump.")
	var funerals := _sim([[_tile("ember_chain_upgrade_legendary_power", 0)]], ["cinder_mage"])
	var dead := _add_enemy(funerals, Vector2(550, 260))
	dead.hp = 1
	var witness := _add_enemy(funerals, Vector2(590, 320))
	_step_to(funerals, 2 * BEAT)
	var blasts := _hits(funerals, "ember_chain_upgrade_legendary_power").filter(func(hit: Dictionary): return hit.get("stellar_blast", false))
	_check(dead.hp == 0 and not blasts.is_empty() and blasts.all(func(hit: Dictionary): return hit.amount <= 8 and not hit.critical),
		"A chain kill may create its authored fixed blast without recursive spark procs.")
	_check(witness.hp < 10000, "The chain-death blast reaches a real nearby enemy.")


func _check_dash_and_pyre() -> void:
	var dash := _sim([[_tile("cinder_dash_upgrade_legendary_power", 9)]], ["cinder_mage"])
	dash.units[1].pos = Vector2(600, 260)
	var beside := _add_enemy(dash, Vector2(450, 320))
	var start: Vector2 = dash.units[0].pos
	_step_to(dash, Sim.LOOP_TICKS - 1)
	_check(dash.units[0].pos == start and not Artifice.is_burning(beside), "A long dash tile cannot move or ignite its path early.")
	dash.step()
	_check(dash.units[0].pos != start and Artifice.is_burning(beside), "The actual completed dash path can ignite a surviving neighbor on beat12.")
	var pyre := _sim([[_tile("pyreheart_upgrade_legendary_technique", 0)]], ["cinder_mage"])
	for index in range(4):
		var enemy: Dictionary = pyre.units[1] if index == 0 else _add_enemy(pyre, Vector2(440 + 25 * index, 280))
		_pause_burn(pyre, enemy)
	pyre.units[0].hp = 70
	_step_to(pyre, 5 * BEAT)
	var primary: Dictionary = _hits(pyre, "pyreheart_upgrade_legendary_technique")[0]
	_check(primary.amount == _crit(primary, 48) and pyre.units[0].guard == 12 and pyre.units[0].hp == 76,
		"Pyreheart caps its prehit network at3 burning foes:12extra damage,6partyGuard plus6ownGuard,6healing.")
	var fresh := _sim([[_tile("pyreheart", 0)]], ["cinder_mage"])
	_step_to(fresh, 5 * BEAT)
	_check(_hits(fresh, "pyreheart")[0].amount == _crit(_hits(fresh, "pyreheart")[0], 32),
		"Pyreheart cannot count its own new ignition toward its prehit damage bonus.")


func _check_starshot_masteries() -> void:
	var seed_value := _critical_seed("slipstream_volley")
	var lane := [_tile("slipstream_volley", 0), _tile("ricochet_round", 3), _tile("shot", 5)]
	var cadence := _sim([lane], ["starshot"], seed_value, ["starfall_cadence"])
	var plain := _sim([lane], ["starshot"], seed_value)
	_step_to(cadence, 7 * BEAT)
	_step_to(plain, 7 * BEAT)
	var boosted: Dictionary = _hits(cadence, "ricochet_round")[0]
	var original: Dictionary = _hits(plain, "ricochet_round")[0]
	_check(boosted.amount - original.amount == _crit(boosted, 8) and cadence.units[0].mastery_loop == 0,
		"A primary ranged critical primes8damage for the next ranged tile attack once per loop.")
	_check(_hits(cadence, "slipstream_volley")[1].amount == 6 and _hits(cadence, "shot")[0].amount == _hits(plain, "shot")[0].amount,
		"Fixed extra rounds cannot spend cadence or re-prime its spent budget.")
	var cross := _sim([lane], ["starshot"], seed_value, ["crosswind_discipline"])
	_step_to(cross, 7 * BEAT)
	_check(_hits(cross, "ricochet_round")[0].amount - original.amount == _crit(_hits(cross, "ricochet_round")[0], 7),
		"Crosswind uses the preceding volley's actual retreat, preserving primary-only bonuses.")
	var no_move := _sim([[_tile("shot", 0)]], ["starshot"], 42, ["crosswind_discipline"])
	_step_to(no_move, 2 * BEAT)
	_check(not no_move.units[0].has("mastery_loop"), "An ordinary ranged hit does not invent a prior dash for Crosswind.")
	var late_lane := [_tile("shot", 0), _tile("slipstream_volley", 9)]
	var boundary := _sim([late_lane], ["starshot"], seed_value, ["starfall_cadence"])
	boundary._lanes[0] = [boundary._lanes[0][1]]
	_step_to(boundary, Sim.LOOP_TICKS)
	var baseline := _sim([late_lane], ["starshot"], seed_value)
	baseline._lanes[0] = [baseline._lanes[0][1]]
	_step_to(baseline, Sim.LOOP_TICKS)
	boundary._lanes[0] = [{"id": "shot", "start": 0, "end": 2, "target": "nearest", "enchantment": "", "reach": Sim.TILES.shot.range}]
	baseline._lanes[0] = boundary._lanes[0].duplicate(true)
	_step_to(boundary, Sim.LOOP_TICKS + 2 * BEAT)
	_step_to(baseline, Sim.LOOP_TICKS + 2 * BEAT)
	_check(_hits(boundary, "shot")[0].amount == _hits(baseline, "shot")[0].amount,
		"Cadence readied at beat12 expires rather than carrying a damage bonus into the next loop.")


func _check_cinder_masteries() -> void:
	var conduit := _sim([[_tile("sear", 0), _tile("sear", 1)]], ["cinder_mage"], 42, ["ember_conduit"])
	_pause_burn(conduit, conduit.units[1])
	var nearest := _add_enemy(conduit, Vector2(435, 315))
	var untouched := _add_enemy(conduit, Vector2(510, 260))
	_step_to(conduit, BEAT)
	_check(Artifice.is_burning(nearest) and nearest.ember_burns[conduit.units[0].id].damage == 3
		and not Artifice.is_burning(untouched), "Ember Conduit ignites exactly the nearest unburning neighbor after a hit on existing Burn.")
	_step_to(conduit, 2 * BEAT)
	_check(not Artifice.is_burning(untouched) and conduit.units[0].mastery_loop == 0,
		"Conduit cannot repeat through another hit in the same loop.")
	var furnace := _sim([[_tile("furnace_orb", 0)]], ["cinder_mage"], 42, ["living_furnace"])
	_add_enemy(furnace, Vector2(440, 300))
	_add_enemy(furnace, Vector2(460, 240))
	_step_to(furnace, 4 * BEAT - 1)
	_check(furnace.units[0].guard == 0, "Living Furnace does not grant preparation Guard.")
	furnace.step()
	_check(furnace.units[0].guard == 6 and furnace.units[0].mastery_loop == 0,
		"Living Furnace counts the tile's actual new ignitions and caps Guard at6.")
	_check(Masteries.options("starshot").size() == 4 and Masteries.options("cinder_mage").size() == 4,
		"Both classes retain their old2masteries beside2new choices.")


func _check_party_reset() -> void:
	var lanes := [[_tile("slipstream_volley", 0)], [_tile("furnace_orb", 0)]]
	var party := _sim(lanes, ["starshot", "cinder_mage"], 42, ["crosswind_discipline", "living_furnace"])
	_step_to(party, 4 * BEAT)
	_check(_hits(party, "slipstream_volley").size() == 3 and party.units[1].get("mastery_loop", -1) == 0,
		"Party lanes resolve their own independent ranged burst and Burn mastery.")
	party.start(lanes, "solo", {"seed": 42, "heroes": [{"hero": "starshot", "mastery": "crosswind_discipline"}, {"hero": "cinder_mage", "mastery": "living_furnace"}]})
	_check(party.tick == 0 and not party.units[0].has("stellar_cadence_ready") and not party.units[1].has("mastery_loop"),
		"Starting or retrying a battle clears actor-local mastery budgets and readiness.")


func _sim(lanes: Array, classes: Array, seed_value := 42, masteries := []) -> Sim:
	var heroes: Array = []
	for index in range(classes.size()):
		heroes.append({"hero": classes[index], "mastery": masteries[index] if index < masteries.size() else ""})
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": seed_value, "encounter": "opening", "heroes": heroes})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		unit.impulse = Vector2.ZERO
		unit.velocity = Vector2.ZERO
		unit.pos = Vector2(300, 260 + 45 * int(unit.get("lane", 0))) if unit.side == "hero" else Vector2(420, 260)
		unit.prev_pos = unit.pos
		if unit.side == "enemy":
			unit.hp = 10000
			unit.max_hp = 10000
	return sim


func _owner(id: String) -> String:
	return "starshot" if id in Tiles.BY_CLASS.starshot else "cinder_mage"


func _add_enemy(sim: Sim, position: Vector2) -> Dictionary:
	sim._add_campaign_enemy("scout", position)
	var enemy: Dictionary = sim.units.back()
	enemy.hp = 10000
	enemy.max_hp = 10000
	enemy.speed = 0.0
	enemy.next_attack = 99999
	return enemy


func _pause_burn(sim: Sim, enemy: Dictionary) -> void:
	sim._ignite_ember(sim.units[0], enemy, "pyreheart", 4, 5)
	enemy.ember_burns[sim.units[0].id].next_tick = 99999


func _tile(id: String, start: int, target := "nearest") -> Dictionary:
	return {"id": id, "start": start, "target": target}


func _step_to(sim: Sim, until: int) -> void:
	while sim.tick < until and sim.outcome.is_empty():
		sim.step()


func _hits(sim: Sim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "hit" and event.tile == id)


func _ignitions(sim: Sim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "ember_ignite" and event.tile == id)


func _crit(hit: Dictionary, amount: int) -> int:
	return roundi(amount * Sim.CRITICAL_DAMAGE_MULTIPLIER) if hit.get("critical", false) else amount


func _critical_seed(id: String) -> int:
	for seed_value in range(1, 512):
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value ^ Sim.CRITICAL_RNG_SALT
		if rng.randf() < Sim.critical_chance("starshot", id, 120.0):
			return seed_value
	_check(false, "A natural seeded critical fixture must exist.")
	return 42


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures.append(message)
