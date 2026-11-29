extends SceneTree

const Chart = preload("res://scripts/aether_chart_menu.gd")
const Run = preload("res://scripts/frontier_run.gd")
const Relics = preload("res://scripts/discovery_relics.gd")
const Icons = preload("res://scripts/game_icons.gd")
const Arena = preload("res://arena.tscn")
var failures: Array[String] = []
var path := "user://discovery-folios-%d.json" % Time.get_ticks_usec()
var chart: Control
var model: Run
var game: Control


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(856, 535)
	model = Run.new()
	model.save_path = path
	model.profile.marks = 50
	chart = Chart.new()
	root.add_child(chart)
	chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	chart.purchase_requested.connect(func(id: String):
		model.buy_meta(id)
		chart.render(int(model.profile.marks), _entries(model), model.data.is_empty()))
	chart.render(50, _entries(model), true)
	await _settle()
	_check(chart._section == "foundations" and chart._buttons.size() == 10, "The original ten-node Foundations chart remains the default.")
	for id: String in Chart.POINTS:
		_check(chart._point(id) == Chart.POINTS[id], "Existing foundation positions remain unchanged.")
	_press(chart, "ChartRelicFolios")
	await _settle()
	_check(chart._buttons.size() == 4 and Relics.GROUPS.keys().all(func(id: String): return chart._buttons.has(id)),
		"All four independently purchasable folios are visible on their own tab.")
	for folio: String in Relics.GROUPS:
		_press(chart, folio)
		await _settle()
		_layout_checks(folio)
		_check(chart._unlock.disabled == false and chart._detail_copy.text == Run.META_NODES[folio].description,
			"A folio shows its complete unlock description and can be bought without stat prerequisites.")
	await _proof("relic-folios-locked-856x535")
	await _preview_checks("restoration_folio")
	for folio: String in Relics.GROUPS:
		await _native_preview_checks(folio)
	_press(chart, "motion_folio")
	_press(chart, "UnlockUpgrade")
	await _settle()
	_check(model.profile.meta == ["motion_folio"] and int(model.profile.marks) == 40,
		"Buying a folio deducts only its10Marks and does not buy a stat node.")
	_check(model.unlocked_discovery_relics() == Relics.GROUPS.motion_folio and chart._section == "folios"
		and chart._unlock.disabled, "Exactly the purchased pair unlocks and the folio remains selected.")
	var restored := Run.new()
	_check(restored.load_save(path) and restored.unlocked_discovery_relics() == Relics.GROUPS.motion_folio,
		"Folio unlocks and remaining Marks persist between sessions.")
	_press(chart, "ChartFoundations")
	await _settle()
	_check(chart._buttons.size() == 10 and chart._selected == "stout_start", "Returning to Foundations restores its selected node.")
	model.profile.medium_unlocked = true
	_check(model.start_run(45, "medium"), "Start a fixture to verify purchases are locked during a run.")
	chart.render(int(model.profile.marks), _entries(model), false)
	_press(chart, "ChartRelicFolios")
	_press(chart, "cadence_folio")
	await _settle()
	var marks: int = model.profile.marks
	_check(chart._unlock.disabled and "current run" in chart._detail_requires.text, "The chart clearly disables purchases during an expedition.")
	chart.purchase_requested.emit("cadence_folio")
	_check(int(model.profile.marks) == marks and "cadence_folio" not in model.profile.meta, "The run model independently rejects an in-run folio purchase.")
	_check(model.abandon_run(), "Finish the test-only expedition.")
	model.profile.marks = 0
	chart.render(0, _entries(model), true)
	_press(chart, "restoration_folio")
	await _settle()
	_check(chart._unlock.disabled and "10" in chart._detail_requires.text, "Insufficient Marks retain a visible exact cost and disabled purchase.")
	_pool_checks()
	chart.queue_free()
	await _settle()
	if not OS.get_cmdline_user_args().has("--chart-only"):
		await _relic_drafts()
	for message: String in failures:
		printerr(message)
	if failures.is_empty():
		print("Relic folio purchase gates, saves, compact chart/tooltips, eight illustrated relic choices and complete descriptions passed.")
	quit(0 if failures.is_empty() else 1)


