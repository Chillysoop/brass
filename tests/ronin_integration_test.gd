extends SceneTree

const Arena = preload("res://arena.tscn")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const CombatIcons = preload("res://scripts/combat_icons.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")
const GameIcons = preload("res://scripts/game_icons.gd")
const RecruitLoadouts = preload("res://scripts/recruit_loadouts.gd")
const TilePacking = preload("res://scripts/tile_packing.gd")
const ROOTS := ["reed_cut", "crossed_steel", "crescent_cut", "windstep_cut", "counterdraw", "still_moon", "petal_storm", "moonfall"]

var failures: Array[String] = []
var save_paths: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1280, 800)
	if ROOTS.any(func(id: String): return not ArenaSim.TILES.has(id)):
		_check(false, "All eight Ronin roots must be registered before their integration checks run.")
		_finish()
		return
	_check_catalog()
	_check_damage_metrics()
	_check_kit_catalog()
	_check_seeded_ronin_recruit()
	var game = Arena.instantiate()
	root.add_child(game)
	await _settle()
	game.set_physics_process(false)
	await _check_all_previews(game)
	await _check_reward_forge_save(game)
	game.queue_free()
	await _settle()
	_finish()


func _check_catalog() -> void:
	var run := _fresh("catalog")
	var commons := ClassDecks.common("duelist")
	_check(commons.size() == 20 and commons.all(func(id: String): return commons.count(id) == 1),
		"The sword archetype keeps twenty distinct Duelist Commons.")
	var count := 0
	for id: String in ROOTS:
		_check(id in commons and id in ClassDecks.specialties("duelist"), "%s appears in its owner's deck and specialty drafts." % id)
		for other: String in ClassDecks.DECKS:
			if other != "duelist":
				_check(id not in ClassDecks.common(other), "%s remains exclusive to the Duelist's normal Common deck." % id)
		_check(id in run._class_reward_pool("duelist", 0, []) and id in run._class_shop_deck("duelist"),
			"%s can appear in both rewards and shops." % id)
		var tiers: Array = ArenaSim.FORGE_FAMILIES.get(id, [])
		if not _check(tiers.size() == 5 and tiers.map(func(tier: Array): return tier.size()) == [1, 2, 2, 2, 2],
			"%s uses the shared 1-2-2-2-2 forge structure." % id):
			continue
		for tier in range(tiers.size()):
			var pool := run._class_reward_pool("duelist", tier, [[_tile(id, 0)]])
			for form: String in tiers[tier]:
				count += 1
				_check(form in pool, "Owning %s makes its %s form eligible for rewards." % [id, form])
				if tier < 4:
					_check(TilePacking.next_options(form) == tiers[tier + 1], "Either next-tier path is available from %s." % form)
	_check(count == 72, "Eight sword roots provide all seventy-two Common through Legendary forms.")


func _check_damage_metrics() -> void:
	var uniform := {"damage": 8, "slash_hits": 3, "slash_damage": 8, "width": 3}
	var mixed := {"damage": 11, "slash_hits": 4, "slash_damage": 6, "width": 4}
	_check(CombatIcons.tile_attack_damage(uniform) == 24 and CombatIcons.tile_attack_detail(uniform).contains("3 × 8"),
		"Uniform slash damage reports all three hits rather than one hit.")
	_check(CombatIcons.tile_attack_damage(mixed) == 29 and CombatIcons.tile_attack_detail(mixed).contains("11 + 3 × 6"),
		"Mixed primary and follow-up damage keeps the correct total and breakdown.")
	_check(CombatIcons.tile_corner_stat(mixed).amount == 29 and GameIcons.tile_stats(mixed).contains("29 damage across 4 slashes"),
		"Sequence corners and plain-text previews agree with the full damage breakdown.")
	_check(GameIcons.critical_tooltip("crossed_steel", "duelist").contains("Only the first slash"),
		"Critical help explains that fixed follow-up slashes do not roll for extra critical hits.")
	var ordinary: Dictionary = ArenaSim.TILES.jab
	_check(CombatIcons.tile_attack_damage(ordinary) == ordinary.damage
		and CombatIcons.tile_attack_detail(ordinary) == "Base attack damage: %d" % int(ordinary.damage),
		"Existing single-strike tiles retain their ordinary damage display.")


