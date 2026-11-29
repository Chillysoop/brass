extends SceneTree

const ArenaSim = preload("res://scripts/arena_sim.gd")
const SIGNATURE_IDS := ["rampart_counter_upgrade_rare_power", "rampart_counter_upgrade_epic_power",
	"rampart_counter_upgrade_legendary_power"]
const CORE_IDS := ["riposte", "counterwall", "iron_rebuke", "last_stand"]

var failures: Array[String] = []


func _initialize() -> void:
	for id: String in ArenaSim.TILES:
		var spec: Dictionary = ArenaSim.TILES[id]
		_check(not spec.has("guard_spend"), "%s must not expose a friendly Guard-spending cost in the active catalog." % id)
	for id: String in SIGNATURE_IDS + CORE_IDS:
		_check(ArenaSim.TILES.has(id), "The old saved tile ID%s remains valid." % id)
		if not ArenaSim.TILES.has(id):
			continue
		var spec: Dictionary = ArenaSim.TILES[id]
		var cap := int(spec.get("guard_scaling_cap", spec.get("guard_bonus_cap", 0)))
		_check(cap > 0 and "Keep" in str(spec.description), "%s explains its capped positive scaling and retained Guard." % id)
		for initial: int in [0, 2, cap + 3, ArenaSim.MAX_GUARD]:
			for start: int in [0, ArenaSim.BEATS - int(spec.width)]:
				_check_hit(id, initial, start)
		_check_miss(id, cap + 3)
	_check_enemy_guard()
	_check_recent_block()
	_check_second_loop()
	_check_last_stand_ward()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("All seven legacy Guard-scaling tile IDs preserve Guard, exact damage caps, misses, right-edge timing and existing defensive effects; active catalog has no Guard costs.")
	quit(0 if failures.is_empty() else 1)


func _check_hit(id: String, initial: int, start: int) -> void:
	var sim := _fixture(id, start)
	var spec: Dictionary = ArenaSim.TILES[id]
	var hero: Dictionary = sim.units[0]
	hero.guard = initial
	var fire := (start + int(spec.width)) * ArenaSim.TICKS_PER_BEAT
	_step_to(sim, fire - 1)
	_check(hero.guard == initial and sim.activations.is_empty(), "%s leaves Guard and damage unchanged during preparation." % id)
	sim.step()
	var hits := _hits(sim, id)
	var cap := int(spec.get("guard_scaling_cap", spec.get("guard_bonus_cap", 0)))
	var ratio := 2 if id in SIGNATURE_IDS else 1
	var bonus := mini(initial, cap) * ratio
	var base := int(spec.damage) + bonus
	_check(hits.size() == 1 and hits[0].tick == fire, "%s hits once at its exact ordinary/final-slot endpoint." % id)
	if hits.size() == 1:
		var expected := roundi(base * ArenaSim.CRITICAL_DAMAGE_MULTIPLIER) if hits[0].critical else base
		_check(hits[0].amount == expected and sim.activations[0].damage == expected,
			"%s preserves its exact capped damage contribution and normal critical policy at%dGuard." % [id, initial])
		if id in SIGNATURE_IDS:
			_check(int(hits[0].get("guard_scaling", 0)) == bonus,
				"%s reports read-only Guard scaling on its real hit rather than inventing a resource-spend event." % id)
	var native_gain := int(spec.get("guard", 0)) + (4 if id in CORE_IDS else 0)
	_check(hero.guard == mini(ArenaSim.MAX_GUARD, initial + native_gain),
		"%s keeps all pre-hit Guard and retains its normal Guard gains, including the Warden passive and cap." % id)
	_check(not sim.trace.any(func(event: Dictionary): return event.kind == "guard_spent"),
		"%s never emits a false friendly Guard-consumption event." % id)


func _check_miss(id: String, initial: int) -> void:
	var sim := _fixture(id, 0)
	var spec: Dictionary = ArenaSim.TILES[id]
	sim.units[0].guard = initial
	sim.units[1].pos = Vector2(850, 260)
	var before_hp := int(sim.units[1].hp)
	_step_to(sim, int(spec.width) * ArenaSim.TICKS_PER_BEAT)
	_check(_hits(sim, id).is_empty() and sim.units[1].hp == before_hp and sim.activations[0].damage == 0,
		"An out-of-range%s does not manufacture damage." % id)
	_check(sim.units[0].guard == mini(ArenaSim.MAX_GUARD, initial + int(spec.get("guard", 0))),
		"A missed%s preserves stored Guard and its existing unconditional Guard gain, without a shield-hit passive." % id)


