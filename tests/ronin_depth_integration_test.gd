extends SceneTree

const Arena = preload("res://arena.tscn")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const ClassMasteries = preload("res://scripts/class_masteries.gd")
const ClassRelics = preload("res://scripts/class_relics.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")
const GameIcons = preload("res://scripts/game_icons.gd")
const RELICS := ["flurry_spindle", "broad_edge", "windthread_spool", "riposte_charm"]
const MASTERIES := ["opening_feint", "final_flourish", "flowing_steel", "measured_draw"]

var failures: Array[String] = []
var save_paths: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_check_relic_catalog()
	_check_seeded_relic_acquisition()
	_check_mastery_progression()
	var game = Arena.instantiate()
	root.add_child(game)
	await _settle()
	game.set_physics_process(false)
	for viewport: Vector2i in [Vector2i(1280, 800), Vector2i(856, 565), Vector2i(856, 535)]:
		root.size = viewport
		await _check_mastery_screen(game)
	await _check_recruit_mastery(game)
	await _check_relic_cards(game)
	await _check_elite_battle_cards(game)
	game.queue_free()
	await _settle()
	for path: String in save_paths:
		for suffix: String in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Four shared sword-support relics, natural elite acquisition, persistent optional masteries and compact four-choice mastery/relic presentation passed.")
	quit(0 if failures.is_empty() else 1)


func _fresh(label: String, hero := "duelist", seed_value := 1) -> FrontierRun:
	var run := FrontierRun.new()
	var path := "user://ronin-depth-%s-%d-%d.json" % [label, Time.get_ticks_usec(), save_paths.size()]
	save_paths.append(path)
	run.load_save(path)
	_check(run.start_run(seed_value), "Start the %s fixture." % label)
	run.data.offers = [hero]
	_check(run.choose_hero(hero), "Choose the %s fixture hero." % hero)
	return run


func _prepare_fight(run: FrontierRun) -> bool:
	return run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter(run.data.hero))


func _check_relic_catalog() -> void:
	var art_paths := {}
	for id: String in RELICS:
		_check(FrontierRun.RELICS.has(id) and id in FrontierRun.ELITE_RELICS,
			"%s has a public definition and joins normal elite stock." % id)
		_check(ClassRelics.owner(id).is_empty(), "%s works across classes." % id)
		var texture := GameIcons.icon(GameIcons.relic(id))
		_check(texture != null and not art_paths.has(texture.resource_path if texture != null else ""),
			"%s has distinct imported HUD art." % id)
		if texture != null:
			art_paths[texture.resource_path] = true
		_check(GameIcons.relic_art(id) != null, "%s has visible draft portrait art." % id)
		var portrait := GameIcons.relic_art(id)
		if portrait != null:
			_check(not portrait is AtlasTexture and portrait.resource_path == "res://assets/relics/%s.png" % id.replace("_", "-"),
				"%s uses its own painted portrait." % id)
			var pixels := portrait.get_image()
			_check(pixels != null and pixels.detect_alpha() != Image.ALPHA_NONE and pixels.get_used_rect().has_area(),
				"%s's imported portrait contains visible pixels and transparent surroundings." % id)
	for hero: String in ["warden", "hexwright", "starshot", "duelist"]:
		var run := _fresh("catalog-" + hero, hero)
		_check(_prepare_fight(run), "Prepare %s's relic pool." % hero)
		for id: String in RELICS:
			_check(id in run._available_elite_relics(), "%s can be drafted by %s." % [id, hero])
			_check(id not in run._available_relics(), "%s preserves the first-elite shop unlock." % id)
			_check(run._elite_relic_offer(id).companion.is_empty(), "%s does not prescribe a companion tile." % id)
		run.data.elite_relic_drafted = true
		for id: String in RELICS:
			_check(id in run._available_relics(), "%s joins later shop/event stock for %s." % [id, hero])
			run.data.relics.append(id)
			_check(id not in run._available_relics() and id not in run._available_elite_relics(),
				"Held %s is removed from both normal relic pools." % id)


