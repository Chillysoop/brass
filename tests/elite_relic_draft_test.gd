extends SceneTree

const ArenaScene = preload("res://arena.tscn")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const ClassRelics = preload("res://scripts/class_relics.gd")
const GameIcons = preload("res://scripts/game_icons.gd")
const SOLO_RELIC_IDS := ["afterimage", "barrage_rack", "siege_fuse", "switchback_lens", "longshot_prism",
	"flurry_spindle", "broad_edge", "windthread_spool", "riposte_charm"]

var failures: Array[String] = []
var save_path := "user://elite-relic-draft-test-%d.json" % Time.get_ticks_usec()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_seeded_draft()
	_check_party_eligibility()
	await _check_later_party_draft()
	await _check_reward_screen()
	_check_bounty_and_legacy()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + suffix))
	for failure in failures:
		printerr(failure)
	if failures.is_empty():
		print("Elite and party relic choices, open tile combinations, persistence, and reward screens passed.")
	quit(0 if failures.is_empty() else 1)


func _check_seeded_draft() -> void:
	var run := FrontierRun.new()
	run.load_save(save_path)
	var observed := {}
	var seen_orders := {}
	for seed_value in range(1, 65):
		if not _start(run, seed_value):
			return
		run.loadout.lanes[0].append({"id": "shot", "start": 2, "target": "nearest"})
		var preview := _reach_elite(run, _elites(run)[0])
		if not _win_elite(run, preview):
			return
		var draft: Array = run.elite_relic_offers().duplicate(true)
		_check(draft.size() == 3, "Every first elite offers three choices.")
		var ids := {}
		for offer: Dictionary in draft:
			_check(offer.id in SOLO_RELIC_IDS and not ids.has(offer.id)
				and offer.companion.is_empty() and offer.role.is_empty(),
				"A solo draft contains distinct compatible relics without prescribed pairings or fit labels.")
			ids[offer.id] = true
			observed[offer.id] = true
		seen_orders[str(ids.keys())] = true
		_check(run.load_save(save_path) and run.elite_relic_offers() == draft,
			"Exact seeded offers and order persist on resume.")
		_check(not run.choose_elite_relic("not_an_offer") and not run.reward("skip") and not run.reward(preview.tile),
			"Invalid choices and tile claims cannot bypass the pending relic draft.")
		var same_checkpoint := FrontierRun.new()
		_check(same_checkpoint.load_save(save_path), "Load the same first-elite checkpoint for another relic choice.")
		var tiles: Array = run.data.offers.duplicate()
		_check(run.choose_elite_relic(draft[0].id) and same_checkpoint.choose_elite_relic(draft[1].id)
			and run.data.offers == tiles and same_checkpoint.data.offers == tiles,
			"Different relic choices leave the same tile rewards for the player to combine freely.")
	_check(seen_orders.size() > 1 and observed.size() == SOLO_RELIC_IDS.size(),
		"Different seeds expose the entire eligible relic pool and vary their ordering.")


func _check_party_eligibility() -> void:
	var run := FrontierRun.new()
	run.load_save(save_path)
	if not _start(run, 42):
		return
	var preview := _reach_elite(run, _elites(run)[0])
	if preview.is_empty():
		return
	run.data.heroes.append({"id": "warden" if run.data.hero != "warden" else "hexwright", "hp": 100, "max_hp": 100})
	var sweep := {"id": "sweep", "start": 0, "target": "nearest"}
	run.loadout.lanes = [[sweep], [sweep.duplicate()]]
	run.loadout.defaults = ["nearest", "nearest"]
	_check("twin_bell" in run._available_elite_relics(), "Two living heroes make Twin Bell eligible without prescribing it.")
	_check(run.save(), "Save the two-hero combat before the elite win.")
	var survivor := FrontierRun.new()
	_check(survivor.load_save(save_path) and survivor.finish_combat(true, [80, 0]),
		"Resolve the same elite with one hero down.")
	_check(not survivor.elite_relic_offers().any(func(offer: Dictionary): return offer.id == "twin_bell"),
		"A defeated recruit must not make Twin Bell eligible.")
	_check(run.finish_combat(true, [80, 80]), "Resolve a win with both heroes alive.")
	var offers: Array = run.elite_relic_offers().duplicate(true)
	_check(offers.size() == 3 and offers.all(func(offer: Dictionary): return offer.companion.is_empty() and offer.role.is_empty()),
		"A party receives seeded choices without fit labels or companion tiles.")
	var restored := FrontierRun.new()
	_check(restored.load_save(save_path) and restored.elite_relic_offers() == offers,
		"The party draft preserves its exact offers on resume.")
	var tiles: Array = restored.data.offers.duplicate()
	_check(restored.choose_elite_relic(offers[0].id) and restored.data.offers == tiles,
		"Selecting a relic preserves the hero's tile draft.")
	_check(offers[0].id not in restored._available_relics(), "An owned relic is excluded from later shop and event pools.")


