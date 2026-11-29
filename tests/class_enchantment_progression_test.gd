extends SceneTree

const FrontierRun := preload("res://scripts/frontier_run.gd")
const TileEnchantments := preload("res://scripts/tile_enchantments.gd")
const ClassDecks := preload("res://scripts/class_decks.gd")

var failures: Array[String] = []
var path := "user://class-enchantment-progression-%d.json" % Time.get_ticks_usec()


func _initialize() -> void:
	_check_unlocks()
	_check_every_region()
	_check_replacement()
	_check_pending_offers()
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Class enchantment folios, four-region recruitment drafts, replacement rollback, and saved offers pass.")
	quit(0 if failures.is_empty() else 1)


func _check_unlocks() -> void:
	var run := _new_run()
	run.profile.marks = 80
	for folio: String in FrontierRun.ENCHANTMENT_FOLIOS:
		_check(not run.buy_meta(folio), "A class folio requires the enchantment feature: " + folio)
	_check(TileEnchantments.unlocked_ids([]).is_empty(), "A new profile cannot draft enchantments.")
	if not _check(run.buy_meta("enchantments") and run.profile.marks == 72
			and run.profile.meta == ["enchantments"], "The 8-Mark feature has no stat or tile tax."):
		return
	_check(TileEnchantments.unlocked_ids(run.profile.meta).size() == 6,
		"The original feature still unlocks exactly the six shared effects.")
	var class_ids: Array = []
	for folio: String in FrontierRun.ENCHANTMENT_FOLIOS:
		var expected: Array = []
		for hero: String in FrontierRun.ENCHANTMENT_FOLIOS[folio]:
			var effects: Array = TileEnchantments.CLASS_IDS.get(hero, [])
			_check(effects.size() == 2, "Each class has two new enchantments: " + hero)
			expected.append_array(effects)
			class_ids.append_array(effects)
		var before: Array = TileEnchantments.unlocked_ids(run.profile.meta)
		var marks := int(run.profile.marks)
		_check(run.buy_meta(folio) and int(run.profile.marks) == marks - 12
			and not run.buy_meta(folio), "A paired-class folio charges twelve Marks once: " + folio)
		var added := TileEnchantments.unlocked_ids(run.profile.meta).filter(func(id: String): return id not in before)
		_check(added.size() == 4 and added.all(func(id: String): return id in expected),
			"Each folio unlocks only its four effects: " + folio)
	_check(class_ids.size() == 24 and class_ids.all(func(id: String): return class_ids.count(id) == 1)
		and TileEnchantments.unlocked_ids(run.profile.meta).size() == 30,
		"Twelve class pairs add twenty-four distinct enchantments to the six shared ones.")
	_check(run.profile.marks == 0 and "stout_start" not in run.profile.meta and "purse" not in run.profile.meta,
		"All six folios cost 72 Marks and leave stat unlocks optional.")
	_check(run.save() and run.load_save(path) and TileEnchantments.unlocked_ids(run.profile.meta).size() == 30,
		"All folio purchases survive a profile reload.")
	_check(run.start_run(72) and not run.buy_meta("stout_start") and not run.buy_meta("enchant_bastion"),
		"An expedition cannot purchase meta upgrades.")
	_check(run.abandon_run(), "Close the unlock test expedition.")


func _check_every_region() -> void:
	for location: String in FrontierRun.LOCATION_LABELS:
		var run := _new_run()
		run.profile.meta = ["enchantments"]
		_unlock_regions(run)
		if not _check(_opening(run, 52, location), "Open the enchantment draft in " + location):
			continue
		_check(_ids(run).size() == 3 and run.choose_enchantment("skip"), "Skip the opening draft in " + location)
		for party_size in [2, 3]:
			if not _check(_next_recruit_draft(run), "Reach a draft after recruitment %d in %s." % [party_size, location]):
				break
			var pending := _ids(run)
			_check(pending.size() == 3 and run.load_save(path) and _ids(run) == pending,
				"Recruitment %d preserves its exact saved offers in %s." % [party_size, location])
			_check(run.choose_enchantment("skip"), "Skip the optional recruitment draft.")
		_check(run.data.get("enchantment_drafts", []) == FrontierRun.ENCHANTMENT_DRAFTS,
			"All three opportunities resolve once in " + location)
		_check(run.save() and run.load_save(path), "The third draft marker validates and persists in " + location)
		_check(run.abandon_run(), "Close the region test expedition.")


