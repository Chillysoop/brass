extends SceneTree

const Run = preload("res://scripts/frontier_run.gd")
const Sim = preload("res://scripts/arena_sim.gd")
const Regional = preload("res://scripts/regional_boss_relics.gd")
const Classes = preload("res://scripts/class_relics.gd")
const Decks = preload("res://scripts/class_decks.gd")

var failures: Array[String] = []
var paths: Array[String] = []
var seeded_drafts := 0
var transitions := 0


func _initialize() -> void:
	_catalog_and_seeded_pools()
	_all_region_transitions()
	_every_elite_pays_once()
	_third_hero_class_access()
	_legacy_and_failed_saves()
	_validators()
	for path: String in paths:
		for suffix: String in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for message: String in failures:
		printerr(message)
	if failures.is_empty():
		print("Regional boss pools, %d seeded drafts, %d full reward transitions, later elite choices, third-hero class access and legacy/save rollback pass." % [seeded_drafts, transitions])
	quit(0 if failures.is_empty() else 1)


func _catalog_and_seeded_pools() -> void:
	_check(Regional.IDS.size() == 12 and Regional.BY_REGION.size() == 4,
		"Four regions supply three new boss relics each.")
	var all_ids := {}
	var classes: Array = Run.HEROES.keys()
	for location: String in Run.LOCATION_LABELS:
		var regional: Array = Regional.BY_REGION.get(location, [])
		_check(regional.size() == 3, "Each region has three relics: " + location)
		for id: String in regional:
			_check(id in Regional.IDS and Run.RELICS.has(id) and not all_ids.has(id),
				"Regional relic IDs are unique and merged into actual rewards: " + id)
			all_ids[id] = true
		var seen := {}
		for hero: String in classes:
			var model := Run.new()
			model.data = {"location": location, "hero": hero, "heroes": [{"id": hero, "hp": 100, "max_hp": 100}],
				"node": {"id": "6-1", "type": "boss", "row": 6, "column": 1}, "relics": [], "segment": 1}
			for stage in [1, 2]:
				model.data.segment = stage
				for seed_value in range(1, 33):
					model.data.seed = seed_value
					var offers := model._build_boss_relic_offers()
					_check(offers.size() == 3 and offers.all(func(id: String): return id in model._boss_relic_pool() and offers.count(id) == 1)
						and offers.any(func(id: String): return id in regional),
						"Boss choices contain three distinct unowned relics and a regional choice: %s/%s/%d/%d." % [location, hero, stage, seed_value])
					_check(offers == model._build_boss_relic_offers(), "Seeded boss choices remain deterministic.")
					for id: String in offers:
						seen[id] = true
					seeded_drafts += 1
		_check(seen.size() == 10 and regional.all(func(id: String): return seen.has(id)),
			"All three regional and seven neutral options are reachable in " + location)
		var limited := Run.new()
		limited.data = {"location": location, "relics": regional + Run.NEUTRAL_BOSS_RELICS, "seed": 17,
			"node": {"row": 6, "column": 1}}
		_check(limited._build_boss_relic_offers().is_empty(), "Exhausted pools do not duplicate owned relics.")
		limited.data.relics.erase(regional[0])
		_check(limited._build_boss_relic_offers() == [regional[0]], "One remaining relic yields one honest choice.")
	_check(all_ids.size() == 12, "The regional catalogue contains twelve distinct relics.")
	_check(Run.BOSS_RELICS.tollkeeper.size() == 4 and Run.BOSS_RELICS.brass_bellmaker.size() == 3
		and Run.NEUTRAL_BOSS_RELICS.size() == 7, "All seven historical boss relic IDs remain available.")


