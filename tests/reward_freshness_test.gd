extends SceneTree

const Run = preload("res://scripts/frontier_run.gd")
const Sim = preload("res://scripts/arena_sim.gd")
const Decks = preload("res://scripts/class_decks.gd")
const Packing = preload("res://scripts/tile_packing.gd")
const Fresh = preload("res://scripts/reward_freshness.gd")
var failures: Array[String] = []
var paths: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_helper_policy()
	_third_copy_protection()
	_saved_display_and_reroll()
	_shop_rarity_and_cardinality()
	for message: String in failures:
		printerr(message)
	if failures.is_empty():
		print("Fresh draft pools, rarity-preserving shops, copy protection, paid rerolls and saved displays passed.")
	quit(0 if failures.is_empty() else 1)


func _helper_policy() -> void:
	var tiles := {"a": {"family": "a", "rarity": "common"}, "a2": {"family": "a", "rarity": "rare"},
		"b": {"family": "b", "rarity": "common"}, "c": {"family": "c", "rarity": "common"},
		"d": {"family": "d", "rarity": "rare"}, "e": {"family": "e", "rarity": "rare"}}
	var pool: Array = ["a", "b", "c"]
	_check(Fresh.prefer(pool, tiles, ["a"]) == ["b", "c"], "A just-shown unowned root yields to eligible alternatives.")
	_check(Fresh.prefer(pool, tiles, ["a"], [], ["a"]) == pool, "Owned-root progression remains eligible after it was shown.")
	_check(Fresh.prefer(["a2", "d", "e"], tiles, [], ["a2"]) == ["d", "e"], "An alternate forge path at the same rarity does not disguise a duplicate tree.")
	_check(Fresh.prefer(["a2", "d", "e"], tiles, ["a"], ["a"]) == ["a2", "d", "e"],
		"A newly rolled higher tier remains a meaningful upgrade even when its Common family was shown.")
	_check(Fresh.prefer(["a"], tiles, ["a"], ["a"]) == ["a"], "A small pool never loses its only legal option.")
	_check(Fresh.prefer(pool, tiles, ["a", "b"], [], [], 2) == pool, "A two-slot shop request cannot silently shrink to one fresh tile.")
	_check(Fresh.replacement_pool("a2", ["a", "a2", "b", "c", "d", "e"], tiles, ["a2"]) == ["d", "e"],
		"Replacing a mixed-pool shop roll retains the originally rolled rarity.")
	_check(Fresh.replacement_pool("d", ["a", "a2", "d", "e"], tiles, ["a"]) == ["d"], "A fresh original shop choice stays unchanged.")
	_check(pool == ["a", "b", "c"], "Preference filtering does not mutate a caller's pool.")
	_check(Fresh.history({"recent_tile_drafts": [1]}, "recent_tile_drafts", "warden").is_empty()
		and Fresh.history({"recent_shop_offers": false}, "recent_shop_offers").is_empty(), "Missing or malformed optional history is safe for old saves.")


func _fixture(hero: String, seed_value: int) -> Run:
	var run := Run.new()
	var path := "user://freshness-%s-%d-%d.json" % [hero, seed_value, paths.size()]
	paths.append(path)
	run.save_path = path
	run.profile.medium_unlocked = true
	run.profile.hard_unlocked = true
	for id: String in Run.CLASS_UNLOCKS:
		run.profile.meta.append("class_unlock_" + id)
	_check(run.start_run(seed_value, "medium") and run.choose_preferred_hero(hero)
		and run.choose_relic("pocket_bell") and run.choose_starter(Decks.common(hero)[0]), "Create a legal %s reward fixture." % hero)
	return run


func _third_copy_protection() -> void:
	for hero: String in Run.HEROES:
		for seed_value in range(1, 5):
			var run := _fixture(hero, seed_value)
			var id: String = Decks.common(hero).filter(func(tile: String): return not Packing.next_options(tile).is_empty())[0]
			var width: int = Sim.TILES[id].width
			run.loadout.lanes[0] = [{"id": id, "start": 0, "target": "nearest"}, {"id": id, "start": width, "target": "nearest"}]
			run.data.node.type = "battle"
			run.data.node.row = 3
			run.data.phase = "reward"
			run.data.recent_tile_drafts = {hero: [id]}
			var draft: Dictionary = run._normal_reward_draft(0, run._reward_inventory(0))
			_check(id in draft.offers and draft.hints.get(id) == "Third copy", "%s seed%d retains a third copy despite recent history." % [hero, seed_value])
			_check(draft.offers.size() == 3 and draft.offers.all(func(tile: String): return Sim.TILES.has(tile)), "Copy protection retains three legal choices.")


