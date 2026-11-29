extends SceneTree

const ArenaSim = preload("res://scripts/arena_sim.gd")
const Arcane = preload("res://scripts/arcane_enchantments.gd")
const TileTraits = preload("res://scripts/enchantment_tile_traits.gd")
const Enchantments = preload("res://scripts/tile_enchantments.gd")
const CombatTotals = preload("res://scripts/combat_totals.gd")
const BEAT := ArenaSim.TICKS_PER_BEAT
const EXAMPLES := {
	"gravemark": "shot", "reelstep": "orbit_lance", "phase_pocket": "blink", "evasive_step": "guard",
	"steadfast_note": "guard", "shelter_chime": "shot", "rescue_dose": "field_dressing",
	"restorative_reserve": "field_dressing", "prism_rail": "shot", "mirror_rune": "guard",
	"cinder_crown": "cinder_brand", "phoenix_wake": "blink",
}
var failures: Array[String] = []


func _initialize() -> void:
	_catalog()
	_guard_compatibility()
	_heal_compatibility()
	_endpoints()
	_specialty_heal_endpoints()
	_gravemark()
	_reelstep()
	_hero_movement()
	_shortened_path()
	_guard_protection()
	_reserve()
	_geometry_and_credit()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Twelve arcane enchantments passed catalog, exact-edge, geometry, expiry, attribution and nonrecursive-proc checks.")
	quit(0 if failures.is_empty() else 1)


func _catalog() -> void:
	_check(Arcane.IDS.size() == 12 and Arcane.ENCHANTMENTS.size() == 12 and Arcane.BY_CLASS.size() == 6,
		"Arcane enchantments need two definitions for each of six themes.")
	for class_id: String in Arcane.BY_CLASS:
		_check(Arcane.BY_CLASS[class_id].size() == 2, "%s needs two enchantments." % class_id)
		for id: String in Arcane.BY_CLASS[class_id]:
			var info: Dictionary = Arcane.ENCHANTMENTS[id]
			_check(info.id == id and info["class"] == class_id and info.icon == "enchant-" + id.replace("_", "-")
				and not str(info.description).is_empty(), "Incomplete catalog identity: " + id)
	for id: String in Arcane.IDS:
		_check(Arcane.is_eligible(id, ArenaSim.TILES[EXAMPLES[id]], EXAMPLES[id])
			and Enchantments.is_eligible(id, ArenaSim.TILES[EXAMPLES[id]], EXAMPLES[id]), "Trait-compatible tile rejected: " + id)
		_check(not Arcane.is_eligible(id, {}) and not Arcane.is_eligible("unknown", ArenaSim.TILES.shot),
			"Unknown or empty eligibility must fail: " + id)
	_check(not Arcane.is_eligible("prism_rail", ArenaSim.TILES.furnace_orb)
		and not Arcane.is_eligible("cinder_crown", ArenaSim.TILES.shot)
		and not Arcane.is_eligible("rescue_dose", ArenaSim.TILES.guard)
		and not Arcane.is_eligible("evasive_step", ArenaSim.TILES.shot), "Attachment must follow traits, not a broad class label.")
	_check(Arcane.is_eligible("prism_rail", {"damage": 1, "ranged": true, "targets": ["nearest"], "class": "bulwark"})
		and Arcane.is_eligible("phase_pocket", {"damage": 1, "blink_strike": true, "class": "apothecary"}),
		"Compatible traits must remain usable by heroes outside the enchantment's theme.")


func _endpoints() -> void:
	for batch in [1, 3]:
		for id: String in Arcane.IDS:
			var tile_id: String = EXAMPLES[id]
			var sim := _fixture(tile_id, id, ArenaSim.BEATS - int(ArenaSim.TILES[tile_id].width))
			sim.units[0].hp -= 20
			if id == "phoenix_wake":
				sim.units[3].pos = Vector2(235, 220)
			_step_to(sim, ArenaSim.LOOP_TICKS - 1, batch)
			_check(_events(sim, id).is_empty(), "%s fired before beat 12 at %dx." % [id, batch])
			sim.step()
			var cues := _events(sim, id)
			_check(not cues.is_empty() and cues.all(func(event: Dictionary): return event.tick == ArenaSim.LOOP_TICKS),
				"%s must release at beat 12 at %dx, including actual movement and protection setup." % [id, batch])
			_check(sim.activations.size() == 1 and sim.activations[0].tick == ArenaSim.LOOP_TICKS,
				"The enchanting tile must retain its exact endpoint: " + id)


