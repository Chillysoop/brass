extends SceneTree

const Arena = preload("res://arena.tscn")
const Run = preload("res://scripts/frontier_run.gd")
const Regional = preload("res://scripts/regional_boss_relics.gd")
const Classes = preload("res://scripts/class_relics.gd")
const Decks = preload("res://scripts/class_decks.gd")

var failures: Array[String] = []
var path := "user://regional-boss-ui-%d.json" % Time.get_ticks_usec()
var game: Control
var model: Run
var art_paths := {}
var cards_checked := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	game = Arena.instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	model = game.run
	model.load_save(path)
	for key: String in model.profile:
		if key.ends_with("_unlocked"):
			model.profile[key] = true
	for hero: String in Run.CLASS_UNLOCKS:
		model.profile.meta.append("class_unlock_" + hero)
	for resolution: Vector2i in [Vector2i(1280, 800), Vector2i(854, 480)]:
		root.size = resolution
		await _settle()
		for location: String in Regional.BY_REGION:
			await _regional_cards(location, resolution)
		await _legacy_four_choice(resolution)
		await _third_recruit_choice(resolution)
	_check(art_paths.size() == 12, "All twelve regional relics have distinct loaded portrait resources.")
	_check(cards_checked == 24, "All twelve regional portraits and full descriptions are measured at both resolutions.")
	model.abandon_run()
	game.queue_free()
	await process_frame
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for message: String in failures:
		printerr(message)
	if failures.is_empty():
		print("Regional relic portraits/full rules, compact layout, old four-choice saves and one-click boss/third-hero class claims pass at 1280x800 and 854x480.")
	quit(0 if failures.is_empty() else 1)


func _regional_cards(location: String, resolution: Vector2i) -> void:
	if not _opening(location):
		return
	# Own the seven neutral fallbacks so the actual earned regional draft exposes
	# all three new portraits; no UI cards or new offers are hand-constructed.
	model.data.relics.append_array(Run.NEUTRAL_BOSS_RELICS)
	if not _win_boss(1):
		return
	var offers: Array = model.data.offers.duplicate()
	_check(offers.size() == 3 and offers.all(func(id: String): return id in Regional.BY_REGION[location]),
		"The earned controlled draft displays its three regional relics: " + location)
	_check(model.load_save(path) and model.data.offers == offers, "Saved regional offers retain their exact order.")
	game.run_return()
	await _settle()
	for id: String in offers:
		_card_checks(id, "BossRelic_", resolution)
		var card := game.frontier_screen.find_child("RelicChoice_" + id, true, false) as Control
		var portrait := card.find_child("RelicPortrait", true, false) as TextureRect if card != null else null
		if portrait != null and portrait.texture != null:
			art_paths[id] = portrait.texture.resource_path
		cards_checked += 1
	await _proof("boss-relic-%s-%dx%d" % [location, resolution.x, resolution.y])
	var owned: int = model.data.relics.size()
	var marks := int(model.profile.marks)
	await _click("BossRelic_" + str(offers[0]))
	_check(model.data.phase == "recruit" and model.data.relics.size() == owned + 1
		and model.data.relics.count(offers[0]) == 1 and int(model.profile.marks) == marks,
		"One real mouse click claims one regional relic and opens recruitment immediately.")
	_check(model.load_save(path) and model.data.phase == "recruit" and not model.choose_boss_relic(offers[1]),
		"The confirmed boss claim persists and cannot pay a second relic.")
	model.abandon_run()


func _legacy_four_choice(resolution: Vector2i) -> void:
	if not _opening("brass") or not _win_boss(1):
		return
	model.data.offers = Run.BOSS_RELICS.tollkeeper.duplicate()
	var offers: Array = model.data.offers.duplicate()
	_check(model.save() and model.load_save(path) and model.data.offers == offers,
		"The older saved four-choice Tollkeeper draft retains all four cards.")
	game.run_return()
	await _settle()
	for id: String in offers:
		_card_checks(id, "BossRelic_", resolution)
	await _proof("boss-relic-legacy-four-%dx%d" % [resolution.x, resolution.y])
	await _click("BossRelic_guild_ledger")
	_check(model.data.phase == "recruit" and "guild_ledger" in model.data.relics,
		"The saved historical Ledger card still advances with one click.")
	model.abandon_run()


