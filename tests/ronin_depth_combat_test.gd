extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Depth = preload("res://scripts/ronin_depth_effects.gd")
const Masteries = preload("res://scripts/class_masteries.gd")
const BEAT := Sim.TICKS_PER_BEAT
var failures: Array[String] = []


func _initialize() -> void:
	_check_flurry()
	_check_broad_edge()
	_check_windthread()
	_check_riposte()
	_check_flowing_steel()
	_check_measured_draw()
	_check_party_and_checkpoint()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Four shared style relics and both new Duelist masteries passed endpoint, contact, party, and checkpoint checks.")
	quit(0 if failures.is_empty() else 1)


func _check_flurry() -> void:
	var sim := _sim([[_tile("crossed_steel", 0), _tile("reed_cut", 2), _tile("petal_storm", 3)]], ["warden"], [Depth.FLURRY])
	_step_to(sim, 3 * BEAT - 1)
	_check(sim.units[0].guard == 0 and _procs(sim, Depth.FLURRY).is_empty(), "Two direct cuts cannot earn the three-contact Guard reward before the third tile endpoint.")
	sim.step()
	_check(sim.units[0].guard == 5 and _procs(sim, Depth.FLURRY).size() == 1 and _procs(sim, Depth.FLURRY)[0].tick == 3 * BEAT,
		"The third actual direct contact grants5Guard exactly at its tile edge.")
	_step_to(sim, 8 * BEAT)
	_check(sim.units[0].guard == 5 and _procs(sim, Depth.FLURRY).size() == 1, "Later cuts cannot repeat Flurry Spindle within the loop.")
	_step_to(sim, Sim.LOOP_TICKS + 3 * BEAT)
	_check(sim.units[0].guard == 10 and _procs(sim, Depth.FLURRY).size() == 2, "Flurry contact counts and cap refresh together on the next loop.")
	var burst := _sim([[_tile("petal_storm", 7)]], ["hexwright"], [Depth.FLURRY])
	_step_to(burst, 12 * BEAT - 1)
	_check(_procs(burst, Depth.FLURRY).is_empty(), "Final-slot Petal Storm never grants early Guard.")
	burst.step()
	_check(burst.units[0].guard == 5 and _hits(burst, "petal_storm").size() == 4,
		"A real four-cut flurry earns Guard at beat12 for any class.")
	var killed := _sim([[_tile("petal_storm", 0)]], ["warden"], [Depth.FLURRY])
	killed.units[1].hp = 1
	_step_to(killed, 5 * BEAT)
	_check(_hits(killed, "petal_storm").size() == 1 and _procs(killed, Depth.FLURRY).is_empty(), "A first-cut kill never counts unlanded cuts toward Flurry Spindle.")
	var blocked := _sim([[_tile("petal_storm", 0)]], ["warden"], [Depth.FLURRY])
	blocked.units[1].guard = 100
	_step_to(blocked, 5 * BEAT)
	_check(blocked.units[1].hp == 10000 and blocked.units[0].guard == 5, "Fully Guard-absorbed real direct contacts still count; HP damage is not required.")
	var miss := _sim([[_tile("petal_storm", 0)]], ["warden"], [Depth.FLURRY])
	miss.units[1].pos = Vector2(950, 260)
	_step_to(miss, 5 * BEAT)
	_check(_procs(miss, Depth.FLURRY).is_empty(), "A missed flurry cannot grant contact Guard.")
	var splash := _sim([[_tile("moonfall", 0)]], ["warden"], [Depth.FLURRY])
	_add_enemy(splash, Vector2(430, 290))
	_add_enemy(splash, Vector2(430, 230))
	_step_to(splash, 5 * BEAT)
	_check(_hits(splash, "moonfall").size() >= 3 and _procs(splash, Depth.FLURRY).is_empty(), "Splash and other secondary effects cannot masquerade as direct flurry cuts.")


