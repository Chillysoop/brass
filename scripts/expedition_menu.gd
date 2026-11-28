extends Control

const GameIcons = preload("res://scripts/game_icons.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")

signal start_requested(seed: int, difficulty: String, location: String)
signal resume_requested
signal chart_requested
signal practice_requested
signal quit_requested
signal page_changed(page: String, location: String)
signal save_slot_requested(slot: int)
signal reset_save_slot_requested(slot: int)

const INK := Color("#0d1826")
const NAVY := Color("#172733")
const BRASS := Color("#bc925b")
const GOLD := Color("#f0c987")
const IVORY := Color("#f4e9d2")
const MUTED := Color("#b7c2bd")
const TEAL := Color("#9de0d3")
const CORAL := Color("#e9a68d")
const REGIONS := {
	"brass": {
		"name": "Brass Frontier", "art": "region-brass.webp", "fallback": "frontier-map.webp",
		"description": "Cross the sunlit frontier to challenge its clockwork guardians.",
		"unlock": "", "implemented": true
	},
	"glass": {
		"name": "Glass Foundry", "art": "region-glass.webp", "fallback": "glass-map.webp",
		"description": "Enter a furnace district of glass hunters and molten automata.",
		"unlock": "Defeat the Gilded Marshal in Brass Frontier Medium.", "implemented": true
	},
	"crown": {
		"name": "Crown Relay", "art": "region-crown.webp", "fallback": "crown-map.webp",
		"description": "Storm a skyborne relay guarded by the Crown's signal keepers.",
		"unlock": "Clear Glass Foundry Medium to unlock.", "implemented": true
	},
	"moonwreck": {
		"name": "Moonwreck Docks", "art": "region-moonwreck.webp", "fallback": "moonwreck-map.webp",
		"description": "Explore the tidebound ruins of a fallen skyfleet.",
		"unlock": "Clear Crown Relay Medium to unlock.", "implemented": true
	}
}
const DIFFICULTIES := {
	"easy": {"bosses": "1 boss", "heroes": "1 hero", "recruit": "Lead the expedition alone."},
	"medium": {"bosses": "2 bosses", "heroes": "2 heroes", "recruit": "Recruit a second hero after the first boss."},
	"hard": {"bosses": "3 bosses", "heroes": "3 heroes", "recruit": "Recruit a hero after each of the first two bosses."}
}

var _run
var _page := "title"
var _location := "brass"
var _display_font := SystemFont.new()
var _focus_target: Control
var _seed_input: LineEdit
var _seed_warning: Label
var _start_buttons: Array[Button] = []
var _seed_text := ""


func _ready() -> void:
	_display_font.font_names = PackedStringArray(["Georgia", "Cambria"])


func render(model, page: String = "title", location: String = "brass") -> void:
	_run = model
	_seed_text = ""
	_show_page(page, location)


func _show_page(page: String, location: String = "brass") -> void:
	_page = page
	_location = location
	if _page == "difficulty" and (not REGIONS.has(_location) or not _run.can_start("easy", _location)):
		_page = "regions"
	_focus_target = null
	_seed_input = null
	_seed_warning = null
	_start_buttons.clear()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	show()
	match _page:
		"regions": _regions()
		"difficulty": _difficulty()
		"slots": _save_slots()
		_: _title()
	_focus_current_page.call_deferred()
	page_changed.emit(_page, _location)


func _focus_current_page() -> void:
	if is_instance_valid(_focus_target) and _focus_target.is_visible_in_tree():
		_focus_target.grab_focus()
		_reveal_focused_selection.call_deferred()


func _reveal_focused_selection() -> void:
	var viewport := find_child("ExpeditionCardViewport", true, false) as ScrollContainer
	if viewport == null or not is_instance_valid(_focus_target):
		return
	var surface := _focus_target.get_parent() as Control
	while surface != null and not surface is PanelContainer:
		surface = surface.get_parent() as Control
	if surface != null and surface.size.y <= viewport.size.y:
		viewport.ensure_control_visible(surface)


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_action_pressed("ui_cancel"):
		return
	match _page:
		"regions", "slots": _show_page("title")
		"difficulty": _show_page("regions", _location)
		_: return
	get_viewport().set_input_as_handled()


