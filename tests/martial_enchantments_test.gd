extends SceneTree

const ArenaSim = preload("res://scripts/arena_sim.gd")
const Effects = preload("res://scripts/martial_enchantments.gd")
const CombatTotals = preload("res://scripts/combat_totals.gd")
const BEAT := ArenaSim.TICKS_PER_BEAT

var failures: Array[String] = []


func _initialize() -> void:
	_check_catalog()
	_check_oathseal()
	_check_actual_guard_wards()
	_check_legacy_guard_sources()
	_check_last_plate()
	_check_ferric_shards()
	_check_split_fault()
	_check_clearing_wake()
	_check_rallypoint()
	_check_parting_edge()
	_check_closing_cut()
	_check_shot_geometry()
	_check_placement_bounds()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Twelve martial enchantments passed trait attachment, exact-edge, real resources, geometry, ownership and non-recursion checks.")
	quit(0 if failures.is_empty() else 1)


func _check_catalog() -> void:
	_check(Effects.IDS.size() == 12 and Effects.BY_CLASS.size() == 6, "Martial catalog contains two enchantments for each of six classes.")
	var samples := {"oathseal": "bash", "ringing_plate": "guard", "steadfast": "guard", "last_plate": "guard",
		"ferric_shards": "oathstrike", "split_fault": "shieldwheel", "clearing_wake": "running_lance",
		"rallypoint": "running_lance", "parting_edge": "bash", "closing_cut": "bash", "rearward_round": "shot", "threading": "shot"}
	for class_id: String in Effects.BY_CLASS:
		_check(Effects.BY_CLASS[class_id].size() == 2, "Every martial class has exactly two thematic enchantments.")
		for id: String in Effects.BY_CLASS[class_id]:
			var info: Dictionary = Effects.info(id)
			_check(info.get("class") == class_id and info.get("icon") == "enchant-" + id.replace("_", "-")
				and not str(info.get("description", "")).is_empty(), "Each martial enchantment has complete catalog and icon metadata.")
			_check(Effects.is_eligible(id, ArenaSim.TILES[samples[id]], samples[id]), "%s must attach to its compatible sample tile." % id)
	_check(not Effects.is_eligible("threading", ArenaSim.TILES.bash) and not Effects.is_eligible("closing_cut", ArenaSim.TILES.shot)
		and not Effects.is_eligible("rallypoint", ArenaSim.TILES.bash) and not Effects.is_eligible("ferric_shards", ArenaSim.TILES.bash)
		and not Effects.is_eligible("split_fault", ArenaSim.TILES.slam) and not Effects.is_eligible("last_plate", ArenaSim.TILES.shot),
		"Attachment uses actual attack, Guard, charge, area and ranged traits.")
	_check(not Effects.is_eligible("oathseal", {}) and not Effects.is_eligible("unknown", ArenaSim.TILES.bash), "Malformed or unknown enchantments cannot attach.")
	_check(not Effects.is_eligible("closing_cut", ArenaSim.TILES.pull, "pull")
		and not Effects.is_eligible("closing_cut", ArenaSim.TILES.bulwark_charge, "bulwark_charge")
		and Effects.is_eligible("threading", ArenaSim.TILES.pull, "pull"),
		"Legacy ranged and charging behaviors remain compatible without double approaches or melee misclassification.")


