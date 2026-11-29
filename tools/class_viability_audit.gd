extends "res://tools/class_build_audit.gd"

# A SEPARATE informed heuristic. The original audit remains the baseline.
# This policy sees only public tile rules and currently owned/offered tiles.
# It does not inspect the upcoming enemy lineup to choose rewards or layouts.
# Same scratch-profile progression, legal reward/forge/shop APIs, seeds and
# partner/route rules as class_build_audit.gd. No stat meta/masteries by default.
# Example:
# godot --headless --path . --script res://tools/class_viability_audit.gd -- \
#   --difficulty=medium --seeds=1,2,3,4,5,6,7,8 --through-marshal --output=viability.json

const TARGET_CLASSES := ["breaker", "hexwright", "rune_smith"]
const SixTiles = preload("res://scripts/six_class_tiles.gd")
const RecruitKits = preload("res://scripts/recruit_loadouts.gd")
var original_policy := false
var ordering_class_id := ""


func _run() -> void:
	var seeds: Array = range(1, 9)
	var classes: Array = TARGET_CLASSES.duplicate()
	var output := ""
	var self_check := false
	audit_upgrades = true
	through_marshal = true
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
		elif arg.begins_with("--seeds="):
			seeds = Array(arg.trim_prefix("--seeds=").split(",")).map(func(value: String): return int(value))
		elif arg.begins_with("--classes="):
			classes = Array(arg.trim_prefix("--classes=").split(","))
		elif arg.begins_with("--difficulty="):
			difficulty = arg.trim_prefix("--difficulty=")
		elif arg == "--as-recruit":
			as_recruit = true
		elif arg == "--original-policy":
			original_policy = true
		elif arg == "--self-check":
			self_check = true
		elif arg in ["--through-marshal", "--upgrades"]:
			pass
		else:
			printerr("Unknown viability argument: ", arg)
			quit(2)
			return
	if self_check:
		quit(0 if _check_public_rule_ordering() else 1)
		return
	if seeds.is_empty() or not seeds.all(func(value: int): return value > 0) \
			or classes.is_empty() or not classes.all(func(id: String): return id in TARGET_CLASSES) \
			or difficulty not in ["medium", "hard"]:
		printerr("Expected positive seeds, Medium/Hard, and Breaker/Hexwright/Rune Smith.")
		quit(2)
		return
	unlock_roster = true
	var temp := OS.get_environment("TEMP")
	if temp.is_empty():
		temp = OS.get_user_data_dir()
	scratch = temp.path_join("brass-viability-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(scratch) != OK:
		printerr("Cannot create isolated scratch profiles.")
		quit(2)
		return
	var rows := []
	var summary := {}
	for class_id: String in classes:
		var eligible := seeds.filter(func(value: int): return not as_recruit or _natural_recruit_offer(class_id, value))
		var class_rows := []
		for seed_value: int in eligible:
			for policy: String in POLICIES[class_id]:
				var row := _expedition(class_id, seed_value, policy)
				class_rows.append(row)
				print("%-11s %3d %-10s %-10s" % [class_id, seed_value, policy, row.result])
		rows.append_array(class_rows)
		summary[class_id] = _summarize(class_id, class_rows) if not class_rows.is_empty() else {"total": 0}
	var document := {
		"model": "original" if original_policy else "public-rule-aware-v1",
		"difficulty": difficulty, "through_marshal": true, "as_recruit": as_recruit,
		"seeds": seeds, "classes": classes, "unlocked_roster": true, "upgrades": true,
		"stat_meta": false, "selected_masteries": false,
		"method": "Separate public-rule-aware heuristic, never a human playtest. Legal progression and inherited route/partner rules. No future enemy lineup is used for reward, kit, forge or order decisions.",
		"limits": ["Small deterministic seed sample; no balance significance implied.",
			"New scalar expectations approximate opportunity frequency; geometry, target availability and stored effects are resolved by the actual battle simulation.",
			"The original policy remains available unchanged via --original-policy and tools/class_build_audit.gd is not edited.",
			"Natural recruit availability and earlier lead survival can censor recruit coverage.",
			"No stat meta or selected mastery is used, so earned mastery options require separate UI/bench evaluation."],
		"scoring_assumptions": {"secondary_contact_frequency": 0.35, "guard_bank_frequency": 0.30,
			"edge_frequency": 0.20, "link_opportunity_frequency": 0.45, "stored_charge_frequency": 0.55},
		"ordering": "At most three improving pair-swap passes using public rule scores; no simulation or upcoming enemy information is consulted.",
		"summary": summary, "runs": rows,
		"completed": rows.all(func(row: Dictionary): return row.result in ["victory", "defeat"])
	}
	if not output.is_empty():
		var file := FileAccess.open(output, FileAccess.WRITE)
		if file == null:
			printerr("Cannot write viability output.")
			quit(2)
			return
		file.store_string(JSON.stringify(document, "\t"))
	quit(0 if document.completed else 1)


func _tile_score(id: String, policy: String, class_id: String) -> float:
	var score := super._tile_score(id, policy, class_id)
	if original_policy or class_id not in TARGET_CLASSES:
		return score
	var tile: Dictionary = ArenaSim.TILES[id]
	var crowd_weight := 0.55 if policy in ["cluster", "knockback"] else 0.35
	score += float(tile.get("six_line_damage", 0)) * crowd_weight
	score += float(tile.get("six_path_damage", 0)) * crowd_weight
	score += float(tile.get("six_tether_damage", 0)) * crowd_weight
	score += float(tile.get("six_edge_bonus", 0)) * 0.20
	score += float(tile.get("six_fracture_bank_cap", 0)) * 0.30
	score += minf(2.5, (float(tile.get("six_shunt_distance", 0)) + float(tile.get("six_orbit_distance", 0))) / 50.0)
	# Links and sigils are finite future opportunities, not extra unconditional
	# primary damage. Their real benefit depends on the owned sequence below.
	if tile.has("six_link_cap"):
		score += float(tile.six_link_cap) * 0.45
	if tile.has("six_sigil_damage"):
		score += float(tile.six_sigil_damage) * minf(2.0, float(tile.six_sigil_hits)) * 0.35
	return score


func _build_score(ids: Array, policy: String, class_id: String) -> float:
	var score := super._build_score(ids, policy, class_id)
	if original_policy or class_id not in TARGET_CLASSES:
		return score
	var prior_widths := {}
	var previous: Dictionary = {}
	var since_displacement := 99
	var earlier_primary_damage := 0.0
	var sigil_hits := 0
	var sigil_damage := 0.0
	for id: String in ids:
		var spec: Dictionary = ArenaSim.TILES[id]
		since_displacement += int(spec.width)
		if spec.has("six_displaced_cap") and since_displacement <= int(spec.get("six_displaced_beats", 3)):
			score += float(spec.six_displaced_cap) * 0.55
		if spec.has("six_repeat_cap") and earlier_primary_damage > 0:
			score += minf(float(spec.six_repeat_cap), earlier_primary_damage * float(spec.six_repeat_ratio)) * 0.80
		if spec.has("six_width_bonus"):
			score += float(spec.six_width_bonus) * mini(prior_widths.size(), int(spec.six_width_cap)) * 0.85
		if previous.has("six_lattice_damage") and int(spec.width) >= int(previous.six_lattice_min_width) \
				and int(spec.width) <= int(previous.six_lattice_beats):
			score += float(previous.six_lattice_damage) * 0.55
		if previous.has("six_link_cap") and int(spec.width) <= int(previous.six_link_beats):
			score += minf(float(previous.six_link_cap), float(spec.damage) * float(previous.six_link_ratio)) * 0.55
		if sigil_hits > 0 and int(spec.damage) > 0:
			score += sigil_damage * 0.35
			sigil_hits -= 1
		if spec.has("six_sigil_hits"):
			sigil_hits = int(spec.six_sigil_hits)
			sigil_damage = float(spec.six_sigil_damage)
		if int(spec.damage) > 0 and not spec.has("six_repeat_ratio"):
			earlier_primary_damage = float(spec.damage)
		if float(spec.get("push", 0)) > 0 or float(spec.get("pull", 0)) > 0 \
				or spec.has("six_shunt_distance") or spec.has("six_orbit_distance") or spec.has("six_exchange_radius"):
			since_displacement = 0
		prior_widths[int(spec.width)] = true
		previous = spec
	return score


func _order_tiles(ids: Array, policy: String) -> void:
	super._order_tiles(ids, policy)
	if original_policy or ordering_class_id not in TARGET_CLASSES:
		return
	# Order by publicly described priming/payoff roles, not named recipes. This
	# deliberately does not predict enemy positions, windups or next encounter.
	var original := ids.duplicate()
	ids.sort_custom(func(a: String, b: String):
		var first := _sequence_priority(a, policy)
		var second := _sequence_priority(b, policy)
		return first < second if first != second else original.find(a) < original.find(b))
	# A bounded local search lets multiple public setup windows coexist. A
	# first-position Repeater cannot echo, while a late Keystone can count
	# earlier widths. No next-enemy HP, positions or attack schedule is known.
	for pass_index in range(3):
		var before := ids.duplicate()
		var best := _build_score(ids, policy, ordering_class_id)
		for first in range(ids.size()):
			for second in range(first + 1, ids.size()):
				var candidate := before.duplicate()
				var held: String = candidate[first]
				candidate[first] = candidate[second]
				candidate[second] = held
				var score := _build_score(candidate, policy, ordering_class_id)
				if score > best + 0.0001:
					best = score
					ids.assign(candidate)
		if ids == before:
			break


func _best_build(pool: Array, policy: String, class_id: String) -> Array:
	var previous_class := ordering_class_id
	ordering_class_id = class_id
	var result := super._best_build(pool, policy, class_id)
	ordering_class_id = previous_class
	return result


func _sequence_priority(id: String, policy: String) -> int:
	var spec: Dictionary = ArenaSim.TILES[id]
	if spec.has("six_lattice_damage"):
		return 0
	if spec.has("six_sigil_hits") or spec.has("six_link_ratio"):
		return 1
	if spec.has("six_shunt_distance") or spec.has("six_orbit_distance") or spec.has("six_exchange_radius"):
		return 2
	if spec.has("six_fracture_bank_cap"):
		return 3
	if spec.has("six_displaced_cap"):
		return 4
	if spec.has("six_repeat_ratio"):
		return 6
	if spec.has("six_width_bonus"):
		return 8
	if policy == "charged" and int(spec.width) >= 3:
		return 4
	return 5


func _recruit_loadout(options: Array, policy: String, class_id: String) -> String:
	if original_policy:
		return super._recruit_loadout(options, policy, class_id)
	var selected: String = options.front().id
	var top := -INF
	for option: Dictionary in options:
		var ordered: Array = option.tiles.duplicate()
		var previous_class := ordering_class_id
		ordering_class_id = class_id
		_order_tiles(ordered, policy)
		ordering_class_id = previous_class
		var score := _build_score(ordered, policy, class_id)
		if score > top:
			top = score
			selected = option.id
	return selected


func _record_effect(effects: Dictionary, source: String, event: Dictionary) -> void:
	super._record_effect(effects, source, event)
	if event.get("six_secondary", false):
		_count(effects.get_or_add(source, {}), "six_secondary_contact")
		_count(effects.get_or_add(source, {}), "six_secondary_hp_damage", int(event.get("amount", 0)))
	if event.has("six_kind"):
		_count(effects.get_or_add(source, {}), "six_event_%s" % str(event.six_kind))


func _check_public_rule_ordering() -> bool:
	var failures := []
	var echo := _best_build(["keystone_blow", "runic_repeater"], "charged", "rune_smith")
	if echo.find("keystone_blow") >= echo.find("runic_repeater"):
		failures.append("A Repeater needs an earlier non-Repeater primary hit.")
	var mixed := _best_build(["stave_crush", "runic_repeater", "keystone_blow"], "charged", "rune_smith")
	if mixed.find("keystone_blow") != mixed.size() - 1:
		failures.append("Keystone should count useful earlier widths when they fit.")
	var moved := _best_build(["fault_cleaver", "fracture_driver", "thunder_roll"], "knockback", "breaker")
	if moved.find("thunder_roll") + 1 != moved.find("fault_cleaver"):
		failures.append("A three-unit-wide displaced payoff must follow the move within its three-beat window.")
	for build: Array in [echo, mixed, moved]:
		var width := 0
		for id: String in build:
			width += int(ArenaSim.TILES[id].width)
		if width > ArenaSim.BEATS:
			failures.append("The model must not create an illegal oversized timeline.")
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Rule-aware model ordering respects prior-hit echo, distinct-width timing, finite displacement windows and legal sequence width.")
	return failures.is_empty()