func _check_later_party_draft() -> void:
	var game = ArenaScene.instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	var run: FrontierRun = game.run
	run.load_save(save_path)
	run.profile.medium_unlocked = true
	if not _start(run, 42, "brass", "medium"):
		game.queue_free()
		return
	var later_elites := _elites(run).filter(func(node: Dictionary): return node.row >= FrontierRun.NODES_PER_SEGMENT)
	_check(not later_elites.is_empty(), "The party draft fixture needs an Act II elite.")
	if later_elites.is_empty():
		game.queue_free()
		return
	run.data.node = later_elites[0]
	run.data.segment = 2
	run.data.phase = "combat"
	run.data.elite_relic_drafted = true
	run.data.relics.append("afterimage")
	run.data.heroes.append({"id": "warden" if run.data.hero != "warden" else "hexwright", "hp": 100, "max_hp": 100})
	run.loadout.lanes.append([{"id": "shot", "start": 0, "target": "nearest"}])
	run.loadout.defaults.append("nearest")
	_check(run.save(), "Save a party about to fight an elite after taking its first elite relic.")
	var survivor := FrontierRun.new()
	var twin_owner := FrontierRun.new()
	_check(survivor.load_save(save_path) and twin_owner.load_save(save_path), "Restore two branches of the party fixture.")
	_check(survivor.finish_combat(true, [80, 0]) and survivor.elite_relic_offers().size() == 3
		and survivor.data.relics.size() == 2 and not survivor.party_elite_relic_draft(),
		"One living hero receives one usable later-elite draft instead of an automatic drop.")
	twin_owner.data.relics.append("twin_bell")
	_check(twin_owner.finish_combat(true, [80, 80]) and twin_owner.party_elite_relic_draft(),
		"A crew holding Twin Bell can still see the party relic draft.")
	var alternative_ids := twin_owner.elite_relic_offers().map(func(offer: Dictionary): return offer.id)
	_check(alternative_ids.size() == 3 and "twin_bell" not in alternative_ids
		and alternative_ids.all(func(id: String): return alternative_ids.count(id) == 1 and id not in twin_owner.data.relics),
		"Seeded party choices exclude already-owned Twin Bell and remain unique.")
	var gold := int(run.data.gold)
	var marks := int(run.profile.marks)
	_check(run.finish_combat(true, [80, 80]) and run.party_elite_relic_draft()
		and run.data.relics.size() == 2 and run.data.gold == gold + 20 and run.profile.marks == marks + 2,
		"The party draft replaces the random relic and keeps the elite gold and Marks.")
	var offers := run.elite_relic_offers().duplicate(true)
	var ids := offers.map(func(offer: Dictionary): return offer.id)
	var class_offers := offers.filter(func(offer: Dictionary): return not offer.get("owner", "").is_empty())
	var shared_offers := offers.filter(func(offer: Dictionary): return offer.get("owner", "").is_empty())
	_check(ids.size() == 3 and shared_offers.size() == 2 and class_offers.size() == 1
		and shared_offers.all(func(offer: Dictionary): return offer.id in run._elite_reward_pool(false)),
		"The Act II party draft offers two shared relics and one class relic.")
	if class_offers.size() != 1 or shared_offers.size() != 2:
		game.queue_free()
		return
	var class_id: String = class_offers[0].id
	var owner: String = class_offers[0].owner
	var hero_name := GameIcons.hero_label(owner)
	_check(ClassRelics.owner(class_id) == owner and run.data.heroes.any(func(hero: Dictionary):
		return hero.id == owner and hero.hp > 0), "The class relic belongs to a surviving party member.")
	var class_icons := {}
	for id: String in ClassRelics.RELICS:
		var art := GameIcons.relic_art(id)
		_check(art != null and not class_icons.has(art.resource_path), "Load distinctive art for %s." % id)
		if art != null:
			class_icons[art.resource_path] = true
	var tiles: Array = run.data.offers.duplicate()
	var queued: Array = run.data.reward_remaining.duplicate(true)
	_check(tiles.size() == 3 and queued.size() == 1 and queued[0].offers.size() == 3 and not run.reward("skip"),
		"The two heroes retain their separate tile drafts behind the party relic choice.")
	_check(run.load_save(save_path) and run.party_elite_relic_draft() and run.elite_relic_offers() == offers,
		"Resume the exact pending party relic choice.")
	game.run_return()
	await process_frame
	for id: String in ids:
		_check(_button(game.frontier_screen, "EliteRelic_" + id) != null, "Show the %s party relic card." % id)
		var card := game.frontier_screen.find_child("RelicChoice_" + id, true, false) as Control
		var portrait := card.find_child("RelicPortrait", true, false) as TextureRect if card != null else null
		_check(portrait != null and portrait.texture != null, "Load the %s relic portrait in the party draft." % id)
		var ownership := card.find_child("ClassRelicOwner", true, false) as Label if card != null else null
		_check((ownership != null and ownership.text == hero_name + " only") if id == class_id else ownership == null,
			"Identify the class restriction on the class relic card.")
	var claim := _button(game.frontier_screen, "EliteRelic_" + class_id)
	_check(claim != null and hero_name in claim.accessibility_name, "The accessible class relic action names its owner.")
	await _click(game.frontier_screen, "EliteRelic_" + class_id)
	_check(run.load_save(save_path) and not run.party_elite_relic_draft() and class_id in run.data.relics
		and run.data.offers == tiles and run.data.reward_remaining == queued and not run.choose_elite_relic(shared_offers[0].id),
		"Choosing the class relic opens the same tile picks and persists the selection on resume.")
	_check(run.reward("skip") and run.reward("skip"), "Both party tile drafts can advance after the relic choice.")
	run.data.phase = "combat"
	game.run_show_arena()
	await process_frame
	var status := game.find_child("ClassRelicStatus_" + class_id, true, false) as TextureRect
	_check(status != null and hero_name + " only" in status.tooltip_text and status.texture != null,
		"The equipped class relic has an arena tooltip identifying its owner.")
	_check_class_relic_effect(game.arena)
	_check(run.finish_combat(true, [80, 80]) and run.elite_relic_offers().size() == 3 and run.data.relics.size() == 3,
		"After the stage's class opportunity, the next elite still offers a single relic choice.")
	_check(run.choose_elite_relic(run.elite_relic_offers()[0].id) and run.data.relics.size() == 4,
		"The next draft pays exactly one relic when selected.")
	game.queue_free()
	await process_frame


