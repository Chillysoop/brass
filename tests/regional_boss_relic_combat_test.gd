extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Catalog = preload("res://scripts/regional_boss_relics.gd")
const Effects = preload("res://scripts/regional_boss_relic_effects.gd")
const Totals = preload("res://scripts/combat_totals.gd")
const BEAT := Sim.TICKS_PER_BEAT
const EXAMPLES := {
	"overrun_flywheel": "petal_storm", "wreckseed_dynamo": "jab", "counterweight_gantry": "jab",
	"prism_orrery": "shot", "refraction_fork": "jab", "mercury_casket": "guard",
	"processional_standard": "rally_guard", "threefold_sceptre": "jab", "crown_of_safe_passage": "rally_guard",
	"keelstone_anchor": "jab", "parting_conch": "shot", "ferrymans_oar": "guard",
}
var failures: Array[String] = []
var edge_cases := 0


func _initialize() -> void:
	_catalog()
	_edges()
	_overrun()
	_stored_damage()
	_measured_movement()
	_refraction_and_pair()
	_guard_sources_and_recovery()
	_standard_crossing()
	_sceptre_and_escort()
	_revive()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Twelve regional boss relics passed %d normal/final-slot1x3x cases, native followups, measured travel, caps, original ledgers, pending points and safe one-use revival." % edge_cases)
	quit(0 if failures.is_empty() else 1)


func _catalog() -> void:
	_check(Catalog.IDS.size() == 12 and Catalog.RELICS.size() == 12 and Catalog.BY_REGION.size() == 4,
		"Regional catalog contains twelve rewards across four regions.")
	var seen := {}
	for region: String in Catalog.BY_REGION:
		_check(Catalog.BY_REGION[region].size() == 3, region + " has three regional rewards.")
		for id: String in Catalog.BY_REGION[region]:
			var spec: Dictionary = Catalog.definition(id)
			_check(not seen.has(id) and spec.get("region") == region and spec.get("icon") == id.replace("_", "-")
				and not str(spec.get("description", "")).is_empty(), "Complete unique regional catalog entry: " + id)
			seen[id] = true
	_check(Catalog.definition("missing").is_empty(), "Unknown relics have no definition.")


func _edges() -> void:
	for final_slot: bool in [false, true]:
		for id: String in Catalog.IDS:
			var traces := []
			for batch in [1, 3]:
				var tile_id: String = EXAMPLES[id]
				var start := Sim.BEATS - int(Sim.TILES[tile_id].width) if final_slot else 0
				var sim := _fixture(id, [[_tile(tile_id, start)], [], []])
				var end := (start + int(Sim.TILES[tile_id].width)) * BEAT
				_step_to(sim, end - 1, batch)
				_prime_edge(sim, id)
				_check(_events(sim, id, "relic_proc").is_empty(), "%s must not activate before its %s tile edge at%dx." % [id, "final" if final_slot else "ordinary", batch])
				sim.step()
				var procs := _events(sim, id, "relic_proc")
				_check(not procs.is_empty() and procs.all(func(event: Dictionary): return event.tick == end),
					"%s releases/readies at its exact %s tile edge at%dx." % [id, "final" if final_slot else "ordinary", batch])
				for event: Dictionary in procs:
					_check(event.has("regional_key") and event.has("regional_until") and event.has("source_tile")
						and event.has("six_origin_order") and event.has("trigger_actor") and event.has("trigger_tile"),
						"%s carries source, trigger and readiness lifetime metadata." % id)
				var cue: Dictionary = sim.visual_cues.back()
				_check(cue.kind == "hero_cast" and cue.actor == sim.units[0].id and cue.tick == end,
					"A passive boss effect never replaces the ordinary native hero release.")
				traces.append(sim.trace.duplicate(true))
				edge_cases += 1
			_check(traces[0] == traces[1], "%s simulation event traces agree at1x and3x." % id)