func _guard_compatibility() -> void:
	var guard_enchantments := ["ringing_plate", "steadfast", "last_plate", "steadfast_note", "mirror_rune"]
	for tile_id: String in ["shield_ram", "bulwark_charge", "sunwall", "dawn_bastion", "prism_tonic"]:
		var spec: Dictionary = ArenaSim.TILES[tile_id]
		_check(TileTraits.grants_guard(spec, tile_id), "A real Guard-granting tile must qualify: " + tile_id)
		for id: String in guard_enchantments:
			_check(Enchantments.is_eligible(id, spec, tile_id), "%s must accept actual Guard from %s." % [id, tile_id])
	_check(Arcane.is_eligible("evasive_step", ArenaSim.TILES.prism_tonic, "prism_tonic"),
		"Evasive Step must recognize Prism Tonic's immediate unused-healing Guard.")
	var conditional: Array[Dictionary] = [
		{"harmony_guard": 3, "damage": 1},
		{"heal": 4, "heal_overflow_guard": 3, "damage": 0},
		{"heal": 4, "heal_party_guard": 3, "damage": 0},
		{"heal": 4, "guard": 0, "heal_overflow_on_hit": true, "damage": 1},
		{"six_triage_budget": 10, "six_triage_overflow_guard": 6, "damage": 0},
		{"ember_chain_targets": 2, "ember_chain_guard": 2, "damage": 1},
		{"pyre_bonus_radius": 180.0, "pyre_bonus_cap": 3, "pyre_party_guard": 2, "damage": 1},
		{"family": "guard", "support": "party", "weakest_bonus": 4, "damage": 0},
	]
	for spec: Dictionary in conditional:
		_check(TileTraits.grants_guard(spec), "A real immediate conditional Guard driver must qualify: %s" % spec)
		for id: String in guard_enchantments:
			_check(Enchantments.is_eligible(id, spec), "Guard enchants must share conditional trait eligibility: " + id)
	for tile_id: String in ["iron_arc", "rampart_counter", "shot", "bash"]:
		_check(not TileTraits.grants_guard(ArenaSim.TILES[tile_id], tile_id),
			"Damage-only or class-passive-only Guard use must not qualify: " + tile_id)
		for id: String in guard_enchantments:
			_check(not Enchantments.is_eligible(id, ArenaSim.TILES[tile_id], tile_id),
				"Guard damage bonuses must not permit an inert Guard enchant: %s/%s" % [id, tile_id])
	var invalid: Array[Dictionary] = [
		{"guard": 0, "ally_guard": -1, "guard_on_hit": 0},
		{"guard_bonus": 10, "guard_bonus_cap": 12, "guard_scaling_cap": 8},
		{"guard_break": 5, "splash_guard_break": 4, "guard_radius": 200.0},
		{"bastion_party_guard": 4, "bastion_block_threshold": 5, "bastion_beats": 6},
		{"intercept_guard": 6, "intercept_beats": 4},
		{"chorus_guard": 4, "chorus_guard_beats": 4},
		{"heal": 0, "heal_overflow_guard": 3, "heal_party_guard": 3},
		{"heal": 1, "heal_overflow_guard": 3},
		{"six_triage_budget": 0, "six_triage_overflow_guard": 6},
		{"ember_chain_targets": 0, "ember_chain_guard": 2},
		{"pyre_bonus_radius": 0.0, "pyre_bonus_cap": 3, "pyre_party_guard": 2},
		{"family": "guard", "support": "weakest", "weakest_bonus": 4},
	]
	for spec: Dictionary in invalid:
		_check(not TileTraits.grants_guard(spec), "Metadata, delayed-only or impossible Guard must not qualify: %s" % spec)
		for id: String in guard_enchantments:
			_check(not Enchantments.is_eligible(id, spec), "Guard enchants must consistently reject unsupported grants: " + id)