func _check_replacement() -> void:
	var run := _new_run()
	run.profile.meta = ["enchantments"]
	_unlock_regions(run)
	if not _check(_opening(run, 73), "Prepare a three-hero replacement run."):
		return
	var starter: Dictionary = run.loadout.lanes[0][0]
	var source := {"lane": 0, "start": starter.start, "id": starter.id}
	run.data.offers = ["guarded", "longshot", "splash"]
	if not _check(run.choose_enchantment("guarded", source) and _next_recruit_draft(run),
			"Attach the first effect and reach the second draft."):
		return
	run.data.offers = ["splash", "longshot", "embered"]
	if not _check(run.choose_enchantment("splash") and _next_recruit_draft(run),
			"Keep a loose second effect and reach the third draft at capacity."):
		return
	run.data.offers = ["longshot", "piercing", "embered"]
	_check(run.save() and run.load_save(path), "A full inventory still saves a third draft.")
	var before_data: Dictionary = run.data.duplicate(true)
	var before_loadout: Dictionary = run.loadout.duplicate(true)
	_check(not run.choose_enchantment("longshot") and run.data == before_data and run.loadout == before_loadout,
		"At capacity, an ordinary claim cannot silently erase an equipped enchantment.")
	_check(not run.choose_enchantment("longshot", {}, "mending") and not run.choose_enchantment("skip", {}, "guarded"),
		"Replacement requires an owned old effect and an actual new choice.")
	var original_path: String = run.save_path
	run.save_path = path + ".missing/save.json"
	_check(not run.choose_enchantment("longshot", {}, "guarded") and run.data == before_data and run.loadout == before_loadout,
		"A failed replacement save restores old ownership, attachment, draft, and offers atomically.")
	run.save_path = original_path
	_check(run.choose_enchantment("longshot", {}, "guarded") and run.enchantments() == ["splash", "longshot"]
		and run.loadout.lanes[0][0].get("enchantment", "") == "longshot" and run.load_save(path)
		and run.loadout.lanes[0][0].get("enchantment", "") == "longshot",
		"An explicit replacement transfers to the compatible vacated host and persists.")
	# Restore the unclaimed third draft to exercise an incompatible host and a loose old effect.
	run.data = before_data.duplicate(true)
	run.loadout = before_loadout.duplicate(true)
	run.loadout.lanes[0][0].erase("enchantment")
	run.loadout.storage[0].append({"id": "guard", "start": 0, "target": "self", "enchantment": "guarded"})
	_check(run.choose_enchantment("longshot", {}, "guarded") and run.enchantments() == ["splash", "longshot"]
		and not run.loadout.storage[0][0].has("enchantment") and not _has_host(run, "longshot"),
		"An incompatible vacated host returns the new effect loose without deleting its tile.")
	run.data = before_data.duplicate(true)
	run.loadout = before_loadout.duplicate(true)
	_check(run.choose_enchantment("longshot", {}, "splash") and run.enchantments() == ["guarded", "longshot"]
		and run.loadout.lanes[0][0].get("enchantment", "") == "guarded" and not _has_host(run, "longshot"),
		"Replacing a loose effect preserves the other attached effect.")
	run.data = before_data.duplicate(true)
	run.loadout = before_loadout.duplicate(true)
	_check(run.choose_enchantment("skip") and run.enchantments() == ["guarded", "splash"]
		and run.loadout == before_loadout and run.data.enchantment_drafts == FrontierRun.ENCHANTMENT_DRAFTS,
		"Skipping the full draft keeps both effects and every attachment unchanged.")
	_check(run.abandon_run(), "Close the replacement test expedition.")


func _check_pending_offers() -> void:
	var run := _new_run()
	run.profile.meta = ["enchantments", "enchant_precision"]
	_unlock_regions(run)
	if not _check(_opening(run, 88), "Prepare a folio-enabled pending draft."):
		return
	var new_id: String = TileEnchantments.CLASS_IDS.duelist[0]
	run.data.offers = [new_id, "guarded", "splash"]
	run.profile.meta = ["enchantments"]
	_check(run.save() and run.load_save(path) and _ids(run) == [new_id, "guarded", "splash"]
		and run.choose_enchantment(new_id) and run.load_save(path) and run.enchantments() == [new_id],
		"Saved new offers and owned effects remain valid independently of later pool eligibility.")
	_check(run.abandon_run(), "Close the saved-offer test expedition.")


func _new_run() -> FrontierRun:
	var run := FrontierRun.new()
	run.save_path = path
	return run


func _unlock_regions(run: FrontierRun) -> void:
	for key: String in run.profile:
		if key.ends_with("_unlocked"):
			run.profile[key] = true


func _opening(run: FrontierRun, seed_value: int, location := "brass") -> bool:
	return run.start_run(seed_value, "hard", location) and run.choose_preferred_hero("starshot") \
		and run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter("starshot")) \
		and run.finish_combat(true, 100) and run.reward("skip") and run.data.phase == "enchantment"


func _next_recruit_draft(run: FrontierRun) -> bool:
	var boss_row := int(run.data.segment) * FrontierRun.NODES_PER_SEGMENT - 1
	run.data.node = run.data.layers[boss_row][0]
	if run.data.node.id not in run.data.visited:
		run.data.visited.append(run.data.node.id)
	run.data.phase = "combat"
	if not run.finish_combat(true, _party_hp(run)) or not _resolve_tile_rewards(run):
		return false
	if run.data.phase == "boss_relic" and not run.choose_boss_relic("skip"):
		return false
	if run.data.phase != "recruit" or not run.choose_recruit(run.data.offers[0]) \
			or not run.choose_recruit_loadout(run.recruit_loadout_offers()[0].id):
		return false
	var nodes := run.available_nodes()
	if nodes.is_empty() or not run.choose_node(nodes[0].id) or not run.finish_combat(true, _party_hp(run)):
		return false
	return _resolve_tile_rewards(run) and run.data.phase == "enchantment"


func _party_hp(run: FrontierRun) -> Array:
	return run.data.heroes.map(func(hero: Dictionary): return mini(100, int(hero.max_hp)))


func _resolve_tile_rewards(run: FrontierRun) -> bool:
	for index in range(4):
		if run.data.phase != "reward":
			return true
		if not run.reward("skip"):
			return false
	return run.data.phase != "reward"


func _ids(run: FrontierRun) -> Array:
	return run.enchantment_offers().map(func(offer: Dictionary): return offer.id)


func _has_host(run: FrontierRun, id: String) -> bool:
	for row: Array in run.loadout.lanes + run.loadout.storage:
		if row.any(func(item: Dictionary): return item.get("enchantment", "") == id):
			return true
	return false


func _check(success: bool, message: String) -> bool:
	if not success:
		failures.append(message)
	return success
