extends SceneTree

const Arena = preload("res://arena.tscn")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const ClassMasteries = preload("res://scripts/class_masteries.gd")
const CombatIcons = preload("res://scripts/combat_icons.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")
const GameIcons = preload("res://scripts/game_icons.gd")
const RecruitLoadouts = preload("res://scripts/recruit_loadouts.gd")
const Six = preload("res://scripts/six_class_tiles.gd")
const TilePacking = preload("res://scripts/tile_packing.gd")
const GameActionMenu = preload("res://scripts/game_action_menu.gd")
const CombatAudio = preload("res://scripts/combat_audio.gd")
const KITS := {"breaker": "earthshaker", "hexwright": "threadweaver", "wayfarer": "veilrunner",
	"cantor": "resonant", "apothecary": "physician", "rune_smith": "glyphwright"}
const LEGACY_STARTERS := {"breaker": "breaker_maul", "hexwright": "grapple", "wayfarer": "blink",
	"cantor": "signal_flare", "apothecary": "snap_shot", "rune_smith": "slam"}
const REMOVED_COMMONS := {"breaker": "pike_thrust", "hexwright": "pike_thrust", "wayfarer": "jab",
	"cantor": "shield_tap", "apothecary": "shield_tap", "rune_smith": "snap_shot"}
const LEGACY_KITS := {
	"breaker": [["breaker_maul", "shove"], ["shield_tap", "breaker_maul"], ["shot", "domino_maul"]],
	"hexwright": [["grapple", "shrapnel"], ["line_guard", "grapple"], ["severing_tether", "pike_thrust"]],
	"wayfarer": [["blink", "finishing_cut"], ["cover", "blink"], ["veil_step", "mirror_dart"]],
	"cantor": [["signal_flare", "shot"], ["cover", "signal_flare"], ["echo_chime", "guard_refrain"]],
	"apothecary": [["snap_shot", "finishing_cut"], ["pilgrim_aid", "snap_shot"], ["tonic_dart", "catalyst_flask"]],
	"rune_smith": [["slam", "snap_shot"], ["guard", "slam"], ["hammer_stamp", "quick_etch"]],
}

var failures: Array[String] = []
var saves: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	_check_catalog()
	for hero: String in KITS:
		_check_progression(hero)
		_check_seeded_recruit(hero)
	var game = Arena.instantiate()
	root.add_child(game)
	await _settle()
	game.set_physics_process(false)
	for hero: String in KITS:
		for size_value: Vector2i in [Vector2i(1280, 800), Vector2i(856, 535)]:
			root.size = size_value
			await _check_masteries(game, hero)
		await _check_previews(game, hero)
		await _check_reward_forge(game, hero)
		await _check_long_reward(game, hero)
	_check_root_audio()
	await _check_audio_menu()
	await _save_icon_gallery()
	game.queue_free()
	await _settle()
	for path: String in saves:
		for suffix: String in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Six-class integration:all216 reward/hover forms,24 icons, earned masteries, legacy/new kits, every family reward/rest branch advancement, support stats, sound mapping and compact UI passed.")
	quit(0 if failures.is_empty() else 1)


func _check_catalog() -> void:
	var forms := 0
	var textures := {}
	for hero: String in KITS:
		var run := _fresh(hero)
		var deck := ClassDecks.common(hero)
		_check(deck.size() == (21 if hero == "breaker" else 20), hero + " preserves its class deck and any additive viability option.")
		_check(deck.all(func(id: String): return deck.count(id) == 1), hero + " has no duplicate Common roots.")
		for id: String in Six.BY_CLASS[hero]:
			_check(id in deck and id in ClassDecks.specialties(hero), id + " is a real specialty in its class deck.")
			for other: String in ClassDecks.DECKS:
				_check(other == hero or id not in ClassDecks.common(other), id + " stays exclusive to its class draft.")
			_check(id in run._class_reward_pool(hero, 0, []) and id in run._class_shop_deck(hero), id + " is available in rewards and shops.")
			var tiers: Array = ArenaSim.FORGE_FAMILIES[id]
			_check(tiers.map(func(tier: Array): return tier.size()) == [1, 2, 2, 2, 2], id + " keeps the shared forge shape.")
			for rank in range(5):
				var pool := run._class_reward_pool(hero, rank, [[_tile(id, 0)]])
				for form: String in tiers[rank]:
					forms += 1
					_check(form in pool, form + " becomes available when its family is owned.")
					_check(GameIcons.tile_origin(form, ArenaSim.TILES[form]) == hero, form + " has its owner badge.")
					if rank < 4:
						_check(TilePacking.next_options(form) == tiers[rank + 1], form + " can choose either next branch.")
			var texture := GameIcons.icon(GameIcons.tile(id, ArenaSim.TILES[id]))
			_check(texture != null and not textures.has(texture.resource_path if texture != null else ""), id + " has distinct imported artwork.")
			if texture != null:
				textures[texture.resource_path] = true
	_check(forms == 216, "Twenty-four new roots supply216 forms.")
	var tonic: Dictionary = ArenaSim.TILES.prism_tonic
	var corner: Dictionary = CombatIcons.tile_corner_stat(tonic)
	_check(corner.get("id") == "heal" and corner.get("amount") == 10 and CombatIcons.tile_attack_damage(tonic) == 0,
		"Prism Tonic shows its10HP total healing budget with the healing icon, not a zero damage sword.")
	_check(GameIcons.tile_stats(tonic).contains("10") and CombatIcons.tile_heal_info(tonic).detail.contains("total healing"),
		"Prism's reward and timeline details explain its finite shared healing budget.")
	_check(not CombatIcons.tile_heal_info(ArenaSim.TILES.renewal_dart).detail.contains("overflow Guard"),
		"Renewal describes its overflow damage rather than promising implicit Guard.")
	_check(CombatIcons.tile_heal_info(ArenaSim.TILES.bloom_flask).detail.contains("actually damaged"),
		"Bloom healing is tied to actually damaged foes, not just nearby living foes.")