func _check_oathseal() -> void:
	var width := int(ArenaSim.TILES.bash.width)
	var sim := _fixture([[_tile("bash", "oathseal", 12 - width)]])
	var hero: Dictionary = sim.units[0]
	var enemy: Dictionary = sim.units[1]
	_step_to(sim, ArenaSim.LOOP_TICKS - 1)
	_check(enemy.get("martial_oathseals", {}).is_empty() and hero.guard == 0, "Oathseal waits until the final tile's actual right edge.")
	sim.step()
	_check(_events(sim, "oathseal", "class_enchantment").size() == 1 and hero.guard == 0, "The hit readies a seal instead of granting premature Guard.")
	var hp_before := int(hero.hp)
	sim._damage(enemy, hero, 5, "enemy_attack")
	var grants := _events(sim, "oathseal", "guard")
	_check(hero.hp == hp_before - 1 and hero.guard == 0 and grants.size() == 1 and grants[0].amount == 4,
		"Oathseal grants real Guard before absorption of the next attack, preventing four damage.")
	_check(grants.size() == 1 and grants[0].source_tile == "bash" and grants[0].six_origin_order == sim.activations[0].order
		and sim.activations[0].guard == 4, "Deferred Oathseal Guard belongs to the original enchanted placement.")
	sim._damage(enemy, hero, 2, "enemy_attack")
	_check(_events(sim, "oathseal", "guard").size() == 1, "An enemy seal is consumed by one attack.")
	var expired := _fixture([[_tile("bash", "oathseal", 0)]])
	_step_to(expired, width * BEAT + 3 * BEAT + 1)
	expired._damage(expired.units[1], expired.units[0], 1, "enemy_attack")
	_check(_events(expired, "oathseal", "guard").is_empty(), "Expired seals cannot shield a later attack.")


func _check_actual_guard_wards() -> void:
	for id: String in ["ringing_plate", "steadfast", "last_plate"]:
		var capped := _fixture([[_tile("guard", id, 0)]])
		capped.units[0].guard = ArenaSim.MAX_GUARD
		_step_to(capped, int(ArenaSim.TILES.guard.width) * BEAT)
		_check(capped.units[0].get("martial_" + id, {}).is_empty(), "A capped Guard attempt must not arm %s." % id)
	var sim := _fixture([[_tile("guard", "ringing_plate", 0)]])
	_step_to(sim, int(ArenaSim.TILES.guard.width) * BEAT)
	var hero: Dictionary = sim.units[0]
	var enemy: Dictionary = sim.units[1]
	var guard_before := int(hero.guard)
	enemy.guard = 3
	sim._damage(enemy, hero, 2, "enemy_attack")
	var strips := _events(sim, "ringing_plate", "guard_break")
	_check(hero.guard == guard_before - 2 and enemy.guard == 0 and strips.size() == 1 and strips[0].amount == 3,
		"Ringing Plate spends no extra friendly Guard and strips only the attacker's actual three Guard.")
	enemy.guard = 4
	sim._damage(enemy, hero, 1, "enemy_attack")
	_check(enemy.guard == 4 and _events(sim, "ringing_plate", "guard_break").size() == 1, "A Plate ward cannot retaliate twice.")
	var steady := _fixture([[_tile("guard", "steadfast", 0)], []])
	_step_to(steady, int(ArenaSim.TILES.guard.width) * BEAT)
	_check(Effects.forced_motion_scale(steady, steady.units[2], steady.units[0]) == 0.5
		and Effects.forced_motion_scale(steady, steady.units[1], steady.units[0]) == 1.0
		and Effects.forced_motion_scale(steady, steady.units[0], steady.units[2]) == 1.0,
		"Steadfast only scales enemy forced motion, never friendly charges or movement of foes.")
	var ordinary := _fixture([[_tile("guard", "steadfast", 0)]])
	var plain := _fixture([[_tile("guard", "", 0)]])
	for arena: ArenaSim in [ordinary, plain]:
		_step_to(arena, int(ArenaSim.TILES.guard.width) * BEAT)
		arena._displace("push", arena.units[1], arena.units[0], "enemy_attack", Vector2.LEFT, 300.0)
	var protected_push: Dictionary = ordinary.trace.back()
	var plain_push: Dictionary = plain.trace.back()
	_check(is_equal_approx(protected_push.from.distance_to(protected_push.to) * 2.0, plain_push.from.distance_to(plain_push.to)),
		"Steadfast halves actual forecast travel with clean momentum, rather than quartering travel by halving force.")
	var measured := _fixture([[_tile("guard", "steadfast", 0)]])
	_step_to(measured, int(ArenaSim.TILES.guard.width) * BEAT)
	var departure: Vector2 = measured.units[0].pos
	measured._displace("push", measured.units[1], measured.units[0], "enemy_attack", Vector2.LEFT,
		300.0, departure + Vector2.LEFT * 45.0)
	_check(is_equal_approx(departure.distance_to(measured.units[0].pos), 22.5), "Steadfast halves an explicit measured endpoint exactly once.")
	_step_to(steady, (int(ArenaSim.TILES.guard.width) + 4) * BEAT + 1)
	_check(Effects.forced_motion_scale(steady, steady.units[2], steady.units[0]) == 1.0, "Steadfast expires instead of becoming permanent immunity.")