func _all_region_transitions() -> void:
	var class_ids: Array = Run.HEROES.keys()
	for region_index in range(Run.LOCATION_LABELS.size()):
		var location: String = Run.LOCATION_LABELS.keys()[region_index]
		for variant in range(3):
			var lead: String = class_ids[(region_index * 3 + variant) % class_ids.size()]
			var model := _new_run()
			if not _check(_opening(model, location, lead, 31 + variant), "Open a real %s expedition with %s." % [location, lead]):
				continue
			for stage in [1, 2]:
				_enter_node(model, _boss(model, stage))
				var relic_count: int = model.data.relics.size()
				if not _check(model.finish_combat(true, _party_hp(model)), "Resolve the intermediate boss."):
					break
				_check(model.data.phase == "reward" and model.data.offers.all(func(id: String): return Sim.TILES[id].rarity == "legendary")
					and model.boss_relic_offers().is_empty(), "Each hero's Legendary pick precedes the boss relic.")
				if not _check(_resolve_tiles(model) and model.data.phase == "boss_relic", "Complete all Legendary picks, then enter the boss draft."):
					break
				var offers: Array = model.data.offers.duplicate()
				_check(offers.size() == 3 and model.load_save(model.save_path) and model.data.offers == offers,
					"A saved regional draft retains its exact three offers and order.")
				var marks := int(model.profile.marks)
				if not _check(model.choose_boss_relic(offers[0]) and model.data.phase == "recruit"
						and model.data.relics.size() == relic_count + 1 and int(model.profile.marks) == marks,
						"Exactly one boss relic advances to recruitment without a second payout."):
					break
				_check(not model.choose_boss_relic(offers[1]), "The resolved boss draft cannot grant another relic.")
				if not _check(_recruit(model), "Choose and equip the next hero normally."):
					break
				_check(model.data.segment == stage + 1 and model.data.heroes.size() == stage + 1,
					"The next act gains exactly one recruited hero.")
				transitions += 1
			if model.data.heroes.size() == 3:
				var before: int = model.data.relics.size()
				_enter_node(model, _boss(model, 3))
				_check(model.finish_combat(true, _party_hp(model)) and _resolve_tiles(model)
					and model.data.phase == "result" and model.data.result == "victory"
					and model.data.relics.size() == before and model.boss_relic_offers().is_empty(),
					"The final boss ends with trophies and victory, without a useless post-run relic draft.")
			_check(model.abandon_run(), "Close the completed regional expedition.")
		var easy := _new_run()
		if _opening(easy, location, "warden", 12, "easy"):
			_enter_node(easy, _boss(easy, 1))
			_check(easy.finish_combat(true, 100) and _resolve_tiles(easy) and easy.data.phase == "result"
				and easy.boss_relic_offers().is_empty(), "An Easy Act I final boss does not open a dead-end relic choice.")
			easy.abandon_run()
	_check(transitions == 24, "All twelve rotating leads complete both nonfinal boss reward transitions across four regions.")


func _every_elite_pays_once() -> void:
	var model := _new_run()
	if not _check(_opening(model, "moonwreck", "warden", 42), "Open an expedition for elite reward choices."):
		return
	for index in range(2):
		var elites := _elites(model, 1)
		var node: Dictionary = elites[mini(index, elites.size() - 1)]
		_enter_node(model, node)
		var fixed_tile := model._elite_preview_tile(node)
		var count: int = model.data.relics.size()
		var gold := int(model.data.gold)
		var marks := int(model.profile.marks)
		if not _check(model.will_draft_elite_relic() and model.finish_combat(true, 100), "Every won elite prepares a choice."):
			return
		var offers := model.elite_relic_offers().duplicate(true)
		_check(offers.size() == 3 and model.data.relics.size() == count and int(model.data.gold) == gold + 20
			and int(model.profile.marks) == marks + 2, "A draft replaces the old random relic drop and keeps gold and Marks.")
		_check(fixed_tile in model.data.offers,
			"Adding later relic choices preserves the original first/later elite fixed-tile cadence.")
		_check(offers.all(func(offer: Dictionary): return offer.companion.is_empty() and offer.role.is_empty() \
			and offer.id not in model.data.relics), "New elite choices contain no prescribed pairings or fit roles.")
		var tiles: Array = model.data.offers.duplicate()
		_check(not model.reward("skip") and model.load_save(model.save_path) and model.elite_relic_offers() == offers,
			"The saved relic choice blocks tile resolution until it is claimed.")
		_check(model.choose_elite_relic(offers[0].id) and model.data.relics.size() == count + 1 and model.data.offers == tiles
			and not model.choose_elite_relic(offers[1].id) and _resolve_tiles(model),
			"One relic claim opens the unchanged tile draft and cannot be claimed again.")
		_check(model._elite_relic_bridge([]).is_empty(), "Owning an elite relic does not prescribe a later named tile.")
	model.data.phase = "event"
	model.data.node = model._node("event", "Bounty Board", 2, 0)
	_check(model.event_choice(1) and model.finish_combat(true, 100) and model.elite_relic_offers().size() == 3,
		"A later optional bounty uses the same single-relic choice flow.")
	model.abandon_run()