func _check_progression(hero: String) -> void:
	var run := _fresh(hero)
	_check(run.mastery_offers().is_empty(), hero + " keeps masteries behind earned progression.")
	run.profile.mastered_classes.append(hero)
	var options := ClassMasteries.options(hero)
	_check(options.size() == 4, hero + " has four optional mastery choices.")
	for option: Dictionary in options:
		_check(run.choose_mastery(option.id) and run.selected_mastery() == option.id, "Equip " + option.id)
		_check(run.save() and run.load_save(run.save_path) and run.selected_mastery() == option.id, option.id + " survives restart.")
	_check(run.choose_mastery(""), "Masteries can remain unequipped.")
	_check(run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter(hero)), "Prepare saved legacy equipment.")
	var legacy: String = REMOVED_COMMONS[hero]
	_check(legacy not in ClassDecks.common(hero), "The legacy save fixture uses a root removed from this draft deck.")
	run.loadout.lanes[0] = [_tile(legacy, 0)]
	_check(run.save() and run.load_save(run.save_path) and run.loadout.lanes[0].any(func(item: Dictionary): return item.id == legacy),
		"Previously owned shared tiles stay usable after deck replacement.")


func _check_seeded_recruit(hero: String) -> void:
	var seen := false
	var options := RecruitLoadouts.choices(hero)
	_check(ClassDecks.starter(hero) == LEGACY_STARTERS[hero], hero + " preserves its original starter ID.")
	_check(options.slice(0, 3).map(func(kit: Dictionary): return kit.tiles) == LEGACY_KITS[hero], hero + " preserves all three legacy tile pairs and their order.")
	_check(options.size() == 4 and options.map(func(kit: Dictionary): return kit.id) == ["assault", "support", "specialty", KITS[hero]],
		hero + " retains all three legacy kit IDs and adds one new kit.")
	# Exercise a saved pending pair from the old three-kit sampler explicitly.
	var legacy_run := _fresh("warden", 7)
	_check(legacy_run.choose_relic("pocket_bell") and legacy_run.choose_starter(ClassDecks.starter("warden"))
		and legacy_run.finish_combat(true, 100) and legacy_run.reward("skip"), "Prepare old pending kit save.")
	legacy_run.data.phase = "recruit"
	legacy_run.data.offers = [hero]
	_check(legacy_run.choose_recruit(hero), "Choose the old-pair recruit.")
	legacy_run.data.recruit_kits = ["support", "specialty"]
	_check(legacy_run.save() and legacy_run.load_save(legacy_run.save_path)
		and legacy_run.recruit_loadout_offers().map(func(kit: Dictionary): return kit.id) == ["support", "specialty"],
		"Old pending kit IDs retain exact saved order after the fourth kit is added.")
	_check(legacy_run.choose_recruit_loadout("specialty")
		and legacy_run.loadout.lanes[1].map(func(item: Dictionary): return item.id) == LEGACY_KITS[hero][2],
		"Old pending specialty kit equips its original tiles after reload.")
	for seed_value in range(1, 49):
		var run := _fresh("warden", seed_value)
		_check(run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter("warden"))
			and run.finish_combat(true, 100) and run.reward("skip"), "Prepare a valid one-hero inventory before recruitment.")
		run.data.phase = "recruit"
		run.data.offers = [hero]
		_check(run.choose_recruit(hero), "Choose the recruit fixture.")
		var offers := run.recruit_loadout_offers()
		_check(offers.size() == 2 and offers[0].id != offers[1].id, "Recruit draft still has two different seeded choices.")
		if not offers.any(func(kit: Dictionary): return kit.id == KITS[hero]):
			continue
		seen = true
		_check(run.save() and run.load_save(run.save_path) and run.recruit_loadout_offers() == offers, "New pending kit pair preserves its exact saved order.")
		_check(run.choose_recruit_loadout(KITS[hero]) and run.loadout.lanes[1].map(func(item: Dictionary): return item.id) == RecruitLoadouts.OPTIONS[hero][KITS[hero]].tiles,
			"New kit equips its actual two tiles after reload.")
		break
	_check(seen, hero + " new kit is naturally reachable through the seeded recruit sampler.")


