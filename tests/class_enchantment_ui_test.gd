extends SceneTree

const Arena := preload("res://arena.tscn")
const Run := preload("res://scripts/frontier_run.gd")
const Enchantments := preload("res://scripts/tile_enchantments.gd")
const ClassDecks := preload("res://scripts/class_decks.gd")

var failures: Array[String] = []
var path := "user://class-enchantment-ui-%d.json" % Time.get_ticks_usec()
var game: Control
var model: Run
var screen: Control
var chart: Control


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	game = Arena.instantiate()
	root.add_child(game)
	await _settle()
	game.set_physics_process(false)
	model = game.run
	model.load_save(path)
	model.profile.meta = ["enchantments"]
	model.profile.hard_unlocked = true
	model.profile.marks = 100
	screen = game.frontier_screen
	chart = screen._aether_chart
	for dimensions: Vector2i in [Vector2i(1280, 800), Vector2i(854, 480)]:
		root.size = dimensions
		game.run_show_chart()
		await _settle()
		_press(chart, "ChartEnchantments")
		await _settle()
		_check(chart._buttons.size() == 6, "The enchantment tab shows six paired-class folios at " + str(dimensions))
		for folio: String in Run.ENCHANTMENT_FOLIOS:
			_press(chart, folio)
			await _settle()
			_chart_bounds(folio)
			await _native_preview(folio, dimensions)
		await _proof("enchantment-folios-%dx%d" % [dimensions.x, dimensions.y])
		var purchase := "enchant_bastion" if dimensions.x > 1000 else "enchant_vanguard"
		_press(chart, purchase)
		var marks := int(model.profile.marks)
		_press(chart, "UnlockUpgrade")
		await _settle()
		_check(purchase in model.profile.meta and int(model.profile.marks) == marks - 12
			and "stout_start" not in model.profile.meta and model.load_save(path),
			"The visible folio unlock costs twelve Marks, saves, and adds no stat prerequisite.")
	model.profile.meta = ["enchantments"] + Run.ENCHANTMENT_FOLIOS.keys()
	if _prepare_full_draft():
		var original_data: Dictionary = model.data.duplicate(true)
		var original_loadout: Dictionary = model.loadout.duplicate(true)
		for dimensions: Vector2i in [Vector2i(1280, 800), Vector2i(854, 480)]:
			root.size = dimensions
			await _draft_layouts(original_data, original_loadout)
			await _replacement_flow(original_data, original_loadout, dimensions)
	await _guarding_targets_flow()
	game.queue_free()
	await _settle()
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for message: String in failures:
		printerr(message)
	if failures.is_empty():
		print("Six native four-rule folios, all thirty full-text draft cards, compact replacement cancel/confirm, and saved attachments pass at1280x800 and854x480.")
	quit(0 if failures.is_empty() else 1)


func _chart_bounds(folio: String) -> void:
	var viewport := root.get_visible_rect().grow(1)
	for node: Control in [chart._unlock, chart._detail_copy, chart._detail_title, chart._detail_state,
		chart._detail_requires, chart._back, chart._roster, chart._currency, chart._header_title]:
		_check(viewport.encloses(node.get_global_rect()), "%s chart control fits the viewport: %s." % [folio, node.get_global_rect()])
	_check(chart._detail_copy.text == Run.META_NODES[folio].description
		and chart._detail_copy.get_theme_font_size("font_size") >= 13, "The folio unlock description is complete and readable.")
	for marker: Control in chart._buttons.values():
		_check(viewport.encloses(marker.get_global_rect()), "All six lock targets fit in the two-column three-row grid.")


func _native_preview(folio: String, dimensions: Vector2i) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var marker: Control = chart._buttons[folio]
	_move_pointer(marker.get_global_rect().get_center())
	await create_timer(0.7).timeout
	await _settle()
	var popup: PopupPanel
	for child in marker.get_children():
		if child is PopupPanel:
			popup = child
	if _check(popup != null, "Native hover opens the four-effect " + folio):
		var minimum := popup.get_contents_minimum_size()
		_check(popup.size.x <= ceili(minimum.x) + 2 and popup.size.y <= ceili(minimum.y) + 2,
			"The native enchantment tooltip shrinks after wrapping without a blank scroll rectangle.")
		_check(popup.size.x <= dimensions.x and popup.size.y <= dimensions.y,
			"Four complete enchantment rules fit in the native compact popup: " + folio)
		var content := popup.get_child(0) as Control
		var effects: Array = []
		for hero: String in Run.ENCHANTMENT_FOLIOS[folio]:
			effects.append_array(Enchantments.CLASS_IDS[hero])
		for id: String in effects:
			var label := content.find_child("EnchantmentRules_" + id, true, false) as Label
			_check(label != null and label.text == Enchantments.info(id).description
				and label.get_theme_font_size("font_size") >= 13
				and Rect2(Vector2.ZERO, Vector2(popup.size)).grow(1).encloses(label.get_global_rect()),
				"Native full rules remain visible for " + id)
		await _proof("enchantment-native-%s-%dx%d" % [folio, dimensions.x, dimensions.y])
	_check(root.size == dimensions, "A native tooltip never resizes the game window.")
	_move_pointer(Vector2(3, 3))
	await _settle()


