extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Ronin = preload("res://scripts/ronin_tiles.gd")
const RARITIES := ["common", "uncommon", "rare", "epic", "legendary"]
const BEAT := Sim.TICKS_PER_BEAT

var failures: Array[String] = []
var tested_forms := 0


func _initialize() -> void:
	_check_families_and_copy()
	_check_every_endpoint()
	_check_core_sword_rules()
	_check_burst_guard_and_misses()
	_check_once_per_tile_bonuses()
	_check_burst_kills()
	_check_legacy_attacks()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Eight Ronin sword roots and all 72 forms passed exact endpoints, full upgrade rules, burst accounting, single-primary bonuses, misses and kill chains.")
	quit(0 if failures.is_empty() else 1)


func _check_families_and_copy() -> void:
	_check(Ronin.SPECS.size() == 8 and Ronin.PATHS.size() == 8, "All eight sword roots have authored upgrade paths.")
	for root_id: String in Ronin.ROOTS:
		_check(Sim.TILES.has(root_id) and Sim.FORGE_FAMILIES.has(root_id), "%s is integrated into combat and forging." % root_id)
		var tiers: Array = Sim.FORGE_FAMILIES[root_id]
		_check(tiers.map(func(tier: Array): return tier.size()) == [1, 2, 2, 2, 2], "%s retains the shared 1-2-2-2-2 tree." % root_id)
		for branch: String in ["power", "technique"]:
			var previous: Dictionary = Sim.TILES[root_id]
			for rank in range(1, 5):
				var id := "%s_upgrade_%s_%s" % [root_id, RARITIES[rank], branch]
				var spec: Dictionary = Sim.TILES[id]
				var stage: Dictionary = Ronin.PATHS[root_id][branch].stages[rank - 1]
				var new_rule := false
				for field: String in stage.effects:
					_check(spec.get(field) == stage.effects[field], "%s implements its advertised %s." % [id, field])
					if field not in ["damage", "range", "width"] and spec.get(field) != previous.get(field):
						new_rule = true
				_check(new_rule and spec.label == stage.name and spec.label != previous.label and spec.description != previous.description,
					"%s has a distinct named ability and a new rule at this rarity." % id)
				_check(spec.width == Ronin.SPECS[root_id].width and not spec.has("guard_spend"), "%s preserves its width without a resource cost." % id)
				previous = spec
		for tier: Array in tiers:
			for id: String in tier:
				var spec: Dictionary = Sim.TILES[id]
				if int(spec.get("slash_hits", 1)) > 1:
					var total: int = spec.damage + (spec.slash_hits - 1) * spec.slash_damage
					_check(spec.description.contains("(%d total)" % total) and spec.description.contains("Bonuses apply to the first cut"),
						"%s describes its real total and single-primary bonus behavior." % id)
	for field: String in ["label", "sequence_label"]:
		var by_name := {}
		for id: String in Sim.TILES:
			var spec: Dictionary = Sim.TILES[id]
			var text: String = spec.get("short_label", spec.label) if field == "sequence_label" else spec.label
			by_name.get_or_add(text, []).append(spec.get("family", id))
		for text: String in by_name:
			var families: Array = by_name[text]
			if families.any(func(id: String): return id in Ronin.ROOTS):
				_check(families.all(func(id: String): return id == families[0]), "Ronin %s '%s' never names another forge family." % [field, text])


func _check_every_endpoint() -> void:
	for root_id: String in Ronin.ROOTS:
		for tier: Array in Sim.FORGE_FAMILIES[root_id]:
			for id: String in tier:
				var spec: Dictionary = Sim.TILES[id]
				for final_slot: bool in [false, true]:
					var start: int = Sim.BEATS - spec.width if final_slot else 0
					var edge: int = (start + spec.width) * BEAT
					var sim := _sim([_tile(id, start)])
					var origin: Vector2 = sim.units[0].pos
					_step_to(sim, edge - 1)
					_check(sim.activations.is_empty() and sim.units[1].hp == 2000 and sim.units[0].pos == origin
						and not sim.trace.any(func(event: Dictionary): return event.tile == id), "%s waits for its exact endpoint, including slot12." % id)
					sim.step()
					var hits := _events(sim, id, "hit")
					_check(sim.activations.size() == 1 and sim.activations[0].tick == edge and not hits.is_empty()
						and hits.all(func(event: Dictionary): return event.tick == edge), "%s releases every cut at the tile end." % id)
					var extras := hits.filter(func(event: Dictionary): return event.get("slash_followup", false))
					_check(extras.size() == int(spec.get("slash_hits", 1)) - 1, "%s resolves the exact advertised additional-cut count." % id)
					_check(sim.visual_cues.size() == 1 and sim.visual_cues[0].slash_hits_landed == int(spec.get("slash_hits", 1)),
						"%s's animation cue carries only its actual resolved cut count." % id)
					for index in range(extras.size()):
						_check(extras[index].amount == spec.slash_damage and extras[index].cut_index == index + 2
							and not extras[index].critical, "%s has fixed extra-cut damage and unambiguous hit metadata." % id)
					tested_forms += 1
	_check(tested_forms == 144, "All72 forms were exercised both normally and ending on beat12.")