func _title() -> void:
	_backdrop("title-art.webp", "arena.webp", 1.0)
	_gradient(self, [Color("#101c28"), Color(0.06, 0.10, 0.14, 0.89), Color(0.06, 0.10, 0.14, 0.12)], [0.0, 0.42, 0.72])
	var screen := _inset(self, 53, 38)
	var rows := _stack(14)
	screen.add_child(rows)
	var content := HBoxContainer.new()
	content.size_flags_vertical = SIZE_EXPAND_FILL
	rows.add_child(content)
	var title_view := ScrollContainer.new()
	title_view.name = "TitleActionsViewport"
	title_view.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	title_view.follow_focus = true
	title_view.size_flags_vertical = SIZE_EXPAND_FILL
	content.add_child(title_view)
	var left := _stack(11)
	left.size_flags_horizontal = SIZE_EXPAND_FILL
	left.size_flags_vertical = SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	title_view.add_child(left)
	var wordmark := _label("Brass &\nAether", 67, IVORY, true)
	wordmark.name = "TitleWordmark"
	wordmark.add_theme_color_override("font_shadow_color", Color("#0a121b"))
	wordmark.add_theme_constant_override("shadow_offset_x", 2)
	wordmark.add_theme_constant_override("shadow_offset_y", 3)
	left.add_child(wordmark)
	left.add_child(_rule())
	var title_space := _space(13)
	left.add_child(title_space)
	var resumable: bool = not _run.data.is_empty()
	var resume_caption: Label
	var title_buttons: Array[Button] = []
	if resumable:
		var caption: String = "View run result" if _run.data.get("phase") == "result" else "Continue"
		var resume := _button(caption, func(): resume_requested.emit(), true)
		resume.name = "ContinueRun"
		left.add_child(resume)
		title_buttons.append(resume)
		_focus_target = resume
		resume_caption = _label(_resume_caption(), 16, TEAL)
		left.add_child(resume_caption)
	var start := _button("New Expedition", func(): _show_page("regions", _latest_region()), not resumable)
	GameIcons.decorate(start, "route", 24)
	start.name = "NewExpedition"
	left.add_child(start)
	title_buttons.append(start)
	var start_hint := _wrap("Start a new run with this slot’s unlocks and Aether Marks.", 16, TEAL)
	start_hint.name = "NewExpeditionHint"
	left.add_child(start_hint)
	if _focus_target == null:
		_focus_target = start
	var chart := _button("Aether Chart", func(): chart_requested.emit())
	GameIcons.decorate(chart, "relic", 24)
	chart.name = "AetherChart"
	left.add_child(chart)
	title_buttons.append(chart)
	var practice := _button("Arena Practice", func(): practice_requested.emit())
	GameIcons.decorate(practice, "battle", 24)
	practice.name = "ArenaPractice"
	left.add_child(practice)
	title_buttons.append(practice)
	var quit := _button("Quit", func(): quit_requested.emit(), false, true)
	quit.name = "Quit"
	left.add_child(quit)
	title_buttons.append(quit)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 12)
	rows.add_child(footer)
	var choose_slots := _button("Save Slots", func(): _show_page("slots"))
	choose_slots.name = "SaveSlots"
	choose_slots.custom_minimum_size.y = 36
	footer.add_child(choose_slots)
	var slot_status := _label("Slot %d  ·  %d Aether Marks" % [_run.active_save_slot, int(_run.profile.get("marks", 0))], 15, GOLD)
	slot_status.name = "ActiveSaveSlot"
	footer.add_child(slot_status)
	if not _run.save_error.is_empty():
		left.add_child(_wrap(_run.save_error, 15, CORAL))
	var fit_title := func():
		if not is_instance_valid(screen) or not is_instance_valid(left):
			return
		var compact := size.y < 700 or size.x < 900
		var short := size.y < 500
		var inset_x := (16 if short else 24) if compact else 53
		var inset_y := (16 if short else 24) if compact else 38
		for side: String in ["left", "right"]:
			screen.add_theme_constant_override("margin_" + side, inset_x)
		for side: String in ["top", "bottom"]:
			screen.add_theme_constant_override("margin_" + side, inset_y)
		title_view.custom_minimum_size.x = minf(438, maxf(1, size.x - inset_x * 2))
		rows.add_theme_constant_override("separation", 8 if short else (10 if compact else 14))
		left.add_theme_constant_override("separation", 5 if short else (7 if compact else 11))
		wordmark.text = "Brass & Aether" if compact else "Brass &\nAether"
		wordmark.add_theme_font_size_override("font_size", 34 if short else (42 if compact else 67))
		title_space.visible = not compact
		start_hint.visible = not compact
		if resume_caption != null:
			resume_caption.add_theme_font_size_override("font_size", 14 if compact else 16)
		slot_status.add_theme_font_size_override("font_size", 13 if short else (14 if compact else 15))
		for button: Button in title_buttons + [choose_slots]:
			button.custom_minimum_size.y = 34 if short else (40 if compact else 46)
			if button == choose_slots:
				button.custom_minimum_size.y = 34 if short else 36
			for state: String in ["normal", "hover", "pressed", "disabled"]:
				var style := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
				style.content_margin_top = 4 if short else (6 if compact else 11)
				style.content_margin_bottom = style.content_margin_top
				button.add_theme_stylebox_override(state, style)
	resized.connect(fit_title)
	screen.tree_exiting.connect(func():
		if resized.is_connected(fit_title):
			resized.disconnect(fit_title)
	)
	fit_title.call()