func _heal_compatibility() -> void:
	for tile_id: String in ["field_dressing", "renewal_dart", "vital_siphon", "prism_tonic", "bloom_flask"]:
		var spec: Dictionary = ArenaSim.TILES[tile_id]
		_check(TileTraits.restores_hp(spec), "A real immediate healing tile must qualify: " + tile_id)
		for id: String in ["rescue_dose", "restorative_reserve"]:
			_check(Enchantments.is_eligible(id, spec, tile_id), "%s must accept actual HP restoration from %s." % [id, tile_id])
	var pyre := {"damage": 12, "pyre_heal_per_burning": 2, "pyre_bonus_radius": 180.0, "pyre_bonus_cap": 3}
	_check(TileTraits.restores_hp(pyre) and Arcane.is_eligible("rescue_dose", pyre)
		and Arcane.is_eligible("restorative_reserve", pyre), "Burn-count healing must permit both healing enchantments.")
	var invalid: Array[Dictionary] = [
		{"heal": 0}, {"six_note_heal": 2, "six_note_hits": 3, "six_note_beats": 8},
		{"damage": 12, "six_siphon_ratio": 0.0, "six_siphon_cap": 8},
		{"damage": 0, "six_siphon_ratio": 0.35, "six_siphon_cap": 8},
		{"damage": 12, "six_siphon_ratio": 0.35, "six_siphon_cap": 0},
		{"pyre_heal_per_burning": 2, "pyre_bonus_radius": 0.0, "pyre_bonus_cap": 3},
	]
	for spec: Dictionary in invalid:
		_check(not TileTraits.restores_hp(spec) and not Arcane.is_eligible("rescue_dose", spec)
			and not Arcane.is_eligible("restorative_reserve", spec), "Delayed-only or impossible healing must not establish compatibility: %s" % spec)
	_check(not Arcane.is_eligible("rescue_dose", ArenaSim.TILES.sustaining_note, "sustaining_note")
		and not Arcane.is_eligible("restorative_reserve", ArenaSim.TILES.sustaining_note, "sustaining_note"),
		"Stored sustaining notes must not promise an enchantment their older-source healing cannot trigger.")


func _specialty_heal_endpoints() -> void:
	for tile_id: String in ["prism_tonic", "vital_siphon"]:
		for id: String in ["rescue_dose", "restorative_reserve"]:
			var sim := _fixture(tile_id, id, ArenaSim.BEATS - int(ArenaSim.TILES[tile_id].width))
			var hero: Dictionary = sim.units[0]
			var foe: Dictionary = sim.units[2]
			hero.hp -= 20
			var before_hp := int(hero.hp)
			var start: Vector2 = hero.pos
			_step_to(sim, ArenaSim.LOOP_TICKS - 1, 3)
			_check(hero.hp == before_hp and _events(sim, id).is_empty(), "Specialty healing/enchantment must wait for its tile endpoint: %s/%s" % [tile_id, id])
			sim.step()
			var base_heals := sim.trace.filter(func(event: Dictionary): return event.kind == "heal" and event.tile == tile_id \
				and not event.has("class_enchantment"))
			_check(base_heals.size() == 1 and int(base_heals[0].amount) > 0 and base_heals[0].tick == ArenaSim.LOOP_TICKS
				and hero.hp - before_hp == int(base_heals[0].amount), "Specialty tile must restore real HP at its endpoint: " + tile_id)
			var cues := _events(sim, id)
			_check(cues.size() == 1 and cues[0].tick == ArenaSim.LOOP_TICKS and cues[0].source_tile == tile_id
				and cues[0].six_origin_order == sim.activations[0].order, "Specialty heal proc must preserve original tile and endpoint: %s/%s" % [tile_id, id])
			if id == "rescue_dose":
				var travel := start.distance_to(hero.pos)
				_check(travel > 1.0 and travel <= 65.01 and cues[0].amount == roundi(travel),
					"A real specialty heal must trigger Rescue Dose's measured movement: " + tile_id)
			else:
				var amount := mini(6, int(base_heals[0].amount))
				_check(cues[0].amount == amount and hero.arcane_reserves.size() == 1,
					"A specialty reserve must bank only actual restored HP, up to6: " + tile_id)
				hero.hp = hero.max_hp - 1
				hero.guard = 0
				sim.tick += 1
				sim._damage(foe, hero, 3, "enemy_attack")
				var payouts := sim.trace.filter(func(event: Dictionary): return event.kind == "heal" \
					and event.get("class_enchantment") == "restorative_reserve")
				_check(payouts.size() == 1 and payouts[0].amount == mini(amount, 4) and payouts[0].source_tile == tile_id
					and payouts[0].six_origin_order == sim.activations[0].order and hero.arcane_reserves.is_empty(),
					"Specialty reserve payout must cap to actual missing HP, retain source credit and never re-bank: " + tile_id)
				var totals := CombatTotals.new()
				totals.record(sim.trace, sim.units)
				var rows := totals.ranked("healing")
				_check(rows.size() == 1 and rows[0].tile == tile_id
					and rows[0].healing == int(base_heals[0].amount) + int(payouts[0].amount),
					"Combat totals must attribute base and actual specialty reserve healing to the original tile: " + tile_id)