func _check_seeded_relic_acquisition() -> void:
	var acquired := {}
	for seed_value in range(1, 129):
		var run := _fresh("elite", "duelist", seed_value)
		if not _check(_prepare_fight(run), "Prepare the seeded elite fixture."):
			return
		var elites: Array = []
		for layer: Array in run.data.layers:
			for node: Dictionary in layer:
				if node.type == "elite":
					elites.append(node)
		if not _check(not elites.is_empty(), "The seeded route includes an elite."):
			return
		run.data.node = elites.front()
		run.data.phase = "combat"
		if not _check(run.finish_combat(true, 90), "Resolve an actual elite reward state."):
			return
		var offers := run.elite_relic_offers()
		_check(offers.size() == 3, "Expanded elite pools still draft three choices.")
		var candidate := ""
		for offer: Dictionary in offers:
			if offer.id in RELICS and not acquired.has(offer.id):
				candidate = offer.id
				break
		if candidate.is_empty():
			continue
		var prior_tiles: Array = run.data.offers.duplicate()
		_check(run.choose_elite_relic(candidate) and run.data.offers == prior_tiles,
			"Choosing %s preserves the independent tile reward." % candidate)
		var loaded := FrontierRun.new()
		_check(loaded.load_save(run.save_path) and candidate in loaded.data.relics
			and not loaded.choose_elite_relic(candidate), "%s persists without duplicate collection." % candidate)
		_check(candidate in loaded._encounter_for(loaded.data.node, int(loaded.data.segment)).relics,
			"%s reaches the combat encounter payload." % candidate)
		acquired[candidate] = true
		if acquired.size() == RELICS.size():
			break
	_check(acquired.size() == RELICS.size(), "Every new relic is naturally reachable across seeded elite drafts.")


func _check_mastery_progression() -> void:
	var run := _fresh("unearned")
	_check(run.mastery_offers().is_empty() and not run.choose_mastery("flowing_steel")
		and not run.choose_mastery("measured_draw"), "Fresh progression cannot equip an unearned sword mastery.")
	run.profile.mastered_classes.append("duelist")
	var ids := run.mastery_offers().map(func(option: Dictionary): return option.id)
	_check(ids == MASTERIES, "The two original Duelist masteries remain beside both new options.")
	for id: String in MASTERIES:
		_check(run.choose_mastery(id) and run.selected_mastery() == id, "Choose %s without combining mastery bonuses." % id)
		var loaded := FrontierRun.new()
		_check(loaded.load_save(run.save_path) and loaded.selected_mastery() == id,
			"The saved %s selection survives restart." % id)
	_check(run.choose_mastery("") and run.selected_mastery().is_empty(), "Masteries remain optional and removable before deployment.")
	_check(not run.choose_mastery("brace_and_strike"), "An unrelated class mastery cannot enter the Duelist's save.")
	for hero: String in FrontierRun.HEROES:
		_check(ClassMasteries.options(hero).size() == (4 if hero in ["duelist", "starshot", "cinder_mage", "breaker", "hexwright", "wayfarer", "cantor", "apothecary", "rune_smith"] else 2),
			"%s keeps its intended mastery choice count." % hero)


func _check_mastery_screen(game: Control) -> void:
	var run := _fresh("layout")
	run.profile.mastered_classes.append("duelist")
	game.run = run
	game.campaign = false
	game.frontier_screen.render(run, "masteries")
	await _settle()
	var grid := game.frontier_screen.find_child("MasteryGrid", true, false) as GridContainer
	if not _check(grid != null and grid.columns == 2 and grid.get_child_count() == 4,
		"Four mastery choices use two readable columns."):
		return
	var viewport := root.get_visible_rect().grow(1)
	for id: String in MASTERIES:
		var action := game.frontier_screen.find_child("MasteryOption_" + id, true, false) as Button
		if not _check(action != null and action.is_visible_in_tree(), "%s stays visibly selectable." % id):
			continue
		var card := game.frontier_screen.find_child("MasteryCard_" + id, true, false) as Control
		var details := card.find_child("MasteryDetails", true, false) as RichTextLabel
		_check(viewport.encloses(card.get_global_rect()) and viewport.encloses(action.get_global_rect()),
			"%s fits the %s viewport without hidden actions." % [id, str(root.size)])
		_check(details != null and details.fit_content and not details.scroll_active
			and details.size.y + 1 >= details.get_content_height(), "%s shows its complete effect without internal scrolling." % id)
		for other: String in MASTERIES:
			if id >= other:
				continue
			var other_card := game.frontier_screen.find_child("MasteryCard_" + other, true, false) as Control
			_check(not card.get_global_rect().intersects(other_card.get_global_rect()), "Mastery choices do not overlap.")
	await _capture("masteries-%dx%d" % [root.size.x, root.size.y])
	var button := game.frontier_screen.find_child("MasteryOption_measured_draw", true, false) as Button
	if button != null:
		button.pressed.emit()
		await _settle()
		_check(run.selected_mastery() == "measured_draw", "The visible fourth mastery button equips its real saved option.")