func _save_slots() -> void:
	_backdrop("title-art.webp", "arena.webp", 0.27)
	var layout := _body()
	_header(layout, "Save Slots", "Title", func(): _show_page("title"))
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 15)
	layout.add_child(cards)
	for slot in range(1, FrontierRun.SAVE_SLOT_COUNT + 1):
		var summary: Dictionary = _run.save_slot_summary(slot)
		var current: bool = slot == _run.active_save_slot
		var occupied: bool = summary.occupied
		var contents := _card_copy(_card(cards, current), 320, true)
		contents.add_child(_label("Slot %d" % slot, 32, IVORY, true))
		contents.add_child(_label(_slot_status(summary) + ("  ·  Active" if current else ""), 16, TEAL if current else MUTED))
		contents.add_child(_rule())
		if summary.readable:
			if not str(summary.phase).is_empty():
				var region: Dictionary = REGIONS.get(summary.location, REGIONS.brass)
				contents.add_child(_wrap("%s · %s" % [region.name, str(summary.difficulty).capitalize()], 18, IVORY))
				var hero: Dictionary = FrontierRun.HEROES.get(summary.hero, {})
				if not hero.is_empty():
					contents.add_child(_label(hero.label, 17, MUTED))
			contents.add_child(_label("%d Aether Marks" % summary.marks, 17, GOLD))
			contents.add_child(_label("%d Aether unlocks" % summary.unlock_count, 16, MUTED))
		elif occupied:
			contents.add_child(_wrap("This save could not be read.", 17, CORAL))
		var spacer := Control.new()
		spacer.size_flags_vertical = SIZE_EXPAND_FILL
		contents.add_child(spacer)
		var actions := HFlowContainer.new()
		actions.add_theme_constant_override("h_separation", 8)
		actions.add_theme_constant_override("v_separation", 6)
		contents.add_child(actions)
		var choose := _button("Current slot" if current else "Use slot", func(): save_slot_requested.emit(slot), current)
		choose.name = "SaveSlot_%d" % slot
		choose.disabled = current
		choose.size_flags_horizontal = SIZE_EXPAND_FILL
		actions.add_child(choose)
		if occupied:
			var reset := _button("Reset Save Slot", func(): _confirm_slot_reset(slot), false, true)
			reset.name = "ResetSaveSlot_%d" % slot
			reset.add_theme_color_override("font_color", CORAL)
			actions.add_child(reset)
		if not choose.disabled and _focus_target == null:
			_focus_target = choose
	if not _run.save_error.is_empty():
		layout.add_child(_wrap(_run.save_error, 17, CORAL))


func _slot_status(summary: Dictionary) -> String:
	if not summary.occupied:
		return "Empty"
	if not summary.readable:
		return "Unreadable save"
	match summary.phase:
		"": return "Progress saved"
		"result": return "Expedition finished"
	return "Expedition in progress"