func _check_core_sword_rules() -> void:
	var reed := _sim([_tile("reed_cut", 0)])
	reed.units[1].guard = 5
	_step_to(reed, BEAT)
	var reed_hit: Dictionary = _events(reed, "reed_cut", "hit")[0]
	_check(_events(reed, "reed_cut", "guard_break")[0].amount == 2 and reed_hit.blocked == 3
		and reed_hit.amount == _critical(reed_hit, 6) - 3, "Reed Cut strips Guard before its quick sword hit.")
	var crescent := _sim([_tile("crescent_cut", 0)])
	var neighbor := _add_enemy(crescent, Vector2(450, 330))
	_step_to(crescent, 3 * BEAT)
	_check(neighbor.hp == 1990 and crescent.units[0].focus_target == crescent.units[1].id,
		"Crescent Cut catches nearby enemies without turning the Duelist's focus away from the main target.")
	var wind := _sim([{"id": "windstep_cut", "start": 0, "target": "highest_hp"}])
	wind.units[1].pos = Vector2(480, 260)
	var crossed := _add_enemy(wind, Vector2(385, 320))
	crossed.hp = 1000
	_step_to(wind, 3 * BEAT)
	_check(not _events(wind, "windstep_cut", "charge").is_empty() and crossed.hp == 993,
		"Windstep Cut rushes through the approach path and damages actual nearby bodies.")
	var counter := _sim([_tile("counterdraw", 0)])
	counter.units[0].guard = 5
	counter._damage(counter.units[1], counter.units[0], 3, "enemy_attack")
	_step_to(counter, 2 * BEAT)
	var counter_hit: Dictionary = _events(counter, "counterdraw", "hit")[0]
	_check(counter_hit.amount == _critical(counter_hit, 17) and counter.units[0].guard == 6,
		"Counterdraw answers a recently blocked hit and grants its advertised Guard.")
	var moon := _sim([_tile("still_moon", 0)])
	moon.units[1].guard = 8
	moon.units[1].intent = moon.units[0].id
	moon.units[1].intent_tick = 99999
	_step_to(moon, 4 * BEAT)
	var draw: Dictionary = _events(moon, "still_moon", "hit")[0]
	_check(draw.amount == _critical(draw, 36) and draw.blocked == 0,
		"Still Moon cuts through Guard and punishes an actual winding-up target at release.")
	var fall := _sim([_tile("moonfall", 0)])
	fall.units[1].hp = 500
	var nearby := _add_enemy(fall, Vector2(450, 330))
	_step_to(fall, 5 * BEAT)
	var finishing: Dictionary = _events(fall, "moonfall", "hit").filter(func(event: Dictionary): return event.target == fall.units[1].id)[0]
	_check(finishing.amount == _critical(finishing, 48) and nearby.hp == 1988,
		"Moonfall deals its finisher bonus to the main enemy and separately cleaves nearby enemies.")


func _check_burst_guard_and_misses() -> void:
	var sim := _sim([_tile("crossed_steel", 0)])
	sim.units[1].guard = 12
	_step_to(sim, 2 * BEAT)
	var hits := _events(sim, "crossed_steel", "hit")
	var primary := _critical(hits[0], 8)
	_check(hits.size() == 2 and hits[0].blocked == mini(12, primary)
		and hits[1].blocked == maxi(0, 12 - primary) and sim.units[1].guard == 0
		and sim.units[1].hp == 2000 - (primary + 8 - 12), "Each real Crossed Steel cut consumes remaining Guard before damaging HP.")
	for id: String in ["crossed_steel", "petal_storm"]:
		var miss := _sim([_tile(id, 0)])
		miss.units[1].pos = Vector2(950, 260)
		_step_to(miss, Sim.TILES[id].width * BEAT)
		_check(_events(miss, id, "hit").is_empty() and _events(miss, id, "miss").size() == 1,
			"A missed %s never creates secondary ghost hits." % id)
		_check(miss.visual_cues.size() == 1 and miss.visual_cues[0].slash_hits_landed == 0,
			"A missed %s has no remote slash contact in its animation cue." % id)


