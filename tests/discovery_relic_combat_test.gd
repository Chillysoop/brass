extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Effects = preload("res://scripts/discovery_relic_effects.gd")
const Catalog = preload("res://scripts/discovery_relics.gd")
const Totals = preload("res://scripts/combat_totals.gd")
const BEAT := Sim.TICKS_PER_BEAT
var failures: Array[String] = []


func _initialize() -> void:
	_wake()
	_overflow()
	_mercy()
	_echo()
	_palimpsest()
	_cadence()
	_breakwater()
	_sanctuary()
	_final_slot_matrix()
	_edges_reset_and_attribution()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Eight discovery relics pass real casts, actual movement/healing, finite charge and per-hero loop budgets, old/new stored effects, non-recursive fixed contacts, final-slot1x/3x endpoints, source-ledger/stats and reset checks.")
	quit(0 if failures.is_empty() else 1)


func _wake() -> void:
	var sim := _sim([_lane(["thunder_roll", "shot"])], ["breaker"], [Effects.WAKE])
	var other := _enemy(sim, Vector2(610, 260))
	var end := int(Sim.TILES.thunder_roll.width) * BEAT
	_step(sim, end - 1)
	_check(other.pos == Vector2(610, 260) and _procs(sim, Effects.WAKE).is_empty(), "Wakehook cannot move a foe before the triggering tile's end.")
	sim.step()
	var procs := _procs(sim, Effects.WAKE)
	_check(procs.size() == 1 and other.pos.x < 610 and other.pos.x >= 545 and other.pos.y == 260,
		"A measured shunt readies a real neighboring pull, not a predicted impulse.")
	_check(_relic_events(sim, Effects.WAKE, "hit").is_empty(), "Wakehook changes geometry rather than inventing damage.")
	_step(sim, 5 * BEAT)
	_check(_procs(sim, Effects.WAKE).size() == 1, "Wakehook has one successful pull per hero per loop.")
	var idle := _sim([_lane(["shot"])], ["warden"], [Effects.WAKE])
	var bystander := _enemy(idle, Vector2(500, 260))
	_step(idle, 2 * BEAT)
	_check(bystander.pos == Vector2(500, 260) and _procs(idle, Effects.WAKE).is_empty(), "Ordinary enemy walking and untouched foes do not qualify as displacement.")
	var immune := _sim([_lane(["thunder_roll"])], ["breaker"], [Effects.WAKE])
	var anchor := _enemy(immune, Vector2(610, 260))
	anchor.attack["displacement"] = 0.0
	_step(immune, end)
	_check(anchor.pos == Vector2(610, 260) and _procs(immune, Effects.WAKE).is_empty(), "Wakehook respects displacement immunity without spending a fake pull.")