func _check_masteries(game: Control, hero: String) -> void:
	var run := _fresh(hero)
	run.profile.mastered_classes.append(hero)
	game.run = run
	game.campaign = false
	game.frontier_screen.render(run, "masteries")
	await _settle()
	var viewport := root.get_visible_rect().grow(1)
	for option: Dictionary in ClassMasteries.options(hero):
		var card := game.frontier_screen.find_child("MasteryCard_" + option.id, true, false) as Control
		var button := game.frontier_screen.find_child("MasteryOption_" + option.id, true, false) as Button
		if not _check(card != null and button != null, "Real mastery card exists: " + option.id):
			continue
		var details := card.find_child("MasteryDetails", true, false) as RichTextLabel
		_check(viewport.encloses(card.get_global_rect()) and viewport.encloses(button.get_global_rect()), option.id + " fits the compact viewport.")
		_check(details.fit_content and not details.scroll_active and details.size.y + 1 >= details.get_content_height(), option.id + " shows full text.")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://six-masteries-%s-%dx%d.png" % [hero, root.size.x, root.size.y])
	var fourth: String = ClassMasteries.options(hero)[3].id
	var action := game.frontier_screen.find_child("MasteryOption_" + fourth, true, false) as Button
	if action != null:
		action.pressed.emit()
		await _settle()
		_check(run.selected_mastery() == fourth, "The real fourth mastery button equips its saved choice.")


func _check_previews(game: Control, hero: String) -> void:
	for base: String in Six.BY_CLASS[hero]:
		for tier: Array in ArenaSim.FORGE_FAMILIES[base]:
			for id: String in tier:
				var spec: Dictionary = ArenaSim.TILES[id]
				var preview: Control = game.frontier_screen.tile_hover_card(id, hero, "")
				root.add_child(preview)
				var detail := preview.find_child("ChoiceDetails", true, false) as RichTextLabel
				_check(detail != null and detail.fit_content and not detail.scroll_active and detail.get_parsed_text() == spec.description,
					id + " shares its full description between reward and hover.")
				var attack := preview.find_child("AttackStat", true, false) as HBoxContainer
				if spec.damage > 0:
					_check(attack != null and (attack.get_child(1) as Label).text == str(CombatIcons.tile_attack_damage(spec)), id + " shows its actual base damage.")
				else:
					var healing := preview.find_child("HealStat", true, false) as HBoxContainer
					_check(attack == null and healing != null and (healing.get_child(1) as Label).text == str(spec.six_triage_budget),
						id + " shows its real healing budget and no fake sword value.")
				preview.free()


