extends SceneTree

const ArenaSim = preload("res://scripts/arena_sim.gd")
const ClassDecks = preload("res://scripts/class_decks.gd")
const ShieldIdentityTiles = preload("res://scripts/shield_identity_tiles.gd")
const RARITIES := ["common", "uncommon", "rare", "epic", "legendary"]

var failures: Array[String] = []


func _initialize() -> void:
	_check_catalog_and_upgrade_rules()
	_check_every_tile_edge()
	_check_rebuke_and_shield_wave()
	_check_gatecrash_and_oathstrike()
	_check_shelter_recipients()
	_check_bastion_pulse()
	_check_guardian_hook()
	_check_citadel_intercept()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Eight shield-class roots and all 64 upgrades passed endpoint, combat, solo and party checks.")
	quit(0 if failures.is_empty() else 1)


func _check_catalog_and_upgrade_rules() -> void:
	_check(ShieldIdentityTiles.SPECS.size() == 8 and ShieldIdentityTiles.PATHS.size() == 8,
		"The two shield classes have eight complete new root families.")
	for hero: String in ShieldIdentityTiles.BY_CLASS:
		for id: String in ShieldIdentityTiles.BY_CLASS[hero]:
			_check(ClassDecks.common(hero).has(id), "%s belongs to its owner's Common deck." % id)
			for other: String in ArenaSim.HERO_CLASSES:
				if other != hero:
					_check(not ClassDecks.common(other).has(id), "%s remains exclusive to %s." % [id, hero])
			var tiers: Array = ArenaSim.FORGE_FAMILIES[id]
			_check(tiers.map(func(tier: Array): return tier.size()) == [1, 2, 2, 2, 2],
				"%s uses the shared 1-2-2-2-2 tree." % id)
			for branch: String in ["power", "technique"]:
				var previous: Dictionary = ArenaSim.TILES[id]
				var stages: Array = ShieldIdentityTiles.PATHS[id][branch].stages
				for rank in range(1, 5):
					var upgraded := "%s_upgrade_%s_%s" % [id, RARITIES[rank], branch]
					var tile: Dictionary = ArenaSim.TILES[upgraded]
					_check(tiers[rank].has(upgraded) and tile.family == id and tile.label == stages[rank - 1].name
						and tile.label != previous.label and tile.description != previous.description,
						"%s has a distinct named ability and full new description." % upgraded)
					var rule_changed := false
					for field: String in stages[rank - 1].effects:
						_check(tile.get(field) == stages[rank - 1].effects[field], "%s implements its advertised %s rule." % [upgraded, field])
						if field not in ["damage", "range", "width"] and previous.get(field) != tile.get(field):
							rule_changed = true
					_check(rule_changed and not tile.has("guard_spend"), "%s changes a combat rule without spending Guard." % upgraded)
					previous = tile


func _check_every_tile_edge() -> void:
	for hero: String in ShieldIdentityTiles.BY_CLASS:
		for root_id: String in ShieldIdentityTiles.BY_CLASS[hero]:
			for tier: Array in ArenaSim.FORGE_FAMILIES[root_id]:
				for id: String in tier:
					var spec: Dictionary = ArenaSim.TILES[id]
					var sim := _sandbox(id, hero, true)
					var edge := int(spec.width) * ArenaSim.TICKS_PER_BEAT
					_step_to(sim, edge - 1)
					_check(sim.activations.is_empty() and not sim.trace.any(func(event: Dictionary): return event.tile == id),
						"%s has no attack, support or movement effect before the tile's right edge." % id)
					var victim: Dictionary = _enemies(sim)[0]
					var health: int = victim.hp
					sim.step()
					_check(sim.activations.size() == 1 and sim.activations[0].tick == edge
						and sim.activations[0].status == "landed", "%s resolves exactly at the endpoint." % id)
					if spec.damage > 0:
						_check(victim.hp < health and not _events(sim, id, "hit").is_empty(), "%s actually hits through the shared combat pipeline." % id)
					else:
						_check(not _events(sim, id, "guard").is_empty(), "%s actually applies support through the shared combat pipeline." % id)
	# A tile ending on the final slot must resolve before the loop wraps.
	for hero: String in ShieldIdentityTiles.BY_CLASS:
		var id: String = ShieldIdentityTiles.BY_CLASS[hero][0]
		var end_tile := _sandbox(id, hero, false, ArenaSim.BEATS - int(ArenaSim.TILES[id].width))
		_step_to(end_tile, ArenaSim.LOOP_TICKS - 1)
		_check(end_tile.activations.is_empty(), "A final-slot %s waits for the last endpoint." % id)
		end_tile.step()
		_check(end_tile.activations.size() == 1 and end_tile.activations[0].tick == ArenaSim.LOOP_TICKS,
			"The final-slot %s executes once before the next loop." % id)