func _overflow() -> void:
	var sim := _sim([_lane(["first_aid", "shot", "shot", "shot"])], ["warden"], [Effects.OVERFLOW])
	sim.units[1].pos = Vector2(900, 260)
	sim.units[1].prev_pos = sim.units[1].pos
	var first_end := int(Sim.TILES.first_aid.width) * BEAT
	_step(sim, first_end)
	_check(_procs(sim, Effects.OVERFLOW).size() == 1 and sim.units[0].get("discovery_reach", {}).get("hits") == 2,
		"A full-health unused tile heal grants two bounded reach charges.")
	_check(sim.units[0].hp == 100 and _relic_events(sim, Effects.OVERFLOW, "heal").is_empty(), "Surplus reach never fabricates HP restored.")
	_step(sim, first_end + 6 * BEAT)
	var hits := _hits(sim, "shot")
	_check(hits.size() == 2 and not sim.units[0].has("discovery_reach"), "Exactly two real attacks reach a foe beyond their normal range; the third misses.")
	var paid := _sim([_lane(["first_aid"])], ["warden"], [Effects.OVERFLOW])
	paid.units[0].hp = 90
	_step(paid, first_end)
	paid.units[0].hp = 100
	_step(paid, Sim.LOOP_TICKS + first_end)
	_check(_procs(paid, Effects.OVERFLOW).is_empty(), "A once-per-fight heal already used cannot invent another healing attempt at full HP next loop.")
	var budget := _sim([_lane(["prism_tonic"]), []], ["warden", "duelist"], [Effects.OVERFLOW])
	budget.units[0].hp = 96
	budget.units[1].hp = 94
	_step(budget, 2 * BEAT)
	_check(budget.units[0].hp == 100 and budget.units[1].hp == 100 and _procs(budget, Effects.OVERFLOW).is_empty(),
		"Redistributing all ten Prism HP is not surplus healing at an intermediate recipient.")
	var surplus := _sim([_lane(["prism_tonic"]), []], ["warden", "duelist"], [Effects.OVERFLOW])
	_step(surplus, 2 * BEAT)
	_check(_procs(surplus, Effects.OVERFLOW).size() == 1 and surplus.units[0].guard >= 6,
		"Only Prism's genuinely unused final budget readies reach, preserving its own Guard conversion.")
	var expired: Dictionary = surplus.units[0].discovery_reach
	surplus.tick = int(expired.until) + 1
	_check(Effects.attack_reach(surplus, surplus.units[0], "shot", 535.0) == 535.0, "Expired surplus reach cannot extend later attacks.")


func _mercy() -> void:
	var sim := _sim([_lane(["first_aid", "first_aid"]), []], ["warden", "duelist"], [Effects.MERCY])
	sim.units[0].hp = 95
	sim.units[1].hp = 50
	_step(sim, int(Sim.TILES.first_aid.width) * BEAT)
	_check(sim.units[0].hp == 100 and sim.units[1].hp == 53, "A five-HP real heal relays ceil(5/2)=3 to a different injured hero.")
	var relay := _relic_events(sim, Effects.MERCY, "heal")
	_check(relay.size() == 1 and relay[0].source_tile == "first_aid" and relay[0].target == sim.units[1].id,
		"Mercy healing preserves source tile and changes recipient without relaying itself.")
	sim.units[0].hp = 90
	_step(sim, 2 * int(Sim.TILES.first_aid.width) * BEAT)
	_check(_relic_events(sim, Effects.MERCY, "heal").size() == 1, "Another tile heal in the same loop cannot exceed the healer's relay budget.")
	var lone := _sim([_lane(["first_aid"])], ["warden"], [Effects.MERCY])
	lone.units[0].hp = 90
	_step(lone, 2 * BEAT)
	_check(lone.units[0].hp == 96 and _procs(lone, Effects.MERCY).is_empty(), "Mercy cannot copy a heal back into the original solo recipient.")