func _check_kit_catalog() -> void:
	for hero: String in FrontierRun.HEROES:
		var kits := RecruitLoadouts.choices(hero)
		var ids := kits.map(func(kit: Dictionary): return kit.id)
		var expected := ["assault", "support", "specialty", "ronin"] if hero == "duelist" else ["assault", "support", "specialty"]
		if hero == "starshot":
			expected.append("starfall")
		elif hero == "cinder_mage":
			expected.append("firebrand")
		elif hero in ["breaker", "hexwright", "wayfarer", "cantor", "apothecary", "rune_smith"]:
			expected.append({"breaker": "earthshaker", "hexwright": "threadweaver", "wayfarer": "veilrunner",
				"cantor": "resonant", "apothecary": "physician", "rune_smith": "glyphwright"}[hero])
		_check(ids == expected, "%s preserves its stable kit IDs alongside its added archetype choice." % hero)
	var duelist := RecruitLoadouts.choices("duelist")
	_check(duelist[0].tiles == ["jab", "finishing_cut"] and duelist[1].tiles == ["shield_tap", "jab"]
		and duelist[2].tiles == ["pinpoint_lunge", "vanishing_cut"], "All three existing Duelist kit sequences stay intact.")
	_check(duelist[3].tiles == ["reed_cut", "windstep_cut"] and duelist[3].tiles.all(
		func(id: String): return id in ClassDecks.common("duelist")), "The Ronin recruit equips two owned-class sword tiles.")


func _check_seeded_ronin_recruit() -> void:
	var pairs := {}
	var saw_ronin := false
	for seed_value in range(1, 65):
		var run := _fresh("kit-%d" % seed_value)
		if not _start(run, seed_value, "warden"):
			continue
		if not _check(run.finish_combat(true, 100) and run.reward("skip"), "Resolve the opening before testing recruit kits."):
			continue
		var boss_row := FrontierRun.NODES_PER_SEGMENT - 1
		run.data.node = run.data.layers[boss_row - 1][0]
		if not _check(run.choose_node(run.data.layers[boss_row][0].id) and run.finish_combat(true, 100)
			and run.reward("skip"), "Reach the existing first-boss recruit checkpoint."):
			continue
		if run.data.phase == "boss_relic":
			_check(run.choose_boss_relic("skip"), "Resolve the boss relic before recruitment.")
		run.data.offers = ["duelist"]
		if not _check(run.choose_recruit("duelist"), "Choose the Duelist for a seeded two-kit draft."):
			continue
		var kits := run.recruit_loadout_offers()
		var ids := kits.map(func(kit: Dictionary): return kit.id)
		_check(ids.size() == 2 and ids[0] != ids[1], "A fourth kit keeps the ordinary draft at two different choices.")
		var sorted := ids.duplicate()
		sorted.sort()
		pairs[str(sorted)] = true
		if seed_value == 1:
			var legacy := FrontierRun.new()
			if _check(legacy.load_save(run.save_path), "Reload an original pending Duelist kit fixture."):
				legacy.data.recruit_kits = ["assault", "specialty"]
				_check(legacy.save() and legacy.load_save(legacy.save_path)
					and legacy.recruit_loadout_offers().map(func(kit: Dictionary): return kit.id) == ["assault", "specialty"]
					and legacy.choose_recruit_loadout("specialty")
					and legacy.loadout.lanes[1].map(func(item: Dictionary): return item.id) == ["pinpoint_lunge", "vanishing_cut"],
					"Saved original Duelist kit IDs resume and equip the same old sequence.")
				_check(run.save(), "Restore the seeded pending pair after the isolated legacy compatibility check.")
		if "ronin" in ids:
			saw_ronin = true
			_check(run.load_save(run.save_path) and run.recruit_loadout_offers() == kits,
				"A pending Ronin kit pair resumes in its original order.")
			_check(run.choose_recruit_loadout("ronin") and run.data.heroes[1].id == "duelist"
				and run.loadout.lanes[1].map(func(item: Dictionary): return item.id) == ["reed_cut", "windstep_cut"],
				"The Ronin kit equips its ordered sword sequence on the recruited Duelist.")
		elif seed_value == 1:
			_check(run.choose_recruit_loadout(ids[0]), "A pending original kit still resolves unchanged.")
	_check(saw_ronin and pairs.size() == 6, "All six legal pairs from four Duelist kits occur across sixty-four deterministic seeds.")


func _check_all_previews(game: Control) -> void:
	for root_id: String in ROOTS:
		for tier: Array in ArenaSim.FORGE_FAMILIES[root_id]:
			for id: String in tier:
				var spec: Dictionary = ArenaSim.TILES[id]
				_check(GameIcons.icon(GameIcons.tile(id, spec)) != null, "%s has imported sword artwork." % id)
				var expected := int(spec.damage) + maxi(0, int(spec.get("slash_hits", 1)) - 1) * int(spec.get("slash_damage", 0))
				var stats := CombatIcons.tile_stats(spec, 14)
				var attack := stats.get_node_or_null("AttackStat") as HBoxContainer
				_check(attack != null and (attack.get_child(1) as Label).text == str(expected),
					"%s's choice stats include every slash." % id)
				stats.free()
				var preview: Control = game.frontier_screen.tile_hover_card(id, "duelist", "")
				root.add_child(preview)
				var detail := preview.find_child("ChoiceDetails", true, false) as RichTextLabel
				_check(detail != null and detail.fit_content and not detail.scroll_active and detail.get_parsed_text() == spec.description,
					"%s uses the shared full-text ability preview without internal scrolling." % id)
				var owner := preview.find_child("TileHeroBadge", true, false) as Control
				_check(owner != null and owner.get_meta("hero_class", "") == "duelist", "%s's preview identifies the Duelist owner." % id)
				var preview_attack := preview.find_child("AttackStat", true, false) as HBoxContainer
				_check(preview_attack != null and (preview_attack.get_child(1) as Label).text == str(expected),
					"%s's hover and choice report the same total damage." % id)
				preview.free()