func _entries(run: Run) -> Array:
	var entries: Array = []
	for id: String in Run.META_NODES:
		var spec: Dictionary = Run.META_NODES[id]
		entries.append({"id": id, "label": spec.label, "description": spec.description, "cost": spec.cost,
			"prerequisites": spec.requires, "purchased": id in run.profile.meta,
			"available": spec.requires.all(func(parent: String): return parent in run.profile.meta),
			"branch": "Relic folio" if id in Relics.GROUPS else "Foundation", "kind": "Relic unlock" if id in Relics.GROUPS else "Upgrade"})
	return entries


func _layout_checks(folio: String) -> void:
	var viewport := root.get_visible_rect().grow(1)
	for node: Control in [chart._unlock, chart._detail_copy, chart._detail_title, chart._detail_state,
		chart._detail_requires, chart._back, chart._roster, chart._currency, chart._header_title]:
		_check(viewport.encloses(node.get_global_rect()), "Complete chart controls fit at856x535 for%s: %s." % [folio, node.get_global_rect()])
	_check(chart._detail_copy.get_theme_font_size("font_size") >= 13, "Folio text remains at least13px.")
	for marker: Control in chart._buttons.values():
		_check(viewport.encloses(marker.get_global_rect()), "All four folio lock targets stay on screen.")


func _preview_checks(folio: String) -> void:
	var preview: Control = chart._folio_preview(folio)
	root.add_child(preview)
	preview.position = Vector2(18, 80)
	preview.reset_size()
	await _settle()
	_check(root.get_visible_rect().grow(1).encloses(preview.get_global_rect()), "The complete two-relic preview fits without an oversized empty panel.")
	for id: String in Relics.GROUPS[folio]:
		var copy := preview.find_child("RelicRules_" + id, true, false) as Label
		_check(copy != null and copy.text == Relics.RELICS[id].description and copy.get_theme_font_size("font_size") >= 13
			and root.get_visible_rect().grow(1).encloses(copy.get_global_rect()), "Both full relic rules can be inspected before spending Marks.")
	await _proof("relic-folio-full-rules-856x535")
	preview.queue_free()
	await _settle()


