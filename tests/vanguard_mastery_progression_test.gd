extends SceneTree

const Arena = preload("res://arena.tscn")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const ClassMasteries = preload("res://scripts/class_masteries.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")
const GameIcons = preload("res://scripts/game_icons.gd")
const OLD := {
	"warden": ["brace_and_strike", "shield_escort"],
	"bulwark": ["hold_the_line", "spearhead"],
	"lancer": ["running_start", "point_guard"],
}
const ADDED := {
	"warden": ["counterweight", "shieldcast"],
	"bulwark": ["shelter_reprisal", "wardline"],
	"lancer": ["farpoint", "escort_pennant"],
}
const VIEWPORTS := [Vector2i(1280, 800), Vector2i(856, 565), Vector2i(856, 535)]

var failures: Array[String] = []
var saves: Array[String] = []
var captures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_check_catalog()
	for hero: String in ADDED:
		_check_victory_unlock(hero)
		_check_saved_choices(hero)
		for id: String in ADDED[hero]:
			_check_recruit_choice(hero, id)
	var game = Arena.instantiate()
	root.add_child(game)
	await _settle()
	game.set_physics_process(false)
	for viewport: Vector2i in VIEWPORTS:
		root.size = viewport
		for hero: String in ADDED:
			await _check_mastery_picker(game, hero)
	game.queue_free()
	await _settle()
	for path: String in saves:
		for suffix: String in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	var report := {"passed": failures.is_empty(), "classes": 12, "masteries_per_class": 4,
		"new_ids": ADDED, "viewports": VIEWPORTS.map(func(value: Vector2i): return str(value)),
		"captures": captures, "failures": failures,
		"method": "Isolated progression fixtures and real rendered Control input; not a live run or balance claim."}
	var file := FileAccess.open("user://vanguard-mastery-progression.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "\t"))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("All twelve classes have four masteries; six new choices retain earned unlocks, old IDs, saved one-active selections, pending recruit kits and full-text compact UI input.")
	quit(0 if failures.is_empty() else 1)


func _check_catalog() -> void:
	var seen_ids := {}
	var new_icons := {}
	for hero: String in FrontierRun.HEROES:
		var choices: Array = ClassMasteries.options(hero)
		_check(choices.size() == 4, hero + " has four optional mastery choices.")
		for option: Dictionary in choices:
			_check(not seen_ids.has(option.id), option.id + " has one owning class.")
			seen_ids[option.id] = hero
			_check(ClassMasteries.info(option.id) == option and ClassMasteries.for_class(hero, option.id) == option,
				option.id + " resolves through both public lookup APIs.")
	for hero: String in ADDED:
		var choices: Array = ClassMasteries.options(hero)
		_check(choices.map(func(option: Dictionary): return option.id) == OLD[hero] + ADDED[hero],
			hero + " preserves its two original IDs and ordering before the two new choices.")
		for id: String in ADDED[hero]:
			var option: Dictionary = ClassMasteries.for_class(hero, id)
			if not _check(not option.is_empty(), id + " is a real mastery definition."):
				continue
			_check(not str(option.get("description", "")).is_empty(), id + " has complete rules.")
			var texture: Texture2D = GameIcons.icon(str(option.get("icon", "")))
			if _check(texture != null, id + " has imported HUD artwork."):
				_check(not new_icons.has(texture.resource_path), id + " has distinct artwork.")
				new_icons[texture.resource_path] = true
	_check(seen_ids.size() == 48 and new_icons.size() == 6, "Forty-eight choices include six distinct new mastery icons.")


func _check_victory_unlock(hero: String) -> void:
	var defeated := _fresh(hero, "unearned-defeat")
	_check(defeated.mastery_offers().is_empty(), hero + " cannot see unearned mastery choices.")
	for id: String in ADDED[hero]:
		_check(not defeated.choose_mastery(id), id + " remains locked before the class wins an expedition.")
	_check(_deploy(defeated) and defeated.finish_combat(false, 0), "Resolve an isolated defeat for " + hero)
	_check(hero not in defeated.profile.mastered_classes, "A defeat does not earn " + hero + " masteries.")
	var winner := _fresh(hero, "earned-victory")
	_check(_deploy(winner), "Deploy the isolated " + hero + " victory fixture.")
	# This checks the progression boundary with the real final-boss resolver;
	# combat simulation and human playtest outcomes are verified separately.
	winner.data.node = winner.data.layers.back()[0]
	winner.data.phase = "combat"
	_check(winner.finish_combat(true, 90) and winner.data.result == "victory"
		and winner.profile.mastered_classes == [hero] and winner.data.new_masteries == [hero],
		"The existing final-boss victory earns all " + hero + " choices together.")
	var loaded := FrontierRun.new()
	_check(loaded.load_save(winner.save_path) and hero in loaded.profile.mastered_classes,
		"The existing class-level " + hero + " victory unlock persists.")
	var marks := int(loaded.profile.marks)
	_check(loaded.abandon_run() and loaded.start_run(5), "Start another expedition with earned mastery.")
	loaded.data.offers = [hero]
	_check(loaded.choose_hero(hero) and loaded.mastery_offers().size() == 4,
		"The next " + hero + " draft offers all four choices without a new purchase.")
	for id: String in ADDED[hero]:
		_check(loaded.choose_mastery(id) and int(loaded.profile.marks) == marks,
			id + " uses the earned class unlock without another currency cost.")


func _check_saved_choices(hero: String) -> void:
	var run := _fresh(hero, "saved-choices")
	run.profile.mastered_classes = [hero]
	var offers: Array = run.data.offers.duplicate()
	var original_profile: Dictionary = run.profile.duplicate(true)
	for id: String in OLD[hero] + ADDED[hero]:
		_check(run.choose_mastery(id) and run.selected_mastery() == id,
			id + " replaces the single active selection.")
		var loaded := FrontierRun.new()
		_check(loaded.load_save(run.save_path) and loaded.selected_mastery() == id
			and loaded.data.heroes[0].mastery is String and loaded.data.offers == offers
			and loaded.profile == original_profile,
			id + " survives restart without changing relic offers, profile or an old selection ID.")
		run = loaded
	var before: Dictionary = run.data.duplicate(true)
	var unrelated: String = ADDED["lancer" if hero != "lancer" else "warden"][0]
	_check(not run.choose_mastery(unrelated) and run.data == before,
		"A different class's mastery cannot alter " + hero + " draft.")
	_check(run.choose_mastery("") and run.selected_mastery().is_empty(), "Mastery stays optional for " + hero)
	var selected: String = ADDED[hero][1]
	_check(run.choose_mastery(selected) and _deploy(run), "Deploy one new " + hero + " mastery.")
	_check(run.encounter().heroes[0].mastery == selected, "The encounter retains only " + selected)
	before = run.data.duplicate(true)
	_check(run.mastery_offers().is_empty() and not run.choose_mastery(ADDED[hero][0]) and run.data == before,
		"An active fight cannot replace the selected " + hero + " mastery.")
	var saved_fight := FrontierRun.new()
	_check(saved_fight.load_save(run.save_path) and saved_fight.encounter().heroes[0].mastery == selected,
		"The deployed " + hero + " selection persists with its saved fight.")


func _check_recruit_choice(hero: String, id: String) -> void:
	var run := _fresh("duelist", "recruit-" + id)
	run.profile.mastered_classes = ["duelist", hero]
	_check(run.choose_mastery("final_flourish") and _deploy(run)
		and run.finish_combat(true, 100) and run.reward("skip"), "Prepare the isolated recruitment boundary.")
	var lead: Dictionary = run.data.heroes[0].duplicate(true)
	run.data.phase = "recruit"
	run.data.offers = [hero]
	_check(run.choose_recruit(hero), "Open the existing " + hero + " recruit draft.")
	var kits: Array = run.recruit_loadout_offers().duplicate(true)
	_check(kits.size() == 2 and run.choose_mastery(id) and run.selected_mastery() == id,
		"The pending recruit can select " + id)
	var loaded := FrontierRun.new()
	if not _check(loaded.load_save(run.save_path) and loaded.selected_mastery() == id
		and loaded.recruit_loadout_offers() == kits and loaded.data.heroes[0] == lead,
		"Saved " + id + " preserves both existing recruit kit IDs/order and the lead mastery."):
		return
	if not _check(loaded.choose_recruit_loadout(kits[0].id), "Equip the actual saved recruit kit for " + id):
		return
	_check(loaded.data.heroes.back().id == hero and loaded.data.heroes.back().mastery == id
		and loaded.data.heroes[0] == lead and not loaded.data.has("pending_recruit_mastery")
		and loaded._encounter_for(loaded.data.node, int(loaded.data.segment)).heroes.back().mastery == id,
		"The recruited hero carries one " + id + " choice into its own encounter lane.")
	_check(loaded.load_save(run.save_path) and loaded.data.heroes.back().mastery == id,
		"The completed " + id + " recruit remains selected after restart.")


func _check_mastery_picker(game: Control, hero: String) -> void:
	var run := _fresh(hero, "picker")
	run.profile.mastered_classes = [hero]
	game.run = run
	game.campaign = false
	game.frontier_screen.render(run, "masteries")
	await _settle()
	var grid := game.frontier_screen.find_child("MasteryGrid", true, false) as GridContainer
	if not _check(grid != null and grid.columns == 2 and grid.get_child_count() == 4,
		hero + " reuses the existing two-column four-choice mastery picker."):
		return
	var viewport := root.get_visible_rect().grow(1)
	var areas: Array[Rect2] = []
	for option: Dictionary in run.mastery_offers():
		var card := game.frontier_screen.find_child("MasteryCard_" + option.id, true, false) as Control
		var button := game.frontier_screen.find_child("MasteryOption_" + option.id, true, false) as Button
		if not _check(card != null and button != null and button.is_visible_in_tree() and not button.disabled,
			option.id + " has a visible enabled selection button."):
			continue
		var details := card.find_child("MasteryDetails", true, false) as RichTextLabel
		_check(viewport.encloses(card.get_global_rect()) and viewport.encloses(button.get_global_rect()),
			"%s card and action fit at %s." % [option.id, str(root.size)])
		_check(details != null and details.fit_content and not details.scroll_active
			and details.get_parsed_text() == option.description
			and details.get_theme_font_size("normal_font_size") >= 13
			and details.size.y + 1 >= details.get_content_height(),
			option.id + " retains its complete readable rule without internal scrolling.")
		for area: Rect2 in areas:
			_check(not card.get_global_rect().intersects(area), option.id + " does not overlap another mastery card.")
		areas.append(card.get_global_rect())
	await _capture("%s-%dx%d" % [hero, root.size.x, root.size.y])
	for id: String in ADDED[hero]:
		game.frontier_screen.render(run, "masteries")
		await _settle()
		var button := game.frontier_screen.find_child("MasteryOption_" + id, true, false) as Button
		if not _check(button != null and button.is_visible_in_tree(), id + " can be selected by real control input."):
			continue
		_click(button.get_global_rect().get_center())
		await _settle()
		_check(run.selected_mastery() == id and run.data.heroes[0].mastery == id,
			"Actual pointer input equips only " + id)
		var loaded := FrontierRun.new()
		_check(loaded.load_save(run.save_path) and loaded.selected_mastery() == id,
			"The visible " + id + " button writes the selection to the normal save.")


func _fresh(hero: String, label: String) -> FrontierRun:
	var run := FrontierRun.new()
	var path := "user://vanguard-mastery-%s-%d-%d.json" % [label, Time.get_ticks_usec(), saves.size()]
	saves.append(path)
	run.load_save(path)
	_check(run.start_run(5), "Start the isolated " + label + " progression fixture.")
	run.data.offers = [hero]
	_check(run.choose_hero(hero), "Choose the " + hero + " fixture hero.")
	return run


func _deploy(run: FrontierRun) -> bool:
	return run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter(run.data.hero))


func _settle() -> void:
	for frame in range(4):
		await process_frame


func _capture(label: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var path := "user://vanguard-masteries-%s.png" % label
	_check(root.get_texture().get_image().save_png(path) == OK, "Capture " + label + " mastery layout.")
	captures.append(ProjectSettings.globalize_path(path))


func _click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = point
		root.push_input(click, true)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures.append(message)
	return condition