func _check_reward_forge_save(game: Control) -> void:
	var run: FrontierRun = game.run
	var path := _path("reward")
	run.load_save(path)
	if not _start(run, 72, "duelist"):
		return
	_check(run.finish_combat(true, 100), "Begin a real post-combat Duelist reward phase.")
	run.loadout.lanes[0] = [_tile("reed_cut", 0), _tile("reed_cut", int(ArenaSim.TILES.reed_cut.width))]
	run.loadout.storage[0] = [_tile("moonfall", 0)]
	run.data.offers = ["reed_cut", "crossed_steel", "petal_storm"]
	game.run_return()
	await _settle()
	var card := game.frontier_screen.find_child("RewardTile_reed_cut", true, false) as Button
	if not _check(card != null and card.is_visible_in_tree(), "The sword reward is an actual post-combat choice."):
		return
	card.pressed.emit()
	await _settle()
	_check(run.data.has("reward_combine") and game.forge_screen.visible,
		"Clicking the third matching sword reward opens the existing combine screen.")
	var next := TilePacking.next_options("reed_cut")
	game.forge_choose(next[0])
	await _settle()
	_check(run.data.phase == "map" and not run.data.has("reward_combine")
		and _count(run, "reed_cut") == 0 and _count(run, next[0]) == 1 and _count(run, "moonfall") == 1,
		"The reward combines both owned copies once, keeps unrelated stored equipment, and advances.")
	var id: String = next[0]
	for tier in range(2, 5):
		var source := _source(run, id)
		var options := TilePacking.next_options(id)
		var upgrade: String = options[tier % 2]
		run.data.phase = "rest"
		run.data.node = run.data.layers[FrontierRun.NODES_PER_SEGMENT - 2][0]
		_check(run.choose_camp_upgrade(source, upgrade), "%s can advance directly at a rest without duplicate tiles." % id)
		id = upgrade
	_check(ArenaSim.TILES[id].rarity == "legendary" and _count(run, id) == 1,
		"The reward-derived sword reaches Legendary through the shared two-choice progression.")
	var expected := run.loadout.duplicate(true)
	_check(run.save() and run.load_save(path) and run.loadout == expected,
		"New Legendary sword and stored heavy cut resume with exact positions and targeting.")


func _source(run: FrontierRun, id: String) -> Dictionary:
	for lane in range(run.loadout.lanes.size()):
		for item: Dictionary in run.loadout.lanes[lane]:
			if item.id == id:
				return {"id": id, "lane": lane, "start": item.start}
	for row in range(run.loadout.storage.size()):
		for item: Dictionary in run.loadout.storage[row]:
			if item.id == id:
				return {"id": id, "lane": -1, "row": row, "start": item.start}
	return {}


func _count(run: FrontierRun, id: String) -> int:
	var count := 0
	for row: Array in run.loadout.lanes + run.loadout.storage:
		count += row.filter(func(item: Dictionary): return item.id == id).size()
	return count


func _start(run: FrontierRun, seed_value: int, hero: String) -> bool:
	run.profile.medium_unlocked = true
	return _check(run.start_run(seed_value, "medium") and run.choose_preferred_hero(hero)
		and run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter(hero)),
		"Create an ordinary Medium %s opening." % hero)


func _tile(id: String, start: int) -> Dictionary:
	return {"id": id, "start": start, "target": "nearest"}


func _fresh(label: String) -> FrontierRun:
	var run := FrontierRun.new()
	run.load_save(_path(label))
	return run


func _path(label: String) -> String:
	var path := "user://ronin-integration-%s-%d.json" % [label, Time.get_ticks_usec()]
	save_paths.append(path)
	return path


func _settle() -> void:
	await process_frame
	await process_frame


func _check(value: bool, message: String) -> bool:
	if not value:
		failures.append(message)
	return value


func _finish() -> void:
	for path: String in save_paths:
		for suffix: String in ["", ".tmp", ".bak"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Ronin decks, all72 damage previews, four recruit kits, seeded pair saves, reward combines and Legendary rest upgrades passed.")
	quit(0 if failures.is_empty() else 1)