func _echo() -> void:
	var old := _sim([_lane(["signal_flare", "shot"])], ["warden"], [Effects.ECHO])
	var neighbor := _enemy(old, Vector2(500, 260))
	_step(old, 4 * BEAT)
	var forks := _relic_events(old, Effects.ECHO, "hit")
	_check(forks.size() == 1 and forks[0].target == neighbor.id and forks[0].amount == 6 and not forks[0].critical,
		"A generic old mark-spending primary forks real HP damage with a six-HP fixed ceiling.")
	var rune := _sim([_lane(["slam", "shot"])], ["rune_smith"], [Effects.ECHO])
	_enemy(rune, Vector2(500, 260))
	_step(rune, (int(Sim.TILES.slam.width) + 2) * BEAT)
	_check(_relic_events(rune, Effects.ECHO, "hit").size() == 1, "The original Rune Smith passive charge also qualifies as a stored primary.")
	var linked := _sim([_lane(["twin_hex", "shot"])], ["hexwright"], [Effects.ECHO])
	_enemy(linked, Vector2(500, 260))
	var third := _enemy(linked, Vector2(560, 260))
	_step(linked, 4 * BEAT)
	var linked_forks := _relic_events(linked, Effects.ECHO, "hit")
	_check(linked_forks.size() == 1 and linked_forks[0].target == third.id and linked_forks[0].source_tile == "twin_hex"
		and linked_forks[0].six_origin_order == linked.activations[0].order and linked_forks[0].tick == 4 * BEAT,
		"A later Hex link forks locally at the triggering endpoint and credits its original link cast.")
	_ledger(linked, "Delayed links plus Echo Prism")
	var chorus := _sim([_lane(["echo_chime"]), _lane(["shot"], 2)], ["cantor", "warden"], [Effects.ECHO])
	_enemy(chorus, Vector2(500, 260))
	var fresh := _enemy(chorus, Vector2(560, 260))
	_step(chorus, 4 * BEAT)
	var chorus_forks := _relic_events(chorus, Effects.ECHO, "hit")
	_check(chorus_forks.size() == 1 and chorus_forks[0].target == fresh.id
		and chorus_forks[0].source_tile == "echo_chime" and chorus_forks[0].actor == "hero_1"
		and chorus_forks[0].six_origin_order == chorus.activations[0].order,
		"A generic pre-expansion allied echo also forks under its actual earlier owner and tile order.")
	var ordinary := _sim([_lane(["petal_storm"])], ["duelist"], [Effects.ECHO])
	_enemy(ordinary, Vector2(500, 260))
	_step(ordinary, int(Sim.TILES.petal_storm.width) * BEAT)
	_check(_procs(ordinary, Effects.ECHO).is_empty(), "Flurry cuts and ordinary fixed splash do not qualify as stored echoes.")
	var guarded := _sim([_lane(["signal_flare", "shot"])], ["warden"], [Effects.ECHO])
	_enemy(guarded, Vector2(500, 260))
	guarded.units[1].guard = 1000
	_step(guarded, 4 * BEAT)
	_check(_procs(guarded, Effects.ECHO).is_empty(), "A marked hit absorbed entirely by Guard cannot fabricate actual HP damage for a fork.")


func _palimpsest() -> void:
	var sim := _sim([_lane(["signal_flare", "shot", "shot"])], ["warden"], [Effects.PALIMPSEST])
	sim.units[1].hp = 25
	var other := _enemy(sim, Vector2(500, 260))
	other["arsenal_mark"] = {"bonus": 3, "expires": 20 * BEAT, "order": -2, "marker": "hero_1", "tile": "signal_flare"}
	_step(sim, 4 * BEAT)
	_check(sim.units[1].hp == 0 and other.has("discovery_phantoms") and other.has("arsenal_mark"),
		"An actual primary kill transfers a phantom mark without erasing the next enemy's existing mark.")
	_step(sim, 6 * BEAT)
	var releases := _relic_events(sim, Effects.PALIMPSEST, "hit")
	_check(releases.size() == 1 and releases[0].amount == 8 and releases[0].source_tile == "shot" and not releases[0].critical,
		"A subsequent real primary releases one non-critical phantom strike.")
	_check(releases[0].six_origin_order == sim.activations[1].order, "The phantom credits the killing tile's specific earlier cast, not a later same-root recast.")
	_ledger(sim, "Inherited same-root phantom")
	var plain := _sim([_lane(["shot"])], ["warden"], [Effects.PALIMPSEST])
	plain.units[1].hp = 1
	var plain_other := _enemy(plain, Vector2(500, 260))
	_step(plain, 2 * BEAT)
	_check(not plain_other.has("discovery_phantoms") and _procs(plain, Effects.PALIMPSEST).is_empty(), "Unmarked kills cannot invent phantom marks.")
	var secondary := _sim([_lane(["phase_needle", "shot", "brass_crescendo"])], ["warden"], [Effects.CADENCE, Effects.PALIMPSEST])
	var untouched := _enemy(secondary, Vector2(500, 260))
	_step(secondary, 7 * BEAT)
	var victim: Dictionary = secondary.units[1]
	victim.hp = 15
	victim.guard = 0
	victim["arsenal_mark"] = {"bonus": 0, "expires": 20 * BEAT, "order": -2, "marker": "hero_1", "tile": "signal_flare"}
	secondary.tick = 9 * BEAT
	secondary._activation = {"order": 999, "actor": "hero_1", "tile": "shot", "target": victim.id, "target_name": victim.name,
		"hero": "Warden", "lane": 0, "start": 7, "beat": 9, "tick": 9 * BEAT, "status": "landed", "damage": 0, "guard": 0, "critical": false}
	secondary.activations.append(secondary._activation)
	secondary._damage(secondary.units[0], victim, 14, "shot")
	secondary._activation = {}
	_check(victim.hp == 0 and not untouched.has("discovery_phantoms") and _procs(secondary, Effects.PALIMPSEST).is_empty(),
		"A marked foe killed by a later fixed relic strike is not mistaken for a primary kill.")


