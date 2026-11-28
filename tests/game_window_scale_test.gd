extends SceneTree

const ArenaScene = preload("res://arena.tscn")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")
const WindowScale = preload("res://scripts/game_window_scale.gd")

var failures: Array[String] = []
var game: Control
var paths: Array[String] = []
var longest: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		and root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP and is_equal_approx(root.content_scale_factor, 1.0),
		"This regression uses the actual project Canvas Items, KEEP aspect, and default scale.")
	_check_opt_outs()
	longest = ArenaSim.TILES.keys()
	longest.sort_custom(func(a: String, b: String): return ArenaSim.TILES[a].description.length() > ArenaSim.TILES[b].description.length())
	longest = longest.slice(0, 3)
	root.size = Vector2i(856, 565)
	if DisplayServer.get_name() == "headless":
		WindowScale.sync(root)
	game = ArenaScene.instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	await _settle()
	_check(root.content_scale_size == Vector2i(856, 565)
		and root.get_stretch_transform().get_scale().is_equal_approx(Vector2.ONE),
		"A native compact launch synchronizes before the arena builds its UI.")
	await _check_title_controls(false)
	var resize_callback := Callable(game, "_sync_window_scale")
	for dimensions: Vector2i in [Vector2i(1280, 800), Vector2i(856, 565), Vector2i(856, 535),
			Vector2i(1600, 600), Vector2i(1920, 1080), Vector2i(573, 377), Vector2i(856, 565)]:
		root.size = dimensions
		# There is no actual native display in headless mode. Exercise the policy
		# with explicit fixture dimensions; the GPU path tests the real callback.
		if DisplayServer.get_name() == "headless":
			WindowScale.sync(root)
		await _settle()
		var expected := Vector2i(mini(root.size.x, 1280), mini(root.size.y, 800))
		var stretch := root.get_stretch_transform().get_scale()
		_check(root.content_scale_size == expected and root.get_visible_rect().size.is_equal_approx(Vector2(expected)),
			"The native %s window uses its expected logical reference %s." % [root.size, expected])
		_check(stretch.x >= 0.999 and stretch.y >= 0.999
			and root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
			and root.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_KEEP
			and is_equal_approx(root.content_scale_factor, 1.0),
			"Production window resizing never shrinks UI below its authored size or changes the player's scaling settings.")
		if root.size == Vector2i(1920, 1080):
			_check(is_equal_approx(stretch.x, 1.35) and is_equal_approx(stretch.y, 1.35),
				"Large windows preserve the existing 1280×800 reference and 1.35× enlargement.")
		var connections := root.get_signal_connection_list("size_changed").filter(func(entry: Dictionary): return entry.callable == resize_callback)
		_check(connections.size() == 1 and not WindowScale.sync(root), "The arena owns one resize callback and repeated synchronization is a no-op.")
		game.run_menu()
		await _settle()
		await _check_title_controls(not game.run.data.is_empty())
		if dimensions == Vector2i(1920, 1080):
			await _check_window_coordinate_input()
		if dimensions.x == 856:
			await _compact_selection_pages()
			await _compact_reward()
	var old_game_id := game.get_instance_id()
	game.queue_free()
	await _settle()
	_check(not root.get_signal_connection_list("size_changed").any(func(entry: Dictionary): return entry.callable.get_object_id() == old_game_id),
		"Freeing the arena removes its window callback.")
	for path: String in paths:
		for suffix: String in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Production Canvas Items scaling preserves readable compact UI and large-window enlargement; three-hero text, menu, storage pitch, stats overlap and real reward input passed.")
	quit(0 if failures.is_empty() else 1)


func _check_opt_outs() -> void:
	var window := Window.new()
	window.size = Vector2i(856, 565)
	window.content_scale_size = WindowScale.REFERENCE_SIZE
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_check(not WindowScale.sync(window) and window.content_scale_size == WindowScale.REFERENCE_SIZE,
		"Disabled-stretch test fixtures remain untouched.")
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_factor = 1.25
	_check(not WindowScale.sync(window) and window.content_scale_factor == 1.25 and window.content_scale_size == WindowScale.REFERENCE_SIZE,
		"An intentional custom UI scale remains untouched.")
	window.content_scale_factor = 1.0
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	_check(not WindowScale.sync(window) and window.content_scale_aspect == Window.CONTENT_SCALE_ASPECT_EXPAND,
		"An intentional alternative aspect policy remains untouched.")
	window.free()