func _check_enemy_guard() -> void:
	var id := "rampart_counter_upgrade_epic_power"
	var sim := _fixture(id, 0)
	sim.units[0].guard = 8
	sim.units[1].guard = 7
	_step_to(sim, int(ArenaSim.TILES[id].width) * ArenaSim.TICKS_PER_BEAT)
	var hits := _hits(sim, id)
	var raw := int(ArenaSim.TILES[id].damage) + 16
	if hits.size() == 1:
		var amount := roundi(raw * ArenaSim.CRITICAL_DAMAGE_MULTIPLIER) if hits[0].critical else raw
		_check(hits[0].blocked == 2 and hits[0].amount == amount - 2 and sim.units[1].guard == 0,
			"Iron Reckoning still strips five enemy Guard and lets the remaining enemy Guard absorb damage normally.")
	_check(sim.units[0].guard == 8, "Removing friendly Guard costs does not change enemy Guard absorption.")


func _check_recent_block() -> void:
	for id: String in ["rampart_counter_upgrade_legendary_power", "counterwall", "iron_rebuke", "last_stand"]:
		var sim := _fixture(id, 0)
		var spec: Dictionary = ArenaSim.TILES[id]
		var fire := int(spec.width) * ArenaSim.TICKS_PER_BEAT
		sim.units[0].guard = 12
		_step_to(sim, fire - 1)
		sim._damage(sim.units[1], sim.units[0], 5, "enemy_attack")
		_check(sim.units[0].guard == 7, "Enemy damage still uses normal Guard before%s." % id)
		sim.step()
		var hits := _hits(sim, id)
		if hits.size() == 1:
			var cap := int(spec.get("guard_scaling_cap", spec.get("guard_bonus_cap", 0)))
			var ratio := 2 if id in SIGNATURE_IDS else 1
			var raw := int(spec.damage) + mini(7, cap) * ratio + int(spec.recent_block_damage)
			var expected := roundi(raw * ArenaSim.CRITICAL_DAMAGE_MULTIPLIER) if hits[0].critical else raw
			_check(hits[0].amount == expected, "%s retains its recent-block damage bonus alongside non-consuming Guard scaling." % id)


func _check_second_loop() -> void:
	var sim := _fixture("riposte", 0)
	sim.units[0].guard = 2
	var first := int(ArenaSim.TILES.riposte.width) * ArenaSim.TICKS_PER_BEAT
	_step_to(sim, first)
	_check(sim.units[0].guard == 14, "Riposte's two stored Guard remain, plus its eight Guard and Warden's four.")
	_step_to(sim, ArenaSim.LOOP_TICKS + first)
	var hits := _hits(sim, "riposte")
	_check(hits.size() == 2 and sim.units[0].guard == 26,
		"A second-loop Riposte scales from the retained Guard and grants its ordinary defense again.")
	if hits.size() == 2:
		var expected := roundi(23 * ArenaSim.CRITICAL_DAMAGE_MULTIPLIER) if hits[1].critical else 23
		_check(hits[1].amount == expected, "Later Riposte damage still stops at its ten-Guard scaling cap.")


func _check_last_stand_ward() -> void:
	var sim := _fixture("last_stand", 0)
	sim.units[0].guard = 12
	_step_to(sim, int(ArenaSim.TILES.last_stand.width) * ArenaSim.TICKS_PER_BEAT)
	_check(sim.units[0].guard == ArenaSim.MAX_GUARD, "Last Stand retains stored Guard and adds its normal defense, respecting the existing Guard cap.")
	sim._damage(sim.units[1], sim.units[0], 6, "enemy_attack")
	_check(sim.units[0].guard == ArenaSim.MAX_GUARD - 1 and sim.trace.any(func(event: Dictionary): return event.kind == "bastion_release"),
		"Last Stand's existing six-damage block ward still releases five Guard after actual enemy absorption.")


func _fixture(id: String, start: int) -> ArenaSim:
	var sim := ArenaSim.new()
	sim.start([[{"id": id, "start": start, "target": "nearest"}]], "solo", {
		"encounter": "battle", "seed": 17, "heroes": [{"id": "warden"}], "formation": [
			{"id": "recruit", "x": 410.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0}]})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		unit.guard = 0
		unit.hp = 5000
		unit.max_hp = 5000
	sim.units[0].pos = Vector2(300, 260)
	sim.units[1].pos = Vector2(410, 260)
	return sim


func _hits(sim: ArenaSim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "hit" and event.tile == id)


func _step_to(sim: ArenaSim, until: int) -> void:
	while sim.tick < until and sim.outcome.is_empty():
		sim.step()


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures.append(message)