func _check_class_relic_effect(view: Control) -> void:
	var sim := ArenaSim.new()
	var relic := ClassRelics.id_for("warden")
	sim.start([[]], "solo", {"encounter": "opening", "hero": "warden", "class_relic": relic})
	var hero: Dictionary = sim.units.front()
	var enemy: Dictionary = sim.units.back()
	view.reset_view(sim.units)
	hero.guard = 8
	sim._damage(enemy, hero, 4, "enemy_attack")
	view.present(sim.units, sim._events, sim.tick)
	var owns_cue := func(effect: Dictionary) -> bool:
		return (effect.kind == "class_relic" and effect.tile == relic
			and effect.actor == hero.id and effect.target == hero.id)
	_check(view._effects.any(owns_cue),
		"The Shield Rivet's real Guard trigger reaches its own arena cue on the Warden.")


func _check_reward_screen() -> void:
	var game = ArenaScene.instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	var run: FrontierRun = game.run
	run.load_save(save_path)
	if not _start(run, 42):
		game.queue_free()
		return
	var elites := _elites(run)
	_check(elites.size() == 2, "Moonwreck Easy supplies two elites for later reward coverage.")
	if elites.size() != 2:
		game.queue_free()
		return
	var preview := _reach_elite(run, elites[0])
	if not _win_elite(run, preview):
		game.queue_free()
		return
	var draft: Array = run.elite_relic_offers().duplicate(true)
	var restored := FrontierRun.new()
	_check(restored.load_save(save_path) and restored.elite_relic_offers() == draft,
		"Resuming a won elite restores its exact pending choice.")
	game.run_return()
	await process_frame
	_check(_button(game.frontier_screen, "RerollReward") == null, "The elite relic cannot be rerolled for gold.")
	for offer: Dictionary in draft:
		_check(_button(game.frontier_screen, "EliteRelic_" + str(offer.id)) != null,
			"Each offered relic has a selectable UI card.")
	var choice: String = draft[0].id
	var tiles: Array = run.data.offers.duplicate()
	await _click(game.frontier_screen, "EliteRelic_" + choice)
	_check(run.elite_relic_offers().is_empty() and run.data.relics.count(choice) == 1 and run.data.offers == tiles,
		"One click grants the relic and opens the original tile choices, without injecting a named companion.")
	_check(restored.load_save(save_path) and restored.data.relics == run.data.relics and restored.data.offers == tiles,
		"Resuming between relic and tile picks preserves the selection and exact cards.")
	_check(not run.choose_elite_relic(draft[1].id), "The player cannot claim a second relic from the same draft.")
	_check(not game.storage_screen.is_visible_in_tree() and game.storage_button.is_visible_in_tree()
		and game.storage_button.get_parent() == game.action.get_parent() and game.storage_button.size.x <= 112,
		"The tile draft retains the compact header storage control.")
	var field: Rect2 = game.arena.get_global_rect()
	await _click(game, str(game.storage_button.name))
	_check(game.storage_screen.is_visible_in_tree() and game.storage_screen.get_parent() == game.reward_storage_drawer
		and game.arena.get_global_rect().is_equal_approx(field),
		"Storage opens over the reward arena without shrinking it.")
	await _click(game, str(game.storage_button.name))
	_check(not game.storage_screen.is_visible_in_tree(), "The same header control closes storage.")
	await _click(game.frontier_screen, "RewardTile_" + str(tiles[0]))
	_check(run.data.phase == "map" and run.loadout.lanes[0].any(func(item: Dictionary): return item.id == tiles[0]),
		"One click equips the chosen tile and returns to the route.")
	var next := _reach_elite(run, elites[1])
	var before: int = run.data.relics.size()
	if _win_elite(run, next):
		_check(run.elite_relic_offers().size() == 3 and run.data.relics.size() == before,
			"The later elite offers three unowned choices before paying its existing one relic.")
		_check(run.choose_elite_relic(run.elite_relic_offers()[0].id) and run.data.relics.size() == before + 1 and run.reward("skip"),
			"Its single selection pays one relic and opens the normal tile reward.")
	game.queue_free()
	await process_frame