func _check_recruit_mastery(game: Control) -> void:
	var run := _fresh("recruit", "warden")
	_check(_prepare_fight(run), "Prepare a lead for the recruit mastery fixture.")
	run.profile.mastered_classes.append("duelist")
	run.data.phase = "recruit_starter"
	run.data.pending_recruit = "duelist"
	run.data.recruit_loadouts = true
	run.data.recruit_kits = ["support", "ronin"]
	game.run = run
	game.campaign = false
	game.frontier_screen.render(run, "masteries")
	await _settle()
	_check(run.mastery_offers().size() == 4 and run.choose_mastery("flowing_steel"), "A mastered Duelist recruit can select Flowing Steel.")
	var loaded := FrontierRun.new()
	_check(loaded.load_save(run.save_path) and loaded.selected_mastery() == "flowing_steel"
		and loaded.recruit_loadout_offers().map(func(offer: Dictionary): return offer.id) == ["support", "ronin"],
		"The pending mastery preserves both saved recruit kit IDs.")
	_check(loaded.choose_recruit_loadout("ronin") and loaded.data.heroes.back().mastery == "flowing_steel"
		and loaded._encounter_for(loaded.data.node, int(loaded.data.segment)).heroes.back().mastery == "flowing_steel",
		"Choosing Ronin carries its one mastery into the party encounter.")


func _check_relic_cards(game: Control) -> void:
	var pages := [RELICS.slice(0, 3), [RELICS[3], RELICS[0], RELICS[2]]]
	for viewport_size: Vector2i in [Vector2i(1280, 800), Vector2i(856, 535)]:
		root.size = viewport_size
		for page in range(pages.size()):
			var run := _fresh("relic-cards")
			run.data.offers = pages[page].duplicate()
			run.data.build_relic_offers = pages[page].duplicate()
			game.run = run
			game.campaign = false
			game.frontier_screen.render(run)
			await _settle()
			var portraits: Array[Node] = game.frontier_screen.find_children("RelicPortrait", "TextureRect", true, false)
			_check(portraits.size() == 3, "New relics retain the distinct portrait draft presentation.")
			for portrait: TextureRect in portraits:
				_check(portrait.texture != null and portrait.material == null,
					"Standalone relic art displays directly without the atlas background-removal shader.")
			for id: String in pages[page]:
				var button := game.frontier_screen.find_child("StarterRelic_" + id, true, false) as Button
				_check(button != null and root.get_visible_rect().grow(1).encloses(button.get_global_rect()),
					"%s has a visible relic claim action at %s." % [id, str(root.size)])
				var card := game.frontier_screen.find_child("RelicChoice_" + id, true, false) as Control
				var details := card.find_child("ChoiceDetails", true, false) as RichTextLabel
				_check(details != null and details.fit_content and not details.scroll_active
					and details.size.y + 1 >= details.get_content_height(), "The full %s description stays visible." % id)
			await _capture("relics-%d-%dx%d" % [page + 1, root.size.x, root.size.y])


func _capture(label: String) -> void:
	if "--capture" not in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless":
		return
	await create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	var path := "user://ronin-depth-%s.png" % label
	_check(root.get_texture().get_image().save_png(path) == OK, "Save the %s GPU review artifact." % label)
	print("GPU review: ", ProjectSettings.globalize_path(path))


func _check_elite_battle_cards(game: Control) -> void:
	for party_size in [1, 3]:
		root.size = Vector2i(856, 535)
		var run := _fresh("elite-layout")
		_check(_prepare_fight(run), "Prepare the real battle relic overlay.")
		for index in range(1, party_size):
			var id: String = ["duelist", "warden", "hexwright"][index]
			run.data.heroes.append({"id": id, "hp": 100, "max_hp": 100})
			run.loadout.lanes.append([{"id": ClassDecks.starter(id), "start": 0, "target": "nearest"}])
			run.loadout.defaults.append("nearest")
		_check(run.finish_combat(true, run.data.heroes.map(func(hero: Dictionary): return hero.hp)), "Open a reward on the real battlefield.")
		run.data.elite_relic_offers = RELICS.slice(0, 3).map(func(id: String): return {"id": id, "role": "", "companion": ""})
		game.run = run
		game.campaign = false
		game.run_return()
		await _settle()
		for id: String in RELICS.slice(0, 3):
			var button := game.frontier_screen.find_child("EliteRelic_" + id, true, false) as Button
			_check(button != null and button.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(button.get_global_rect()),
				"%s stays selectable over the %d-hero battlefield." % [id, party_size])
			var card := game.frontier_screen.find_child("RelicChoice_" + id, true, false) as Control
			var details := card.find_child("ChoiceDetails", true, false) as RichTextLabel
			_check(details != null and details.fit_content and not details.scroll_active
				and details.size.y + 1 >= details.get_content_height(), "The %d-hero elite overlay shows the full %s description." % [party_size, id])
		await _capture("elite-overlay-%d-856x535" % party_size)


func _settle() -> void:
	await process_frame
	await process_frame
	await process_frame


func _check(value: bool, message: String) -> bool:
	if not value:
		failures.append(message)
	return value