func _confirm_slot_reset(slot: int) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.name = "ConfirmSaveSlotReset"
	dialog.title = "Reset Slot %d?" % slot
	dialog.dialog_text = "Clear this slot’s expedition, unlocks and Aether Marks and start a fresh Brass Frontier Easy expedition."
	dialog.ok_button_text = "Reset slot"
	dialog.confirmed.connect(func():
		dialog.queue_free()
		reset_save_slot_requested.emit(slot)
	)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered()
	dialog.get_cancel_button().grab_focus()


func _regions() -> void:
	_backdrop("title-art.webp", "arena.webp", 0.26)
	var layout := _body()
	_header(layout, "Choose a region", "Title", func(): _show_page("title"))
	var viewport := _selection_viewport(layout)
	var cards := _selection_grid(viewport, 4)
	var records: Array[Dictionary] = []
	for id: String in REGIONS:
		var region: Dictionary = REGIONS[id]
		var available: bool = region.implemented and _run.can_start("easy", id)
		var status := _region_status(id, available)
		var card := _card(cards, available)
		var art := _art_frame(card, region.art, region.fallback, available, true)
		art.size_flags_vertical = SIZE_EXPAND_FILL
		var copy := _card_copy(card, 260)
		copy.add_child(_label(status, 13, TEAL if available else CORAL))
		var title := _label(region.name, 29, IVORY, true)
		copy.add_child(title)
		copy.add_child(_wrap(region.description, 15, MUTED))
		var hint: String = _region_hint(id)
		var button := _button("Select region" if available else status, func(): _select_region(id), available)
		button.name = "Region_" + id
		button.disabled = not available
		button.tooltip_text = hint
		if not available:
			copy.add_child(_wrap(hint, 14, MUTED))
		var spacer := Control.new()
		spacer.size_flags_vertical = SIZE_EXPAND_FILL
		copy.add_child(spacer)
		copy.add_child(button)
		records.append({"art": art, "copy": copy, "title": title, "button": button})
		if available and (_focus_target == null or id == _location):
			_focus_target = button
	var fit := func():
		var compact := _fit_selection_chrome(layout)
		cards.columns = 4 if size.x >= 1100 else (2 if size.x >= 680 else 1)
		for record: Dictionary in records:
			record.art.custom_minimum_size.y = 112 if compact else 350
			record.copy.get_parent().custom_minimum_size.y = 0 if compact else 260
			record.copy.add_theme_constant_override("separation", 6 if compact else 8)
			record.title.add_theme_font_size_override("font_size", 24 if compact else 29)
			_fit_selection_button(record.button, compact)
	_bind_page_resize(layout, fit)


func _select_region(location: String) -> void:
	if _run.can_start("easy", location):
		_show_page("difficulty", location)


func _latest_region() -> String:
	for id in ["moonwreck", "crown", "glass"]:
		if _run.can_start("easy", id):
			return id
	return "brass"


func _difficulty() -> void:
	var region: Dictionary = REGIONS[_location]
	_backdrop(region.art, region.fallback, 0.25)
	var layout := _body()
	_header(layout, region.name, "Regions", func(): _show_page("regions", _location))
	layout.add_child(_label("Choose a difficulty", 21, GOLD))
	var viewport := _selection_viewport(layout)
	var cards := _selection_grid(viewport, 3)
	var records: Array[Dictionary] = []
	for difficulty: String in DIFFICULTIES:
		records.append(_difficulty_card(cards, difficulty))
	_seed_editor(layout)
	var fit := func():
		var compact := _fit_selection_chrome(layout)
		cards.columns = 3 if size.x >= 720 else 1
		for record: Dictionary in records:
			if record.art != null:
				record.art.custom_minimum_size.y = 96 if compact else 235
			record.copy.add_theme_constant_override("separation", 4 if compact else 8)
			var padding := record.copy.get_parent() as MarginContainer
			padding.add_theme_constant_override("margin_top", 8 if compact else 13)
			padding.add_theme_constant_override("margin_bottom", 8 if compact else 13)
			record.title.add_theme_font_size_override("font_size", 28 if compact else 38)
			record.bosses.add_theme_font_size_override("font_size", 16 if compact else 19)
			_fit_selection_button(record.button, compact)
	_bind_page_resize(layout, fit)