func _check_bounty_and_legacy() -> void:
	var run := FrontierRun.new()
	run.load_save(save_path)
	if not _start(run, 7):
		return
	run.data.node = run._node("event", "Bounty Board", 2, 0)
	run.data.phase = "event"
	_check(run.event_choice(1) and run.finish_combat(true, run.data.hp)
		and run.elite_relic_offers().size() == 3,
		"The first won bounty should count as an elite and offer the prototype draft.")
	if not _start(run, 7):
		return
	var preview := _reach_elite(run, _elites(run)[0])
	# Recreate a pre-draft checkpoint already on the elite tile reward.
	run.data.phase = "reward"
	run.data.offers = [preview.get("tile", "shield_ram"), "shield_ram", "hook_bash"]
	run.data.relics.append("quartermasters_coin")
	run.data.erase("elite_relic_drafted")
	_check(run.save(), "Write a legacy elite reward checkpoint.")
	var restored := FrontierRun.new()
	_check(restored.load_save(save_path) and restored.elite_relic_offers().is_empty()
		and restored.reward("skip") and restored.data.relics == ["pocket_bell", "quartermasters_coin"],
		"An older checkpoint must keep its previously awarded relic and allow tile resolution.")
	var next := _reach_elite(restored, _elites(restored)[1])
	if _win_elite(restored, next):
		_check(restored.elite_relic_offers().size() == 3,
			"The next newly-won elite in an older run gains the improved choice without retroactive rewards.")