func _third_recruit_choice(resolution: Vector2i) -> void:
	if not _opening("moonwreck") or not _win_boss(1) or not _claim_and_recruit():
		return
	# Record the first party opportunity through its real APIs before recruiting
	# hero three, so this checks the formerly run-global gate end to end.
	_enter(_elite(2))
	if not _check(model.finish_combat(true, _party_hp()) and model.party_elite_relic_draft(), "Prepare the Act II party opportunity."):
		return
	if not _check(model.choose_elite_relic(model.elite_relic_offers()[0].id) and _resolve_tiles(), "Resolve Act II's shared relic and both tile choices."):
		return
	if not _win_boss(2) or not _claim_and_recruit():
		return
	var newest: String = model.data.heroes.back().id
	var expected := Classes.id_for(newest)
	_enter(_elite(3))
	if not _check(model.finish_combat(true, _party_hp()) and model.party_elite_relic_draft(), "The third recruit opens a fresh class opportunity."):
		return
	var offers: Array = model.elite_relic_offers().duplicate(true)
	var tiles: Array = model.data.offers.duplicate()
	var queued: Array = model.data.reward_remaining.duplicate(true)
	_check(offers.size() == 3 and offers.back().id == expected and offers.back().owner == newest,
		"The newest living third hero owns the reserved class relic.")
	_check(model.load_save(path) and model.elite_relic_offers() == offers, "The saved third-hero offer retains its order and ownership.")
	game.run_return()
	await _settle()
	for offer: Dictionary in offers:
		_card_checks(offer.id, "EliteRelic_", resolution)
	var class_card := game.frontier_screen.find_child("RelicChoice_" + expected, true, false) as Control
	var owner := class_card.find_child("ClassRelicOwner", true, false) as Label if class_card != null else null
	_check(owner != null and owner.text == Run.HEROES[newest].label + " only", "The class portrait identifies its third-hero owner.")
	await _proof("elite-relic-third-hero-%dx%d" % [resolution.x, resolution.y])
	var owned: int = model.data.relics.size()
	await _click("EliteRelic_" + expected)
	_check(model.data.phase == "reward" and model.elite_relic_offers().is_empty()
		and model.data.relics.size() == owned + 1 and expected in model.data.relics
		and model.data.offers == tiles and model.data.reward_remaining == queued
		and model.data.party_elite_relic_stages == [2, 3],
		"One real class-card click grants one relic and preserves all three original tile drafts.")
	_check(model.load_save(path) and model.data.offers == tiles and model.data.reward_remaining == queued,
		"The unchanged tile rewards persist after the third-hero relic claim.")
	model.abandon_run()


