extends "res://tools/class_build_audit.gd"

# Uses the unchanged class-build policies and real fights. Death ends a run;
# this audit never fabricates health, rewards, recruits or advancement.
# Run Medium and Hard separately with --seeds=1,2,3,4,5,6,7,8 --output=... .
# All measurements use base-family roots so alternate forge branches do not
# disguise repeated abilities. Raw rows retain the real offers and inventory.
const Arsenal = preload("res://scripts/arsenal_tiles.gd")


func _run() -> void:
	var seeds: Array = range(1, 9)
	var classes: Array = POLICIES.keys()
	var output := ""
	var analyze := ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--output="):
			output = arg.trim_prefix("--output=")
		elif arg.begins_with("--seeds="):
			seeds = Array(arg.trim_prefix("--seeds=").split(",")).map(func(value: String): return int(value))
		elif arg.begins_with("--classes="):
			classes = Array(arg.trim_prefix("--classes=").split(","))
		elif arg.begins_with("--difficulty="):
			difficulty = arg.trim_prefix("--difficulty=")
		elif arg.begins_with("--analyze="):
			analyze = arg.trim_prefix("--analyze=")
		else:
			printerr("Unknown freshness audit argument: ", arg)
			quit(2)
			return
	if not analyze.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(analyze))
		if not parsed is Dictionary or not parsed.get("runs") is Array or output.is_empty():
			quit(2)
			return
		var file := FileAccess.open(output, FileAccess.WRITE)
		file.store_string(JSON.stringify({"source": analyze, "summary": summarize(parsed.runs)}, "\t"))
		file.close()
		print("Recomputed freshness summary from preserved raw offers: ", output)
		quit(0)
		return
	if difficulty not in ["medium", "hard"] or seeds.is_empty() or classes.is_empty():
		printerr("Use medium/hard, positive seeds, and supported classes.")
		quit(2)
		return
	for class_id: String in classes:
		if class_id not in POLICIES:
			quit(2)
			return
	for seed_value: int in seeds:
		if seed_value < 1:
			quit(2)
			return
	through_marshal = true
	audit_upgrades = true
	unlock_roster = true
	scratch = OS.get_environment("TEMP").path_join("brass-freshness-saves-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()])
	if DirAccess.make_dir_recursive_absolute(scratch) != OK:
		quit(2)
		return
	var rows: Array = []
	var summaries := {}
	for class_id: String in classes:
		var class_rows: Array = []
		for seed_value: int in seeds:
			for policy: String in POLICIES[class_id]:
				class_rows.append(_expedition(class_id, seed_value, policy))
		rows.append_array(class_rows)
		summaries[class_id] = summarize(class_rows)
		var brief: Dictionary = summaries[class_id].duplicate()
		brief.erase("offered_roots")
		print("%-12s %s" % [class_id, JSON.stringify(brief)])
	var result := {"method": "Unchanged legal class-build policies with real fights; deaths retained, no forced advancement.",
		"difficulty": difficulty, "seeds": seeds, "policies_per_class": 2, "unlocked_roster": true,
		"stat_meta_or_masteries": false, "tile_count": ArenaSim.TILES.size(), "family_count": _roots(ArenaSim.TILES.keys()).size(),
		"summary": summarize(rows), "classes": summaries, "runs": rows,
		"limits": ["Runs stop on death, so later-shop and three-hero exposure is conditional on survival.",
			"The unchanged heuristic does not understand all new persistent/geometry/healing mechanics.",
			"Draft counts use the final presented choices after any paid reroll; before/after reroll exposures are retained separately.",
			"Eligible alternatives are measured at the same rarity and exclude owned roots and current other roots; fixed signatures and hinted offers are protected.",
			"Avoidable repeat is an audit opportunity, not proof that a meaningful repeat should be removed."]}
	if not output.is_empty():
		var file := FileAccess.open(output, FileAccess.WRITE)
		if file == null:
			quit(2)
			return
		file.store_string(JSON.stringify(result, "\t"))
		file.close()
	quit(1 if rows.any(func(row: Dictionary): return row.result == "incomplete") else 0)


func _claim_tile(run: FrontierRun, lane: int, policy: String, row: Dictionary) -> bool:
	var at: int = row.drafts.size()
	var pools := _pool_roots(run, lane, run.data.offers)
	var result := super._claim_tile(run, lane, policy, row)
	if row.drafts.size() > at:
		row.drafts[at]["freshness_pool_roots"] = pools
		row.drafts[at]["freshness_signature"] = ClassDecks.signature(str(row.drafts[at].hero))
	return result


func _maybe_reroll(run: FrontierRun, lane: int, row: Dictionary) -> bool:
	var at: int = row.rerolls.size()
	var inventory: Array = []
	for items: Array in run._reward_inventory(lane):
		inventory.append_array(_ids(items))
	var pools := _pool_roots(run, lane, run.data.offers)
	var result := super._maybe_reroll(run, lane, row)
	if row.rerolls.size() > at:
		row.rerolls[at]["freshness_owned"] = inventory
		row.rerolls[at]["freshness_pool_roots"] = pools
	return result


func _visit_shop(run: FrontierRun, row: Dictionary, policy: String, lead_policy: String) -> bool:
	var at: int = row.shops.size()
	var owned: Array = []
	for items: Array in run.loadout.lanes + run.loadout.storage:
		owned.append_array(_ids(items))
	var party: Array = run.data.heroes.map(func(hero: Dictionary): return hero.id)
	var pools := {}
	var generic: Array = run._normal_pool() + Arsenal.UNCOMMON_IDS + run._specialist_pool(int(run.data.segment))
	for id: String in run.shop_stock():
		var owner := run.shop_class_offer_owner(id)
		var pool: Array = generic if owner.is_empty() else run._class_shop_deck(owner)
		var rarity: String = ArenaSim.TILES[id].rarity
		pools[id] = _roots(pool.filter(func(tile: String): return ArenaSim.TILES[tile].rarity == rarity))
	var result := super._visit_shop(run, row, policy, lead_policy)
	if row.shops.size() > at:
		row.shops[at]["freshness_owned"] = owned
		row.shops[at]["freshness_pool_roots"] = pools
		row.shops[at]["party"] = party
	return result


func _pool_roots(run: FrontierRun, lane: int, ids: Array) -> Dictionary:
	var pools := {}
	for id: String in ids:
		var rarity: String = ArenaSim.TILES[id].rarity
		if not pools.has(rarity):
			pools[rarity] = _roots(run._class_reward_pool(str(run.data.heroes[lane].id), FrontierRun.TILE_RARITIES.find(rarity), run._reward_inventory(lane)))
	return pools


func _roots(ids: Array) -> Array:
	var result: Array = []
	for id: String in ids:
		var family := _family(id)
		if family not in result:
			result.append(family)
	return result


func summarize(rows: Array) -> Dictionary:
	var result := {"runs": rows.size(), "wins": 0, "incomplete": 0, "fights": 0, "reached_two_heroes": 0, "reached_three_heroes": 0,
		"drafts": 0, "draft_slots": 0, "distinct_roots_within_draft": 0, "duplicate_root_slots": 0,
		"consecutive_draft_comparisons": 0, "consecutive_repeat_slots": 0, "unowned_repeat_slots": 0,
		"avoidable_unowned_repeat_slots": 0, "drafts_without_unowned_root": 0,
		"third_copy_offers": 0, "third_copy_picks": 0, "completed_combines": 0,
		"rerolls": 0, "reroll_same_family_slots": 0, "reroll_exact_repeat_slots": 0,
		"reroll_exact_repeat_third_copy_slots": 0, "reroll_exact_repeat_other_owned_slots": 0,
		"shops": 0, "shop_slots": 0, "shop_duplicate_root_slots": 0,
		"consecutive_shop_comparisons": 0, "consecutive_shop_repeat_slots": 0, "shop_avoidable_unowned_repeat_slots": 0,
		"rarity_slots": {}, "offered_roots": {}, "by_party_size": {},
		"duplicate_roots_by_encounter": {}, "duplicate_root_unowned_slots": 0,
		"duplicate_examples": [], "unowned_repeat_examples": []}
	for row: Dictionary in rows:
		result.wins += int(row.result == "victory")
		result.incomplete += int(row.result == "incomplete")
		result.fights += row.fights.size()
		var max_party := 1
		for fight: Dictionary in row.fights:
			max_party = maxi(max_party, fight.actors.size())
		result.reached_two_heroes += int(max_party >= 2)
		result.reached_three_heroes += int(max_party >= 3)
		var last := {}
		for draft: Dictionary in row.drafts:
			if draft.kind != "reward":
				continue
			var hero: String = draft.hero
			var families := _roots(draft.offers)
			var owned_roots := _roots(draft.owned)
			var previous: Array = last.get(hero, [])
			var party_size: int = mini(int(draft.segment), max_party)
			_count(result.by_party_size, str(party_size))
			result.drafts += 1
			result.draft_slots += draft.offers.size()
			result.distinct_roots_within_draft += families.size()
			result.duplicate_root_slots += draft.offers.size() - families.size()
			var seen: Array = []
			for id: String in draft.offers:
				var root := _family(id)
				if root in seen:
					_count(result.duplicate_roots_by_encounter, str(draft.get("encounter", "")))
					result.duplicate_root_unowned_slots += int(root not in owned_roots)
					if result.duplicate_examples.size() < 8:
						result.duplicate_examples.append({"lead": row.class, "seed": row.seed, "hero": hero,
							"encounter": draft.get("encounter", ""), "offers": draft.offers, "owned": draft.owned})
				seen.append(root)
			result.drafts_without_unowned_root += int(families.all(func(family: String): return family in owned_roots))
			result.consecutive_draft_comparisons += int(not previous.is_empty())
			for id: String in draft.offers:
				var family := _family(id)
				var rarity: String = ArenaSim.TILES[id].rarity
				_count(result.rarity_slots, rarity)
				_count(result.offered_roots, family)
				var exact_count: int = draft.owned.count(id)
				if exact_count >= 2 and not TilePacking.next_options(id).is_empty():
					result.third_copy_offers += 1
					result.third_copy_picks += int(draft.pick == id)
				if family not in previous:
					continue
				result.consecutive_repeat_slots += 1
				if family in owned_roots:
					continue
				result.unowned_repeat_slots += 1
				if not str(draft.get("hints", {}).get(id, "")).is_empty() or family == draft.get("freshness_signature", ""):
					continue
				var eligible: Array = draft.get("freshness_pool_roots", {}).get(rarity, [])
				if eligible.any(func(other: String): return other not in previous and other not in owned_roots and other not in families):
					result.avoidable_unowned_repeat_slots += 1
					if result.unowned_repeat_examples.size() < 8:
						result.unowned_repeat_examples.append({"lead": row.class, "seed": row.seed, "hero": hero,
							"encounter": draft.get("encounter", ""), "previous": previous, "offers": draft.offers,
							"repeat": id, "owned": draft.owned})
			last[hero] = families
		for entry: Dictionary in row.upgrades:
			result.completed_combines += int(entry.method in ["reward_combine", "inventory_combine"])
		for reroll: Dictionary in row.rerolls:
			result.rerolls += 1
			var before_roots := _roots(reroll.before)
			for id: String in reroll.offers:
				result.reroll_same_family_slots += int(_family(id) in before_roots)
				result.reroll_exact_repeat_slots += int(id in reroll.before)
				if id in reroll.before:
					var held: int = reroll.get("freshness_owned", []).count(id)
					result.reroll_exact_repeat_third_copy_slots += int(held >= 2)
					result.reroll_exact_repeat_other_owned_slots += int(held == 1)
		var last_shop: Array = []
		for shop: Dictionary in row.shops:
			var ids: Array = shop.stock.map(func(offer: Dictionary): return offer.tile)
			var families := _roots(ids)
			var owned_roots := _roots(shop.get("freshness_owned", []))
			result.shops += 1
			result.shop_slots += ids.size()
			result.shop_duplicate_root_slots += ids.size() - families.size()
			result.consecutive_shop_comparisons += int(not last_shop.is_empty())
			for id: String in ids:
				var family := _family(id)
				if family not in last_shop:
					continue
				result.consecutive_shop_repeat_slots += 1
				if family in owned_roots:
					continue
				var eligible: Array = shop.get("freshness_pool_roots", {}).get(id, [])
				if eligible.any(func(other: String): return other not in last_shop and other not in owned_roots and other not in families):
					result.shop_avoidable_unowned_repeat_slots += 1
			last_shop = families
	return result