func _check_last_plate() -> void:
	var sim := _fixture([[_tile("guard", "last_plate", 0)]])
	_step_to(sim, int(ArenaSim.TILES.guard.width) * BEAT)
	var hero: Dictionary = sim.units[0]
	hero.hp = hero.max_hp - 10
	var before := int(hero.hp)
	sim._damage(sim.units[1], hero, int(hero.guard) + 1, "enemy_attack")
	var heals := _events(sim, "last_plate", "heal")
	_check(hero.guard == 0 and hero.hp == before + 2 and heals.size() == 1 and heals[0].amount == 3,
		"Last Plate heals three actual HP after a surviving hit breaks Guard.")
	var totals := CombatTotals.new()
	totals.record(sim.trace, sim.units)
	var rows := totals.ranked("healing")
	_check(rows.size() == 1 and rows[0].tile == "guard" and rows[0].healing == 3, "Deferred Plate healing credits the original Guard tile.")
	for lethal: bool in [false, true]:
		var other := _fixture([[_tile("guard", "last_plate", 0)]])
		_step_to(other, int(ArenaSim.TILES.guard.width) * BEAT)
		if lethal:
			other.units[0].hp = 1
		other._damage(other.units[1], other.units[0], int(other.units[0].guard) + (1 if lethal else 0), "enemy_attack")
		_check(_events(other, "last_plate", "heal").is_empty(), "Last Plate neither revives a fallen hero nor invents healing at full HP.")


func _check_legacy_guard_sources() -> void:
	for enchantment: String in ["steadfast", "ringing_plate", "last_plate"]:
		for id: String in ["iron_arc", "rampart_counter"]:
			_check(not Effects.is_eligible(enchantment, ArenaSim.TILES[id], id),
				"%s cannot attach to %s, whose Guard keyword only increases damage." % [enchantment, id])
		for id: String in ["shield_ram", "sunwall", "dawn_bastion"]:
			var width := int(ArenaSim.TILES[id].width)
			var sim := _fixture([[_tile(id, enchantment, 12 - width)], [], []])
			var heroes: Array = sim.units.filter(func(unit: Dictionary): return unit.side == "hero")
			heroes[2].pos = Vector2(740, 420)
			heroes[2].prev_pos = heroes[2].pos
			var attacker: Dictionary = sim.units[3]
			_step_to(sim, ArenaSim.LOOP_TICKS - 1)
			_check(heroes.all(func(hero: Dictionary): return hero.guard == 0 and hero.get("martial_" + enchantment, {}).is_empty()),
				"%s/%s waits for the true final-slot Guard grant." % [id, enchantment])
			sim.step()
			_check(sim.activations[0].get("enchantment") == enchantment,
				"Real %s accepts its compatible %s attachment through ArenaSim validation." % [id, enchantment])
			var amount := 8 if id == "shield_ram" else (14 if id == "sunwall" else 22)
			for index in range(heroes.size()):
				var recipient: Dictionary = heroes[index]
				var receives: bool = index == 0 or id == "dawn_bastion" or (id == "sunwall" and index == 1)
				_check(recipient.guard == (amount if receives else 0)
					and (not recipient.get("martial_" + enchantment, {}).is_empty()) == receives,
					"%s/%s wards exactly its actual self, nearby or party Guard recipients." % [id, enchantment])
				if not receives:
					continue
				match enchantment:
					"steadfast":
						_check(Effects.forced_motion_scale(sim, attacker, recipient) == 0.5,
							"The actual %s Guard recipient resists incoming forced movement." % id)
					"ringing_plate":
						attacker.guard = 4
						sim._damage(attacker, recipient, 1, "enemy_attack")
						_check(attacker.guard == 0, "The actual %s Guard recipient strips the attacking foe's Guard." % id)
					"last_plate":
						recipient.hp = recipient.max_hp - 10
						var before := int(recipient.hp)
						sim._damage(attacker, recipient, int(recipient.guard) + 1, "enemy_attack")
						_check(recipient.hp == before + 2, "The actual %s Guard recipient restores three HP after surviving Guard break." % id)
			var readiness: Array = _events(sim, enchantment, "class_enchantment").filter(func(event: Dictionary):
				return event.get("enchantment_effect") == enchantment + "_ready")
			var expected_recipients := 1 if id == "shield_ram" else (2 if id == "sunwall" else 3)
			_check(readiness.size() == expected_recipients and readiness.all(func(event: Dictionary):
				return event.tick == ArenaSim.LOOP_TICKS and event.source_tile == id \
					and event.six_origin_order == sim.activations[0].order),
				"%s/%s readiness keeps the real final-slot source and activation credit." % [id, enchantment])
		var capped := _fixture([[_tile("dawn_bastion", enchantment, 12 - int(ArenaSim.TILES.dawn_bastion.width))], [], []])
		capped.units[1].guard = ArenaSim.MAX_GUARD
		capped.units[2].hp = 0
		_step_to(capped, ArenaSim.LOOP_TICKS)
		_check(not capped.units[0].get("martial_" + enchantment, {}).is_empty()
			and capped.units[1].get("martial_" + enchantment, {}).is_empty()
			and capped.units[2].get("martial_" + enchantment, {}).is_empty(),
			"Dawn Bastion grants %s only for actual Guard gained, never capped or dead recipients." % enchantment)