func _prime_edge(sim: Sim, id: String) -> void:
	var hero: Dictionary = sim.units[0]
	var primary: Dictionary = sim.units[3]
	match id:
		"overrun_flywheel": primary.hp = 1
		"wreckseed_dynamo":
			var source := _past_source(sim, sim.units[1], "jab", 6)
			source["point"] = primary.pos
			sim._regional_relic_state["wreck"] = source
			Effects._spend_party(sim, id)
		"counterweight_gantry": hero["regional_return"] = {"point": Vector2(230, 250), "until": sim.tick + 4 * BEAT}
		"mercury_casket":
			var source := _past_source(sim, sim.units[1], "guard", 4)
			source.merge({"point": sim.units[2].pos, "armed_tick": sim.tick - 1}, true)
			sim._regional_relic_state["casket"] = source
			sim.units[2].hp = 70
			sim.units[1].hp = 0
		"processional_standard", "crown_of_safe_passage": sim.units[1].hp = 70
		"threefold_sceptre":
			sim._regional_relic_state["crown_focus"] = {"target": primary.id, "contributors": [sim.units[1].id], "until": sim.tick + 4 * BEAT}
		"keelstone_anchor":
			var source := _past_source(sim, sim.units[1], "bash", 5)
			source.merge({"point": primary.pos, "armed_tick": sim.tick - 1}, true)
			sim._regional_relic_state["mooring"] = source
		"ferrymans_oar":
			sim.units[1].hp = 0
			sim._regional_relic_state["fallen"] = sim.units[1].id
	for unit: Dictionary in sim.units:
		unit.prev_pos = unit.pos


func _overrun() -> void:
	for tile_id: String in ["petal_storm", "slipstream_volley"]:
		var sim := _fixture("overrun_flywheel", [[_tile(tile_id, 0)], [], []])
		sim.units[3].hp = 1
		_step_to(sim, int(Sim.TILES[tile_id].width) * BEAT)
		var hits := _events(sim, "overrun_flywheel", "hit")
		_check(hits.size() == 2 and hits.all(func(event: Dictionary):
			return not event.critical and event.target != sim.units[3].id and event.source_tile == tile_id),
			"Only two unused listed native cuts/rounds spill into one different foe: " + tile_id)
		_check(hits.size() < 2 or hits[0].target == hits[1].target, "Spillage never chains into another fresh target.")
		var native: Dictionary = sim.visual_cues.back()
		_check(int(native.get("slash_hits_landed", native.get("volley_hits_landed", 1))) == 1,
			"Overrun extra hits do not pretend the original victim took more native cuts.")
	var exact := _fixture("overrun_flywheel")
	var actor: Dictionary = exact.units[0]
	_context(exact, actor, "petal_storm", exact.units[3], 0)
	Effects.prepare_primary(exact, actor, exact.units[3], "petal_storm")
	exact.units[3].hp = 0
	Effects.on_damage(exact, actor, exact.units[3], "petal_storm", 1, false,
		{"class_enchantment": "parting_edge"})
	Effects.finish_activation(exact, actor, "petal_storm")
	_check(_events(exact, "overrun_flywheel", "hit").is_empty(), "A secondary-proc kill cannot invent unused native followups.")