func _fixture() -> FrontierRun:
	var run := FrontierRun.new()
	var path := "user://production-window-layout-%d-%d.json" % [Time.get_ticks_usec(), paths.size()]
	paths.append(path)
	run.load_save(path)
	run.profile.hard_unlocked = true
	_check(run.start_run(42, "hard") and run.choose_hero("warden") and run.choose_relic("pocket_bell")
		and run.choose_starter("shield_tap"), "Create the saved production-window reward fixture.")
	run.data.segment = 3
	run.data.node = run._node("battle", "Window layout", FrontierRun.NODES_PER_SEGMENT * 2, 0)
	for hero: String in ["starshot", "apothecary"]:
		run.data.heroes.append({"id": hero, "hp": 100, "max_hp": 100})
		run.loadout.lanes.append([_tile("shot", 0)])
		run.loadout.defaults.append("nearest")
	run.loadout.storage[0] = [_tile("shot", 0)]
	_check(run.finish_combat(true, [100, 100, 100]), "Save the three-hero victory reward.")
	run.data.reward_lane = 2
	run.data.reward_remaining = []
	game.run = run
	game.campaign = false
	game.state = "setup"
	return run


func _compact_reward() -> void:
	var run := _fixture()
	run.data.offers = longest.duplicate()
	game.run_menu()
	await _settle()
	await _check_title_controls(true)
	var menu: Control = game.frontier_screen.find_child("ExpeditionMenu", true, false)
	await _click(menu.find_child("SaveSlots", true, false))
	_check(menu.find_child("SaveSlot_1", true, false) != null, "The visible compact Save Slots button opens the real slot menu.")
	await _click(menu.find_child("Back", true, false))
	await _check_title_controls(true)
	await _click(menu.find_child("ContinueRun", true, false))
	_check(run.data.phase == "reward" and run.reward_lane() == 2,
		"The visible compact Continue button resumes the saved queued reward for its correct hero.")
	await _settle()
	var viewport := root.get_visible_rect().grow(1)
	var stretch := root.get_stretch_transform().get_scale()
	for id: String in longest:
		var button := game.frontier_screen.find_child("RewardTile_" + id, true, false) as Button
		if not _check(button != null, "The longest text remains an actual selectable reward."):
			continue
		var card := button.get_parent() as Control
		var copy := card.find_child("ChoiceDetails", true, false) as RichTextLabel
		_check(copy.fit_content and not copy.scroll_active and copy.get_parsed_text() == ArenaSim.TILES[id].description
			and copy.get_content_height() <= copy.size.y + 1 and viewport.encloses(card.get_global_rect()),
			"All of %s is visible at native %s with production stretching enabled." % [id, root.size])
		var authored_font := copy.get_theme_font_size("normal_font_size")
		_check(authored_font >= 13 and authored_font * stretch.y >= authored_font - 0.01,
			"Complete ability text retains its authored physical size, including the thirteen-pixel dense-copy minimum.")
	var board := game.lane_stack.get_child(2).get_child(1) as Control
	_check(board.size.y * stretch.y >= 68.99, "The active sequence remains at least sixty-nine physical pixels high.")
	var field: Rect2 = game.arena.get_global_rect()
	await _menu_click(game.combat_meter_toggle)
	_check(game.combat_meter.is_visible_in_tree() and game.arena.get_global_rect().is_equal_approx(field),
		"Combat stats overlap the compact arena without changing its geometry.")
	await _menu_click(game.combat_meter_toggle)
	_check(not game.combat_meter.is_visible_in_tree(), "The same visible menu action closes compact stats.")
	await _click(game.storage_button)
	_check(game.storage_screen.is_visible_in_tree(), "The native compact storage button opens with real mouse input.")
	await _click(game.storage_screen._expand)
	_check(not game.storage_screen._docked
		and is_equal_approx(game.storage_screen._popup_tile_row_size.x / 8.0, board.size.x / ArenaSim.BEATS),
		"Expanded storage preserves the exact active sequence pitch under production scaling.")
	var stored := game.storage_screen.find_child("StoredTile_shot_0_0", true, false) as Control
	var equipped: Control = game.tile_cards[2][0]
	if _check(stored != null, "Expanded storage exposes the owned tile."):
		_check(stored.size.is_equal_approx(equipped.size), "Storage and sequence tiles retain identical physical dimensions.")
	await _click(game.storage_screen._close)
	run.data.offers = ["bash", "shot", "guard"]
	game.run_return()
	await _settle()
	var reward := game.frontier_screen.find_child("RewardTile_bash", true, false) as Button
	var copy := reward.get_parent().find_child("ChoiceDetails", true, false) as Control
	await _click(copy)
	_check(run.data.phase == "map" and run.loadout.lanes[2].any(func(tile: Dictionary): return tile.id == "bash"),
		"A real native compact reward-body click equips the correct hero and advances.")
	run = _fixture()
	run.data.offers = ["bash", "shot", "guard"]
	game.run_return()
	await _settle()
	reward = game.frontier_screen.find_child("RewardTile_bash", true, false) as Button
	copy = reward.get_parent().find_child("ChoiceDetails", true, false) as Control
	board = game.lane_stack.get_child(2).get_child(1) as Control
	var destination := board.global_position + Vector2(board.size.x * 5.5 / ArenaSim.BEATS, 12)
	await _drag(copy.get_global_rect().get_center(), destination)
	_check(run.data.phase == "map" and run.loadout.lanes[2].any(func(tile: Dictionary): return tile.id == "bash" and tile.start == 5),
		"A real native compact reward drag places the tile on its exact span for the correct hero.")
	if DisplayServer.get_name() != "headless":
		run = _fixture()
		run.data.offers = longest.duplicate()
		game.run_return()
		await _settle()
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://production-window-%d-%d.png" % [root.size.x, root.size.y])


