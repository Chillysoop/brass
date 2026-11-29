extends SceneTree

const Arena = preload("res://arena.tscn")
const ArenaSim = preload("res://scripts/arena_sim.gd")
const ArenaView = preload("res://scripts/arena_view.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")

const MATCHED_SEEDS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 42, 76]
const DISCOVERY_CLASSES := ["warden", "hexwright", "starshot"]
const MARSHAL_BUILDS := {
	"team": {
		"heroes": ["warden", "starshot"],
		"tiles": [["dawn_bastion", "bash", "shieldwheel", "shield_tap"],
			["rivet_bolt", "deadeye", "shot", "sundering_bolt"]],
		"break": "marshal_shattered",
	},
	"pressure": {
		"heroes": ["starshot", "warden"],
		"tiles": [["rivet_bolt", "spark_shot", "star_piercer", "deadeye"],
			["guard", "shieldwheel", "first_aid", "ward_lantern"]],
		"break": "marshal_pressure_break",
	},
	"defense": {
		"heroes": ["warden", "starshot"],
		"tiles": [["aegis_network", "shield_tap", "first_aid", "guard"],
			["deadeye", "crossfire", "signal_flare", "retreat_shot"]],
		"break": "marshal_defense_break",
	},
}

var failures: Array[String] = []
var save_paths: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var game = Arena.instantiate()
	root.add_child(game)
	await process_frame
	game.set_physics_process(false)
	for seed_value: int in MATCHED_SEEDS:
		for hero: String in DISCOVERY_CLASSES:
			_check_pair(game, hero, seed_value)
	_check_marshal()
	game.queue_free()
	await process_frame
	for path: String in save_paths:
		for suffix in ["", ".bak", ".tmp"]:
			if FileAccess.file_exists(path + suffix):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	quit(0 if failures.is_empty() else 1)


func _check_pair(game: Control, hero: String, seed_value: int) -> void:
	var builds: Array = []
	for alternative in range(2):
		var build := _draft_build(game, hero, seed_value, alternative)
		if build.is_empty():
			return
		builds.append(build)
	var context := "%s · seed %d" % [hero, seed_value]
	_check(builds[0].visited == builds[1].visited and builds[0].gold == builds[1].gold,
		context + " · same battle route and gold budget")
	_check(builds[0].opening_offers == builds[1].opening_offers and builds[0].opening_hp == builds[1].opening_hp,
		context + " · same opening through the first reward")
	_check(builds[0].timeline != builds[1].timeline and builds[0].owned_count == 3 and builds[1].owned_count == 3,
		context + " · different legal builds from the same two reward opportunities")
	print("%s · %s (%d HP) vs %s (%d HP)" % [context, builds[0].timeline, builds[0].hp, builds[1].timeline, builds[1].hp])


func _draft_build(game: Control, hero: String, seed_value: int, alternative: int) -> Dictionary:
	var run: FrontierRun = game.run
	var context := "%s · seed %d · alternative%d" % [hero, seed_value, alternative]
	var path := "user://brass-depth-test-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	save_paths.append(path)
	run.load_save(path)
	run.profile.medium_unlocked = true
	if not _check(run.start_run(seed_value, "medium") and run.choose_preferred_hero(hero)
			and run.choose_relic("pocket_bell") and run.choose_starter(ClassDecks.starter(hero)),
			context + " · start the class with its usual tile"):
		return {}
	if not _check(_finish_fight(run), context + " · win the opening battle"):
		return {}
	var opening_offers: Array = run.data.offers.duplicate()
	var opening_hp: int = run.data.hp
	var choices := [_discovery_pick(run, alternative)]
	if not _check(not choices[0].is_empty(), context + " · actual class draft offers a legal alternative"):
		return {}
	if not _check(game.run_claim_reward(choices[0]), context + " · claim the first tile in the draft"):
		return {}
	var next: Array = run.available_nodes().filter(func(node: Dictionary) -> bool: return node.type == "battle")
	if not _check(not next.is_empty() and run.choose_node(next[0].id), context + " · take the first reachable normal battle"):
		return {}
	if not _check(_finish_fight(run), context + " · win the next battle with the selected tile"):
		return {}
	choices.append(_discovery_pick(run, alternative))
	if not _check(not choices[1].is_empty(), context + " · ordinary class draft offers a legal follow-up"):
		return {}
	if not _check(game.run_claim_reward(choices[1]),
			context + " · choose a follow-up freely from the normal draft"):
		return {}
	var entries: Array = run.loadout.lanes[0]
	var owned: Array = []
	for row: Array in run.loadout.lanes + run.loadout.storage:
		owned.append_array(row.map(func(item: Dictionary): return item.id))
	if not _check(owned.size() == 3 and choices.all(func(id: String): return id in owned),
			context + " · retain both freely chosen rewards equipped or stored"):
		return {}
	var timeline := PackedStringArray()
	for entry: Dictionary in entries:
		var spec: Dictionary = ArenaSim.TILES[entry.id]
		timeline.append("%s@%d" % [spec.label, int(entry.start) + int(spec.width)])
	return {"visited": run.data.visited.duplicate(), "gold": run.data.gold, "hp": run.data.hp, "timeline": timeline,
		"opening_offers": opening_offers, "opening_hp": opening_hp, "owned_count": owned.size()}