func _check_ferric_shards() -> void:
	var sim := _fixture([[_tile("oathstrike", "ferric_shards", 0, "highest_hp")]])
	var primary: Dictionary = sim.units[1]
	var other: Dictionary = sim.units[2]
	primary.pos = Vector2(450, 260)
	primary.guard = 2
	other.pos = Vector2(400, 310)
	var before := int(other.hp)
	_step_to(sim, int(ArenaSim.TILES.oathstrike.width) * BEAT - 1)
	_check(_events(sim, "ferric_shards", "hit").is_empty(), "Ferric Shards waits for actual stripping at the tile edge.")
	sim.step()
	var hits := _events(sim, "ferric_shards", "hit")
	_check(hits.size() == 1 and hits[0].amount == 2 and other.hp == before - 2 and not hits[0].critical,
		"Ferric Shards is bounded by actual stripped Guard and cannot critically strike.")
	var no_guard := _fixture([[_tile("oathstrike", "ferric_shards", 0, "highest_hp")]])
	no_guard.units[1].pos = Vector2(450, 260)
	no_guard.units[2].pos = Vector2(400, 310)
	_step_to(no_guard, int(ArenaSim.TILES.oathstrike.width) * BEAT)
	_check(_events(no_guard, "ferric_shards", "hit").is_empty(), "No Guard removed means no shards.")


func _check_split_fault() -> void:
	var sim := _fixture([[_tile("shieldwheel", "split_fault", 0, "highest_hp")]])
	sim.units[1].pos = Vector2(410, 260)
	sim.units[2].pos = Vector2(500, 260)
	_step_to(sim, int(ArenaSim.TILES.shieldwheel.width) * BEAT)
	var hits := _events(sim, "split_fault", "hit")
	_check(hits.size() == 1 and hits[0].target == sim.units[2].id and hits[0].amount == 4,
		"Split Fault cracks from the primary into another foe rather than adding damage to the primary.")
	var geometry := _fixture([[]])
	geometry.units[0].pos = Vector2(100, 260)
	geometry.units[1].pos = Vector2(300, 260)
	geometry.units[2].pos = Vector2(400, 260)
	var crossed := _add_enemy(geometry, "crossed", Vector2(375, 290))
	var outside := _add_enemy(geometry, "outside", Vector2(390, 350))
	var contacts := Effects._line_foes(geometry, geometry.units[0], geometry.units[1], Vector2(300, 260), Vector2(400, 260), 18.0, true)
	_check(contacts.size() == 2 and crossed in contacts and not outside in contacts, "Fault geometry includes body-width contacts, excludes off-line foes, and caps at two.")