func _cadence() -> void:
	for start in [0, 3]:
		var sim := _sim([_lane(["phase_needle", "shot", "brass_crescendo", "shot"], start)], ["warden"], [Effects.CADENCE])
		var prime_end: int = (int(start) + 7) * BEAT
		_step(sim, prime_end)
		_check(sim.units[0].has("discovery_cadence") and _relic_events(sim, Effects.CADENCE, "hit").is_empty(),
			"Three actual completed widths prime a later strike, never the priming cast.")
		_step(sim, (start + 9) * BEAT - 1)
		_check(_relic_events(sim, Effects.CADENCE, "hit").is_empty(), "Cadence waits until the later tile's exact right edge.")
		sim.step()
		var repeats := _relic_events(sim, Effects.CADENCE, "hit")
		var primary: Dictionary = _hits(sim, "shot")[-1]
		_check(repeats.size() == 1 and repeats[0].tick == (start + 9) * BEAT
			and repeats[0].amount == mini(8, ceili(int(primary.amount) * 0.5)) and not repeats[0].critical,
			"Cadence repeats half actual primary HP damage with an eight-HP cap, including beat12.")
		_ledger(sim, "Cadence original width cast")
	var repeated := _sim([_lane(["phase_needle", "shot", "brass_crescendo", "brass_crescendo"])], ["warden"], [Effects.CADENCE])
	_step(repeated, 11 * BEAT)
	_ledger(repeated, "A later cast of the priming root")
	var two := _sim([_lane(["shot", "shot", "brass_crescendo", "shot"])], ["warden"], [Effects.CADENCE])
	_step(two, 10 * BEAT)
	_check(_procs(two, Effects.CADENCE).is_empty(), "Repeated widths do not count as three different widths.")


func _breakwater() -> void:
	var sim := _sim([_lane(["breaker_maul"]), []], ["warden", "duelist"], [Effects.BREAKWATER, Effects.MERCY])
	sim.units[0].hp = 90
	sim.units[1].hp = 50
	sim.units[2].guard = 5
	var end := int(Sim.TILES.breaker_maul.width) * BEAT
	_step(sim, end)
	_check(sim.units[0].hp == 90 and sim.units[1].hp == 54 and _procs(sim, Effects.BREAKWATER).size() == 1,
		"Actually stripping enemy Guard heals the nearby living hero missing most HP.")
	_check(_procs(sim, Effects.MERCY).is_empty(), "A Breakwater relic heal cannot create a Mercy relay.")
	var absorbed := _sim([_lane(["shot"])], ["warden"], [Effects.BREAKWATER])
	absorbed.units[0].hp = 80
	absorbed.units[1].guard = 100
	_step(absorbed, 2 * BEAT)
	_check(absorbed.units[0].hp == 80 and _procs(absorbed, Effects.BREAKWATER).is_empty(), "Ordinary damage absorbed by enemy Guard is not Guard stripping.")


