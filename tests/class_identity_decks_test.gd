extends SceneTree

const ArenaSim = preload("res://scripts/arena_sim.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const FrontierRun = preload("res://scripts/frontier_run.gd")
const ShieldTiles = preload("res://scripts/shield_identity_tiles.gd")
const MobileTiles = preload("res://scripts/mobile_identity_tiles.gd")

var failures: Array[String] = []


func _initialize() -> void:
	var additions: Dictionary = ShieldTiles.BY_CLASS.merged(MobileTiles.BY_CLASS)
	var run := FrontierRun.new()
	var path := "user://identity-deck-save-%d.json" % Time.get_ticks_usec()
	run.load_save(path)
	for hero: String in additions:
		var deck := ClassDecks.common(hero)
		_check(deck.size() == 20 and _distinct(deck).size() == 20,
			"%s keeps twenty different Common roots." % hero)
		for id: String in additions[hero]:
			_check(id in deck and id in ClassDecks.specialties(hero), "%s belongs to its class deck and specialty pool." % id)
			for other: String in ClassDecks.DECKS:
				if other != hero:
					_check(id not in ClassDecks.common(other), "%s is exclusive to %s's Common rewards." % [id, hero])
			_check(id in run._class_reward_pool(hero, 0, []), "%s can drop without an additional meta purchase." % id)
			for tier in range(1, 5):
				var pool := run._class_reward_pool(hero, tier, [[{"id": id, "start": 0, "target": ArenaSim.TILES[id].targets[0]}]])
				for upgraded: String in ArenaSim.FORGE_FAMILIES[id][tier]:
					_check(upgraded in pool, "Owning %s enables its %s rewards." % [id, upgraded])
	_check(_overlap("warden", "bulwark") == 6, "Warden and Bulwark share six Common roots, down from fourteen.")
	_check(_overlap("lancer", "duelist") == 4, "Lancer and Duelist share four Common roots after the sword school replaces Spur.")
	_check(ArenaSim.is_warden_shield_strike("shieldshock")
		and ArenaSim.is_warden_shield_strike("shieldshock_upgrade_legendary_power")
		and not ArenaSim.is_warden_shield_strike("guard") and not ArenaSim.is_warden_shield_strike("shot"),
		"Shield strike eligibility follows the attack through its upgrades and excludes support and ordinary shots.")
	_check("bulwark" not in run.available_classes() and "lancer" not in run.available_classes(),
		"New tiles preserve the existing meta locks on their classes.")
	# Changing future drafts must never invalidate older saved equipment.
	run.profile.medium_unlocked = true
	_check(run.start_run(42, "medium") and run.choose_preferred_hero("warden")
		and run.choose_relic(run.data.offers.front()) and run.choose_starter(run.data.offers.front()),
		"A normal expedition can be created for the legacy equipment checkpoint.")
	run.loadout.lanes[0] = [{"id": "iron_arc", "start": 0, "target": "nearest"},
		{"id": "rivet_rebuke", "start": 3, "target": "nearest"}]
	run.loadout.storage[0] = [{"id": "shot", "start": 0, "target": "farthest"}]
	var expected: Dictionary = run.loadout.duplicate(true)
	_check(run.save(), "The mixed legacy/new equipment checkpoint saves.")
	var resumed := FrontierRun.new()
	_check(resumed.load_save(path) and resumed.loadout == expected,
		"Old equipment and new class tiles resume together with exact positions and targets.")
	for suffix: String in ["", ".tmp", ".bak"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Exclusive class decks, owned upgrade rewards, meta locks and mixed legacy saves passed.")
	quit(0 if failures.is_empty() else 1)


func _overlap(left: String, right: String) -> int:
	var other := ClassDecks.common(right)
	return ClassDecks.common(left).filter(func(id: String): return id in other).size()


func _distinct(values: Array) -> Dictionary:
	var result := {}
	for value: String in values:
		result[value] = true
	return result


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