func _check_clearing_wake() -> void:
	var sim := _fixture([[_tile("running_lance", "clearing_wake", 0, "highest_hp")]])
	sim.units[0].pos = Vector2(200, 260)
	sim.units[1].pos = Vector2(450, 260)
	sim.units[2].pos = Vector2(300, 315)
	var third := _add_enemy(sim, "wake_third", Vector2(375, 205))
	var before_a: Vector2 = sim.units[2].pos
	var before_b: Vector2 = third.pos
	_step_to(sim, int(ArenaSim.TILES.running_lance.width) * BEAT - 1)
	_check(sim.units[2].pos.is_equal_approx(before_a) and third.pos.is_equal_approx(before_b), "Wake does not move foes during the charge windup.")
	sim.step()
	var pushes := _events(sim, "clearing_wake", "push")
	_check(pushes.size() == 2 and pushes.all(func(event: Dictionary): return event.tick == BEAT and event.target != sim.units[1].id \
		and event.from.distance_to(event.to) <= 45.001 and event.from.distance_to(event.to) > 0.0),
		"A real charge shunts at most two other bodies sideways, at its exact edge and within its movement budget.")
	_check(sim.units[2].pos.y > before_a.y and third.pos.y < before_b.y, "Wake pushes away from both sides of the actual route.")
	var relics := _fixture([[_tile("running_lance", "clearing_wake", 0, "highest_hp")]])
	relics.units[0].pos = Vector2(200, 260)
	relics.units[0]["class"] = "breaker"
	relics.units[0]["class_relic"] = "breaker_impact_pin"
	relics.units[0]["relics"] = ["copper_compass", "towline_knot"]
	relics.units[1].pos = Vector2(450, 260)
	relics.units[2].pos = Vector2(300, 315)
	var other_hp := int(relics.units[2].hp)
	_step_to(relics, BEAT)
	_check(_events(relics, "clearing_wake", "push").size() == 1 and relics._compass_loop == -1
		and relics._towline_loop == -1 and relics._towline_mark.is_empty()
		and not relics.units[2].has("collision_push") and relics.units[2].hp == other_hp,
		"A tagged Wake cannot spend Compass/Towline, arm a new collision payload, or recurse through a class relic strike.")
	var short := _fixture([[_tile("running_lance", "clearing_wake", 0, "highest_hp")]])
	short.units[1].pos = Vector2(360, 260)
	short.units[2].pos = Vector2(330, 320)
	_step_to(short, BEAT)
	_check(_events(short, "clearing_wake", "push").is_empty(), "A short charge cannot claim a long Wake.")
	var curved := _fixture([[_tile("vaulting_spear", "clearing_wake", 0, "highest_hp")]])
	curved.units[0].pos = Vector2(200, 260)
	curved.units[1].pos = Vector2(500, 260)
	curved.units[2].pos = Vector2(700, 400)
	_step_to(curved, int(ArenaSim.TILES.vaulting_spear.width) * BEAT)
	var charges: Array = curved.trace.filter(func(event: Dictionary): return event.kind == "charge" and not event.has("class_enchantment"))
	_check(not charges.is_empty() and charges[0].route[-1].is_equal_approx(charges[0].to),
		"Curved charge route remains valid independently of the later retreat position.")


func _check_rallypoint() -> void:
	var sim := _fixture([[_tile("running_lance", "rallypoint", 0)], [_tile("bash", "", 1)]])
	sim.units[0].pos = Vector2(200, 260)
	sim.units[1].pos = Vector2(335, 205)
	sim.units[2].pos = Vector2(410, 260)
	sim.units[0].hp = sim.units[0].max_hp - 2
	_step_to(sim, BEAT)
	_check(_events(sim, "rallypoint", "heal").is_empty(), "A Rallypoint cannot release itself during its own hit.")
	_step_to(sim, (1 + int(ArenaSim.TILES.bash.width)) * BEAT)
	var heals := _events(sim, "rallypoint", "heal")
	_check(heals.size() == 1 and heals[0].amount == 2 and heals[0].actor == sim.units[0].id
		and heals[0].trigger_actor == sim.units[1].id and heals[0].source_tile == "running_lance",
		"A different hero's primary releases capped healing with original charger ownership.")
	for heroes: int in [1, 2]:
		var lanes: Array = [[_tile("running_lance", "rallypoint", 0), _tile("bash", "", 1)]]
		if heroes == 2:
			lanes.append([])
		var other := _fixture(lanes)
		other.units[0].hp -= 6
		_step_to(other, (1 + int(ArenaSim.TILES.bash.width)) * BEAT)
		_check(_events(other, "rallypoint", "heal").size() == (1 if heroes == 1 else 0),
			"Self follow-up is available only when actually alone, never while another hero survives.")


