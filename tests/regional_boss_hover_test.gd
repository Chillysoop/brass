extends SceneTree

const Arena = preload("res://arena.tscn")
const Run = preload("res://scripts/frontier_run.gd")
const Regional = preload("res://scripts/regional_boss_relics.gd")
const Decks = preload("res://scripts/class_decks.gd")
const OLD_IDS := ["pocket_bell", "tollkeeper_signet"]
const PROOF_IDS := ["threefold_sceptre", "mercury_casket", "pocket_bell"]

var failures: Array[String] = []
var path := "user://regional-boss-hover-%d.json" % Time.get_ticks_usec()
var game: Control
var model: Run
var control_checks := 0
var native_checks := 0
var native_measurements: Array = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.gui_embed_subwindows = true
	game = Arena.instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	model = game.run
	model.load_save(path)
	model.profile.medium_unlocked = true
	if not _check(model.start_run(42, "medium") and model.choose_preferred_hero("warden")
		and model.choose_relic("pocket_bell") and model.choose_starter(Decks.starter("warden")),
		"Prepare a real arena setup with equipped relic badges."):
		game.queue_free()
		quit(1)
		return
	var ids: Array = Regional.IDS + OLD_IDS
	# Controlled ownership exposes every actual badge. Acquisition/progression is
	# covered separately; this test does not claim a run earned all fourteen.
	model.data.relics = ids.duplicate()
	_check(model.save(), "Save the controlled equipped-relic fixture.")
	for dimensions: Vector2i in [Vector2i(1280, 800), Vector2i(854, 480)]:
		root.size = dimensions
		game.run_show_arena()
		await _settle()
		for id: String in ids:
			var badge := game.relic_badges.get(id) as Control
			if not _check(badge != null and badge.is_visible_in_tree(), "The actual arena exposes the equipped badge: " + id):
				continue
			game.relic_scroller.ensure_control_visible(badge)
			await _settle()
			_check(game.relic_scroller.get_global_rect().grow(1).encloses(badge.get_global_rect()),
				"The real badge can be scrolled fully into its header viewport: " + id)
			var preview := badge._make_custom_tooltip(badge.tooltip_text) as Control
			if _check(preview != null, "The real badge creates its custom tooltip: " + id):
				root.add_child(preview)
				preview.position = Vector2(12, 60)
				preview.reset_size()
				await _settle()
				_check_card(preview, id, dimensions)
				_check(root.get_visible_rect().grow(1).encloses(preview.get_global_rect()),
					"The created hover card fits without clipping: " + id)
				control_checks += 1
				preview.queue_free()
				await _settle()
			if DisplayServer.get_name() != "headless":
				await _native_hover(badge, id, dimensions)
	_check(control_checks == 28, "All fourteen real tooltip controls are checked at both resolutions.")
	if DisplayServer.get_name() != "headless":
		_check(native_checks == 28, "All fourteen real badges receive native hover checks at both resolutions.")
	_check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED,
		"Tooltip fitting preserves the disabled game content scale.")
	var evidence := {"method": "Actual arena badges, custom control checks and real 0.7-second mouse hovers; embedded tooltip windows.",
		"controls": control_checks, "native_hovers": native_checks, "regional_relics": Regional.IDS,
		"retained_relics": OLD_IDS, "resolutions": [[1280, 800], [854, 480]],
		"native_measurements": native_measurements, "failures": failures}
	var file := FileAccess.open("user://regional-boss-hover-results.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(evidence, "\t"))
	model.abandon_run()
	game.queue_free()
	await _settle()
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Fourteen equipped relics retain full readable hover rules at 1280x800 and 854x480; %d controls and %d actual native popups fit without scrolling, blank-height inflation or root resizing." % [control_checks, native_checks])
	quit(0 if failures.is_empty() else 1)


func _check_card(card: Control, id: String, dimensions: Vector2i) -> void:
	var body := card.find_child("RelicDescription", true, false) as Control
	if not _check(body != null, "The hover card contains its complete rule body: " + id):
		return
	var expected: String = Run.RELICS[id].description
	if body is Label:
		var label := body as Label
		_check(label.text == expected and label.get_theme_font_size("font_size") >= 13
			and label.autowrap_mode == TextServer.AUTOWRAP_WORD_SMART and not label.clip_text
			and label.max_lines_visible == -1 and label.get_visible_line_count() == label.get_line_count(),
			"The complete %s rules remain wrapped and readable without clipped lines." % id)
		_check(label.size.y <= label.get_minimum_size().y + 2,
			"The %s rule body has no stretched blank height: size=%s minimum=%s." % [id, label.size, label.get_minimum_size()])
	elif body is RichTextLabel:
		var label := body as RichTextLabel
		_check(label.get_parsed_text() == expected and label.get_theme_font_size("normal_font_size") >= 13
			and label.fit_content and not label.scroll_active and label.get_content_height() <= label.size.y + 2,
			"The complete %s rich rules remain readable without scrolling or clipping." % id)
		_check(label.size.y <= label.get_content_height() + 2,
			"The %s rich rule body has no stretched blank height: size=%s content=%s." % [id, label.size, label.get_content_height()])
	else:
		_check(false, "The relic rule body is a measured Label or RichTextLabel: " + id)
	_check(card.get_global_rect().grow(1).encloses(body.get_global_rect()), "The full rules stay inside their hover card: " + id)
	_check(card.find_children("*", "ScrollContainer", true, false).is_empty(), "Relic hover rules never use an internal text scroller: " + id)
	_check(card.size.x <= minf(360.0, dimensions.x - 24.0) + 2 and card.size.y <= minf(350.0, dimensions.y - 24.0),
		"The %s complete hover remains compact at %s: size=%s." % [id, dimensions, card.size])
	_check(card.size.y <= card.get_minimum_size().y + 2,
		"The %s hover card shrinks to its actual content: size=%s minimum=%s." % [id, card.size, card.get_minimum_size()])


func _native_hover(badge: Control, id: String, dimensions: Vector2i) -> void:
	_move_pointer(Vector2(2, 2))
	await _settle()
	_move_pointer(badge.get_global_rect().get_center())
	await create_timer(0.7).timeout
	await _settle()
	var popup: PopupPanel
	for child in badge.get_children():
		if child is PopupPanel and child.visible:
			popup = child
	if _check(popup != null, "A real mouse hover creates the native relic popup: " + id):
		var card := popup.get_child(0) as Control
		if _check(card != null, "The native popup contains its real custom card: " + id):
			_check_card(card, id, dimensions)
			var local_bounds := Rect2(Vector2.ZERO, Vector2(popup.size)).grow(1)
			_check(local_bounds.encloses(card.get_global_rect()), "The native custom card fits its tooltip window: " + id)
		var minimum := popup.get_contents_minimum_size()
		_check(popup.size.x <= ceili(minimum.x) + 2 and popup.size.y <= ceili(minimum.y) + 2,
			"The native %s popup shrinks to content without a blank lower rectangle: size=%s minimum=%s." % [id, popup.size, minimum])
		var viewport := Rect2(Vector2.ZERO, Vector2(dimensions)).grow(1)
		_check(viewport.encloses(Rect2(Vector2(popup.position), Vector2(popup.size)))
			and popup.size.y <= mini(350, dimensions.y - 24),
			"The native %s popup fits the whole viewport without excess height: position=%s size=%s." % [id, popup.position, popup.size])
		native_measurements.append({"id": id, "resolution": [dimensions.x, dimensions.y],
			"popup_position": [popup.position.x, popup.position.y], "popup_size": [popup.size.x, popup.size.y],
			"contents_minimum": [minimum.x, minimum.y]})
		native_checks += 1
		if id in PROOF_IDS:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://regional-relic-hover-%s-%dx%d.png" % [id, dimensions.x, dimensions.y])
	_check(root.size == dimensions, "Native relic tooltip fitting never resizes the main game window.")
	_move_pointer(Vector2(2, 2))
	await _settle()


func _move_pointer(position: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = position
	motion.global_position = position
	root.push_input(motion)


func _settle() -> void:
	for frame in range(4):
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw


func _check(value: bool, message: String) -> bool:
	if not value:
		failures.append(message)
	return value