func _sanctuary() -> void:
	var sim := _sim([_lane(["guard", "shot", "shot"])], ["warden"], [Effects.SANCTUARY, Effects.ECHO])
	var other := _enemy(sim, Vector2(500, 260))
	_step(sim, 2 * BEAT)
	_check(sim.units[0].has("discovery_sanctuary") and _relic_events(sim, Effects.SANCTUARY, "hit").is_empty(), "A support cast readies only a later splash.")
	_step(sim, 4 * BEAT)
	var splash := _relic_events(sim, Effects.SANCTUARY, "hit")
	_check(splash.size() == 1 and splash[0].target == other.id and splash[0].amount == 4
		and splash[0].source_tile == "guard" and not splash[0].critical, "A readied sanctuary splashes four fixed damage and credits the support tile.")
	_step(sim, 6 * BEAT)
	_check(_relic_events(sim, Effects.SANCTUARY, "hit").size() == 1 and _procs(sim, Effects.ECHO).is_empty(), "A sanctuary charge is finite and cannot recursively trigger Echo Prism.")
	_ledger(sim, "Support-sourced sanctuary")


func _edges_reset_and_attribution() -> void:
	var traces: Array = []
	for batch in [1, 3]:
		var sim := _sim([_lane(["twin_hex", "shot", "brass_crescendo", "shot"], 2),
			_lane(["prism_tonic", "renewal_dart", "guard", "shot"])], ["hexwright", "apothecary"], Catalog.IDS)
		_enemy(sim, Vector2(500, 260))
		_enemy(sim, Vector2(570, 260))
		sim.units[0].hp = 75
		sim.units[1].hp = 50
		_step(sim, Sim.LOOP_TICKS, batch)
		_check(sim.trace.all(func(event: Dictionary):
			return not event.has("discovery_relic") or int(event.tick) % BEAT == 0), "All eight relics resolve only on genuine triggering tile endpoints.")
		for event: Dictionary in sim.trace:
			if event.has("discovery_relic") and event.kind in ["hit", "heal"]:
				_check(Sim.TILES.has(event.source_tile) and not event.get("critical", false), "Every relic damage/heal packet has a real source tile and no secondary critical.")
		_ledger(sim, "Mixed relic party")
		var totals := Totals.new()
		totals.record(sim.trace, sim.units)
		var stat_damage := 0
		for row: Dictionary in totals.ranked("damage"):
			stat_damage += int(row.damage)
		_check(stat_damage == _trace_damage(sim), "The combat meter includes every actual relic hit once under its source tile.")
		traces.append(sim.trace)
		sim.start([_lane(["shot"])], "solo", {"hero": "warden", "encounter": "opening"})
		_check(sim.units.all(func(unit: Dictionary):
			return unit.keys().all(func(key): return not str(key).begins_with("discovery_"))), "Fresh fights and practice retries clear every discovery relic state.")
	_check(traces[0] == traces[1], "Identical legal casts produce identical event traces at1x and3x step batching.")