func _stored_damage() -> void:
	var sim := _fixture("wreckseed_dynamo")
	var owner: Dictionary = sim.units[1]
	var source := _past_source(sim, owner, "jab", 6)
	var origin: Dictionary = source.activation
	source["point"] = Vector2(400, 250)
	sim._regional_relic_state["wreck"] = source
	for foe: Dictionary in sim.units.slice(3):
		foe.pos = Vector2(400, 250) + Vector2(0, float(sim.units.find(foe) - 3) * 45.0)
	_context(sim, sim.units[0], "shot", sim.units[3], 0)
	Effects.prepare_primary(sim, sim.units[0], sim.units[3], "shot")
	Effects.on_damage(sim, sim.units[0], sim.units[3], "shot", 5, true, {})
	var hits := _events(sim, "wreckseed_dynamo", "hit")
	_check(hits.size() == 3 and origin.damage == 15 and sim._activation.damage == 0,
		"A stored wreck credits all actual HP damage to the original kill tile, never the later triggering tile.")
	_check(hits.all(func(event: Dictionary): return event.actor == owner.id and event.source_tile == "jab" \
		and event.six_origin_order == source.order and not event.critical), "Stored wreck hits preserve owner/tile/order and fixed-hit critical policy.")
	var totals := Totals.new()
	totals.record(sim.trace, sim.units)
	_check(totals.ranked("damage").any(func(row: Dictionary): return row.actor == owner.id and row.tile == "jab" and row.damage == 15),
		"Stored damage appears under the original tile in combat stats.")
	var count := sim.trace.size()
	Effects.on_damage(sim, sim.units[0], sim.units[3], "shot", 5, true, {"regional_boss_relic": "wreckseed_dynamo"})
	_check(sim.trace.size() == count, "Tagged boss damage never recursively triggers boss relics.")
	for id: String in ["wreckseed_dynamo", "overrun_flywheel"]:
		var causal := _fixture(id)
		_context(causal, causal.units[0], "petal_storm", causal.units[3], 0)
		Effects.prepare_primary(causal, causal.units[0], causal.units[3], "petal_storm")
		# The native subtraction was nonlethal. A later callback killed the same
		# body before this observer ran; the captured causal flag stays false.
		causal.units[3].hp = 0
		Effects.on_damage(causal, causal.units[0], causal.units[3], "petal_storm", 5, true,
			{"native_target_defeated": false, "cut_index": 1})
		Effects.finish_activation(causal, causal.units[0], "petal_storm")
		_check(_events(causal, id, "relic_proc").is_empty(), "A late secondary kill cannot promote a nonlethal native hit into " + id)
	# Exercise the actual _damage hook ordering, not only the observer's snapshot.
	# A previous-loop point remains live, so a false new native kill would be
	# allowed to rearm Wreck and expose the causal-ordering regression.
	var ordered := _fixture("wreckseed_dynamo")
	ordered.tick = Sim.LOOP_TICKS - BEAT
	var stored: Dictionary = _past_source(ordered, ordered.units[1], "jab", 6)
	stored["point"] = ordered.units[3].pos
	ordered._regional_relic_state["wreck"] = stored
	Effects._spend_party(ordered, "wreckseed_dynamo")
	ordered.tick = Sim.LOOP_TICKS
	var victim: Dictionary = ordered.units[3]
	victim.hp = 3
	_context(ordered, ordered.units[0], "vanishing_cut", victim, 0)
	ordered._activation["critical"] = false
	ordered._damage(ordered.units[0], victim, 1, "vanishing_cut")
	Effects.finish_activation(ordered, ordered.units[0], "vanishing_cut")
	var native_hits: Array = ordered.trace.filter(func(event: Dictionary):
		return event.kind == "hit" and event.actor == ordered.units[0].id and event.target == victim.id)
	var fixed_hits: Array = _events(ordered, "wreckseed_dynamo", "hit").filter(func(event: Dictionary):
		return event.target == victim.id)
	var defeats: Array = ordered.trace.filter(func(event: Dictionary):
		return event.kind == "defeat_unit" and event.target == victim.id)
	_check(native_hits.size() == 1 and native_hits[0].amount == 1 and not native_hits[0].native_target_defeated
		and fixed_hits.size() == 1 and fixed_hits[0].amount == 2 and victim.hp == 0,
		"A real nonlethal one-damage native hit can release an older hero's fixed Wreck and kill its current target.")
	_check(defeats.size() == 1 and defeats[0].actor == ordered.units[1].id
		and defeats[0].get("regional_boss_relic") == "wreckseed_dynamo"
		and not ordered._regional_relic_state.has("wreck") and not ordered.units[0].has("duel_followup")
		and ordered.trace.all(func(event: Dictionary): return event.kind != "duel_kill_ready"),
		"The fixed kill has one defeat, retains old owner credit, cannot rearm Wreck and cannot promote the main tile's Duelist kill bonus.")