func _draft_layouts(original_data: Dictionary, original_loadout: Dictionary) -> void:
	for index in range(0, Enchantments.IDS.size(), 3):
		model.data = original_data.duplicate(true)
		model.loadout = original_loadout.duplicate(true)
		model.data.enchantments = []
		model.data.offers = Enchantments.IDS.slice(index, index + 3)
		screen._replacement_enchantment = ""
		screen.render(model)
		await _settle()
		for id: String in model.data.offers:
			var label := screen.find_child("EnchantmentRules_" + id, true, false) as RichTextLabel
			_rich_rules(label, Enchantments.info(id).description, "Draft " + id)
			var action := screen.find_child("Enchantment_" + id, true, false) as Button
			_check(action != null and root.get_visible_rect().grow(1).encloses(action.get_global_rect()),
				"The enchantment claim target is on screen: " + id)
	# The longest incoming rules and two lengthy held rules must fit together.
	model.data = original_data.duplicate(true)
	model.loadout = original_loadout.duplicate(true)
	model.data.enchantments = ["restorative_reserve", "phoenix_wake"]
	model.data.offers = ["gravemark", "prism_rail", "mirror_rune"]
	screen._replacement_enchantment = "gravemark"
	screen.render(model)
	await _settle()
	_rich_rules(screen.find_child("IncomingEnchantmentRules", true, false), Enchantments.info("gravemark").description, "Incoming replacement")
	for id: String in model.data.enchantments:
		_rich_rules(screen.find_child("HeldEnchantmentRules_" + id, true, false), Enchantments.info(id).description, "Held " + id)
		var action := screen.find_child("ReplaceEnchantment_" + id, true, false) as Button
		_check(action != null and root.get_visible_rect().grow(1).encloses(action.get_global_rect()), "The explicit replace target fits: " + id)
	await _proof("enchantment-long-replacement-%dx%d" % [root.size.x, root.size.y])


func _replacement_flow(original_data: Dictionary, original_loadout: Dictionary, dimensions: Vector2i) -> void:
	model.data = original_data.duplicate(true)
	model.loadout = original_loadout.duplicate(true)
	model.data.offers = ["longshot", "piercing", "embered"]
	_check(model.save() and model.load_save(path), "Persist a valid full third draft before comparing.")
	screen._replacement_enchantment = ""
	screen.render(model)
	await _settle()
	var saved_data: Dictionary = model.data.duplicate(true)
	var saved_tiles: Dictionary = model.loadout.duplicate(true)
	_press(screen, "Enchantment_longshot")
	await _settle()
	_check(model.data == saved_data and model.loadout == saved_tiles
		and screen.find_child("ReplaceEnchantment_guarded", true, false) != null,
		"Choosing an offer at capacity opens an explicit old/new comparison without changing the save.")
	_press(screen, "CancelEnchantmentReplacement")
	await _settle()
	_check(model.data == saved_data and model.loadout == saved_tiles and screen.find_child("Enchantment_longshot", true, false) != null,
		"Cancel returns to the original draft and preserves both attachments.")
	_press(screen, "Enchantment_longshot")
	await _settle()
	_press(screen, "ReplaceEnchantment_guarded")
	await _settle()
	_check(model.data.phase == "map" and model.enchantments() == ["splash", "longshot"]
		and model.loadout.lanes[0][0].get("enchantment", "") == "longshot"
		and model.load_save(path) and model.enchantments() == ["splash", "longshot"]
		and model.loadout.lanes[0][0].get("enchantment", "") == "longshot",
		"The confirmed UI replacement saves exactly two effects and transfers to the compatible host at " + str(dimensions))


func _prepare_full_draft() -> bool:
	if not _check(model.start_run(42, "hard") and model.choose_preferred_hero("starshot")
		and model.choose_relic("pocket_bell") and model.choose_starter(ClassDecks.starter("starshot"))
		and model.finish_combat(true, 100) and model.reward("skip"), "Prepare a real opening enchantment phase."):
		return false
	model.data.offers = ["guarded", "longshot", "splash"]
	var starter: Dictionary = model.loadout.lanes[0][0]
	if not _check(model.choose_enchantment("guarded", {"lane": 0, "id": starter.id, "start": starter.start})
		and _next_recruit_draft(), "Prepare the second earned draft phase."):
		return false
	model.data.offers = ["splash", "longshot", "embered"]
	return _check(model.choose_enchantment("splash") and _next_recruit_draft(), "Prepare the third earned draft at inventory capacity.")