func _saved_display_and_reroll() -> void:
	var run := _fixture("warden", 17)
	_check(run.finish_combat(true, [100]), "Generate a real opening reward checkpoint.")
	var shown: Array = run.data.offers.duplicate()
	_check(Fresh.history(run.data, "recent_tile_drafts", "warden") == shown, "Only a displayed three-tile combat draft is remembered.")
	run.data.gold = 100
	_check(run.save(), "Save displayed choices and history.")
	var restored := Run.new()
	_check(restored.load_save(run.save_path) and restored.data.offers == shown
		and Fresh.history(restored.data, "recent_tile_drafts", "warden") == shown, "Reload retains the exact displayed choices and their history.")
	restored.save_path = run.save_path + ".restored.json"
	var before_tiers: Array = shown.map(func(id: String): return Sim.TILES[id].rarity)
	var before_gold: int = run.data.gold
	_check(run.reroll_reward() and restored.reroll_reward(), "Both copies can pay for the next deterministic reroll.")
	_check(run.data.offers == restored.data.offers and run.data.gold == before_gold - 5 and run.reward_reroll_price() == 10,
		"A saved reroll charges5, doubles to10 and produces identical choices after resume.")
	_check(run.data.offers.map(func(id: String): return Sim.TILES[id].rarity) == before_tiers, "Paid rerolls keep each slot's rolled rarity.")
	# A previously offered single owned tile is not pinned after paying. Held
	# pairs still keep a third-copy opportunity when no new owned copy exists.
	var id: String = run.loadout.lanes[0][0].id
	var rows: Array = [[{"id": id, "start": 0}]]
	var tier: int = Run.TILE_RARITIES.find(Sim.TILES[id].rarity)
	var pools := {tier: run._class_reward_pool("warden", tier, rows)}
	run.data.offers = [id]
	_check(run._first_reroll_copy("warden", rows, pools, 59).is_empty(), "A lone owned card is not charged for and kept unchanged when no new copy is available.")
	rows[0].append({"id": id, "start": Sim.TILES[id].width})
	_check(run._first_reroll_copy("warden", rows, pools, 59) == id, "A held pair retains the third-copy exception.")
	# Older saves have no remembered fields. Loading one keeps its offers and
	# starts learning from the next actual display rather than re-drafting it.
	run.data.offers = shown
	run.data.erase("recent_tile_drafts")
	run.data.erase("recent_shop_offers")
	_check(run.save(), "Write the old-format fixture without optional history.")
	var legacy := Run.new()
	_check(legacy.load_save(run.save_path) and legacy.data.offers == shown, "An old visible draft is never replaced merely by loading it.")
	var snapshot := run.data.duplicate(true)
	run.save_path += ".missing/run.json"
	_check(not run.reroll_reward() and run.data == snapshot, "Save failure rolls back paid gold, offered choices and freshness history together.")


func _shop_rarity_and_cardinality() -> void:
	for hero: String in Run.HEROES:
		var run := _fixture(hero, 23)
		run.data.node = {"type": "shop", "id": "fresh-shop", "row": 2, "column": 0, "label": "Test merchant"}
		run.data.phase = "shop"
		var old: Array = run._shop_tiles()
		run.data.recent_shop_offers = old.duplicate()
		var next: Array = run._shop_tiles()
		_check(old.size() == next.size() and next.size() >= 3, "%s shop retains all stock slots." % hero)
		_check(old.map(func(id: String): return Sim.TILES[id].rarity) == next.map(func(id: String): return Sim.TILES[id].rarity),
			"%s shop retains each original rarity while improving repeated roots." % hero)
		_check(next == run._shop_tiles(), "Repeating a shop render cannot reroll stock.")
		_check(Fresh.history(run.data, "recent_shop_offers") == old, "Sampling candidates does not replace remembered displayed stock.")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