func _measured_movement() -> void:
	var sim := _fixture("counterweight_gantry")
	var hero: Dictionary = sim.units[0]
	var enemy: Dictionary = sim.units[3]
	var old: Vector2 = hero.pos
	sim._displace("push", enemy, hero, "enemy_attack", Vector2.LEFT, 500.0)
	_check(not hero.has("regional_return"), "Predicted enemy impulse is not actual Gantry travel.")
	for index in range(30):
		sim.step()
		if hero.has("regional_return"):
			break
	_check(hero.has("regional_return") and old.distance_to(hero.pos) >= 35.0, "Gantry requires measured enemy displacement before readying.")
	var ready: Dictionary = hero.get("regional_return", {})
	if not ready.is_empty():
		_check(ready.point == old, "Gantry retains the real lost footing.")
	var fixed := _fixture("counterweight_gantry")
	var moved: Dictionary = fixed.units[0]
	var start: Vector2 = moved.pos
	fixed._displace("push", fixed.units[3], moved, "enemy_attack", Vector2.LEFT, 500.0, start + Vector2(-40, 0))
	_check(moved.has("regional_return"), "Actual instant enemy travel can ready Gantry at once.")
	var anchor := _fixture("keelstone_anchor")
	var foe: Dictionary = anchor.units[3]
	_context(anchor, anchor.units[0], "bash", foe, 0)
	foe.pos = Vector2(Sim.WALL_MARGIN + foe.radius + 30, 250)
	foe.prev_pos = foe.pos
	anchor._displace("push", anchor.units[0], foe, "bash", Vector2.LEFT, 500.0)
	_check(not anchor._regional_relic_state.has("mooring"), "Predicted wall contact cannot ready a mooring.")
	anchor._activation = {}
	for index in range(30):
		anchor.step()
		if anchor._regional_relic_state.has("mooring"):
			break
	_check(anchor._regional_relic_state.has("mooring") and foe.pos.x <= Sim.WALL_MARGIN + foe.radius + 4.01,
		"A mooring appears only after actual forced travel reaches the wall.")


func _refraction_and_pair() -> void:
	var sim := _fixture("refraction_fork")
	var hero: Dictionary = sim.units[0]
	var target: Dictionary = sim.units[3]
	_context(sim, hero, "jab", target, 0)
	Effects.prepare_primary(sim, hero, target, "jab")
	target.impulse = Vector2(80, 0)
	target.velocity = target.impulse
	target["collision_push"] = {"damage": 7, "test": "preserve"}
	var start: Vector2 = target.pos
	Effects.on_damage(sim, hero, target, "jab", 5, true, {})
	Effects.finish_activation(sim, hero, "jab")
	_check(start.distance_to(target.pos) > 1 and start.distance_to(target.pos) <= 55.01
		and target.impulse == Vector2(80, 0) and target.collision_push.test == "preserve",
		"The sideways shunt preserves already earned momentum and collision payload.")
	var immune := _fixture("refraction_fork")
	var immune_target: Dictionary = immune.units[3]
	immune_target.attack["displacement"] = 0.0
	_context(immune, immune.units[0], "jab", immune_target, 0)
	Effects.prepare_primary(immune, immune.units[0], immune_target, "jab")
	var before: Vector2 = immune_target.pos
	Effects.on_damage(immune, immune.units[0], immune_target, "jab", 5, true, {})
	Effects.finish_activation(immune, immune.units[0], "jab")
	_check(immune_target.pos == before and _events(immune, "refraction_fork", "push").is_empty(), "Zero resistance never yields a fictitious shunt.")
	var part := _fixture("parting_conch", [[_tile("shot", 0)], [], []])
	var separation: float = part.units[4].pos.distance_to(part.units[5].pos)
	_step_to(part, int(Sim.TILES.shot.width) * BEAT)
	_check(part.units[4].pos.distance_to(part.units[5].pos) > separation
		and _events(part, "parting_conch", "push").size() == 2, "The conch separates the other pair along its connecting axis.")