func _guarding_targets_flow() -> void:
	root.size = Vector2i(1280, 800)
	if not _check(model.abandon_run() and model.start_run(91, "hard")
		and model.choose_preferred_hero("warden") and model.choose_relic("pocket_bell")
		and model.choose_starter(ClassDecks.starter("warden"))
		and model.finish_combat(true, 100) and model.reward("skip"),
		"Prepare a Warden opening draft for real Guard-granting targets."):
		return
	# Reproduce the live run: a party-Guard upgrade in the sequence, an on-hit
	# Guard upgrade in storage, and a tile that only scales damage from Guard.
	model.loadout.lanes[0] = [
		{"id": "dawn_bastion", "start": 0, "target": "nearest"},
		{"id": "iron_arc", "start": 5, "target": "nearest"},
	]
	model.loadout.storage[0] = [{"id": "shield_ram", "start": 0, "target": "nearest"}]
	model.data.offers = ["steadfast", "mirror_rune", "guarded"]
	screen._replacement_enchantment = ""
	screen.render(model)
	await _settle()
	for enchantment: String in ["steadfast", "mirror_rune"]:
		var targets: Array = screen._enchantment_targets(enchantment)
		var dawn := targets.filter(func(option: Dictionary): return option.destination.id == "dawn_bastion")
		var ram := targets.filter(func(option: Dictionary): return option.destination.id == "shield_ram")
		var arc := targets.filter(func(option: Dictionary): return option.destination.id == "iron_arc")
		_check(dawn.size() == 1 and dawn[0].destination.get("lane", -1) == 0
			and ram.size() == 1 and ram[0].destination.get("row", -1) == 0 and arc.is_empty(),
			"%s offers actual party/on-hit Guard in sequence/storage, excluding Guard-scaling-only Iron Arc." % enchantment)
	var menu := screen.find_child("EquipDraftEnchantment_steadfast", true, false) as MenuButton
	if not _check(menu != null and menu.get_popup().item_count == 2,
		"The visible inline Steadfast menu contains both compatible hosts."):
		return
	var dawn_index := -1
	for index in range(menu.get_popup().item_count):
		if menu.get_popup().get_item_text(index).begins_with("Dawn Bastion"):
			dawn_index = index
	if not _check(dawn_index >= 0, "The inline target menu names Dawn Bastion."):
		return
	menu.get_popup().id_pressed.emit(menu.get_popup().get_item_id(dawn_index))
	await _settle()
	_check(model.data.phase == "map" and model.enchantments() == ["steadfast"]
		and model.data.get("enchantment_notice", "") == "Steadfast equipped on Dawn Bastion."
		and model.loadout.lanes[0][0].get("enchantment", "") == "steadfast"
		and model.load_save(path) and model.enchantments() == ["steadfast"]
		and model.loadout.lanes[0][0].get("enchantment", "") == "steadfast",
		"The real inline menu claims Steadfast onto Dawn Bastion and preserves the attachment after reload.")


func _next_recruit_draft() -> bool:
	var row := int(model.data.segment) * Run.NODES_PER_SEGMENT - 1
	model.data.node = model.data.layers[row][0]
	model.data.visited.append(model.data.node.id)
	model.data.phase = "combat"
	if not model.finish_combat(true, _party_hp()) or not _resolve_rewards():
		return false
	if model.data.phase == "boss_relic" and not model.choose_boss_relic("skip"):
		return false
	if model.data.phase != "recruit" or not model.choose_recruit(model.data.offers[0]) \
		or not model.choose_recruit_loadout(model.recruit_loadout_offers()[0].id):
		return false
	var nodes := model.available_nodes()
	return not nodes.is_empty() and model.choose_node(nodes[0].id) and model.finish_combat(true, _party_hp()) \
		and _resolve_rewards() and model.data.phase == "enchantment"


func _party_hp() -> Array:
	return model.data.heroes.map(func(hero: Dictionary): return mini(100, int(hero.max_hp)))


func _resolve_rewards() -> bool:
	for index in range(4):
		if model.data.phase != "reward":
			return true
		if not model.reward("skip"):
			return false
	return model.data.phase != "reward"


func _rich_rules(label: RichTextLabel, expected: String, context: String) -> void:
	_check(label != null and label.get_parsed_text() == expected and not label.scroll_active
		and label.fit_content and label.get_theme_font_size("normal_font_size") >= 13
		and label.size.y + 2 >= label.get_content_height()
		and root.get_visible_rect().grow(1).encloses(label.get_global_rect()),
		context + " displays the complete text at13px or larger without clipping or scrolling.")


func _move_pointer(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion)


func _press(parent: Node, name: String) -> void:
	var button := parent.find_child(name, true, false) as Button
	if _check(button != null and not button.disabled, "Find enabled UI action: " + name):
		button.pressed.emit()


func _settle() -> void:
	for index in range(4):
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw


func _proof(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://" + name + ".png")


func _check(success: bool, message: String) -> bool:
	if not success:
		failures.append(message)
	return success