func _difficulty_card(cards: Control, difficulty: String) -> Dictionary:
	var spec: Dictionary = DIFFICULTIES[difficulty]
	var available: bool = _run.can_start(difficulty, _location)
	var status := _difficulty_status(difficulty, available)
	var card := _card(cards, available)
	var emblem := "difficulty-%s.webp" % difficulty
	var has_emblem := ResourceLoader.exists("res://assets/" + emblem)
	var art: Control
	if has_emblem:
		art = _art_frame(card, emblem, "", available, false)
	var copy := _card_copy(card, 0, true)
	copy.size_flags_vertical = SIZE_EXPAND_FILL
	if not has_emblem:
		copy.add_child(_label(["◇", "✧", "✦"][DIFFICULTIES.keys().find(difficulty)], 42, GOLD))
	var title := _label(difficulty.capitalize(), 38, IVORY, true)
	copy.add_child(title)
	copy.add_child(_label(status, 14, TEAL if available else CORAL))
	copy.add_child(_rule())
	var bosses := _label(spec.bosses + "  ·  " + spec.heroes, 19, IVORY)
	copy.add_child(bosses)
	copy.add_child(_wrap(spec.recruit, 16, MUTED))
	var spacer := Control.new()
	spacer.size_flags_vertical = SIZE_EXPAND_FILL
	copy.add_child(spacer)
	var hint: String = _difficulty_hint(difficulty)
	if not available:
		copy.add_child(_wrap(hint, 14, MUTED))
	var button := _button("Start " + difficulty.capitalize() if available else status, func(): _launch(difficulty), available)
	button.name = "Difficulty_" + difficulty
	button.disabled = not available
	button.tooltip_text = hint
	copy.add_child(button)
	if available:
		_start_buttons.append(button)
		if _focus_target == null:
			_focus_target = button
	return {"art": art, "copy": copy, "title": title, "bosses": bosses, "button": button}


func _selection_viewport(layout: VBoxContainer) -> ScrollContainer:
	var viewport := ScrollContainer.new()
	viewport.name = "ExpeditionCardViewport"
	viewport.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	viewport.size_flags_vertical = SIZE_EXPAND_FILL
	viewport.follow_focus = true
	layout.add_child(viewport)
	return viewport


func _selection_grid(viewport: ScrollContainer, columns: int) -> GridContainer:
	var cards := GridContainer.new()
	cards.name = "ExpeditionCardGrid"
	cards.columns = columns
	cards.size_flags_horizontal = SIZE_EXPAND_FILL
	cards.size_flags_vertical = SIZE_EXPAND_FILL
	cards.add_theme_constant_override("h_separation", 14)
	cards.add_theme_constant_override("v_separation", 14)
	viewport.add_child(cards)
	return cards


func _fit_selection_chrome(layout: VBoxContainer) -> bool:
	var compact := size.y < 700 or size.x < 900
	var margin := layout.get_parent() as MarginContainer
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24 if compact else 44)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20 if compact else 31)
	layout.add_theme_constant_override("separation", 10 if compact else 13)
	var header := layout.get_child(0) as HBoxContainer
	(header.get_child(0) as Label).add_theme_font_size_override("font_size", 32 if compact else 48)
	_fit_selection_button(header.get_child(1), compact)
	return compact


func _fit_selection_button(button: Button, compact: bool) -> void:
	button.custom_minimum_size.y = 40 if compact else 46
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var style := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.content_margin_top = 6 if compact else 11
		style.content_margin_bottom = style.content_margin_top
		button.add_theme_stylebox_override(state, style)


func _bind_page_resize(layout: Control, fit: Callable) -> void:
	resized.connect(fit)
	layout.tree_exiting.connect(func():
		if resized.is_connected(fit):
			resized.disconnect(fit)
	)
	fit.call()