func _third_hero_class_access() -> void:
	var class_ids: Array = Run.HEROES.keys()
	for index in range(class_ids.size()):
		var model := _party_fixture(class_ids, index)
		var latest: String = model.data.heroes.back().id
		var expected := Classes.id_for(latest)
		_check(model._can_draft_party_elite_relic() and model.finish_combat(true, [100, 100, 100])
			and model.party_elite_relic_draft(), "A third recruit reopens the class opportunity after the old Act II flag.")
		var offers := model.elite_relic_offers().duplicate(true)
		_check(offers.size() == 3 and offers.back().id == expected and offers.back().owner == latest
			and offers.slice(0, 2).all(func(offer: Dictionary): return Classes.owner(offer.id).is_empty()),
			"The newest living third hero receives one explicit class choice: " + latest)
		var original_tiles: Array = model.data.offers.duplicate()
		var queued: Array = model.data.reward_remaining.duplicate(true)
		_check(model.load_save(model.save_path) and model.elite_relic_offers() == offers,
			"Three-hero elite choices survive reload with their owner and order.")
		_check(model.choose_elite_relic(expected) and model.data.party_elite_relic_stages == [2, 3]
			and expected in model.data.relics and model.data.offers == original_tiles and model.data.reward_remaining == queued,
			"The class relic records Act III once and retains all three hero tile drafts.")
		_check(_resolve_tiles(model), "Resolve the unchanged three-hero rewards.")
		model.abandon_run()
	var declined := _party_fixture(class_ids, 0)
	var latest: String = declined.data.heroes.back().id
	_check(declined.finish_combat(true, [100, 100, 100]) and declined.choose_elite_relic(declined.elite_relic_offers()[0].id)
		and Classes.id_for(latest) in declined._elite_reward_pool() and not declined._can_draft_party_elite_relic(),
		"Declining the reserved class choice still leaves it available in later elite pools.")
	declined.abandon_run()
	var fallen := _party_fixture(class_ids, 0)
	var old: String = fallen.data.heroes[1].id
	_check(fallen.finish_combat(true, [100, 100, 0]) and fallen.elite_relic_offers().back().id == Classes.id_for(old)
		and not fallen.elite_relic_offers().any(func(offer: Dictionary): return offer.id == Classes.id_for(fallen.data.heroes.back().id)),
		"Fallen heroes never receive an unusable class offer; the next newest living hero can participate.")
	fallen.abandon_run()
	var survivor := _party_fixture(class_ids, 0)
	_check(survivor.finish_combat(true, [100, 0, 0]) and survivor.elite_relic_offers().size() == 3
		and survivor.data.relics.size() == 1 and not survivor.party_elite_relic_draft()
		and survivor.elite_relic_offers().all(func(offer: Dictionary):
			return offer.id not in Run.PARTY_ELITE_RELICS and Classes.owner(offer.id) in ["", survivor.data.hero]),
		"A single survivor receives one honest draft with no dead-party requirements or automatic extra relic.")
	survivor.abandon_run()