func _check_rebuke_and_shield_wave() -> void:
	for id: String in ["rivet_rebuke", "shieldwheel"]:
		var sim := _sandbox(id, "warden")
		var hero: Dictionary = sim.units[0]
		var victim: Dictionary = _enemies(sim)[0]
		hero.guard = 10
		sim._damage(victim, hero, 3, "enemy_attack")
		var fire_tick := int(ArenaSim.TILES[id].width) * ArenaSim.TICKS_PER_BEAT
		# Shieldwheel's inclusive 3-beat window also exercises the exact boundary.
		_step_to(sim, fire_tick)
		var hit: Dictionary = _events(sim, id, "hit").filter(func(event: Dictionary): return event.target == victim.id)[0]
		var expected := int(ArenaSim.TILES[id].damage) + int(ArenaSim.TILES[id].recent_block_damage)
		_check(hit.amount == _critical_damage(hit, expected), "%s uses an actual recent Guard absorption for its counter bonus." % id)
		_check(hero.guard >= 11 and ArenaSim.is_warden_shield_strike(id), "%s can trigger Warden's shield passive without a Bash-family tile." % id)
		if id == "shieldwheel":
			var secondary: Dictionary = _enemies(sim)[1]
			_check(secondary.hp == secondary.max_hp - 6,
				"Shieldwheel releases its block-powered wave against the nearby second enemy.")
	var stale := _sandbox("rivet_rebuke", "warden", false, 3)
	stale.units[0].guard = 10
	stale._damage(_enemies(stale)[0], stale.units[0], 3, "enemy_attack")
	_step_to(stale, 4 * ArenaSim.TICKS_PER_BEAT)
	var stale_hit: Dictionary = _events(stale, "rivet_rebuke", "hit")[0]
	_check(stale_hit.amount == _critical_damage(stale_hit, 5), "An expired block does not grant Rivet Rebuke's recent-block bonus.")


func _check_gatecrash_and_oathstrike() -> void:
	var crash := _sandbox("gatecrash", "warden")
	var enemies := _enemies(crash)
	enemies[0].pos = Vector2(500, 260)
	enemies[1].pos = Vector2(570, 260)
	var origin: Vector2 = crash.units[0].pos
	_step_to(crash, 4 * ArenaSim.TICKS_PER_BEAT)
	_check(crash.units[0].pos.distance_to(origin) > 100.0 and not _events(crash, "gatecrash", "charge").is_empty()
		and enemies[0].impulse.x > 0.0, "Gatecrash visibly charges and launches its actual victim.")
	_step_to(crash, 4 * ArenaSim.TICKS_PER_BEAT + 32)
	_check(enemies[1].hp < enemies[1].max_hp,
		"Gatecrash's moving victim damages the second enemy through an actual collision.")
	var oath := _sandbox("oathstrike", "warden")
	var target: Dictionary = _enemies(oath)[0]
	target.guard = 8
	_step_to(oath, 2 * ArenaSim.TICKS_PER_BEAT)
	var stripped := _events(oath, "oathstrike", "guard_break")
	_check(stripped.size() == 1 and stripped[0].amount == 5 and target.get("arsenal_mark", {}).get("bonus", 0) == 5,
		"Oathstrike strips actual Guard and leaves the advertised follow-up mark.")


func _check_shelter_recipients() -> void:
	for party: bool in [false, true]:
		var sim := _sandbox("shelter_blow", "bulwark", party)
		_step_to(sim, 2 * ArenaSim.TICKS_PER_BEAT)
		var recipient: Dictionary = sim.units[1] if party else sim.units[0]
		_check(recipient.guard == 5 and (not party or sim.units[0].guard == 0),
			"Shelter Blow protects the injured ally, with the same full benefit for a solo Bulwark.")
	var fallen := _sandbox("shelter_blow", "bulwark", true)
	fallen.units[1].hp = 0
	_step_to(fallen, 2 * ArenaSim.TICKS_PER_BEAT)
	_check(fallen.units[0].guard == 5, "A fallen partner cannot consume Shelter Blow's solo fallback.")