func _check_broad_edge() -> void:
	var sim := _sim([[_tile("crescent_cut", 0), _tile("crescent_cut", 3)]], ["hexwright"], [Depth.BROAD, Depth.FLURRY])
	var neighbor := _add_enemy(sim, Vector2(435, 300))
	_step_to(sim, 3 * BEAT - 1)
	_check(neighbor.hp == 10000 and _procs(sim, Depth.BROAD).is_empty(), "Broad Edge waits for the wide attack endpoint.")
	sim.step()
	var hits := _hits(sim, "crescent_cut")
	var primary: Dictionary = hits.filter(func(event: Dictionary): return not event.has("relic") and event.target == sim.units[1].id)[0]
	var extra: Array = hits.filter(func(event: Dictionary): return event.get("relic") == Depth.BROAD)
	_check(primary.amount == _crit(primary, 22) and extra.size() == 1 and extra[0].amount == 6 and not extra[0].critical,
		"Broad Edge adds4only to primary damage and a fixed6noncritical hit to one neighbor.")
	_check(extra[0].tick == 3 * BEAT and sim.visual_cues[0].contact_points.has(neighbor.pos), "Broad Edge's secondary contact is included in the real endpoint cue.")
	_check(_procs(sim, Depth.FLURRY).is_empty(), "Broad Edge and splash cannot recursively trigger direct-contact relics.")
	_step_to(sim, 6 * BEAT)
	_check(_procs(sim, Depth.BROAD).size() == 1, "Another wide tile cannot repeat Broad Edge in the same loop.")
	var alone := _sim([[_tile("still_moon", 0)]], ["hexwright"], [Depth.BROAD])
	_step_to(alone, 4 * BEAT)
	_check(_hits(alone, "still_moon").size() == 1 and _hits(alone, "still_moon")[0].amount == _crit(_hits(alone, "still_moon")[0], 32), "Broad Edge retains its primary bonus when no neighbor exists.")
	var narrow := _sim([[_tile("crossed_steel", 0)]], ["hexwright"], [Depth.BROAD])
	_step_to(narrow, 2 * BEAT)
	_check(_procs(narrow, Depth.BROAD).is_empty(), "Two-wide attacks and their extra cuts do not qualify for Broad Edge.")
	var final_slot := _sim([[_tile("still_moon", 8)]], ["hexwright"], [Depth.BROAD])
	var final_neighbor := _add_enemy(final_slot, Vector2(440, 290))
	final_slot.units[1].hp = 1
	_step_to(final_slot, 12 * BEAT - 1)
	_check(final_neighbor.hp == 10000, "Broad Edge does not reach its neighbor before the final-slot edge.")
	final_slot.step()
	_check(final_slot.units[1].hp == 0 and final_neighbor.hp == 9994,
		"A primary kill still permits the already-triggered fixed cleave at beat12.")


func _check_windthread() -> void:
	var sim := _sim([[_tile("windstep_cut", 0), _tile("reed_cut", 3)]], ["hexwright"], [Depth.WIND])
	var start: Vector2 = sim.units[0].pos
	_step_to(sim, 3 * BEAT - 1)
	_check(sim.units[0].guard == 0, "Windthread does not reward preparation before the dash.")
	sim.step()
	_check(sim.units[0].pos != start and sim.units[0].guard == 6 and _procs(sim, Depth.WIND).size() == 1,
		"A real prehit dash may earn Windthread Guard on the same endpoint.")
	_step_to(sim, 4 * BEAT)
	_check(_procs(sim, Depth.WIND).size() == 1, "Windthread is once per hero per loop.")
	var blink := _sim([[_tile("blink", 0)]], ["hexwright"], [Depth.WIND])
	_step_to(blink, 3 * BEAT)
	_check(blink.units[0].guard == 6 and blink.units[0].has("last_teleport_tick"), "A successful teleporting hit qualifies independently of class.")
	var ordinary := _sim([[_tile("reed_cut", 0)]], ["hexwright"], [Depth.WIND])
	_step_to(ordinary, BEAT)
	_check(_procs(ordinary, Depth.WIND).is_empty(), "Ordinary attacks and movement metadata do not imply a real dash.")
	var stale := _sim([[_tile("reed_cut", 4)]], ["hexwright"], [Depth.WIND])
	stale.units[0]["last_dash_tick"] = 0
	_step_to(stale, 5 * BEAT)
	_check(_procs(stale, Depth.WIND).is_empty(), "A hit after the three-beat mobility window earns no Guard.")