func _discovery_pick(run: FrontierRun, alternative: int) -> String:
	var owned: Array = []
	var occupied := 0
	for item: Dictionary in run.loadout.lanes[0]:
		owned.append(item.id)
		occupied += int(ArenaSim.TILES[item.id].width)
	var choices: Array = run.data.offers.filter(func(id: String): return owned.count(id) < 2)
	var fits := choices.filter(func(id: String): return occupied + int(ArenaSim.TILES[id].width) <= ArenaSim.BEATS)
	if not fits.is_empty():
		choices = fits
	var attacks := choices.filter(func(id: String): return int(ArenaSim.TILES[id].damage) > 0)
	if not attacks.is_empty():
		choices = attacks
	choices.sort_custom(func(a: String, b: String):
		var left: float = float(ArenaSim.TILES[a].damage) / float(ArenaSim.TILES[a].width)
		var right: float = float(ArenaSim.TILES[b].damage) / float(ArenaSim.TILES[b].width)
		return left > right if left != right else a < b)
	return "" if choices.is_empty() else str(choices[mini(alternative, choices.size() - 1)])


func _finish_fight(run: FrontierRun) -> bool:
	var sim := ArenaSim.new()
	sim.start(run.loadout.lanes, "solo", run.encounter())
	_play(sim)
	if sim.outcome != "victory":
		return false
	return run.finish_combat(true, int(sim.units[0].hp))


func _check_marshal() -> void:
	var view := ArenaView.new()
	for approach: String in MARSHAL_BUILDS:
		var build: Dictionary = MARSHAL_BUILDS[approach]
		var lanes: Array = []
		var rarities := {}
		for index in range(build.tiles.size()):
			var lane: Array = []
			var beat := 0
			var hero: String = build.heroes[index]
			var deck := ClassDecks.common(hero) + ClassDecks.uncommon(hero)
			for id: String in build.tiles[index]:
				var spec: Dictionary = ArenaSim.TILES[id]
				_check(id in deck or spec.get("family", "") in ClassDecks.forge_families(hero),
					approach + " · each tile belongs to its hero's deck or forge")
				lane.append({"id": id, "start": beat, "target": spec.targets[0]})
				beat += int(spec.width)
				rarities[spec.rarity] = int(rarities.get(spec.rarity, 0)) + 1
			_check(beat <= ArenaSim.BEATS, approach + " · fit each hero's timeline")
			lanes.append(lane)
		_check(rarities == {"common": 5, "uncommon": 1, "rare": 1, "legendary": 1},
			approach + " · match the other approaches' tile count and rarities")
		var sim := ArenaSim.new()
		sim.start(lanes, "duo", {
			"location": "brass", "difficulty": "medium", "encounter": "boss",
			"segment": 2, "boss_id": "gilded_marshal", "seed": 13304, "relic": "pocket_bell",
			"heroes": [
				{"id": build.heroes[0], "hp": 80, "max_hp": 100},
				{"id": build.heroes[1], "hp": 80, "max_hp": 100},
			],
		})
		_play(sim)
		var broken_by: String = sim.units.back().get("marshal_last_break", "")
		_check(sim.outcome == "victory", approach + " · defeat the Marshal on the matched fixture")
		_check(broken_by == approach, approach + " · break the plate using the intended mechanic")
		var break_events := sim.trace.filter(func(event: Dictionary) -> bool: return event.tile == build.break)
		_check(break_events.size() == 1, approach + " · record the intended plate break once in combat")
		view.reset_view(sim.units, lanes)
		view.present(sim.units, break_events, sim.tick)
		_check(view._effects.size() == 1 and view._effects[0].kind == "marshal_plate_broken",
			approach + " · show the plate break in the arena")
		var full_weathering := sim.trace.any(func(event: Dictionary) -> bool:
			return event.tile == "marshal_sweep_weathered" and not event.partial)
		_check(full_weathering == (approach == "defense"),
			approach + " · only the defensive fixture relies on fully weathering sweeps")
		print("Marshal · %s · %s · %d/%d HP" % [approach, sim.outcome, int(sim.units[0].hp), int(sim.units[1].hp)])
	view.free()


func _play(sim: ArenaSim) -> void:
	for tick in range(4400):
		if not sim.outcome.is_empty():
			break
		sim.step()


func _check(condition: bool, message: String) -> bool:
	if not condition:
		failures.append(message)
	return condition