func _check_reward_forge(game: Control, hero: String) -> void:
	for id: String in Six.BY_CLASS[hero]:
		var run := _fresh(hero)
		game.run = run
		_check(run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter(hero)) and run.finish_combat(true, 100), "Begin a real reward phase.")
		var width: int = ArenaSim.TILES[id].width
		# Keep a valid attack when combining three support tonics.
		run.loadout.lanes[0] = [_tile(id, 0), _tile(id, width), _tile("jab", width * 2)]
		run.data.offers = [id, Six.BY_CLASS[hero][(Six.BY_CLASS[hero].find(id) + 1) % 4], Six.BY_CLASS[hero][(Six.BY_CLASS[hero].find(id) + 2) % 4]]
		game.run_return()
		await _settle()
		var button := game.frontier_screen.find_child("RewardTile_" + id, true, false) as Button
		if not _check(button != null, "New-family reward uses a real reward button: " + id):
			continue
		button.pressed.emit()
		await _settle()
		_check(run.data.has("reward_combine") and game.forge_screen.visible, "Third matching reward opens combine: " + id)
		var next: String = TilePacking.next_options(id)[0]
		game.forge_choose(next)
		await _settle()
		_check(run.data.phase == "map" and run.loadout.lanes[0].filter(func(item: Dictionary): return item.id == next).size() == 1
			and run.loadout.lanes[0].filter(func(item: Dictionary): return item.id == id).is_empty()
			and run.loadout.lanes[0].any(func(item: Dictionary): return item.id == "jab"),
			"Reward combine leaves one chosen upgrade and preserves the separate valid attack: " + id)
		for tier in range(2, 5):
			var item: Dictionary = run.loadout.lanes[0].filter(func(owned: Dictionary): return owned.id == next)[0]
			var source := {"id": item.id, "start": item.start, "lane": 0}
			next = TilePacking.next_options(item.id)[tier % 2]
			run.data.phase = "rest"
			run.data.node = run.data.layers[FrontierRun.NODES_PER_SEGMENT - 2][0]
			_check(run.choose_camp_upgrade(source, next), "Rest advances one tile without matching copies: " + id)
		_check(ArenaSim.TILES[next].rarity == "legendary" and run.save() and run.load_save(run.save_path)
			and run.loadout.lanes[0].any(func(item: Dictionary): return item.id == next),
			"Switching branches through Legendary persists exact equipment: " + id)



func _fresh(hero: String, seed_value := 1) -> FrontierRun:
	var run := FrontierRun.new()
	var path := "user://six-integration-%d-%d.json" % [Time.get_ticks_usec(), saves.size()]
	saves.append(path)
	run.load_save(path)
	run.profile.medium_unlocked = true
	_check(run.start_run(seed_value, "medium"), "Start the isolated integration run.")
	run.data.offers = [hero]
	_check(run.choose_hero(hero), "Choose the integration hero.")
	return run


func _check_audio_menu() -> void:
	var was_enabled := CombatAudio.enabled()
	var prior_volume := CombatAudio.volume_percent()
	var host := Control.new()
	root.add_child(host)
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu := GameActionMenu.new()
	host.add_child(menu)
	menu.configure(host)
	host.add_child(menu.trigger)
	menu.trigger.position = Vector2(root.size.x - 65, 14)
	menu.open()
	await _settle()
	var toggle := menu.find_child("CombatSoundToggle", true, false) as CheckButton
	var slider := menu.find_child("CombatVolume", true, false) as HSlider
	_check(toggle != null and slider != null and menu.is_open(), "Sound controls are available in the existing top-right menu.")
	if toggle != null and slider != null:
		toggle.button_pressed = false
		_check(not CombatAudio.enabled() and not slider.editable and menu.is_open(), "Mute updates without closing the menu.")
		toggle.button_pressed = true
		slider.value = 35
		_check(CombatAudio.enabled() and CombatAudio.volume_percent() == 35 and menu.is_open(), "Volume updates without closing the menu.")
		_check(root.get_visible_rect().grow(1).encloses(menu.panel.get_global_rect()), "Audio controls stay within the compact viewport.")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://six-audio-menu-856x535.png")
	CombatAudio.set_enabled(was_enabled)
	CombatAudio.set_volume_percent(prior_volume)
	host.queue_free()
	await _settle()


func _tile(id: String, start: int) -> Dictionary:
	return {"id": id, "start": start, "target": "nearest"}


func _settle() -> void:
	await process_frame
	await process_frame


func _check(value: bool, message: String) -> bool:
	if not value:
		failures.append(message)
	return value