func _native_preview_checks(folio: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var original_size := root.size
	var marker: Control = chart._buttons[folio]
	var motion := InputEventMouseMotion.new()
	motion.position = marker.get_global_rect().get_center()
	motion.global_position = motion.position
	root.push_input(motion)
	await create_timer(0.7).timeout
	await _settle()
	var popup: PopupPanel
	for child in marker.get_children():
		if child is PopupPanel:
			popup = child
	if _check(popup != null, "Native hover creates a real tooltip popup for%s." % folio):
		var content := popup.get_child(0) as Control
		var minimum := popup.get_contents_minimum_size()
		_check(popup.size.y <= ceili(minimum.y) + 2 and popup.size.x <= ceili(minimum.x) + 2,
			"Native%s popup shrinks to its wrapped rules without a blank lower area." % folio)
		_check(popup.size.y <= root.size.y and popup.size.x <= root.size.x,
			"Complete native%s tooltip fits the compact viewport." % folio)
		for id: String in Relics.GROUPS[folio]:
			var copy := content.find_child("RelicRules_" + id, true, false) as Label
			_check(copy != null and copy.text == Relics.RELICS[id].description
				and copy.get_theme_font_size("font_size") >= 13
				and Rect2(Vector2.ZERO, Vector2(popup.size)).grow(1).encloses(copy.get_global_rect()),
				"Native%s hover keeps the complete%s rules readable." % [folio, id])
		await _proof("relic-folio-native-%s-856x535" % folio)
	_check(root.size == original_size, "Tooltip fitting never resizes the main game window.")
	motion = InputEventMouseMotion.new()
	motion.position = Vector2(4, 4)
	motion.global_position = motion.position
	root.push_input(motion)
	await _settle()


func _pool_checks() -> void:
	var run := Run.new()
	run.save_path = path + ".pools.json"
	run.profile.medium_unlocked = true
	_check(run.unlocked_discovery_relics().is_empty(), "A new profile has none of the eight discovery relics unlocked.")
	run.profile.meta = Relics.GROUPS.keys()
	var all_ids := run.unlocked_discovery_relics()
	_check(all_ids.size() == 8 and Relics.IDS.all(func(id: String): return id in all_ids), "Four folios unlock exactly eight unique relics.")
	_check(run.start_run(91) and run.choose_preferred_hero("warden"), "Start a pool fixture.")
	_check(Relics.IDS.all(func(id: String): return id in run._available_relics() and id in run._available_elite_relics()),
		"Unlocked relics enter normal/shop and elite pools.")
	run.data.relics.append(Relics.IDS[0])
	_check(Relics.IDS[0] not in run._available_relics() and Relics.IDS[0] not in run._available_elite_relics(), "Owned relics cannot be offered again.")
	run.profile.meta = []
	_check(run.unlocked_discovery_relics().is_empty()
		and Relics.IDS.all(func(id: String): return id not in run._available_relics() and id not in run._available_elite_relics()),
		"Locked folios never leak relics into future pools.")
	_check(run.save(), "Save a legacy-owned relic without its optional folio.")
	var restored := Run.new()
	_check(restored.load_save(run.save_path) and Relics.IDS[0] in restored.data.relics,
		"An already-owned saved relic remains usable even if its folio is not recorded.")
	var seen := {}
	for seed_value in range(1, 97):
		var probe := Run.new()
		probe.save_path = path + ".starter.json"
		probe.profile.medium_unlocked = true
		probe.profile.meta = Relics.GROUPS.keys()
		_check(probe.start_run(seed_value) and probe.choose_preferred_hero("warden"), "Roll a real starter relic draft.")
		for id: String in probe.build_relic_offers():
			if id in Relics.IDS:
				seen[id] = true
	_check(seen.size() == 8, "All eight unlocked relics appear across real seeded starter drafts.")


func _draft_fixture(heroes: int) -> Run:
	var run := Run.new()
	run.save_path = path + ".draft-%d.json" % heroes
	run.profile.medium_unlocked = true
	_check(run.start_run(42) and run.choose_preferred_hero("warden") and run.choose_relic("pocket_bell")
		and run.choose_starter("shield_tap"), "Prepare a real combat reward checkpoint.")
	for index in range(1, heroes):
		var id: String = ["warden", "starshot", "apothecary"][index]
		run.data.heroes.append({"id": id, "hp": 100, "max_hp": 100})
		run.loadout.lanes.append([{"id": "shot", "start": 0, "target": "nearest"}])
		run.loadout.defaults.append("nearest")
	_check(run.finish_combat(true, run.data.heroes.map(func(hero: Dictionary): return hero.hp)), "Create the saved layout reward.")
	game.run = run
	game.campaign = false
	game.state = "setup"
	return run


func _relic_drafts() -> void:
	game = Arena.instantiate()
	root.add_child(game)
	await _settle()
	game.set_physics_process(false)
	var ordered: Array = Relics.IDS.duplicate()
	ordered.sort_custom(func(a: String, b: String): return Relics.RELICS[a].description.length() > Relics.RELICS[b].description.length())
	for viewport_size: Vector2i in [Vector2i(856, 535), Vector2i(856, 565)]:
		root.size = viewport_size
		for heroes in range(1, 4):
			for kind: String in ["starter", "elite"]:
				for page in range(3):
					var run := _draft_fixture(heroes)
					var offers: Array = []
					for offset in range(3):
						offers.append(ordered[(page * 3 + offset) % ordered.size()])
					if kind == "starter":
						run.data.phase = "relic"
						run.data.offers = offers
					else:
						run.data.node.type = "elite"
						run.data.elite_relic_offers = offers.map(func(id: String): return {"id": id, "companion": "", "owner": "", "role": "Elite relic"})
						run.data.party_elite_relic_pending = heroes > 1
					game.run_return()
					await _settle()
					for id: String in offers:
						var action := game.frontier_screen.find_child(("StarterRelic_" if kind == "starter" else "EliteRelic_") + id, true, false) as Button
						if not _check(action != null, "Every new relic remains selectable."):
							continue
						var card: Control = action.get_parent()
						var body := card.find_child("ChoiceDetails", true, false) as RichTextLabel
						var portrait := card.find_child("RelicPortrait", true, false) as TextureRect
						var viewport := root.get_visible_rect().grow(1)
						_check(body != null and body.get_parsed_text() == Relics.RELICS[id].description and not body.scroll_active
							and body.get_theme_font_size("normal_font_size") >= 13 and body.get_content_height() <= body.size.y + 1
							and viewport.encloses(body.get_global_rect()) and viewport.encloses(action.get_global_rect()),
							"Full %s copy and Claim fit in%s %s/%dheroes." % [id, viewport_size, kind, heroes])
						_check(portrait != null and portrait.texture != null and portrait.size.y >= 32
							and card.get_parent().get_theme_stylebox("panel") is StyleBoxEmpty, "Relics retain their illustrated borderless treatment.")
					if page == 0 and heroes == 3 and viewport_size.y == 535:
						await _proof("discovery-relic-%s-longest-three-hero" % kind)
	root.size = Vector2i(856, 535)
	var shop := _draft_fixture(3)
	shop.data.phase = "shop"
	shop.data.node = shop._node("shop", "Recovery Market", 2, 0)
	shop.data.offers = ["bash", "shot", "guard"]
	shop.data.shop_stock = shop.data.offers.duplicate()
	shop.data.shop_relic = ordered[0]
	shop.data.shop_healed = false
	shop.data.gold = 100
	shop.data.hp = 70
	shop.data.heroes[0].hp = 70
	shop.data.heroes[1].hp = 0
	shop.data.heroes[2].hp = 85
	game.run_return()
	await _settle()
	var notice := game.frontier_screen.find_child("ShopRevivalNotice", true, false) as Label
	var recover := game.frontier_screen.find_child("ShopHeal", true, false) as Button
	var services := game.frontier_screen.find_child("ShopServices", true, false) as Control
	var copy := services.find_child("ShopRelicDescription", true, false) as RichTextLabel
	_check(notice != null and notice.text == "Revives fallen heroes" and notice.get_theme_font_size("font_size") >= 13
		and root.get_visible_rect().grow(1).encloses(notice.get_global_rect()), "A fallen hero gets a visible compact revival notice.")
	_check(recover != null and not recover.disabled and "Fallen heroes revive" in recover.tooltip_text
		and root.get_visible_rect().grow(1).encloses(services.get_global_rect())
		and copy != null and not copy.scroll_active and copy.get_content_height() <= copy.size.y + 1,
		"The longest new shop relic, recovery and revival notice all fit without scrolling.")
	await _proof("discovery-shop-revival-long-relic-856x535")
	_press(game.frontier_screen, "ShopHeal")
	await _settle()
	_check(int(shop.data.heroes[1].hp) == 15 and int(shop.data.heroes[0].hp) == 85
		and int(shop.data.heroes[2].hp) == 100 and int(shop.data.gold) == 88 and bool(shop.data.shop_healed),
		"The wired Recover action revives the fallen hero for15HP, heals others and charges exactly12gold.")
	_check(game.frontier_screen.find_child("ShopRevivalNotice", true, false) == null
		and (game.frontier_screen.find_child("ShopHeal", true, false) as Button).disabled,
		"Purchased recovery removes the revival notice and cannot charge twice.")
	game.queue_free()
	await _settle()


func _press(surface: Node, name: String) -> void:
	var button := surface.find_child(name, true, false) as Button
	if _check(button != null, "Expected a visible button named%s." % name):
		button.pressed.emit()


func _settle() -> void:
	for frame in range(5):
		await process_frame


func _proof(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://%s.png" % name)


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures.append(message)
	return condition