func _check_parting_edge() -> void:
	var sim := _fixture([[_tile("bash", "parting_edge", 0)]])
	sim.units[1].hp = 1
	sim.units[2].pos = Vector2(450, 310)
	sim.units[2].guard = 2
	sim.units[0].relics = ["flurry_spindle", "echo_prism"]
	_step_to(sim, int(ArenaSim.TILES.bash.width) * BEAT)
	var hits := _events(sim, "parting_edge", "hit")
	_check(hits.size() == 1 and hits[0].amount <= 4 and hits[0].amount > 0 and not hits[0].critical
		and sim.activations[0].damage == 1 + int(hits[0].amount), "Parting Edge transfers bounded real overkill through the second foe's defenses with correct credit.")
	_check(sim.units[0].get("flurry_spindle_counts", {}).size() <= 1
		and sim.visual_cues.size() == 1, "A fixed secondary does not manufacture a flurry hit or duplicate native hero animation.")
	var exact := _fixture([[_tile("bash", "parting_edge", 0)]])
	_set_activation(exact, "bash", "parting_edge", 0)
	exact.units[1].hp = 0
	Effects.on_primary_hit(exact, exact.units[0], exact.units[1], "bash", 5, 3, 5, 5)
	_check(_events(exact, "parting_edge", "hit").is_empty(), "An exact kill has no overkill; Guard absorption is not excess damage.")


func _check_closing_cut() -> void:
	var sim := _fixture([[_tile("bash", "closing_cut", 12 - int(ArenaSim.TILES.bash.width))]])
	var origin: Vector2 = sim.units[0].pos
	sim.units[1].pos = origin + Vector2(float(ArenaSim.TILES.bash.range) + 50, 0)
	sim.units[2].pos = Vector2(850, 420)
	_step_to(sim, ArenaSim.LOOP_TICKS - 1)
	_check(sim.units[0].pos.is_equal_approx(origin), "Closing Cut waits through the last tile's windup.")
	sim.step()
	var charges := _events(sim, "closing_cut", "charge")
	_check(charges.size() == 1 and charges[0].tick == ArenaSim.LOOP_TICKS and charges[0].from.distance_to(charges[0].to) <= 80.001
		and sim.activations[0].status == "landed" and sim.activations[0].damage > 0,
		"Closing Cut uses one safe real dash and still strikes at the final-slot endpoint.")
	var blocked := _fixture([[_tile("bash", "closing_cut", 0)], []])
	blocked.units[2].pos = blocked.units[0].pos + Vector2(float(ArenaSim.TILES.bash.range) + 50, 0)
	blocked.units[3].pos = Vector2(850, 420)
	blocked.units[1].pos = blocked.units[0].pos + Vector2(45, 0)
	_step_to(blocked, int(ArenaSim.TILES.bash.width) * BEAT)
	_check(_events(blocked, "closing_cut", "charge").is_empty() and blocked.activations[0].status == "miss",
		"A blocked approach does not teleport through a body or grant fake melee reach.")