func _seed_editor(layout: VBoxContainer) -> void:
	var section := HBoxContainer.new()
	section.add_theme_constant_override("separation", 13)
	layout.add_child(section)
	section.add_child(_label("Run seed", 16, GOLD))
	_seed_input = LineEdit.new()
	_seed_input.name = "RunSeed"
	_seed_input.placeholder_text = "Random unless entered"
	_seed_input.max_length = 10
	_seed_input.custom_minimum_size = Vector2(222, 40)
	_seed_input.text = _seed_text
	_seed_input.text_changed.connect(_seed_changed)
	section.add_child(_seed_input)
	_seed_warning = _label("", 14, CORAL)
	_seed_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_seed_warning.size_flags_horizontal = SIZE_EXPAND_FILL
	section.add_child(_seed_warning)
	_seed_changed(_seed_text)


func _seed_changed(value: String) -> void:
	_seed_text = value
	var valid := _seed_is_valid()
	_seed_warning.text = "" if valid else "Enter a whole number from 1 to 4294967295."
	for button in _start_buttons:
		button.disabled = not valid


func _seed_is_valid() -> bool:
	var seed_value := _seed_text.strip_edges()
	return seed_value.is_empty() or (seed_value.is_valid_int() and int(seed_value) >= 1 and int(seed_value) <= 4294967295)


func _launch(difficulty: String) -> void:
	if _seed_is_valid() and _run.can_start(difficulty, _location):
		start_requested.emit(int(_seed_text), difficulty, _location)


func _resume_caption() -> String:
	var location: String = _run.data.get("location", "brass")
	var region: Dictionary = REGIONS.get(location, REGIONS.brass)
	return "%s  ·  %s" % [region.name, str(_run.data.get("difficulty", "easy")).capitalize()]


func _region_status(id: String, available: bool) -> String:
	if available:
		return "Available"
	return "Locked" if REGIONS[id].implemented else "Coming soon"


func _region_hint(id: String) -> String:
	return REGIONS[id].unlock


func _difficulty_status(difficulty: String, available: bool) -> String:
	if not available:
		return "Locked"
	var profile_key := ""
	match _location:
		"brass":
			profile_key = {"easy": "medium_unlocked", "medium": "hard_unlocked", "hard": "brass_hard_cleared"}[difficulty]
		"glass":
			profile_key = {"easy": "glass_medium_unlocked", "medium": "glass_hard_unlocked", "hard": "glass_hard_cleared"}[difficulty]
		"crown":
			profile_key = {"easy": "crown_medium_unlocked", "medium": "crown_hard_unlocked", "hard": "crown_hard_cleared"}[difficulty]
		"moonwreck":
			profile_key = {"easy": "moonwreck_medium_unlocked", "medium": "moonwreck_hard_unlocked", "hard": "moonwreck_hard_cleared"}[difficulty]
	if _run.profile.get(profile_key, false):
		return "Mastered" if _location in ["glass", "crown", "moonwreck"] and difficulty == "hard" else "Cleared"
	return "Available"


func _difficulty_hint(difficulty: String) -> String:
	if difficulty == "easy":
		return "Begin a solo expedition."
	if difficulty == "medium":
		return "Clear %s Easy to unlock." % REGIONS[_location].name
	if _location == "brass":
		return "Defeat the Gilded Marshal in Brass Frontier Medium."
	return "Clear %s Medium to unlock." % REGIONS[_location].name


func _backdrop(art: String, fallback: String, brightness: float) -> void:
	var base := ColorRect.new()
	base.color = INK
	base.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(base)
	base.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_image(self, art, fallback, Color(brightness, brightness, brightness))


func _gradient(parent: Control, colors: Array[Color], offsets: Array[float]) -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colors)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 512
	texture.height = 4
	var overlay := TextureRect.new()
	overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	overlay.texture = texture
	overlay.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _image(parent: Control, file: String, fallback: String, tint: Color, stretch := TextureRect.STRETCH_KEEP_ASPECT_COVERED) -> void:
	var path := "res://assets/" + file
	if not ResourceLoader.exists(path):
		if fallback.is_empty():
			return
		path = "res://assets/" + fallback
		if not ResourceLoader.exists(path):
			return
	var picture := TextureRect.new()
	picture.texture = load(path)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = stretch
	picture.modulate = tint
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _body() -> VBoxContainer:
	var margin := _inset(self, 44, 31)
	var layout := _stack(13)
	margin.add_child(layout)
	return layout


