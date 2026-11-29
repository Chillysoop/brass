extends SceneTree

const Storage = preload("res://scripts/storage_screen.gd")
const Enchantments = preload("res://scripts/tile_enchantments.gd")

var failures: Array[String] = []
var storage: Control
var host: Control
var control_checks := 0
var native_checks := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.gui_embed_subwindows = true
	host = Control.new()
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(host)
	storage = Storage.new()
	root.add_child(storage)
	storage.configure(host)
	storage.set_tile_size(26.0, 34.0)
	storage.set_docked(true)
	var longest: Array = Enchantments.IDS.duplicate()
	longest.sort_custom(func(a: String, b: String): return str(Enchantments.info(a).description).length() > str(Enchantments.info(b).description).length())
	longest = longest.slice(0, 5)
	for dimensions: Vector2i in [Vector2i(854, 480), Vector2i(1280, 800)]:
		root.size = dimensions
		_position_storage(dimensions, false)
		for index in range(Enchantments.IDS.size()):
			var id: String = Enchantments.IDS[index]
			var entry := _entry(id, index)
			_render(entry)
			await _settle()
			var label := storage.find_child("HeldEnchantmentCaption_" + id, true, false) as Label
			var button := storage.find_child("EnchantSelected_" + id, true, false) as Button
			for control: Control in [label, button]:
				if not _check(control != null, "Find the real storage enchantment caption/action: " + id):
					continue
				var preview := control._make_custom_tooltip(control.tooltip_text) as Control
				root.add_child(preview)
				preview.position = Vector2(12, 12)
				await _settle()
				_check_preview(preview, id, entry, control == button, dimensions)
				control_checks += 1
				preview.queue_free()
				await _settle()
		if DisplayServer.get_name() != "headless":
			for index in range(longest.size()):
				var id: String = longest[index]
				var entry := _entry(id, index)
				_position_storage(dimensions, index % 2 == 1)
				_render(entry)
				await _settle()
				var label := storage.find_child("HeldEnchantmentCaption_" + id, true, false) as Label
				var button := storage.find_child("EnchantSelected_" + id, true, false) as Button
				await _native_hover(label, id, entry, false, dimensions)
				await _native_hover(button, id, entry, true, dimensions)
	_check(root.get_visible_rect().size == Vector2(root.size), "Tooltip checks preserve the configured game viewport.")
	var evidence := {"controls": control_checks, "native_hovers": native_checks,
		"resolutions": [[854, 480], [1280, 800]], "longest_native_ids": longest, "failures": failures}
	var file := FileAccess.open("user://stor-ench-tooltip-results.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(evidence, "\t"))
	storage.queue_free()
	host.queue_free()
	await _settle()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("All30 storage enchantment captions/actions retain full wrapped13px+ rules at854x480 and1280x800; %d native edge hovers fit without scrolling or root resizing." % native_checks)
	quit(0 if failures.is_empty() else 1)


func _entry(id: String, index: int) -> Dictionary:
	return {"id": id, "host": "" if index % 2 == 0 else "Rune Smith · Lattice Bolt",
		"button": "Equip", "eligible": index % 3 != 0, "replaced": "guarded" if index % 3 == 1 else ""}


func _render(entry: Dictionary) -> void:
	storage.render([[], [], []], {}, [], false, false, [entry])


func _position_storage(dimensions: Vector2i, left: bool) -> void:
	storage.position = Vector2(12 if left else dimensions.x - 352, 12)
	storage.size = Vector2(340, dimensions.y - 24)


func _check_preview(preview: Control, id: String, entry: Dictionary, action: bool, dimensions: Vector2i) -> void:
	var info: Dictionary = Enchantments.info(id)
	var expected: String = info.description
	if action and not entry.eligible:
		expected = "Select a compatible tile in storage or on the timeline.\n" + expected
	elif action and not str(entry.replaced).is_empty():
		expected = "%s returns to the available enchantments.\n%s" % [Enchantments.info(entry.replaced).label, expected]
	var caption: String = info.label if action else "%s · %s" % [info.label, "Unequipped" if entry.host.is_empty() else entry.host]
	var heading := preview.find_child("StorageEnchantmentTooltipCaption", true, false) as Label
	var rules := preview.find_child("StorageEnchantmentTooltipRules", true, false) as Label
	_check(heading != null and heading.text == caption and heading.get_theme_font_size("font_size") >= 13,
		"The full enchantment name/host caption is retained: " + id)
	if _check(rules != null, "The custom tooltip contains full rules: " + id):
		_check(rules.text == expected and rules.get_theme_font_size("font_size") >= 13
			and rules.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART and not rules.clip_text
			and rules.max_lines_visible == -1 and rules.get_visible_line_count() == rules.get_line_count()
			and preview.get_global_rect().grow(1).encloses(rules.get_global_rect()),
			"Full rules and compatibility/replacement instructions fit at13px+ without clipping: " + id)
	_check(preview.size.x <= minf(360.0, dimensions.x - 24.0) + 1.0 and preview.size.y < dimensions.y
		and preview.find_children("*", "ScrollContainer", true, false).is_empty(),
		"The enchantment tooltip is bounded and has no text scrolling: " + id)


func _native_hover(control: Control, id: String, entry: Dictionary, action: bool, dimensions: Vector2i) -> void:
	if not _check(control != null and control.is_visible_in_tree(), "A real caption/action is visible for native hover: " + id):
		return
	_move_pointer(Vector2(2, 2))
	await _settle()
	_move_pointer(control.get_global_rect().get_center())
	await create_timer(0.7).timeout
	await _settle()
	var popup: PopupPanel
	for child in control.get_children():
		if child is PopupPanel:
			popup = child
	if _check(popup != null, "Native hover opens an actual enchantment popup: %s/%s" % [id, "action" if action else "caption"]):
		var preview := popup.get_child(0) as Control
		_check_preview(preview, id, entry, action, dimensions)
		var bounds := Rect2(Vector2.ZERO, Vector2(dimensions)).grow(1)
		_check(bounds.encloses(Rect2(Vector2(popup.position), Vector2(popup.size))),
			"The native tooltip fits every viewport edge: %s at%s size%s." % [id, popup.position, popup.size])
		var minimum := popup.get_contents_minimum_size()
		_check(popup.size.x <= ceili(minimum.x) + 2 and popup.size.y <= ceili(minimum.y) + 2,
			"Wrapped native tooltips shrink to content without a blank rectangle: " + id)
		native_checks += 1
		if id == "phoenix_wake" or native_checks % 10 == 0:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://stor-ench-%s-%s-%dx%d.png" % [id, "action" if action else "caption", dimensions.x, dimensions.y])
	_check(root.size == dimensions, "Native tooltip fitting must never resize the game window.")
	_move_pointer(Vector2(2, 2))
	await _settle()


func _move_pointer(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion)


func _settle() -> void:
	for index in range(3):
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw


func _check(success: bool, message: String) -> bool:
	if not success:
		failures.append(message)
	return success