func _guard_sources_and_recovery() -> void:
	var sim := _fixture("mercury_casket")
	var giver: Dictionary = sim.units[1]
	var recipient: Dictionary = sim.units[2]
	_context(sim, giver, "guard", recipient, 0)
	sim._guard_from_tile(giver, recipient, 5, "guard")
	var original: Dictionary = sim._activation
	sim._activation = {}
	sim._damage(sim.units[3], recipient, 8, "enemy_attack")
	_check(sim._regional_relic_state.has("casket"), "Actual absorbed Guard breaking readies Mercury.")
	var hp := int(recipient.hp)
	giver.hp = 0
	sim.tick += BEAT
	_context(sim, sim.units[0], "guard", sim.units[0], 0)
	Effects.finish_activation(sim, sim.units[0], "guard")
	var heals := _events(sim, "mercury_casket", "heal")
	_check(heals.size() == 1 and recipient.hp == mini(recipient.max_hp, hp + 5)
		and heals[0].actor == giver.id and heals[0].source_tile == "guard" and heals[0].six_origin_order == original.order,
		"Mercury persists after its Guard giver falls and retains the original real source ledger.")
	var passive := _fixture("mercury_casket")
	var hero: Dictionary = passive.units[0]
	passive._guard(hero, 5, "pocket_bell")
	passive._damage(passive.units[3], hero, 9, "enemy_attack")
	passive.tick += BEAT
	_context(passive, passive.units[1], "field_dressing", hero, 0)
	Effects.finish_activation(passive, passive.units[1], "field_dressing")
	heals = _events(passive, "mercury_casket", "heal")
	_check(heals.size() == 1 and heals[0].actor == passive.units[1].id and heals[0].source_tile == "field_dressing"
		and heals[0].six_origin_order == passive._activation.order and heals[0].guard_relic == "pocket_bell",
		"Guard without a tile source uses the actual releasing support tile, never a fabricated previous activation.")
	var expired := _fixture("mercury_casket")
	expired._regional_relic_state["casket"] = {"point": expired.units[0].pos, "until": 0, "armed_tick": -1}
	expired.tick = BEAT
	_context(expired, expired.units[0], "guard", expired.units[0], 0)
	Effects.finish_activation(expired, expired.units[0], "guard")
	_check(_events(expired, "mercury_casket", "heal").is_empty(), "An expired recovery point does not heal.")


func _standard_crossing() -> void:
	var sim := _fixture("processional_standard")
	var source := _past_source(sim, sim.units[0], "rally_guard", 4)
	source.merge({"from": Vector2(280, 210), "to": Vector2(420, 210), "recipient": sim.units[1].id}, true)
	sim._regional_relic_state["standard"] = source
	var foe: Dictionary = sim.units[3]
	var hp := int(foe.hp)
	foe.pos = Vector2(350, 215)
	Effects.on_motion(sim, foe, Vector2(350, 205), foe.pos, Vector2.ZERO)
	_check(foe.hp == hp - 6 and not sim._regional_relic_state.has("standard")
		and sim.units[0].guard == 3 and sim.units[1].guard == 3, "Actual route crossing releases one fixed strike and actual capped endpoint Guard.")
	var events := sim.trace.size()
	Effects.on_motion(sim, foe, Vector2(350, 205), Vector2(350, 215), Vector2.ZERO)
	_check(sim.trace.size() == events, "An already crossed standard cannot release again.")
	var capped := _fixture("processional_standard")
	source = _past_source(capped, capped.units[0], "rally_guard", 4)
	source.merge({"from": Vector2(280, 210), "to": Vector2(420, 210), "recipient": capped.units[1].id}, true)
	capped._regional_relic_state["standard"] = source
	capped.units[0].guard = Sim.MAX_GUARD
	capped.units[1].hp = 0
	Effects.on_motion(capped, capped.units[3], Vector2(350, 205), Vector2(350, 215), Vector2.ZERO)
	_check(_events(capped, "processional_standard", "guard").is_empty(), "Capped or fallen endpoints cannot gain fictitious Guard.")