func _legacy_and_failed_saves() -> void:
	var model := _new_run()
	if not _opening(model, "brass", "warden", 42):
		return
	_enter_node(model, _boss(model, 1))
	if not (model.finish_combat(true, 100) and _resolve_tiles(model)):
		return
	var old: Array = Run.BOSS_RELICS.tollkeeper.duplicate()
	model.data.offers = old
	_check(model.save() and model.load_save(model.save_path) and model.data.offers == old,
		"An existing four-choice Tollkeeper draft keeps all original IDs and order.")
	var before: Dictionary = model.data.duplicate(true)
	var real_path: String = model.save_path
	model.save_path = real_path + ".missing/save.json"
	_check(not model.choose_boss_relic("guild_ledger") and model.data == before,
		"A failed boss selection save restores the exact pending draft and relic ownership.")
	model.save_path = real_path
	_check(model.choose_boss_relic("guild_ledger") and model.data.phase == "recruit", "The original Guild Ledger remains claimable from its saved offer.")
	model.abandon_run()
	var party := _party_fixture(Run.HEROES.keys(), 0)
	party.data.erase("party_elite_relic_stages")
	party.data.party_elite_relic_drafted = true
	_check(party.save() and party.load_save(party.save_path) and party.data.party_elite_relic_stages == [2]
		and party._can_draft_party_elite_relic(), "The old run-global flag migrates to Act II history without blocking Act III.")
	_check(party.finish_combat(true, [100, 100, 100]), "Open the migrated Act III choice.")
	var state: Dictionary = party.data.duplicate(true)
	var saved_path: String = party.save_path
	party.save_path = saved_path + ".missing/save.json"
	_check(not party.choose_elite_relic(party.elite_relic_offers().back().id) and party.data == state,
		"A failed class relic save restores stage flags, relics, pending offers and tile queues.")
	party.save_path = saved_path
	party.abandon_run()
	var old_party := _party_fixture(Run.HEROES.keys(), 1)
	old_party.data.heroes.pop_back()
	old_party.loadout.lanes.pop_back()
	old_party.loadout.defaults.pop_back()
	old_party.data.segment = 2
	old_party.data.party_elite_relic_drafted = false
	old_party.data.party_elite_relic_stages = []
	_enter_node(old_party, _elites(old_party, 2)[0])
	_check(old_party.finish_combat(true, [100, 100]), "Prepare an older pending Act II class relic choice.")
	var pending: Array = old_party.elite_relic_offers().duplicate(true)
	old_party.data.erase("party_elite_relic_stages")
	_check(old_party.save() and old_party.load_save(old_party.save_path) and old_party.elite_relic_offers() == pending
		and old_party.choose_elite_relic(pending.back().id) and old_party.data.party_elite_relic_stages == [2],
		"Resolving a saved older party draft preserves its exact offers and records its original Act II stage.")
	old_party.abandon_run()
	var legacy := _new_run()
	if not _opening(legacy, "moonwreck", "warden", 7):
		return
	_enter_node(legacy, _elites(legacy, 1)[0])
	if not legacy.finish_combat(true, 100):
		return
	legacy.data.elite_relic_offers = [{"id": "afterimage", "role": "Pivot", "companion": "phase_cut"},
		{"id": "siege_fuse", "role": "Wildcard", "companion": "shockwave"},
		{"id": "barrage_rack", "role": "Fits your build", "companion": "shield_ram"}]
	var old_offers: Array = legacy.data.elite_relic_offers.duplicate(true)
	_check(legacy.save() and legacy.load_save(legacy.save_path) and legacy.elite_relic_offers() == old_offers
		and legacy.choose_elite_relic("afterimage") and "phase_cut" in legacy.data.offers,
		"Already-saved companion offers retain their exact older selection behavior.")
	_check(_resolve_tiles(legacy), "Resolve the saved older tile choices.")
	_enter_node(legacy, _elites(legacy, 1)[-1])
	legacy.data.phase = "reward"
	legacy.data.offers = ["shield_ram", "hook_bash", "phase_cut"]
	legacy.data.erase("elite_relic_offers")
	legacy.data.erase("elite_relic_drafted")
	legacy.data.erase("party_elite_relic_stages")
	legacy.data.relics.append("quartermasters_coin")
	var count: int = legacy.data.relics.size()
	_check(legacy.save() and legacy.load_save(legacy.save_path) and legacy.elite_relic_offers().is_empty()
		and legacy.data.relics.size() == count and legacy.reward("skip"),
		"An older already-paid elite checkpoint gains no retroactive draft or duplicate payout.")
	legacy.abandon_run()