func _gravemark() -> void:
	var sim := _fixture()
	var owner: Dictionary = sim.units[0]
	var foe: Dictionary = sim.units[2]
	_context(sim, owner, "shot", "gravemark", 0)
	Arcane.on_primary_hit(sim, owner, foe, "shot", 5, 0, 1000, 5)
	var anchor: Vector2 = foe.pos
	var marks: Dictionary = foe.arcane_gravemarks
	var original: Dictionary = marks.values()[0]
	var original_order := int(original.order)
	_context(sim, owner, "shot", "gravemark", 0)
	Arcane.on_primary_hit(sim, owner, foe, "shot", 5, 0, 1000, 5)
	_check(int(marks.values()[0].order) == original_order and marks.values()[0].point == anchor,
		"A fresh application must not weaken or replace an unspent gravemark anchor.")
	foe.pos += Vector2(60, 0)
	_context(sim, sim.units[1], "shot", "", 3)
	Arcane.on_primary_hit(sim, sim.units[1], foe, "shot", 4, 0, 1000, 4)
	_check(foe.pos.distance_to(anchor) < 0.01 and marks.is_empty(), "A later hero's primary must reel a moved marked foe back once.")
	var releases := _events(sim, "gravemark", "gravemark")
	_check(releases.size() == 1 and releases[0].amount == 60 and releases[0].six_origin_order == original_order
		and releases[0].actor == owner.id and releases[0].trigger_actor == sim.units[1].id,
		"Gravemark must report actual travel and preserve its original tile, owner and activation.")
	_context(sim, owner, "shot", "gravemark", 0)
	Arcane.on_primary_hit(sim, owner, foe, "shot", 5, 0, 1000, 5)
	foe.pos += Vector2(60, 0)
	foe["attack"] = {"displacement": 0.25}
	_context(sim, sim.units[1], "shot", "", 3)
	Arcane.on_primary_hit(sim, sim.units[1], foe, "shot", 4, 0, 1000, 4)
	_check(is_equal_approx(foe.pos.distance_to(anchor), 40.0), "Gravemark must respect the victim's displacement resistance.")
	_context(sim, owner, "shot", "gravemark", 0)
	Arcane.on_primary_hit(sim, owner, foe, "shot", 5, 0, 1000, 5)
	foe.pos += Vector2(70, 0)
	var position: Vector2 = foe.pos
	sim.tick += 7 * BEAT
	_context(sim, sim.units[1], "shot", "", 3)
	Arcane.on_primary_hit(sim, sim.units[1], foe, "shot", 4, 0, 1000, 4)
	_check(foe.pos == position and foe.arcane_gravemarks.is_empty(), "Expired gravemarks must not release.")
	_context(sim, owner, "shot", "gravemark", 0)
	Arcane.on_primary_hit(sim, owner, foe, "shot", 5, 0, 1000, 5)
	foe.pos += Vector2(40, 0)
	position = foe.pos
	owner.hp = 0
	_context(sim, sim.units[1], "shot", "", 3)
	Arcane.on_primary_hit(sim, sim.units[1], foe, "shot", 4, 0, 1000, 4)
	_check(foe.pos == position, "A fallen owner must not pull enemies through a stored gravemark.")


func _reelstep() -> void:
	var sim := _fixture("orbit_lance", "reelstep")
	var owner: Dictionary = sim.units[0]
	var foe: Dictionary = sim.units[2]
	_context(sim, owner, "orbit_lance", "reelstep")
	var source_order := int(sim._activation.order)
	var start: Vector2 = owner.pos
	var event := _event("push", owner, foe, "orbit_lance", 300, foe.pos, foe.pos + Vector2(90, 0))
	Arcane.on_event(sim, event, owner, foe)
	_check(owner.pos == start, "A predicted launch is not actual travel and must not trigger Reelstep.")
	sim._activation = {}
	for index in range(2):
		var from: Vector2 = foe.pos
		foe.pos += Vector2(20, 0)
		Arcane.on_motion(sim, foe, from, foe.pos, Vector2(1800, 0))
		if index == 0:
			_check(owner.pos == start, "Reelstep must wait for at least 30 units of measured forced motion.")
	_check(is_equal_approx(owner.pos.distance_to(start), 70.0) and _events(sim, "reelstep").size() == 1,
		"Reelstep must perform one bounded sidestep after actual cumulative travel.")
	var cue: Dictionary = _events(sim, "reelstep")[0]
	_check(cue.six_origin_order == source_order and cue.source_tile == "orbit_lance" and cue.amount == 70,
		"Delayed Reelstep must retain source credit and actual movement amount.")
	_context(sim, owner, "orbit_lance", "reelstep")
	Arcane.on_event(sim, _event("push", owner, foe, "orbit_lance", 300, foe.pos, foe.pos + Vector2(90, 0)), owner, foe)
	_context(sim, sim.units[1], "shot", "")
	Arcane.on_event(sim, _event("pull", sim.units[1], foe, "shot", 200, foe.pos, foe.pos - Vector2(90, 0)), sim.units[1], foe)
	_check(not foe.has("arcane_reels"), "Unrelated later displacement must not donate its travel to an old Reelstep.")