func _header(layout: VBoxContainer, title: String, back: String, callback: Callable) -> void:
	var row := HBoxContainer.new()
	layout.add_child(row)
	var label := _label(title, 48, IVORY, true)
	label.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(label)
	var button := _button("‹  " + back, callback)
	button.name = "Back"
	button.custom_minimum_size.x = 122
	button.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(button)
	layout.add_child(_rule())


func _card(parent: Control, highlighted: bool) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	panel.custom_minimum_size.x = 160
	panel.add_theme_stylebox_override("panel", _box(Color("#182837"), BRASS if highlighted else Color("#53616a"), 10, 4))
	parent.add_child(panel)
	var contents := _stack(0)
	panel.add_child(contents)
	return contents


func _card_copy(card: VBoxContainer, minimum_height: int, expand := false) -> VBoxContainer:
	var padding := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		padding.add_theme_constant_override("margin_" + side, 13)
	padding.custom_minimum_size.y = minimum_height
	if expand:
		padding.size_flags_vertical = SIZE_EXPAND_FILL
	card.add_child(padding)
	var copy := _stack(8)
	padding.add_child(copy)
	return copy


func _art_frame(parent: VBoxContainer, file: String, fallback: String, active: bool, portrait: bool) -> Control:
	var panel := Panel.new()
	panel.clip_contents = true
	panel.custom_minimum_size.y = 350 if portrait else 235
	var tint := Color.WHITE if active else Color("#a0a9ae")
	panel.add_theme_stylebox_override("panel", _box(Color("#101d28") * tint, BRASS, 6, 0))
	parent.add_child(panel)
	var stretch := TextureRect.STRETCH_KEEP_ASPECT_COVERED if portrait else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image(panel, file, fallback, tint, stretch)
	if not active:
		GameIcons.lock_badge(panel, 104.0 if portrait else 86.0)
	var edge := Panel.new()
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	panel.add_child(edge)
	edge.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var metal := _box(Color.TRANSPARENT, BRASS if active else Color("#6d695e"), 4, 0)
	metal.set_border_width_all(2)
	edge.add_theme_stylebox_override("panel", metal)
	return panel


func _inset(parent: Control, x: int, y: int) -> MarginContainer:
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, x)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, y)
	parent.add_child(margin)
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	return margin


func _stack(separation: int) -> VBoxContainer:
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", separation)
	return stack


func _space(height: int) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size.y = height
	return spacer


func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = Color("#9c744b")
	line.custom_minimum_size.y = 1
	line.mouse_filter = MOUSE_FILTER_IGNORE
	return line


func _wrap(value: String, points: int, color: Color) -> Label:
	var label := _label(value, points, color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _label(value: String, points: int, color: Color, display := false) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", points)
	label.add_theme_color_override("font_color", color)
	if display:
		label.add_theme_font_override("font", _display_font)
	return label


func _button(caption: String, activate: Callable, primary := false, quiet := false) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 46
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.pressed.connect(activate)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", IVORY if not quiet else MUTED)
	button.add_theme_color_override("font_hover_color", IVORY)
	button.add_theme_color_override("font_disabled_color", MUTED)
	var fill := Color("#594027") if primary else NAVY
	var stroke := GOLD if primary else Color("#627379")
	button.add_theme_stylebox_override("normal", _box(fill, stroke, 5, 11))
	button.add_theme_stylebox_override("hover", _box(fill.lightened(0.18), GOLD, 5, 11))
	button.add_theme_stylebox_override("pressed", _box(fill.darkened(0.18), GOLD, 5, 11))
	button.add_theme_stylebox_override("disabled", _box(Color("#202b35"), Color("#425460"), 5, 11))
	var focus := _box(Color.TRANSPARENT, TEAL, 5, 0)
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", focus)
	return button


func _box(fill: Color, border: Color, radius: int, margin: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(radius)
	style.content_margin_left = margin
	style.content_margin_right = margin
	style.content_margin_top = margin
	style.content_margin_bottom = margin
	return style