func _sceptre_and_escort() -> void:
	var sim := _fixture("threefold_sceptre")
	var foe: Dictionary = sim.units[3]
	for index in [0, 1]:
		_context(sim, sim.units[index], "shot", foe, index)
		Effects.prepare_primary(sim, sim.units[index], foe, "shot")
		Effects.on_damage(sim, sim.units[index], foe, "shot", 3, true, {})
	_check(sim._regional_relic_state.has("crown"), "Two genuinely distinct heroes can crown one enemy.")
	var crown: Dictionary = sim._regional_relic_state.get("crown", {})
	var old: Dictionary = crown.get("activation", {})
	_context(sim, sim.units[2], "shot", sim.units[4], 0)
	Effects.prepare_primary(sim, sim.units[2], sim.units[4], "shot")
	Effects.on_damage(sim, sim.units[2], sim.units[4], "shot", 3, true, {})
	_check(_events(sim, "threefold_sceptre", "hit").size() >= 1 and old.damage >= 6
		and sim._activation.damage == 0, "The next different target releases the old crown with original source attribution.")
	var escort := _fixture("crown_of_safe_passage")
	escort.units[0].pos = Vector2(270, 250)
	escort.units[1].pos = Vector2(330, 250)
	escort.units[2].pos = Vector2(200, 140)
	_context(escort, escort.units[0], "rally_guard", escort.units[1], 0)
	escort._guard_from_tile(escort.units[0], escort.units[1], 5, "rally_guard")
	var recipient: Dictionary = escort.units[1]
	var distance: float = recipient.pos.distance_to(escort.units[3].pos)
	_context(escort, recipient, "jab", escort.units[3], 0)
	Effects.prepare_primary(escort, recipient, escort.units[3], "jab")
	var before: Vector2 = recipient.pos
	Effects.on_damage(escort, recipient, escort.units[3], "jab", 5, true, {})
	_check(recipient.pos == before, "Escort movement waits until the native attack has finished.")
	Effects.finish_activation(escort, recipient, "jab")
	var movement := _events(escort, "crown_of_safe_passage", "retreat")
	_check(not movement.is_empty() and movement[0].mover == recipient.id and movement[0].actor == escort.units[0].id
		and recipient.pos.distance_to(escort.units[3].pos) > distance and before.distance_to(recipient.pos) <= 70.01,
		"The actual recipient moves to a safe clear point farther from the foe; its giver retains source credit.")


func _revive() -> void:
	var sim := _fixture("ferrymans_oar")
	var fallen: Dictionary = sim.units[1]
	fallen["regional_spent"] = {"overrun_flywheel": 0}
	fallen["custom_spent_charge"] = 27
	fallen["last_dash_tick"] = 2
	sim._damage(sim.units[3], fallen, 9999, "enemy_attack")
	_check(sim._regional_relic_state.get("fallen") == fallen.id and fallen.hp == 0,
		"A real defeat with a living ally registers one pending ferry.")
	_context(sim, sim.units[0], "guard", sim.units[0], 0)
	Effects.finish_activation(sim, sim.units[0], "guard")
	var revived := _events(sim, "ferrymans_oar", "revive")
	_check(revived.size() == 1 and fallen.hp == ceili(fallen.max_hp * 0.2)
		and sim._regional_relic_state.get("oar_spent", false) and sim._free_position(fallen.pos, fallen),
		"The first support completion revives exactly one hero at twenty percent in a legal clear landing.")
	_check(fallen.custom_spent_charge == 27 and fallen.regional_spent.overrun_flywheel == 0 and fallen.last_dash_tick == 2,
		"Resurrection preserves spent class/relic cooldowns and old movement history.")
	_check(revived.size() == 1 and revived[0].mover == fallen.id and revived[0].source_tile == "guard"
		and revived[0].six_origin_order == sim._activation.order, "Revive visuals and HP attribution belong to the actual support tile and moved body.")
	var total := Totals.new()
	total.record(sim.trace, sim.units)
	_check(total.ranked("healing").any(func(row: Dictionary): return row.tile == "guard" and row.healing == 20),
		"The actual resurrection HP appears under the casting support tile.")
	sim._damage(sim.units[3], fallen, 9999, "enemy_attack")
	_context(sim, sim.units[0], "guard", sim.units[0], 0)
	Effects.finish_activation(sim, sim.units[0], "guard")
	_check(fallen.hp == 0 and _events(sim, "ferrymans_oar", "revive").size() == 1,
		"A fight's ferry cannot be replenished by another support tile or second fall.")
	var wipe := _fixture("ferrymans_oar")
	for hero: Dictionary in wipe.units.slice(0, 3):
		wipe._damage(wipe.units[3], hero, 9999, "enemy_attack")
	wipe._check_outcome()
	Effects.finish_activation(wipe, wipe.units[0], "guard")
	_check(wipe.outcome == "defeat" and _events(wipe, "ferrymans_oar", "revive").is_empty(),
		"An all-party wipe remains defeat; the oar never rescues a finished fight.")