func _hero_movement() -> void:
	var sim := _fixture()
	var hero: Dictionary = sim.units[0]
	var ally: Dictionary = sim.units[1]
	var foe: Dictionary = sim.units[2]
	_context(sim, hero, "blink", "phase_pocket")
	var departure: Vector2 = hero.pos
	var before: Vector2 = ally.pos
	hero.pos = Vector2(290, 130)
	Arcane.on_event(sim, _event("teleport", hero, foe, "blink", 0, departure, hero.pos), hero, foe)
	_check(before.distance_to(ally.pos) > 1.0 and before.distance_to(ally.pos) <= 60.01
		and ally.pos.distance_to(departure) < before.distance_to(departure), "Phase Pocket must pull the nearest living ally toward real departure.")
	var motions := sim.trace.filter(func(event: Dictionary): return event.kind == "retreat" and event.get("class_enchantment") == "phase_pocket")
	_check(motions.size() == 1 and motions[0].actor == hero.id and motions[0].mover == ally.id,
		"Ally movement must expose its actual mover while preserving the enchanting hero as source.")
	before = ally.pos
	var next_departure: Vector2 = hero.pos
	hero.pos = Vector2(310, 140)
	Arcane.on_event(sim, _event("teleport", hero, foe, "blink", 0, next_departure, hero.pos), hero, foe)
	_check(ally.pos == before, "A returning or multi-teleport tile must draw an ally only once per activation.")
	hero.pos = Vector2(190, 200)
	_context(sim, hero, "guard", "evasive_step")
	before = hero.pos
	Arcane.finish_activation(sim, hero, "guard")
	_check(is_equal_approx(hero.pos.distance_to(before), 85.0) and hero.pos.distance_to(foe.pos) > before.distance_to(foe.pos),
		"Evasive Step must use a real clear retreat and increase threat distance.")
	_context(sim, hero, "guard", "evasive_step")
	sim._activation.status = "miss"
	before = hero.pos
	Arcane.finish_activation(sim, hero, "guard")
	_check(hero.pos == before, "A failed activation must not trigger Evasive Step.")
	_context(sim, hero, "field_dressing", "rescue_dose")
	hero.pos = Vector2(190, 200)
	hero.hp -= 8
	before = hero.pos
	Arcane.on_event(sim, _event("heal", hero, hero, "field_dressing", 4), hero, hero)
	_check(before.distance_to(hero.pos) > 0.0 and before.distance_to(hero.pos) <= 65.01,
		"Rescue Dose must reposition an actual heal recipient within its distance cap.")
	before = hero.pos
	Arcane.on_event(sim, _event("heal", hero, hero, "field_dressing", 4), hero, hero)
	_check(hero.pos == before, "Repeated heal events in one activation must not repeatedly move the same recipient.")