func _card_checks(id: String, prefix: String, resolution: Vector2i) -> void:
	var card := game.frontier_screen.find_child("RelicChoice_" + id, true, false) as PanelContainer
	if not _check(card != null, "A real card exists for " + id):
		return
	var portrait := card.find_child("RelicPortrait", true, false) as TextureRect
	var details := card.find_child("ChoiceDetails", true, false) as RichTextLabel
	var button := card.find_child(prefix + id, true, false) as Button
	var viewport := root.get_visible_rect().grow(1.0)
	_check(card.get_theme_stylebox("panel") is StyleBoxEmpty, "Relic portraits retain their outline-free presentation: " + id)
	_check(portrait != null and portrait.texture != null and portrait.texture.get_width() > 0
		and portrait.texture.get_height() > 0, "The portrait loads for " + id)
	if portrait != null and portrait.texture != null:
		if id in Regional.IDS:
			_check(not portrait.texture.resource_path.is_empty(), "The individual regional portrait resource loads for " + id)
		elif portrait.texture is AtlasTexture:
			var atlas := portrait.texture as AtlasTexture
			_check(atlas.atlas != null and atlas.region.has_area(), "The historical relic's valid atlas region loads for " + id)
	_check(details != null and details.get_parsed_text() == Run.RELICS[id].description
		and details.get_theme_font_size("normal_font_size") >= 13 and not details.scroll_active and details.fit_content
		and details.get_content_height() <= details.size.y + 2,
		"The full %s rules fit at readable size without internal scrolling at %dx%d." % [id, resolution.x, resolution.y])
	_check(button != null and button.is_visible_in_tree() and not button.disabled, "A visible enabled claim action exists for " + id)
	for control: Control in [card, portrait, details, button]:
		if control != null:
			_check(viewport.encloses(control.get_global_rect()), "The complete %s card stays within %dx%d: %s." % [id, resolution.x, resolution.y, control.get_global_rect()])
	for label: Label in card.find_children("*", "Label", true, false):
		_check(label.get_theme_font_size("font_size") >= 13 and viewport.encloses(label.get_global_rect())
			and label.get_visible_line_count() >= label.get_line_count(),
			"The full %s card title and ownership labels remain readable and visible." % id)
	for prior: String in art_paths:
		if prior != id and portrait != null and portrait.texture != null:
			_check(art_paths[prior] != portrait.texture.resource_path, "Different regional relics use distinct portraits: %s / %s." % [prior, id])


func _opening(location: String) -> bool:
	if not model.data.is_empty():
		model.abandon_run()
	return _check(model.start_run(42, "hard", location) and model.choose_preferred_hero("warden")
		and model.choose_relic("pocket_bell") and model.choose_starter(Decks.starter("warden"))
		and model.finish_combat(true, 100) and _resolve_tiles(), "Start the controlled regional expedition: " + location)


func _win_boss(stage: int) -> bool:
	_enter(model.data.layers[stage * Run.NODES_PER_SEGMENT - 1][0])
	return _check(model.finish_combat(true, _party_hp()) and _resolve_tiles() and model.data.phase == "boss_relic",
		"The actual nonfinal boss opens its relic choice after every Legendary pick.")


func _claim_and_recruit() -> bool:
	return _check(model.choose_boss_relic(model.data.offers[0]) and model.choose_recruit(model.data.offers[0])
		and model.choose_recruit_loadout(model.recruit_loadout_offers()[0].id), "Claim an offered relic and recruit the next hero normally.")


func _enter(node: Dictionary) -> void:
	model.data.node = node.duplicate(true)
	if node.id not in model.data.visited:
		model.data.visited.append(node.id)
	model.data.phase = "combat"
	_check(model.save(), "Save the controlled combat checkpoint.")


func _elite(stage: int) -> Dictionary:
	for row in range((stage - 1) * Run.NODES_PER_SEGMENT, stage * Run.NODES_PER_SEGMENT):
		for node: Dictionary in model.data.layers[row]:
			if node.type == "elite":
				return node
	return {}


func _party_hp() -> Array:
	return model.data.heroes.map(func(hero: Dictionary): return int(hero.hp))


func _resolve_tiles() -> bool:
	for index in range(4):
		if model.data.phase != "reward":
			return true
		if not model.reward("skip"):
			return false
	return model.data.phase != "reward"


func _click(name: String) -> void:
	var button := game.frontier_screen.find_child(name, true, false) as Button
	if not _check(button != null and button.is_visible_in_tree() and not button.disabled, "An enabled mouse target exists: " + name):
		return
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await _settle()


func _settle() -> void:
	for frame in range(8):
		await process_frame


func _proof(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s.png" % name)


func _check(value: bool, message: String) -> bool:
	if not value:
		failures.append(message)
	return value
