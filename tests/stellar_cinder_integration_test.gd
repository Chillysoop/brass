extends SceneTree

const Arena = preload("res://arena.tscn")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const ClassMasteries = preload("res://scripts/class_masteries.gd")
const CombatIcons = preload("res://scripts/combat_icons.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")
const GameIcons = preload("res://scripts/game_icons.gd")
const RecruitLoadouts = preload("res://scripts/recruit_loadouts.gd")
const Stellar = preload("res://scripts/stellar_cinder_tiles.gd")
const TilePacking = preload("res://scripts/tile_packing.gd")
const GameActionMenu = preload("res://scripts/game_action_menu.gd")
const CombatAudio = preload("res://scripts/combat_audio.gd")
const KITS := {"starshot": "starfall", "cinder_mage": "firebrand"}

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
	await _check_audio_menu()
	game.queue_free()
	await _settle()
	for path: String in saves:
		for suffix: String in ["", ".bak", ".tmp"]:
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Starshot/Cinder decks, all72 full previews, damage totals, four masteries, earned gating, saved recruit kits and reward/rest progression passed.")
	quit(0 if failures.is_empty() else 1)


func _check_catalog() -> void:
	var forms := 0
	var textures := {}
	for hero: String in KITS:
		var run := _fresh(hero)
		var deck := ClassDecks.common(hero)
		_check(deck.size() == (21 if hero == "cinder_mage" else 20), hero + " preserves its existing deck size.")
		_check(deck.all(func(id: String): return deck.count(id) == 1), hero + " has no duplicate Common roots.")
		for id: String in Stellar.BY_CLASS[hero]:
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
	_check(forms == 72, "Eight new roots supply seventy-two forms.")
	var volley := {"damage": 8, "volley_hits": 3, "volley_damage": 6, "width": 3}
	_check(CombatIcons.tile_attack_damage(volley) == 20 and CombatIcons.tile_attack_detail(volley).contains("8 + 2 × 6")
		and GameIcons.tile_stats(volley).contains("20 damage across 3 rounds"), "Volley corners, tooltip and reward totals include every round.")
	_check(GameIcons.critical_tooltip("slipstream_volley", "starshot").contains("Only the first round"), "Volleys explain fixed follow-up damage.")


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
	run.loadout.lanes[0].append(_tile("bash", 6))
	_check(run.save() and run.load_save(run.save_path) and run.loadout.lanes[0].any(func(item: Dictionary): return item.id == "bash"),
		"Previously owned shared tiles stay usable after deck replacement.")


func _check_seeded_recruit(hero: String) -> void:
	var seen := false
	var options := RecruitLoadouts.choices(hero)
	_check(options.size() == 4 and options.map(func(kit: Dictionary): return kit.id) == ["assault", "support", "specialty", KITS[hero]],
		hero + " retains all three legacy kit IDs and adds one new kit.")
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
		root.get_texture().get_image().save_png("user://stellar-masteries-%s-%dx%d.png" % [hero, root.size.x, root.size.y])
	var fourth: String = ClassMasteries.options(hero)[3].id
	var action := game.frontier_screen.find_child("MasteryOption_" + fourth, true, false) as Button
	if action != null:
		action.pressed.emit()
		await _settle()
		_check(run.selected_mastery() == fourth, "The real fourth mastery button equips its saved choice.")


func _check_previews(game: Control, hero: String) -> void:
	for base: String in Stellar.BY_CLASS[hero]:
		for tier: Array in ArenaSim.FORGE_FAMILIES[base]:
			for id: String in tier:
				var spec: Dictionary = ArenaSim.TILES[id]
				var preview: Control = game.frontier_screen.tile_hover_card(id, hero, "")
				root.add_child(preview)
				var detail := preview.find_child("ChoiceDetails", true, false) as RichTextLabel
				_check(detail != null and detail.fit_content and not detail.scroll_active and detail.get_parsed_text() == spec.description,
					id + " shares its full description between reward and hover.")
				var attack := preview.find_child("AttackStat", true, false) as HBoxContainer
				_check(attack != null and (attack.get_child(1) as Label).text == str(CombatIcons.tile_attack_damage(spec)), id + " shows its actual base damage.")
				preview.free()


func _check_reward_forge(game: Control, hero: String) -> void:
	var run := _fresh(hero)
	game.run = run
	_check(run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter(hero)) and run.finish_combat(true, 100), "Begin a real reward phase.")
	var id: String = Stellar.BY_CLASS[hero][0]
	var width: int = ArenaSim.TILES[id].width
	run.loadout.lanes[0] = [_tile(id, 0), _tile(id, width)]
	run.data.offers = [id, Stellar.BY_CLASS[hero][1], Stellar.BY_CLASS[hero][2]]
	game.run_return()
	await _settle()
	var button := game.frontier_screen.find_child("RewardTile_" + id, true, false) as Button
	if not _check(button != null, "New-family reward uses a real reward button."):
		return
	button.pressed.emit()
	await _settle()
	_check(run.data.has("reward_combine") and game.forge_screen.visible, "Third matching reward opens combine.")
	var next: String = TilePacking.next_options(id)[0]
	game.forge_choose(next)
	await _settle()
	_check(run.data.phase == "map" and run.loadout.lanes[0].size() == 1 and run.loadout.lanes[0][0].id == next, "Reward combine leaves exactly one chosen next-tier tile.")
	for tier in range(2, 5):
		var item: Dictionary = run.loadout.lanes[0][0]
		var source := {"id": item.id, "start": item.start, "lane": 0}
		next = TilePacking.next_options(item.id)[tier % 2]
		run.data.phase = "rest"
		run.data.node = run.data.layers[FrontierRun.NODES_PER_SEGMENT - 2][0]
		_check(run.choose_camp_upgrade(source, next), "Rest advances one new tile without matching copies.")
	_check(ArenaSim.TILES[next].rarity == "legendary" and run.save() and run.load_save(run.save_path)
		and run.loadout.lanes[0][0].id == next, "Switching branches through Legendary persists exact equipment.")


func _fresh(hero: String, seed_value := 1) -> FrontierRun:
	var run := FrontierRun.new()
	var path := "user://stellar-integration-%d-%d.json" % [Time.get_ticks_usec(), saves.size()]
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
		root.get_texture().get_image().save_png("user://stellar-audio-menu-856x535.png")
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