func _final_slot_matrix() -> void:
	var cases := [
		{"id": Effects.WAKE, "effect": "wake", "classes": ["breaker"], "lanes": [_lane(["thunder_roll"], 9)]},
		{"id": Effects.OVERFLOW, "effect": "overflow", "classes": ["warden"], "lanes": [_lane(["first_aid"], 10)]},
		{"id": Effects.MERCY, "effect": "mercy", "classes": ["warden", "duelist"], "lanes": [_lane(["first_aid"], 10), []]},
		{"id": Effects.ECHO, "effect": "echo", "classes": ["warden"], "lanes": [_lane(["signal_flare", "shot"], 8)]},
		{"id": Effects.PALIMPSEST, "effect": "palimpsest", "classes": ["warden"], "lanes": [_lane(["signal_flare", "shot", "shot"], 6)]},
		{"id": Effects.CADENCE, "effect": "cadence", "classes": ["warden"], "lanes": [_lane(["phase_needle", "shot", "brass_crescendo", "shot"], 3)]},
		{"id": Effects.BREAKWATER, "effect": "breakwater", "classes": ["warden", "duelist"], "lanes": [_lane(["breaker_maul"], 8), []]},
		{"id": Effects.SANCTUARY, "effect": "sanctuary", "classes": ["warden"], "lanes": [_lane(["guard", "shot"], 8)]},
	]
	for row: Dictionary in cases:
		var traces := []
		for batch in [1, 3]:
			var sim := _sim(row.lanes, row.classes, [row.id])
			match row.id:
				Effects.WAKE:
					_enemy(sim, Vector2(610, 260))
				Effects.MERCY:
					sim.units[0].hp = 95
					sim.units[1].hp = 50
				Effects.ECHO, Effects.SANCTUARY:
					_enemy(sim, Vector2(500, 260))
				Effects.PALIMPSEST:
					sim.units[1].hp = 25
					_enemy(sim, Vector2(500, 260))
				Effects.BREAKWATER:
					sim.units[1].hp = 50
					sim.units[2].guard = 5
			_step(sim, Sim.LOOP_TICKS - 1, batch)
			_check(_procs(sim, row.id).filter(func(event: Dictionary): return event.get("discovery_effect") == row.effect).is_empty(),
				"%s has no early final-slot release at%d×." % [row.id, batch])
			sim.step()
			var releases := _procs(sim, row.id).filter(func(event: Dictionary): return event.get("discovery_effect") == row.effect)
			_check(releases.size() == 1 and releases[0].tick == Sim.LOOP_TICKS,
				"%s releases exactly on beat12, before the next loop resets, at%d×." % [row.id, batch])
			traces.append(sim.trace)
		_check(traces[0] == traces[1], "%s final-slot contacts match at1× and3×." % row.id)


func _sim(lanes: Array, classes: Array, relics: Array) -> Sim:
	var heroes := []
	for id: String in classes:
		heroes.append({"hero": id, "hp": 100, "max_hp": 100})
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": 42, "encounter": "opening", "heroes": heroes, "relics": relics})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 999999
		unit.impulse = Vector2.ZERO
		unit.velocity = Vector2.ZERO
		unit.pos = Vector2(300, 260 + 45 * int(unit.get("lane", 0))) if unit.side == "hero" else Vector2(420, 260)
		unit.prev_pos = unit.pos
		if unit.side == "enemy":
			unit.hp = 100000
			unit.max_hp = 100000
	return sim


func _lane(ids: Array, start := 0) -> Array:
	var tiles := []
	var position := start
	for id: String in ids:
		tiles.append({"id": id, "start": position, "target": "nearest"})
		position += int(Sim.TILES[id].width)
	return tiles


func _enemy(sim: Sim, point: Vector2) -> Dictionary:
	sim._add_campaign_enemy("scout", point)
	var enemy: Dictionary = sim.units.back()
	enemy.hp = 100000
	enemy.max_hp = 100000
	enemy.speed = 0.0
	enemy.next_attack = 999999
	return enemy


func _step(sim: Sim, end: int, batch := 1) -> void:
	while sim.tick < end and sim.outcome.is_empty():
		for index in range(mini(batch, end - sim.tick)):
			sim.step()


func _procs(sim: Sim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "relic_proc" and event.tile == id)


func _relic_events(sim: Sim, id: String, kind: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == kind and event.get("discovery_relic", "") == id)


func _hits(sim: Sim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "hit" and event.tile == id and not event.has("discovery_relic"))


func _trace_damage(sim: Sim) -> int:
	var damage := 0
	for event: Dictionary in sim.trace:
		if event.kind == "hit" and str(event.actor).begins_with("hero_"):
			damage += int(event.amount)
	return damage


func _ledger(sim: Sim, context: String) -> void:
	var damage := 0
	for activation: Dictionary in sim.activations:
		damage += int(activation.damage)
	_check(damage == _trace_damage(sim), "%s credits all actual HP damage once to the correct activation (%d vs%d)." % [context, damage, _trace_damage(sim)])


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures.append(message)