func _check_riposte() -> void:
	var sim := _sim([[_tile("crossed_steel", 1), _tile("reed_cut", 3)]], ["hexwright"], [Depth.RIPOSTE])
	sim.units[0].guard = 5
	sim.tick = BEAT
	sim._damage(sim.units[1], sim.units[0], 3, "enemy_attack")
	_check(sim.units[0].guard == 2 and sim.units[0].get("riposte_charm_block_tick", -1) == BEAT, "Only actually absorbed enemy damage primes Riposte Charm.")
	_step_to(sim, 3 * BEAT - 1)
	_check(_procs(sim, Depth.RIPOSTE).is_empty(), "A real block does not fire the counter bonus before the player's tile end.")
	sim.step()
	var hits := _hits(sim, "crossed_steel")
	_check(hits.size() == 2 and hits[0].amount == _crit(hits[0], 14) and hits[1].amount == 8,
		"Riposte applies6bonus only to the primary cut, preserving fixed follow-up damage.")
	_step_to(sim, 4 * BEAT)
	_check(_procs(sim, Depth.RIPOSTE).size() == 1, "Later hits cannot reuse the counter bonus in the same loop.")
	var inclusive := _sim([[_tile("reed_cut", 3)]], ["hexwright"], [Depth.RIPOSTE])
	inclusive.units[0].guard = 5
	inclusive.tick = BEAT
	inclusive._damage(inclusive.units[1], inclusive.units[0], 3, "enemy_attack")
	_step_to(inclusive, 4 * BEAT)
	_check(_procs(inclusive, Depth.RIPOSTE).size() == 1,
		"A hit exactly three beats after actual absorption remains eligible.")
	var no_guard := _sim([[_tile("reed_cut", 1)]], ["hexwright"], [Depth.RIPOSTE])
	no_guard.tick = BEAT
	no_guard._damage(no_guard.units[1], no_guard.units[0], 3, "enemy_attack")
	_step_to(no_guard, 2 * BEAT)
	_check(_procs(no_guard, Depth.RIPOSTE).is_empty(), "HP damage without Guard absorption does not prime a counter.")
	var expired := _sim([[_tile("reed_cut", 5)]], ["hexwright"], [Depth.RIPOSTE])
	expired.units[0].guard = 5
	expired.tick = BEAT
	expired._damage(expired.units[1], expired.units[0], 3, "enemy_attack")
	_step_to(expired, 6 * BEAT)
	_check(_procs(expired, Depth.RIPOSTE).is_empty(), "An expired block window cannot power Riposte Charm.")


func _check_flowing_steel() -> void:
	var sim := _sim([[_tile("crossed_steel", 0), _tile("crossed_steel", 2), _tile("reed_cut", 4)]], ["duelist"], [])
	sim.units[0]["mastery"] = Masteries.for_class("duelist", "flowing_steel")
	_step_to(sim, 5 * BEAT)
	var crossed := _hits(sim, "crossed_steel")
	var third: Dictionary = _hits(sim, "reed_cut")[0]
	_check(crossed.size() == 4 and crossed[1].amount == 8 and crossed[3].amount == 8 and third.amount == _crit(third, 18),
		"Flowing Steel counts each landed tile attack once; the third attack gets8plus existing4Focus.")
	_check(sim.units[0].mastery_loop == 0 and int(sim.units[0].flowing_steel_counts[sim.units[1].id]) == 3,
		"Flowing Steel spends one loop cap at its third primary attack.")
	_step_to(sim, Sim.LOOP_TICKS + 5 * BEAT)
	_check(sim.units[0].mastery_loop == 1 and int(sim.units[0].flowing_steel_counts[sim.units[1].id]) == 3,
		"Flowing Steel requires three new attacks and refreshes its single mastery cap next loop.")
	var interleaved := _sim([[_tile("reed_cut", 0), _tile("reed_cut", 1, "farthest"), _tile("reed_cut", 2), _tile("reed_cut", 3)]], ["duelist"], [])
	interleaved.units[0]["mastery"] = Masteries.for_class("duelist", "flowing_steel")
	var other := _add_enemy(interleaved, Vector2(435, 270))
	_step_to(interleaved, 4 * BEAT)
	var attacks := _hits(interleaved, "reed_cut")
	_check(attacks.size() == 4 and attacks[1].target == other.id and attacks[3].amount == _crit(attacks[3], 16),
		"Interleaved targets keep independent same-loop counts; returning for the third attack earns Flowing Steel.")