func _check_shot_geometry() -> void:
	var rear := _fixture([[_tile("shot", "rearward_round", 0, "highest_hp")]])
	rear.units[0].pos = Vector2(400, 260)
	rear.units[1].pos = Vector2(650, 260)
	rear.units[2].pos = Vector2(240, 260)
	_step_to(rear, int(ArenaSim.TILES.shot.width) * BEAT)
	var rounds := _events(rear, "rearward_round", "hit")
	_check(rounds.size() == 1 and rounds[0].target == rear.units[2].id and rounds[0].amount == 5 and not rounds[0].critical,
		"Rearward Round searches behind the shooter, independently of the forward primary, and cannot crit.")
	var thread := _fixture([[_tile("shot", "threading", 0, "highest_hp")]])
	thread.units[0].pos = Vector2(200, 260)
	thread.units[1].pos = Vector2(650, 260)
	thread.units[2].pos = Vector2(350, 260)
	var crossed := _add_enemy(thread, "thread_crossed", Vector2(470, 285))
	var behind := _add_enemy(thread, "thread_beyond", Vector2(800, 260))
	_step_to(thread, int(ArenaSim.TILES.shot.width) * BEAT - 1)
	_check(_events(thread, "threading", "hit").is_empty(), "Threading cannot damage bodies while a projectile is preparing.")
	thread.step()
	var hits := _events(thread, "threading", "hit")
	_check(hits.size() == 2 and hits.all(func(event: Dictionary): return event.amount == 4 and not event.critical \
		and event.target not in [thread.units[1].id, behind.id]) and crossed.hp == crossed.max_hp - 4,
		"Threading hits at most two actual bodies before the primary endpoint, never behind it or twice on the primary.")


func _check_placement_bounds() -> void:
	var sim := _fixture([[]])
	_set_activation(sim, "shot", "threading", 0)
	Effects._spend(sim, sim.units[0], "threading")
	_check(not Effects._ready(sim, sim.units[0], "threading"), "A spent enchantment cannot release twice from one placement in the loop.")
	sim._activation.start = 4
	_check(Effects._ready(sim, sim.units[0], "threading"), "A second placement of the same tile has an independent bounded trigger.")
	sim._activation.start = 0
	sim.tick = ArenaSim.LOOP_TICKS + 1
	_check(Effects._ready(sim, sim.units[0], "threading"), "A new loop resets placement eligibility.")
	sim.start([[]], "solo")
	_check(not sim.units[0].has("martial_enchant_spent"), "A new fight clears all enchantment combat state.")


func _fixture(lanes: Array) -> ArenaSim:
	var heroes: Array = []
	for index in range(lanes.size()):
		# Every sample intentionally uses a different thematic class. Enchantments
		# attach by tile behavior, without an owner-class restriction.
		heroes.append({"id": "duelist"})
	var sim := ArenaSim.new()
	sim.start(lanes, "solo", {"encounter": "battle", "seed": 41, "heroes": heroes, "formation": [
		{"id": "recruit", "x": 410.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0},
		{"id": "scout", "x": 525.0, "dy": 0.0, "delay": 0, "health_scale": 1.0, "damage_scale": 1.0}]})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		unit.guard = 0
		unit.impulse = Vector2.ZERO
		unit.velocity = Vector2.ZERO
		if unit.side == "enemy":
			unit.hp = 120 if unit.id == sim.units[lanes.size()].id else 100
			unit.max_hp = unit.hp
	sim.units[0].pos = Vector2(300, 260)
	if lanes.size() > 1:
		sim.units[1].pos = Vector2(335, 205)
	for unit: Dictionary in sim.units:
		unit.prev_pos = unit.pos
	return sim


func _add_enemy(sim: ArenaSim, id: String, position: Vector2) -> Dictionary:
	var unit: Dictionary = sim._unit(id, id, "enemy", -1, position, 80, 17.0, 0.0, 130.0)
	unit.next_attack = 99999
	sim.units.append(unit)
	return unit


func _set_activation(sim: ArenaSim, tile_id: String, enchantment: String, start: int) -> void:
	sim._activation = {"actor": sim.units[0].id, "tile": tile_id, "target": sim.units[1].id, "lane": 0,
		"start": start, "enchantment": enchantment, "order": 0, "status": "landed", "damage": 0, "guard": 0, "reason": ""}
	sim.activations.append(sim._activation)
	Effects.begin_activation(sim, sim.units[0], tile_id)


func _tile(id: String, enchantment: String, start: int, rule := "nearest") -> Dictionary:
	return {"id": id, "enchantment": enchantment, "start": start, "target": rule}


func _events(sim: ArenaSim, id: String, kind: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == kind and event.get("class_enchantment", "") == id)


func _step_to(sim: ArenaSim, until: int) -> void:
	while sim.tick < until and sim.outcome.is_empty():
		sim.step()


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures.append(message)