func _check_bastion_pulse() -> void:
	for party: bool in [false, true]:
		var sim := _sandbox("bastion_pulse", "bulwark", party)
		_step_to(sim, 3 * ArenaSim.TICKS_PER_BEAT)
		var heroes := sim.units.filter(func(unit: Dictionary): return unit.side == "hero")
		_check(heroes.all(func(hero: Dictionary): return hero.guard == 7) and sim.units[0].has("bastion_ward"),
			"Bastion Pulse shields the whole living party and arms its block-triggered ward, including solo.")
		sim._damage(_enemies(sim)[0], sim.units[0], 20, "enemy_attack")
		_check(_events(sim, "bastion_pulse", "bastion_release").size() == 1
			and not sim.units[0].has("bastion_ward") and sim.units[0].guard == 4
			and (not party or sim.units[1].guard == 11),
			"A qualifying real block releases the ward once and protects the party.")
		var released := _events(sim, "bastion_pulse", "bastion_release").size()
		sim._damage(_enemies(sim)[0], sim.units[0], 20, "enemy_attack")
		_check(_events(sim, "bastion_pulse", "bastion_release").size() == released,
			"One Bastion Pulse cannot release its ward twice.")


func _check_guardian_hook() -> void:
	var sim := _sandbox("guardian_hook", "bulwark", true)
	_step_to(sim, 3 * ArenaSim.TICKS_PER_BEAT)
	var enemy: Dictionary = _enemies(sim)[0]
	_check(enemy.impulse.x < 0.0 and sim.units[1].guard == 4 and sim.units[0].guard == 0,
		"Guardian Hook pulls the real enemy toward the protector while shielding the injured ally.")


func _check_citadel_intercept() -> void:
	var sim := _sandbox("citadel_step", "bulwark", true)
	var origin: Vector2 = sim.units[0].pos
	_step_to(sim, 4 * ArenaSim.TICKS_PER_BEAT)
	_check(sim.units[0].pos.distance_to(origin) > 1.0 and sim.units[0].guard == 5 and sim.units[1].guard == 5,
		"Citadel Step charges and shields every hero at its endpoint.")
	var ally: Dictionary = sim.units[1]
	var health: int = ally.hp
	var defender: Dictionary = sim._intercept_target(ally)
	_check(defender.id == sim.units[0].id and defender.guard == 10 and not defender.has("intercept_aegis"),
		"Citadel Step adds its primed Guard before Bulwark intercepts the first incoming ally strike.")
	sim._damage(_enemies(sim)[0], defender, 20, "enemy_attack")
	_check(ally.hp == health and sim._intercept_target(ally).id == ally.id,
		"The ally keeps its health, while Bulwark's existing once-per-loop intercept limit remains intact.")


func _sandbox(id: String, hero: String, party := false, start := 0) -> ArenaSim:
	var spec: Dictionary = ArenaSim.TILES[id]
	var tile := {"id": id, "start": start, "target": spec.targets[0]}
	var lanes: Array = [[tile], []] if party else [[tile]]
	var heroes: Array = [{"id": hero}, {"id": "hexwright"}] if party else [{"id": hero}]
	var sim := ArenaSim.new()
	sim.start(lanes, "solo", {"seed": 42, "encounter": "battle", "heroes": heroes, "formation": [
		{"id": "recruit", "x": 430.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0},
		{"id": "scout", "x": 480.0, "dy": 50.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0},
	]})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		if unit.side == "enemy":
			unit.hp = 2000
			unit.max_hp = 2000
	sim.units[0].pos = Vector2(300, 260)
	if party:
		sim.units[1].pos = Vector2(250, 360)
		sim.units[1].hp = 20
	return sim


func _enemies(sim: ArenaSim) -> Array:
	return sim.units.filter(func(unit: Dictionary): return unit.side == "enemy")


func _events(sim: ArenaSim, id: String, kind: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.tile == id and event.kind == kind)


func _critical_damage(hit: Dictionary, amount: int) -> int:
	return roundi(amount * ArenaSim.CRITICAL_DAMAGE_MULTIPLIER) if hit.get("critical", false) else amount


func _step_to(sim: ArenaSim, tick: int) -> void:
	while sim.tick < tick and sim.outcome.is_empty():
		sim.step()


func _check(passed: bool, failure: String) -> void:
	if not passed:
		failures.append(failure)