func _guard_protection() -> void:
	var sim := _fixture()
	var hero: Dictionary = sim.units[0]
	var foe: Dictionary = sim.units[2]
	_context(sim, hero, "guard", "steadfast_note")
	hero.guard = 10
	Arcane.on_event(sim, _event("guard", hero, hero, "guard", 10), hero, hero)
	var before := int(hero.guard)
	sim._displace("push", foe, hero, "enemy_attack", Vector2.RIGHT, 0.0)
	_check(hero.has("arcane_brace") and hero.impulse.is_zero_approx(), "A zero-force push must not spend a brace.")
	sim._displace("push", foe, hero, "enemy_attack", Vector2.RIGHT, 300.0)
	_check(hero.impulse.is_zero_approx() and hero.guard == before and not hero.has("arcane_brace"),
		"Steadfast Note must prevent one actual enemy launch without spending Guard.")
	sim._displace("push", foe, hero, "enemy_attack", Vector2.RIGHT, 300.0)
	_check(hero.impulse.x > 0.0 and hero.guard == before, "A spent brace must allow the next ordinary enemy launch.")
	hero.impulse = Vector2.ZERO
	Arcane.on_event(sim, _event("guard", hero, hero, "guard", 2), hero, hero)
	sim.tick += 7 * BEAT
	sim._displace("push", foe, hero, "enemy_attack", Vector2.RIGHT, 300.0)
	_check(hero.impulse.x > 0.0 and not hero.has("arcane_brace"), "An expired brace must not prevent actual enemy displacement.")
	hero.impulse = Vector2.ZERO
	_context(sim, hero, "shot", "shelter_chime", 0)
	Arcane.on_primary_hit(sim, hero, foe, "shot", 5, 0, 1000, 5)
	hero.pos = foe.pos + Vector2(0, 80)
	var reduced := Arcane.before_damage(sim, foe, hero, "enemy_attack", 10, false, {})
	_check(reduced == 4 and Arcane.before_damage(sim, foe, hero, "enemy_attack", 10, false, {}) == 10,
		"Shelter Chime must reduce one enemy hit within the impact sanctuary, exactly once.")
	_context(sim, hero, "shot", "shelter_chime", 0)
	Arcane.on_primary_hit(sim, hero, foe, "shot", 5, 0, 1000, 5)
	_check(hero.arcane_shelters.is_empty(), "A repeated activation of the same placement cannot refresh its per-loop sanctuary.")
	_context(sim, hero, "shot", "shelter_chime", 4)
	Arcane.on_primary_hit(sim, hero, foe, "shot", 5, 0, 1000, 5)
	_check(hero.arcane_shelters.size() == 1, "A separate placement must have an independent per-loop sanctuary key.")
	hero.pos = foe.pos + Vector2(0, 120)
	_check(Arcane.before_damage(sim, foe, hero, "enemy_attack", 10, false, {}) == 10 and hero.arcane_shelters.size() == 1,
		"Out-of-sanctuary hits must not spend its protection.")
	sim.tick += 7 * BEAT
	hero.pos = foe.pos + Vector2(0, 80)
	_check(Arcane.before_damage(sim, foe, hero, "enemy_attack", 10, false, {}) == 10, "Expired sanctuaries must not protect.")


func _shortened_path() -> void:
	var sim := _fixture()
	var hero: Dictionary = sim.units[0]
	var ally: Dictionary = sim.units[1]
	var blocker: Dictionary = sim.units[2]
	hero.pos = Vector2(190, 200)
	ally.pos = Vector2(190, 320)
	blocker.pos = Vector2(190, 230)
	var departure: Vector2 = hero.pos
	var start: Vector2 = ally.pos
	_context(sim, hero, "blink", "phase_pocket")
	hero.pos = Vector2(414, 130)
	var clipped: Vector2 = sim._slide_landing(ally, Vector2(190, 260))
	_check(clipped != start and not sim._free_position(clipped, ally),
		"The blocked-route fixture must expose native swept clearance smaller than legal landing clearance.")
	Arcane.on_event(sim, _event("teleport", hero, blocker, "blink", 0, departure, hero.pos), hero, blocker)
	var travel := start.distance_to(ally.pos)
	_check(travel > 1.0 and travel < 60.0 and ally.pos.distance_to(blocker.pos) >= float(ally.radius) + float(blocker.radius) + 5.0
		and sim._free_position(ally.pos, ally) and ally.pos.distance_to(departure) < start.distance_to(departure),
		"A partly blocked Phase Pocket route must retain shortened positive travel with legal 5-unit body clearance.")
	var cues := _events(sim, "phase_pocket")
	_check(cues.size() == 1 and cues[0].amount == roundi(travel), "Shortened movement must report actual traveled distance.")