func _check_measured_draw() -> void:
	var sim := _sim([[_tile("still_moon", 0), _tile("petal_storm", 4)]], ["duelist"], [])
	sim.units[0]["mastery"] = Masteries.for_class("duelist", "measured_draw")
	sim.units[1].intent = sim.units[0].id
	sim.units[1].intent_tick = 12 * BEAT
	_step_to(sim, 4 * BEAT - 1)
	_check(sim.units[0].get("mastery_loop", -1) == -1, "Measured Draw preparation never spends mastery early.")
	sim.step()
	var hit: Dictionary = _hits(sim, "still_moon")[0]
	_check(hit.amount == _crit(hit, 46), "Measured Draw adds10 to Still Moon's28base and8native windup bonus at the exact hit.")
	_step_to(sim, 9 * BEAT)
	var burst := _hits(sim, "petal_storm")
	_check(burst.size() == 4 and burst[0].amount == _crit(burst[0], 11) and burst[1].amount == 9,
		"Measured Draw cannot repeat on another prepared tile or multiply flurry cuts.")
	var idle := _sim([[_tile("still_moon", 0)]], ["duelist"], [])
	idle.units[0]["mastery"] = Masteries.for_class("duelist", "measured_draw")
	_step_to(idle, 4 * BEAT)
	_check(_hits(idle, "still_moon")[0].amount == _crit(_hits(idle, "still_moon")[0], 28) and not idle.units[0].has("mastery_loop"),
		"A wide attack against an idle enemy does not qualify for Measured Draw.")
	var narrow := _sim([[_tile("crossed_steel", 0)]], ["duelist"], [])
	narrow.units[0]["mastery"] = Masteries.for_class("duelist", "measured_draw")
	narrow.units[1].intent = narrow.units[0].id
	narrow.units[1].intent_tick = 12 * BEAT
	_step_to(narrow, 2 * BEAT)
	_check(not narrow.units[0].has("mastery_loop") and _hits(narrow, "crossed_steel")[1].amount == 8,
		"A narrow flurry during windup does not spend the heavy mastery.")


func _check_party_and_checkpoint() -> void:
	var sim := _sim([[_tile("petal_storm", 0)], [_tile("petal_storm", 0)]], ["warden", "hexwright"], [Depth.FLURRY])
	_step_to(sim, 5 * BEAT)
	_check(sim.units[0].guard == 5 and sim.units[1].guard == 5 and _procs(sim, Depth.FLURRY).size() == 2,
		"Two heroes have separate contact counts and once-per-loop caps.")
	var saved_units: Array = sim.units.duplicate(true)
	var resumed := _sim([[_tile("petal_storm", 0)], [_tile("petal_storm", 0)]], ["warden", "hexwright"], [Depth.FLURRY])
	resumed.units = saved_units
	resumed.tick = sim.tick
	_step_to(resumed, 10 * BEAT)
	_check(resumed.units[0].guard == 5 and resumed.units[1].guard == 5,
		"Actor-contained spent state survives an in-loop checkpoint copy without duplicating procs.")
	_step_to(resumed, Sim.LOOP_TICKS + 5 * BEAT)
	_check(resumed.units[0].guard == 10 and resumed.units[1].guard == 10 and _procs(resumed, Depth.FLURRY).size() == 2,
		"Checkpoint-restored heroes independently refresh their caps in the next loop.")


func _sim(lanes: Array, classes: Array, relics: Array) -> Sim:
	var heroes: Array = []
	for id: String in classes:
		heroes.append({"id": id})
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": 42, "encounter": "opening", "heroes": heroes, "relics": relics})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		unit.impulse = Vector2.ZERO
		unit.velocity = Vector2.ZERO
		unit.pos = Vector2(300, 260 + 50 * int(unit.get("lane", 0))) if unit.side == "hero" else Vector2(420, 260)
		unit.prev_pos = unit.pos
		if unit.side == "enemy":
			unit.hp = 10000
			unit.max_hp = 10000
	return sim


func _add_enemy(sim: Sim, position: Vector2) -> Dictionary:
	sim._add_campaign_enemy("scout", position)
	var unit: Dictionary = sim.units.back()
	unit.speed = 0.0
	unit.next_attack = 99999
	unit.hp = 10000
	unit.max_hp = 10000
	return unit


func _tile(id: String, start: int, target := "nearest") -> Dictionary:
	return {"id": id, "start": start, "target": target}


func _step_to(sim: Sim, until: int) -> void:
	while sim.tick < until and sim.outcome.is_empty():
		sim.step()


func _procs(sim: Sim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "relic_proc" and event.tile == id)


func _hits(sim: Sim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "hit" and event.tile == id)


func _crit(hit: Dictionary, amount: int) -> int:
	return roundi(amount * Sim.CRITICAL_DAMAGE_MULTIPLIER) if hit.get("critical", false) else amount


func _check(passed: bool, failure: String) -> void:
	if not passed:
		failures.append(failure)