func _check_once_per_tile_bonuses() -> void:
	var sim := _sim([_tile("petal_storm", 0), _tile("petal_storm", 5)],
		{"id": "duelist", "mastery": "final_flourish", "class_relic": "duelist_second_point"})
	var actor: Dictionary = sim.units[0]
	var victim: Dictionary = sim.units[1]
	victim.hp = 900
	actor.focus_target = victim.id
	actor.focus_streak = 1
	actor.last_primary_tile_target = victim.id
	_step_to(sim, 10 * BEAT)
	var hits := _events(sim, "petal_storm", "hit")
	_check(hits.size() == 8 and hits[0].amount == _critical(hits[0], 24) and hits[4].amount == _critical(hits[4], 15),
		"Focus, mastery and Second Point enhance only the first cut; loop-limited bonuses remain spent.")
	var extras := hits.filter(func(event: Dictionary): return event.get("slash_followup", false))
	_check(extras.size() == 6 and extras.all(func(event: Dictionary): return event.amount == 9 and not event.critical)
		and actor.focus_streak == 3, "Extra sword cuts neither multiply focus nor inherit primary critical/mastery/relic bonuses.")
	_check(sim.trace.filter(func(event: Dictionary): return event.kind == "relic_proc" and event.tile == "duelist_second_point").size() == 1,
		"Second Point produces exactly one class-relic proc in the burst loop.")
	for activation: Dictionary in sim.activations:
		var sum := 0
		for hit: Dictionary in hits.filter(func(event: Dictionary): return event.tick == activation.tick):
			sum += int(hit.amount)
		_check(activation.damage == sum, "Combat stats count every real sword cut exactly once.")


func _check_burst_kills() -> void:
	var id := "petal_storm_upgrade_epic_power"
	var primary := _sim([_tile(id, 0)])
	primary.units[1].hp = 1
	_step_to(primary, 5 * BEAT)
	_check(_events(primary, id, "hit").size() == 1 and _events(primary, id, "duel_kill_ready").size() == 1,
		"A first-cut kill ends the burst and primes its kill chain once.")
	_check(primary.visual_cues.size() == 1 and primary.visual_cues[0].slash_hits_landed == 1,
		"A first-cut kill cannot ask the renderer to add unlanded secondary contacts.")
	var secondary := _sim([_tile(id, 0), _tile("reed_cut", 5)])
	secondary.units[1].hp = 40
	var next_enemy := _add_enemy(secondary, Vector2(700, 300))
	_step_to(secondary, 5 * BEAT)
	var hits := _events(secondary, id, "hit")
	_check(hits.size() >= 2 and hits.size() < 4 and hits[-1].get("slash_followup", false)
		and secondary.units[1].hp == 0 and _events(secondary, id, "duel_kill_ready").size() == 1
		and secondary.units[0].has("duel_followup"), "A secondary-cut kill stops remaining cuts and earns one real kill-chain opening.")
	_check(secondary.visual_cues.size() == 1 and secondary.visual_cues[0].slash_hits_landed == hits.size(),
		"A secondary-cut kill limits the visual burst to the exact actual hit count.")
	next_enemy.pos = Vector2(420, 260)
	_step_to(secondary, 6 * BEAT)
	var follow: Dictionary = _events(secondary, "reed_cut", "hit")[0]
	_check(follow.target == next_enemy.id and follow.amount == _critical(follow, 16)
		and _events(secondary, "reed_cut", "duel_kill_spent").size() == 1 and not secondary.units[0].has("duel_followup"),
		"The next enemy receives the secondary-kill bonus once through the normal attack pipeline.")


func _check_legacy_attacks() -> void:
	for id: String in ["jab", "shot", "shield_tap"]:
		var sim := _sim([_tile(id, 0)])
		sim.units[1].pos = Vector2(390, 260)
		_step_to(sim, Sim.TILES[id].width * BEAT)
		var hits := _events(sim, id, "hit")
		_check(not Sim.TILES[id].has("slash_hits") and hits.size() == 1
			and hits[0].amount == _critical(hits[0], Sim.TILES[id].damage)
			and not hits[0].has("slash_followup"), "Legacy %s retains its single-hit damage and metadata." % id)


func _sim(lane: Array, hero := {"id": "duelist"}) -> Sim:
	var sim := Sim.new()
	sim.start([lane], "solo", {"seed": 42, "encounter": "opening", "heroes": [hero]})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		unit.impulse = Vector2.ZERO
		unit.pos = Vector2(300, 260) if unit.side == "hero" else Vector2(420, 260)
		unit.prev_pos = unit.pos
		if unit.side == "enemy":
			unit.hp = 2000
			unit.max_hp = 2000
	return sim


func _add_enemy(sim: Sim, at: Vector2) -> Dictionary:
	sim._add_campaign_enemy("scout", at)
	var enemy: Dictionary = sim.units.back()
	enemy.speed = 0.0
	enemy.next_attack = 99999
	enemy.hp = 2000
	enemy.max_hp = 2000
	return enemy


func _tile(id: String, start: int) -> Dictionary:
	return {"id": id, "start": start, "target": "nearest"}


func _step_to(sim: Sim, until: int) -> void:
	while sim.tick < until and sim.outcome.is_empty():
		sim.step()


func _events(sim: Sim, id: String, kind: String) -> Array[Dictionary]:
	return sim.trace.filter(func(event: Dictionary): return event.tile == id and event.kind == kind)


func _critical(hit: Dictionary, amount: int) -> int:
	return roundi(amount * Sim.CRITICAL_DAMAGE_MULTIPLIER) if hit.get("critical", false) else amount


func _check(passed: bool, failure: String) -> void:
	if not passed:
		failures.append(failure)