func _start(run: FrontierRun, seed_value: int, location := "moonwreck", difficulty := "easy") -> bool:
	if not run.data.is_empty():
		run.abandon_run()
	run.profile.moonwreck_easy_unlocked = true
	var started := (
		run.start_run(seed_value, difficulty, location) and run.choose_hero(run.data.offers[0])
		and run.choose_relic("pocket_bell")
		and run.choose_starter("bash" if "bash" in run.data.offers else ClassDecks.starter(run.data.hero))
		and run.finish_combat(true, 95) and run.reward("skip")
	)
	_check(started, "Start the %s route with a reproducible solo build." % location)
	return started


func _elites(run: FrontierRun) -> Array[Dictionary]:
	var elites: Array[Dictionary] = []
	for layer: Array in run.data.layers:
		for node: Dictionary in layer:
			if node.type == "elite":
				elites.append(node)
	return elites


func _reach_elite(run: FrontierRun, destination: Dictionary) -> Dictionary:
	var path := _path_to(run.data.layers, run.data.node, destination)
	_check(not path.is_empty(), "The test needs a connected route to its elite.")
	for node: Dictionary in path:
		var preview := run.elite_preview(node)
		if not run.choose_node(node.id):
			_check(false, "Choose the next reachable route node.")
			return {}
		if node.id == destination.id:
			_check(not preview.is_empty() and preview.get("encounter") == run.encounter(),
				"The elite preview should match its actual encounter.")
			return preview
		match run.data.phase:
			"combat":
				if not run.finish_combat(true, run.data.hp) or not run.reward("skip"):
					_check(false, "Resolve the normal battle on the way to the elite.")
					return {}
			"event", "rest", "shop":
				run.leave_node()
	return {}


func _path_to(layers: Array, node: Dictionary, destination: Dictionary) -> Array[Dictionary]:
	var next_row := int(node.row) + 1
	if next_row > int(destination.row):
		return []
	for candidate: Dictionary in layers[next_row]:
		if candidate.id not in node.next:
			continue
		if candidate.id == destination.id:
			return [candidate]
		var remaining := _path_to(layers, candidate, destination)
		if not remaining.is_empty():
			remaining.push_front(candidate)
			return remaining
	return []


func _win_elite(run: FrontierRun, preview: Dictionary) -> bool:
	var gold := int(run.data.gold)
	var marks := int(run.profile.marks)
	var won := not preview.is_empty() and run.finish_combat(true, run.data.hp)
	_check(won and run.data.phase == "reward" and preview.get("tile") in run.data.offers
		and run.data.gold == gold + 20 and run.profile.marks == marks + 2,
		"Elite victory must keep the previewed tile, 20 gold, and two Marks.")
	return won


func _button(page: Control, name: String) -> Button:
	var button := page.find_child(name, true, false) as Button
	return button if button != null and button.is_visible_in_tree() else null


func _click(page: Control, name: String) -> void:
	await process_frame
	var button := _button(page, name)
	_check(button != null and not button.disabled, "An enabled %s button should be visible." % name)
	if button == null or button.disabled:
		return
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = button.get_global_rect().get_center()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		root.push_input(event, true)
	await process_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