func _check_window_coordinate_input() -> void:
	game.run_practice()
	game.set_physics_process(false)
	await _settle()
	var transform := root.get_final_transform()
	_check(transform.origin.x > 0 and transform.get_scale().x > 1,
		"The native-coordinate input fixture includes real enlargement and horizontal letterboxing.")
	var point: Vector2 = transform * game.action_menu.trigger.get_global_rect().get_center()
	for expected: bool in [true, false]:
		for down: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.position = point
			event.global_position = point
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			root.push_input(event, false)
		await _settle()
		_check(game.action_menu.is_open() == expected,
			"Window-coordinate events hit the actual Menu control correctly through KEEP letterboxing.")
	game.run_menu()
	await _settle()


func _compact_selection_pages() -> void:
	var original: FrontierRun = game.run
	for unlocked: bool in [false, true]:
		var run := FrontierRun.new()
		var path := "user://production-selection-%d-%d.json" % [Time.get_ticks_usec(), paths.size()]
		paths.append(path)
		run.load_save(path)
		if unlocked:
			for key: String in run.profile:
				if key.ends_with("_unlocked"):
					run.profile[key] = true
		game.run = run
		game.run_menu()
		await _settle()
		var menu: Control = game.frontier_screen.find_child("ExpeditionMenu", true, false)
		await _click(menu.find_child("NewExpedition", true, false))
		_check(menu._page == "regions", "The compact New Expedition command opens the real region catalog.")
		var viewport := menu.find_child("ExpeditionCardViewport", true, false) as ScrollContainer
		var back := menu.find_child("Back", true, false) as Button
		_check(root.get_visible_rect().encloses(back.get_global_rect()) and viewport.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED,
			"Region navigation stays fixed on screen without horizontal page overflow.")
		for id: String in menu.REGIONS:
			var button := menu.find_child("Region_" + id, true, false) as Button
			await _inspect_selection(viewport, button, [menu.REGIONS[id].description], not run.can_start("easy", id), 104)
		viewport.scroll_vertical = 0
		await _settle()
		await _page_proof("regions", unlocked)
		var brass := menu.find_child("Region_brass", true, false) as Button
		viewport.ensure_control_visible(brass)
		await _settle()
		await _click(brass)
		_check(menu._page == "difficulty", "A visible region selection opens its actual difficulty menu.")
		viewport = menu.find_child("ExpeditionCardViewport", true, false) as ScrollContainer
		back = menu.find_child("Back", true, false) as Button
		var seed := menu.find_child("RunSeed", true, false) as LineEdit
		_check(root.get_visible_rect().encloses(back.get_global_rect()) and root.get_visible_rect().encloses(seed.get_global_rect()),
			"Difficulty Back and seed entry stay fixed inside the compact viewport.")
		for id: String in menu.DIFFICULTIES:
			var button := menu.find_child("Difficulty_" + id, true, false) as Button
			await _inspect_selection(viewport, button, [menu.DIFFICULTIES[id].recruit], not run.can_start(id, "brass"), 86)
		viewport.scroll_vertical = 0
		await _settle()
		for id: String in menu.DIFFICULTIES:
			var start := menu.find_child("Difficulty_" + id, true, false) as Button
			_check(viewport.get_global_rect().grow(1).encloses(start.get_global_rect()),
				"Compact difficulty commands fit immediately without an extra scroll.")
		await _page_proof("difficulty", unlocked)
		_check(menu.get_signal_connection_list("resized").size() == 1, "Selection page transitions retain one live responsive callback.")
		if unlocked:
			var start := menu.find_child("Difficulty_hard", true, false) as Button
			viewport.ensure_control_visible(start)
			await _settle()
			await _click(start)
			_check(run.data.phase == "hero" and run.data.difficulty == "hard", "A real compact difficulty click begins a fresh Hard expedition.")
			var heroes: Array = game.frontier_screen.find_children("ChooseHero_*", "Button", true, false)
			for choice: Button in heroes:
				_check(choice.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(choice.get_global_rect()),
					"Every opening class choice remains reachable after compact expedition selection.")
			if not heroes.is_empty():
				await _click(heroes[0])
				_check(run.data.phase == "relic", "A real compact hero choice advances to starter relics.")
				var relics: Array = game.frontier_screen.find_children("StarterRelic_*", "Button", true, false)
				for choice: Button in relics:
					_check(choice.is_visible_in_tree() and root.get_visible_rect().grow(1).encloses(choice.get_global_rect()),
						"Every opening relic choice remains reachable after compact class selection.")
				if not relics.is_empty():
					await _click(relics[0])
					_check(run.data.phase == "starter", "A real compact relic choice advances to the opening tile draft.")
					for surface: Control in game.frontier_screen.find_children("TileChoice_*", "PanelContainer", true, false):
						_check(root.get_visible_rect().grow(1).encloses(surface.get_global_rect()), "Every opening tile card remains reachable in the compact viewport.")
	game.run = original
	game.run_menu()
	await _settle()