func _fixture(relic: String, lanes: Array = [[], [], []]) -> Sim:
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": 41, "encounter": "battle", "relics": [relic],
		"heroes": [{"hero": "duelist", "hp": 100, "max_hp": 100}, {"hero": "warden", "hp": 100, "max_hp": 100},
			{"hero": "hexwright", "hp": 100, "max_hp": 100}], "formation": [
			{"id": "recruit", "x": 400.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0},
			{"id": "scout", "x": 500.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0},
			{"id": "scout", "x": 600.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0}]})
	var points := [Vector2(300, 250), Vector2(270, 370), Vector2(200, 150),
		Vector2(400, 250), Vector2(400, 345), Vector2(400, 155)]
	for index in range(sim.units.size()):
		var unit: Dictionary = sim.units[index]
		unit.pos = points[index]
		unit.prev_pos = unit.pos
		unit.speed = 0.0
		unit.next_attack = 999999
		unit.guard = 0
		unit.impulse = Vector2.ZERO
		unit.velocity = Vector2.ZERO
		unit["class"] = "fixture"
		unit.name = "Fixture %d" % index
		if unit.side == "enemy":
			unit.hp = 300
			unit.max_hp = 300
			unit.radius = 17.0
			unit.attack["displacement"] = 1.0
	return sim


func _context(sim: Sim, actor: Dictionary, tile_id: String, target: Dictionary, start: int) -> void:
	if sim.tick == 0:
		sim.tick = BEAT
	sim._activation = {"order": sim.activations.size(), "tick": sim.tick, "beat": sim._beat(),
		"loop": sim._loop_index() + 1, "lane": actor.lane, "tile": tile_id, "start": start,
		"actor": actor.id, "hero": actor.name, "rule": "nearest", "status": "landed", "reason": "",
		"target": target.id, "target_name": target.name, "damage": 0, "guard": 0,
		"regional_reach": float(Sim.TILES[tile_id].range)}
	sim.activations.append(sim._activation)
	Effects.begin_activation(sim, actor, tile_id)


func _past_source(sim: Sim, actor: Dictionary, tile_id: String, beats: int) -> Dictionary:
	_context(sim, actor, tile_id, sim.units[3], 8)
	var source: Dictionary = Effects._source(sim, actor, tile_id, beats)
	sim._activation = {}
	return source


func _tile(id: String, start: int) -> Dictionary:
	return {"id": id, "start": start, "target": "nearest"}


func _events(sim: Sim, id: String, kind: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == kind and event.get("regional_boss_relic", "") == id)


func _step_to(sim: Sim, until: int, batch := 1) -> void:
	while sim.tick < until and sim.outcome.is_empty():
		for index in range(batch):
			if sim.tick >= until or not sim.outcome.is_empty():
				break
			sim.step()


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