func _reserve() -> void:
	var sim := _fixture()
	var hero: Dictionary = sim.units[0]
	var foe: Dictionary = sim.units[2]
	_context(sim, hero, "field_dressing", "restorative_reserve")
	Arcane.on_event(sim, _event("heal", hero, hero, "field_dressing", 0), hero, hero)
	_check(not hero.has("arcane_reserves"), "Full-health or zero healing must not bank a reserve.")
	var stale := _event("heal", hero, hero, "field_dressing", 6)
	stale["six_origin_order"] = int(sim._activation.order) - 1
	Arcane.on_event(sim, stale, hero, hero)
	_check(not hero.has("arcane_reserves"), "A stored heal from an older activation must not bank the current same-ID tile's enchantment.")
	Arcane.on_event(sim, _event("heal", hero, hero, "field_dressing", 6), hero, hero)
	var state: Dictionary = hero.arcane_reserves.values()[0]
	var order := int(state.order)
	Arcane.on_event(sim, _event("heal", hero, hero, "field_dressing", 2), hero, hero)
	_check(int(hero.arcane_reserves.values()[0].amount) == 6 and int(hero.arcane_reserves.values()[0].order) == order,
		"A smaller repeated reserve must preserve stronger restoration and its source.")
	sim._activation = {}
	sim.tick += 1
	hero.hp = hero.max_hp - 3
	Arcane.on_event(sim, _event("hit", foe, hero, "enemy_attack", 3), foe, hero)
	var heals := sim.trace.filter(func(event: Dictionary): return event.kind == "heal" and event.get("class_enchantment") == "restorative_reserve")
	_check(hero.hp == hero.max_hp and hero.arcane_reserves.is_empty() and heals.size() == 1 and heals[0].amount == 3
		and heals[0].source_tile == "field_dressing" and heals[0].six_origin_order == order,
		"Reserve payout must credit actual capped healing to its original tile and not re-bank itself.")
	_context(sim, hero, "field_dressing", "restorative_reserve")
	Arcane.on_event(sim, _event("heal", hero, hero, "field_dressing", 6), hero, hero)
	hero.hp = 0
	sim.tick += 1
	Arcane.on_event(sim, _event("hit", foe, hero, "enemy_attack", 20), foe, hero)
	_check(hero.hp == 0, "A reserve must not resurrect a fallen recipient or owner.")
	var totals := CombatTotals.new()
	totals.record(sim.trace, sim.units)
	var rows := totals.ranked("healing")
	_check(rows.size() == 1 and rows[0].tile == "field_dressing" and rows[0].healing == 3,
		"Combat totals must count only actual reserve healing under the originating tile.")


func _geometry_and_credit() -> void:
	var sim := _fixture()
	var hero: Dictionary = sim.units[0]
	var foe: Dictionary = sim.units[2]
	var other: Dictionary = sim.units[3]
	_context(sim, hero, "shot", "prism_rail")
	var before := int(other.hp)
	Arcane.on_primary_hit(sim, hero, foe, "shot", 5, 0, 1000, 5)
	var hits := _secondary_hits(sim, "prism_rail")
	_check(other.hp == before - 4 and hits.size() == 1 and not hits[0].critical
		and hits[0].source_tile == "shot", "Prism Rail must hit its first collinear other foe for fixed noncritical damage.")
	Arcane.on_primary_hit(sim, hero, foe, "shot", 5, 0, 1000, 5)
	_check(_secondary_hits(sim, "prism_rail").size() == 1, "Repeated primary notifications cannot multiply a rail.")
	_context(sim, hero, "cinder_brand", "cinder_crown")
	other.pos = foe.pos + Vector2(100, 0)
	var inner := _add_foe(sim, "inner", foe.pos + Vector2(0, 75))
	var outer := _add_foe(sim, "outer", foe.pos + Vector2(0, 180))
	Arcane.before_damage(sim, hero, foe, "cinder_brand", 10, true, {})
	Arcane.on_primary_hit(sim, hero, foe, "cinder_brand", 10, 0, 1000, 10)
	_check(_secondary_hits(sim, "cinder_crown").size() == 1 and inner.hp == 200 and outer.hp == 200,
		"Cinder Crown must use annular geometry rather than striking every nearby enemy.")
	_context(sim, hero, "blink", "phoenix_wake")
	var start := Vector2(190, 200)
	hero.pos = Vector2(350, 200)
	other.pos = Vector2(270, 225)
	foe.pos = Vector2(600, 200)
	var movement := _event("teleport", hero, foe, "blink", 0, start, hero.pos)
	Arcane.on_event(sim, movement, hero, foe)
	Arcane.on_event(sim, movement, hero, foe)
	Arcane.finish_activation(sim, hero, "blink")
	_check(_secondary_hits(sim, "phoenix_wake").size() == 1, "Multiple overlapping recorded paths must hit a crossed foe only once.")
	_context(sim, hero, "guard", "mirror_rune")
	hero.guard = 10
	Arcane.on_event(sim, _event("guard", hero, hero, "guard", 10), hero, hero)
	var source: Dictionary = sim._activation
	var source_order := int(source.order)
	_context(sim, sim.units[1], "shot", "prism_rail")
	other.hp = 3
	var enemy_hp := int(other.hp)
	Arcane.on_event(sim, _event("hit", other, hero, "enemy_attack", 0, Vector2.INF, Vector2.INF, {"blocked": 3}), other, hero)
	hits = _secondary_hits(sim, "mirror_rune")
	_check(other.hp == 0 and hits.size() == 1 and hits[0].amount == enemy_hp and not hits[0].critical
		and hits[0].six_origin_order == source_order and source.damage == enemy_hp
		and sim._activation.damage == 0 and hero.guard == 10,
		"Stored Mirror Rune must cap lethal damage, preserve Guard and credit the original activation rather than the current tile.")
	var totals := CombatTotals.new()
	totals.record(sim.trace, sim.units)
	var guard_rows := totals.ranked("damage").filter(func(row: Dictionary): return row.tile == "guard")
	_check(guard_rows.size() == 1 and guard_rows[0].damage == 3, "Mirror damage must appear under Guard in combat totals.")
	var old_count := sim.trace.size()
	var fake := _event("hit", other, hero, "enemy_attack", 10)
	fake["class_enchantment"] = "mirror_rune"
	Arcane.on_event(sim, fake, other, hero)
	_check(sim.trace.size() == old_count, "Tagged enchantment events must never recursively trigger enchantments.")