func _inspect_selection(viewport: ScrollContainer, button: Button, descriptions: Array, locked: bool, lock_size: int) -> void:
	if not _check(button != null and button.disabled == locked, "Selection buttons preserve their real progression lock state."):
		return
	var surface := button.get_parent() as Control
	while surface != null and not surface is PanelContainer:
		surface = surface.get_parent() as Control
	if not _check(surface != null, "Selection controls retain their whole illustrated cards."):
		return
	for description: String in descriptions:
		var matches := surface.find_children("*", "Label", true, false).filter(func(label: Label): return label.text == description)
		if _check(matches.size() == 1, "Every region/difficulty card retains its complete description."):
			var label := matches[0] as Label
			viewport.ensure_control_visible(label)
			await _settle()
			_check(viewport.get_global_rect().grow(1).encloses(label.get_global_rect()) and label.get_visible_line_count() >= label.get_line_count(),
				"The complete selection description is reachable without a text scroller.")
	if locked:
		var badge := surface.find_child("LockBadge", true, false) as Control
		if _check(badge != null and minf(badge.size.x, badge.size.y) >= lock_size, "Locked selections keep their large, unclipped lock artwork."):
			viewport.ensure_control_visible(badge)
			await _settle()
			_check(viewport.get_global_rect().grow(1).encloses(badge.get_global_rect()), "The whole locked-selection artwork remains reachable in its catalog.")
	viewport.ensure_control_visible(button)
	await _settle()
	_check(button.is_visible_in_tree() and viewport.get_global_rect().grow(1).encloses(button.get_global_rect())
		and root.get_visible_rect().grow(1).encloses(button.get_global_rect()),
		"Each real selection command can be brought fully into the compact catalog viewport.")