func _check_long_reward(game: Control, hero: String) -> void:
	root.size = Vector2i(856, 535)
	var run := _fresh(hero)
	_check(run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter(hero)) and run.finish_combat(true, 100), "Prepare long reward layout.")
	var longest: Array[String] = []
	for base: String in Six.BY_CLASS[hero]:
		var pair: Array = ArenaSim.FORGE_FAMILIES[base][4]
		longest.append(pair[0] if str(ArenaSim.TILES[pair[0]].description).length() >= str(ArenaSim.TILES[pair[1]].description).length() else pair[1])
	longest.sort_custom(func(a: String, b: String): return str(ArenaSim.TILES[a].description).length() > str(ArenaSim.TILES[b].description).length())
	run.data.offers = longest.slice(0, 3)
	game.run = run
	game.run_return()
	await _settle()
	await _settle()
	var field: Rect2 = game.arena.get_global_rect().intersection(root.get_visible_rect()).grow(1)
	for id: String in run.data.offers:
		var action := game.frontier_screen.find_child("RewardTile_" + id, true, false) as Button
		if not _check(action != null, "Real long reward card: " + id):
			continue
		var details := action.get_parent().find_child("ChoiceDetails", true, false) as RichTextLabel
		_check(details != null and details.fit_content and not details.scroll_active
			and details.get_theme_font_size("normal_font_size") >= 13
			and details.get_parsed_text() == ArenaSim.TILES[id].description
			and details.get_content_height() <= details.size.y + 1,
			id + " keeps its complete cumulative Legendary description without internal scrolling.")
		_check(field.encloses(action.get_global_rect()), id + " remains inside the actual clipped compact reward arena.")
	for name: String in ["SkipReward", "RerollReward"]:
		var action := game.frontier_screen.find_child(name, true, false) as Button
		_check(action != null and action.is_visible_in_tree() and field.encloses(action.get_global_rect()),
			"%s %s remains below full copy: action=%s field=%s." % [hero, name, action.get_global_rect() if action != null else Rect2(), field])
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://six-reward-long-%s-856x535.png" % hero)


func _check_root_audio() -> void:
	var expected := {
		"breaker": ["seismic_swing", "fracture_crack"], "hexwright": ["gravity_weave", "orbit_chime"],
		"wayfarer": ["veil_cut", "veil_wisp"], "cantor": ["brass_crescendo", "choral_note"],
		"apothecary": ["tonic_chime", "siphon_draw", "flask_bloom"], "rune_smith": ["rune_hammer", "sigil_spark"],
	}
	var audio := CombatAudio.new()
	audio.allow_playback = false
	for hero: String in Six.BY_CLASS:
		for id: String in Six.BY_CLASS[hero]:
			audio.reset()
			var cue := {"kind": "hero_cast", "actor": "hero_0", "target": "enemy_0", "tile": id, "tick": 1,
				"from": Vector2(200, 200), "to": Vector2(400, 200)}
			var planned: Array = audio.present([], [], [cue], 1)
			_check(planned.size() == 1 and planned[0].sound in expected[hero], id + " selects its class instrument rather than a generic fallback.")
			if not planned.is_empty():
				var wave := load("res://assets/audio/%s.wav" % planned[0].sound) as AudioStreamWAV
				_check(wave != null and wave.get_length() > 0.0, id + " has an imported playable original instrument.")
			cue.tick = 2
			cue.six_supplemental = true
			audio._preparations["hero_0"] = "newer-own-cast"
			var hit := {"kind": "hit", "actor": "hero_0", "target": "enemy_0", "tile": id, "tick": 2,
				"amount": 5, "blocked": 0, "critical": false, "to": Vector2(400, 200)}
			planned = audio.present([], [hit], [cue], 2)
			_check(planned.size() == 1 and planned[0].sound in ["metal_impact", "heavy_impact"]
				and audio._preparations.get("hero_0") == "newer-own-cast",
				id + " supplemental contact plays only its impact and preserves a newer preparation.")
			_check(audio.present([], [hit], [cue], 2).is_empty(), id + " does not replay supplemental sound when the frame is repainted.")
	audio.free()


func _save_icon_gallery() -> void:
	if DisplayServer.get_name() == "headless":
		return
	root.size = Vector2i(1280, 800)
	var background := ColorRect.new()
	background.color = Color("#0e1920")
	root.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	background.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 20)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 12)
	margin.add_child(rows)
	var heading := Label.new()
	heading.text = "Six classes · twenty-four exclusive ability families"
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color("#e7c689"))
	rows.add_child(heading)
	for hero: String in Six.BY_CLASS:
		var row := HBoxContainer.new()
		row.custom_minimum_size.y = 105
		row.add_theme_constant_override("separation", 12)
		rows.add_child(row)
		var label := Label.new()
		label.custom_minimum_size.x = 145
		label.text = ArenaSim.HERO_CLASSES[hero].label
		label.add_theme_font_size_override("font_size", 18)
		row.add_child(label)
		for id: String in Six.BY_CLASS[hero]:
			var card := VBoxContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(card)
			var art := TextureRect.new()
			art.texture = GameIcons.icon(GameIcons.tile(id, ArenaSim.TILES[id]))
			art.custom_minimum_size = Vector2(76, 70)
			art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			card.add_child(art)
			var name := Label.new()
			name.text = ArenaSim.TILES[id].label
			name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name.add_theme_font_size_override("font_size", 14)
			card.add_child(name)
	await _settle()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://six-class-icon-gallery.png")
	background.queue_free()
	await _settle()