func _fixture(tile_id := "shot", enchantment := "", start := 0) -> ArenaSim:
	var sim := ArenaSim.new()
	sim.start([[{"id": tile_id, "enchantment": enchantment, "start": start, "target": "highest_hp"}], []], "duo")
	var positions := [Vector2(190, 200), Vector2(230, 300), Vector2(340, 200), Vector2(460, 200)]
	for index in range(sim.units.size()):
		var unit: Dictionary = sim.units[index]
		unit.pos = positions[index]
		unit.prev_pos = unit.pos
		unit.speed = 0.0
		unit.next_attack = 99999
		if unit.side == "enemy":
			unit.hp = 1000 if index == 2 else 200
			unit.max_hp = unit.hp
	return sim


func _context(sim: ArenaSim, actor: Dictionary, tile_id: String, enchantment: String, start := 0) -> void:
	if sim.tick == 0:
		sim.tick = BEAT
	sim._activation = {"order": sim.activations.size(), "tick": sim.tick, "beat": 1, "loop": sim._loop_index() + 1,
		"lane": actor.get("lane", 0), "tile": tile_id, "start": start, "actor": actor.id, "hero": actor.name,
		"rule": "highest_hp", "status": "landed", "reason": "", "target": sim.units[2].id,
		"target_name": sim.units[2].name, "damage": 0, "guard": 0, "enchantment": enchantment}
	sim.activations.append(sim._activation)
	Arcane.begin_activation(sim, actor, tile_id)


func _event(kind: String, actor: Dictionary, target: Dictionary, tile: String, amount: int,
		from := Vector2.INF, to := Vector2.INF, extra: Dictionary = {}) -> Dictionary:
	var event := {"kind": kind, "actor": actor.id, "target": target.id, "tile": tile, "amount": amount,
		"from": actor.pos if from == Vector2.INF else from, "to": target.pos if to == Vector2.INF else to}
	event.merge(extra)
	return event


func _events(sim: ArenaSim, id: String, effect := "") -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "class_enchantment" \
		and event.get("class_enchantment") == id and (effect.is_empty() or event.get("enchantment_effect") == effect))


func _secondary_hits(sim: ArenaSim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "hit" and event.get("class_enchantment") == id)


func _add_foe(sim: ArenaSim, id: String, pos: Vector2) -> Dictionary:
	var foe := sim._unit(id, id, "enemy", -1, pos, 200, 17.0, 0.0, 100.0)
	foe.next_attack = 99999
	sim.units.append(foe)
	return foe


func _step_to(sim: ArenaSim, tick: int, batch := 1) -> void:
	while sim.tick < tick and sim.outcome.is_empty():
		for index in range(mini(batch, tick - sim.tick)):
			sim.step()


func _check(passed: bool, failure: String) -> void:
	if not passed:
		failures.append(failure)