func _page_proof(page: String, unlocked: bool) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://production-%s-%d-%d-%s.png" % [page, root.size.x, root.size.y, "unlocked" if unlocked else "locked"])


func _check_title_controls(resumable: bool) -> void:
	var menu: Control = game.frontier_screen.find_child("ExpeditionMenu", true, false)
	var commands: Array[String] = ["NewExpedition", "AetherChart", "ArenaPractice", "Quit", "SaveSlots"]
	if resumable:
		commands.push_front("ContinueRun")
	var viewport := root.get_visible_rect().grow(1)
	for id: String in commands:
		var button := menu.find_child(id, true, false) as Button
		_check(button != null and button.is_visible_in_tree() and not button.disabled and viewport.encloses(button.get_global_rect()),
			"The actual compact title keeps %s visible and clickable at native %s." % [id, root.size])
	var wordmark := menu.find_child("TitleWordmark", true, false) as Label
	var compact := menu.size.y < 700 or menu.size.x < 900
	_check(wordmark != null and (not "\n" in wordmark.text if compact else "\n" in wordmark.text),
		"Only compact title layouts use the single-line wordmark.")
	var hint := menu.find_child("NewExpeditionHint", true, false) as Control
	_check(hint != null and hint.visible == (not compact), "Compact title layouts hide the redundant new-run explanation.")
	var actions := menu.find_child("TitleActionsViewport", true, false) as ScrollContainer
	_check(actions != null and not actions.get_v_scroll_bar().visible,
		"All normal title commands fit without requiring a utility-list scroll at supported sizes.")
	_check(menu.get_signal_connection_list("resized").size() == 1,
		"Rebuilding the title leaves exactly one responsive layout callback.")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://production-title-%d-%d-%s.png" % [root.size.x, root.size.y, "resume" if resumable else "fresh"])


func _menu_click(button: Button) -> void:
	await _click(game.action_menu.trigger)
	_check(game.action_menu.is_open() and root.get_visible_rect().grow(1).encloses(game.action_menu.panel.get_global_rect()),
		"The actual top-right menu opens entirely inside the compact logical viewport.")
	await _click(button)


func _click(control: Control) -> void:
	if not _check(control != null and control.is_visible_in_tree(), "A real input target must be visible."):
		return
	if control is BaseButton and not _check(not control.disabled, "A real button target must be enabled."):
		return
	for down: bool in [true, false]:
		_button(control.get_global_rect().get_center(), down)
	await _settle()


func _drag(from: Vector2, to: Vector2) -> void:
	_motion(from, from, false)
	_button(from, true)
	_motion(from, from + Vector2(20, 12), true)
	await _settle()
	_check(root.gui_is_dragging(), "Dragging the actual reward body starts a tile drag.")
	_motion(from + Vector2(20, 12), to, true)
	_button(to, false)
	await _settle()


func _button(at: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.position = at
	event.global_position = at
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = down
	root.push_input(event, true)


func _motion(from: Vector2, to: Vector2, down: bool) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	event.relative = to - from
	if down:
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(event, true)


func _settle() -> void:
	for frame in range(8):
		await process_frame


func _tile(id: String, start: int) -> Dictionary:
	return {"id": id, "start": start, "target": ArenaSim.TILES[id].targets[0]}


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures.append(message)
	return condition