func _validators() -> void:
	var model := _new_run()
	if not _opening(model, "brass", "warden", 19):
		return
	for invalid: Variant in [[2, 2], [1], [4], [2, 3, 2], [2.5], ["2"], false]:
		var record: Dictionary = model.data.duplicate(true)
		record.party_elite_relic_stages = invalid
		_check(not model._valid_save_run(record, model.loadout), "Malformed optional party stage history is rejected: " + str(invalid))
	var record: Dictionary = model.data.duplicate(true)
	record.party_elite_relic_stages = [2.0, 3.0]
	_check(model._valid_save_run(record, model.loadout), "JSON numeric stage history remains valid.")
	record.elite_relic_offers = [{"id": "unknown", "companion": "", "role": ""}]
	_check(not model._valid_save_run(record, model.loadout), "A corrupt saved relic ID cannot reach the renderer.")
	model.abandon_run()


func _new_run() -> Run:
	var model := Run.new()
	var path := "user://regional-boss-reward-%d-%d.json" % [Time.get_ticks_usec(), paths.size()]
	paths.append(path)
	model.save_path = path
	for key: String in model.profile:
		if key.ends_with("_unlocked"):
			model.profile[key] = true
	for hero: String in Run.CLASS_UNLOCKS:
		model.profile.meta.append("class_unlock_" + hero)
	return model


func _opening(model: Run, location: String, hero: String, seed_value: int, difficulty := "hard") -> bool:
	return model.start_run(seed_value, difficulty, location) and model.choose_preferred_hero(hero) \
		and model.choose_relic("pocket_bell") and model.choose_starter(Decks.starter(hero)) \
		and model.finish_combat(true, 100) and _resolve_tiles(model)


func _party_fixture(classes: Array, index: int) -> Run:
	var model := _new_run()
	var lead: String = classes[index % classes.size()]
	_check(_opening(model, "brass", lead, 47 + index), "Prepare the third-hero class fixture.")
	for offset in [1, 2]:
		var hero: String = classes[(index + offset) % classes.size()]
		model.data.heroes.append({"id": hero, "hp": 100, "max_hp": 100})
		var id := Decks.starter(hero)
		model.loadout.lanes.append([{"id": id, "start": 0, "target": Sim.TILES[id].targets[0]}])
		model.loadout.defaults.append("nearest")
	model.data.segment = 3
	model.data.elite_relic_drafted = true
	model.data.party_elite_relic_drafted = true
	model.data.party_elite_relic_stages = [2]
	_enter_node(model, _elites(model, 3)[0])
	return model


func _enter_node(model: Run, node: Dictionary) -> void:
	model.data.node = node.duplicate(true)
	if node.id not in model.data.visited:
		model.data.visited.append(node.id)
	model.data.phase = "combat"
	_check(model.save(), "Save the controlled encounter checkpoint.")


func _boss(model: Run, stage: int) -> Dictionary:
	return model.data.layers[stage * Run.NODES_PER_SEGMENT - 1][0]


func _elites(model: Run, stage: int) -> Array:
	var result := []
	for row in range((stage - 1) * Run.NODES_PER_SEGMENT, stage * Run.NODES_PER_SEGMENT):
		for node: Dictionary in model.data.layers[row]:
			if node.type == "elite":
				result.append(node)
	return result


func _party_hp(model: Run) -> Array:
	return model.data.heroes.map(func(hero: Dictionary): return int(hero.hp))


func _resolve_tiles(model: Run) -> bool:
	for index in range(4):
		if model.data.phase != "reward":
			return true
		if not model.reward("skip"):
			return false
	return model.data.phase != "reward"


func _recruit(model: Run) -> bool:
	return model.choose_recruit(model.data.offers[0]) and model.choose_recruit_loadout(model.recruit_loadout_offers()[0].id)


func _check(value: bool, message: String) -> bool:
	if not value:
		failures.append(message)
	return value
