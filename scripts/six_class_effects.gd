extends RefCounted

# The six schools add bounded, positive state. Only primary tile contacts can
# trigger stored effects; all resulting fixed contacts keep the triggering tick.
const Tiles = preload("res://scripts/six_class_tiles.gd")
const NEW_MASTERY_TRIGGERS := ["six_far_displaced", "six_fracture_guard", "six_pair_hit", "six_lonely_hit",
	"six_crossing_hit", "six_distance_step", "six_ensemble_guard", "six_varied_refrain",
	"six_restorative_guard", "six_healthy_party", "six_width_triad", "six_quick_guard"]


static func begin_activation(sim, actor: Dictionary, tile_id: String) -> void:
	var widths: Array = actor.get("six_widths", []) if int(actor.get("six_width_loop", -1)) == sim._loop_index() else []
	sim._activation["six_context"] = {
		"origin": actor.pos, "prior_teleport_tick": actor.get("six_teleport_tick", -1),
		"prior_teleport_distance": actor.get("six_teleport_distance", 0.0), "widths": widths.duplicate(),
		"prior_repeater": actor.get("six_previous_primary", {}).duplicate(), "paths": [],
		"opening_damage": 0, "guard_removed": 0, "damaged_foes": [], "tile": tile_id,
	}


static func attack_reach(sim, actor: Dictionary, tile_id: String, reach: float) -> float:
	var anthem: Dictionary = actor.get("six_anthem", {})
	if not anthem.is_empty() and int(anthem.get("until", -1)) >= sim.tick and int(anthem.get("hits", 0)) > 0 \
			and int(sim.TILES[tile_id].damage) > 0:
		return reach + float(anthem.reach)
	return reach


static func begin_attack(sim, actor: Dictionary, target: Dictionary, tile_id: String, tile: Dictionary) -> int:
	var ctx: Dictionary = sim._activation.get("six_context", {})
	ctx["impact"] = target.pos
	ctx["attack_origin"] = sim._attack_origin(actor)
	ctx["crossed"] = _crossed(actor, target, sim._attack_origin(actor))
	ctx["ensemble"] = _ensemble(sim, actor, int(tile.get("six_crescendo_beats", 3)))
	var bonus := 0
	if tile.has("six_displaced_bonus_per_step"):
		var traveled := recent_displacement(sim, target, int(tile.get("six_displaced_beats", 3)))
		bonus += mini(int(tile.six_displaced_cap), floori(traveled / maxf(1.0, float(tile.six_displaced_step))) * int(tile.six_displaced_bonus_per_step))
	if tile.has("six_shunt_distance"):
		_enemy_slide(sim, actor, target, tile_id, target.pos - sim._attack_origin(actor), float(tile.six_shunt_distance), "shunt")
	if tile.has("six_orbit_distance"):
		var toward: Vector2 = sim._attack_origin(actor).direction_to(target.pos)
		var lateral := Vector2(-toward.y, toward.x)
		if lateral.dot(sim.ARENA_SIZE * 0.5 - target.pos) < 0.0:
			lateral = -lateral
		if not _enemy_slide(sim, actor, target, tile_id, lateral, float(tile.six_orbit_distance), "orbit"):
			_enemy_slide(sim, actor, target, tile_id, -lateral, float(tile.six_orbit_distance), "orbit")
	if tile.has("six_exchange_radius"):
		_exchange(sim, actor, target, tile_id, float(tile.six_exchange_radius))
	if tile.has("six_edge_bonus"):
		var p: Vector2 = target.pos
		var edge := minf(minf(p.x - target.radius, sim.ARENA_SIZE.x - p.x - target.radius),
			minf(p.y - target.radius, sim.ARENA_SIZE.y - p.y - target.radius))
		if edge <= float(tile.get("six_edge_distance", 90.0)):
			bonus += int(tile.six_edge_bonus)
	if bool(ctx.get("crossed", false)):
		bonus += int(tile.get("six_crossing_bonus", 0))
	if tile.has("six_crescendo_per_hero"):
		bonus += mini(int(tile.six_crescendo_cap), int(ctx.get("ensemble", 0))) * int(tile.six_crescendo_per_hero)
	if tile.has("six_renewal_heal"):
		var budget := int(tile.six_renewal_heal)
		var restored := _heal(sim, actor, _most_injured(sim, actor), tile_id, budget, "Renewal")
		bonus += mini(int(tile.get("six_renewal_overheal_cap", budget)), budget - restored)
	if tile.has("six_width_bonus"):
		bonus += mini(int(tile.get("six_width_cap", 3)), ctx.get("widths", []).size()) * int(tile.six_width_bonus)
	return bonus


static func primary_bonus(sim, actor: Dictionary, target: Dictionary, _tile_id: String) -> int:
	var bonus := 0
	for key: String in ["six_fracture", "six_skip_bonus", "six_resonance"]:
		var stored: Dictionary = actor.get(key, {})
		if stored.is_empty() or int(stored.get("until", -1)) < sim.tick:
			actor.erase(key)
			continue
		if int(stored.get("order", -1)) == int(sim._activation.get("order", -1)):
			continue
		var amount := int(stored.get("amount", 0))
		if amount > 0:
			bonus += amount
			actor.erase(key)
			sim._record_mastery("A readied %s adds %d damage." % [key.trim_prefix("six_").replace("_", " "), amount])
	return bonus


static func after_opening(sim, actor: Dictionary, target: Dictionary, tile_id: String, tile: Dictionary) -> void:
	if actor.hp <= 0:
		return
	var ctx: Dictionary = sim._activation.get("six_context", {})
	if tile.has("six_line_damage"):
		var origin: Vector2 = ctx.get("attack_origin", sim._attack_origin(actor))
		var direction := origin.direction_to(ctx.get("impact", target.pos))
		if direction.is_zero_approx():
			direction = Vector2.RIGHT
		var end := _ray_endpoint(sim, origin, direction, float(tile.six_line_reach))
		_segment_hits(sim, actor, tile_id, origin, end, int(tile.six_line_damage), float(tile.six_line_radius), [target.id], "cleave")
	if tile.has("six_path_damage"):
		for path: Dictionary in ctx.get("paths", []):
			_segment_hits(sim, actor, tile_id, path.from, path.to, int(tile.six_path_damage), float(tile.six_path_radius), [target.id], "swept_path")
	if tile.has("six_tether_damage"):
		if tile.has("six_exchange_radius"):
			for path: Dictionary in ctx.get("paths", []):
				_segment_hits(sim, actor, tile_id, path.from, path.to, int(tile.six_tether_damage), float(tile.six_tether_radius), [target.id], "exchange_tether")
		else:
			var others := _other_enemies(sim, actor, target, float(tile.get("six_tether_reach", 260.0)))
			if not others.is_empty():
				_segment_hits(sim, actor, tile_id, target.pos, others[0].pos, int(tile.six_tether_damage), float(tile.six_tether_radius), [target.id], "tether")
	if tile.has("six_repeat_ratio") and target.hp > 0:
		var previous: Dictionary = ctx.get("prior_repeater", {})
		if int(previous.get("tick", -99999)) >= sim.tick - int(tile.six_repeat_beats) * sim.TICKS_PER_BEAT:
			var echo := mini(int(tile.six_repeat_cap), floori(float(previous.get("damage", 0)) * float(tile.six_repeat_ratio)))
			_fixed_hit(sim, actor, target, echo, tile_id, "Runic echo", {"six_contact": "repeater"})
	if tile.has("six_siphon_ratio"):
		var amount := mini(int(tile.six_siphon_cap), floori(int(ctx.get("opening_damage", 0)) * float(tile.six_siphon_ratio)))
		_heal(sim, actor, _most_injured(sim, actor), tile_id, amount, "Siphon")
	if tile.has("six_procession_targets"):
		_procession(sim, actor, target, tile_id, tile)
	if target.hp > 0 and tile.has("six_link_ratio"):
		_prime_link(sim, actor, target, tile_id, tile)
	if target.hp > 0 and tile.has("six_lattice_damage"):
		var lattice := _source(sim, actor, tile_id, int(tile.get("six_lattice_beats", 8)))
		lattice.merge({"damage": int(tile.six_lattice_damage), "radius": float(tile.six_lattice_radius),
			"min_width": int(tile.get("six_lattice_min_width", 3))})
		target.get_or_add("six_lattices", {})[actor.id] = lattice
		sim._emit("six_lattice", "A lattice waits for a later wide hit.", actor, target, tile_id)


static func finish_activation(sim, actor: Dictionary, tile_id: String) -> void:
	if actor.hp <= 0:
		return
	var tile: Dictionary = sim.TILES[tile_id]
	var ctx: Dictionary = sim._activation.get("six_context", {})
	var landed: bool = sim._activation.get("status") == "landed"
	var target: Dictionary = sim._find_unit(sim._activation.get("target", ""))
	if landed:
		if tile.has("six_fracture_bank_cap") and int(ctx.get("guard_removed", 0)) > 0:
			_prime_amount(sim, actor, "six_fracture", mini(int(tile.six_fracture_bank_cap), int(ctx.guard_removed)), 12)
		if tile.get("six_return", false) and not target.is_empty():
			var departure: Vector2 = actor.pos
			var landing: Vector2 = ctx.get("origin", departure)
			if departure.distance_squared_to(landing) >= 1.0 and sim._bounded(landing, actor.radius).is_equal_approx(landing) \
					and sim._free_position(landing, actor):
				sim._complete_teleport(actor, target, tile_id, landing, "returns from")
				_path(sim, departure, landing, "return")
		if tile.has("six_skip_distance") and not target.is_empty():
			var departure: Vector2 = actor.pos
			if sim._blink_to_target(actor, target, tile_id, float(tile.six_skip_distance), false):
				var distance: float = departure.distance_to(actor.pos)
				_path(sim, departure, actor.pos, "skip")
				var amount := mini(int(tile.six_skip_cap), floori(distance / maxf(1.0, float(tile.six_skip_step))) * int(tile.six_skip_bonus_per_step))
				_prime_amount(sim, actor, "six_skip_bonus", amount, int(tile.six_skip_beats))
		if tile.has("six_triage_budget"):
			_triage(sim, actor, tile_id, tile)
		if tile.has("six_bloom_heal"):
			var count := mini(int(tile.six_bloom_cap), ctx.get("damaged_foes", []).size())
			var amount := int(tile.six_bloom_heal) + count * int(tile.six_bloom_per_foe)
			var impact: Vector2 = ctx.get("impact", actor.pos)
			for ally: Dictionary in sim.units:
				if ally.side == actor.side and ally.hp > 0 and ally.pos.distance_to(impact) <= float(tile.six_bloom_radius):
					_heal(sim, actor, ally, tile_id, amount, "Bloom")
		if tile.has("six_note_heal"):
			_prime_charged(sim, _lowest_hp(sim, actor), "six_note", tile_id, {"heal": int(tile.six_note_heal), "hits": int(tile.six_note_hits)}, int(tile.six_note_beats), actor)
		if tile.has("six_resonance_cap"):
			for ally: Dictionary in sim.units:
				if ally.side == actor.side and ally.hp > 0:
					_prime_charged(sim, ally, "six_resonance", tile_id, {"cap": int(tile.six_resonance_cap), "amount": 0}, int(tile.six_resonance_beats), actor)
		if tile.has("six_anthem_reach"):
			for ally: Dictionary in sim.units:
				if ally.side == actor.side and ally.hp > 0:
					_prime_charged(sim, ally, "six_anthem", tile_id, {"reach": float(tile.six_anthem_reach), "hits": int(tile.six_anthem_hits)}, int(tile.six_anthem_beats), actor)
		if tile.has("six_sigil_damage"):
			_prime_charged(sim, actor, "six_sigil", tile_id, {"damage": int(tile.six_sigil_damage), "hits": int(tile.six_sigil_hits),
				"radius": float(tile.six_sigil_radius)}, int(tile.six_sigil_beats))
	if int(actor.get("six_width_loop", -1)) != sim._loop_index():
		actor["six_width_loop"] = sim._loop_index()
		actor["six_widths"] = []
	var widths: Array = actor.six_widths
	if int(tile.width) not in widths:
		widths.append(int(tile.width))


static func on_primary_hit(sim, actor: Dictionary, target: Dictionary, tile_id: String, dealt: int, _blocked: int) -> void:
	if actor.hp <= 0:
		return
	var ctx: Dictionary = sim._activation.get("six_context", {})
	ctx["opening_damage"] = dealt
	var anthem: Dictionary = actor.get("six_anthem", {})
	if _live(sim, anthem) and int(anthem.get("order", -1)) != int(sim._activation.order):
		anthem.hits -= 1
		if anthem.hits <= 0:
			actor.erase("six_anthem")
	_trigger_links(sim, actor, target, tile_id, dealt)
	_trigger_lattice(sim, actor, target, tile_id)
	_trigger_sigils(sim, actor, target, tile_id)
	_trigger_notes(sim, actor, tile_id)
	_contact_mastery(sim, actor, target, tile_id)
	actor.get_or_add("six_directions", {})[target.id] = sim._attack_origin(actor) - target.pos
	actor["six_primary_tick"] = sim.tick
	actor["six_primary_order"] = sim._activation.order
	if not sim.TILES[tile_id].has("six_repeat_ratio"):
		actor["six_previous_primary"] = {"damage": dealt, "tick": sim.tick, "order": sim._activation.order}


static func on_damage(sim, actor: Dictionary, target: Dictionary, tile_id: String, dealt: int) -> void:
	if dealt > 0 and actor.side == "hero" and target.side == "enemy" \
			and sim._activation.get("actor") == actor.id and sim._activation.get("tile") == tile_id:
		var foes: Array = sim._activation.get("six_context", {}).get("damaged_foes", [])
		if target.id not in foes:
			foes.append(target.id)


static func on_guard_removed(sim, actor: Dictionary, target: Dictionary, tile_id: String, amount: int, direct := true) -> void:
	if amount <= 0 or actor.side != "hero" or target.side != "enemy":
		return
	if sim._activation.get("actor") == actor.id and sim._activation.get("tile") == tile_id \
			and sim.TILES.get(tile_id, {}).has("six_fracture_bank_cap"):
		var ctx: Dictionary = sim._activation.get("six_context", {})
		ctx["guard_removed"] = int(ctx.get("guard_removed", 0)) + amount
	if direct and actor.get("mastery", {}).get("trigger") == "six_fracture_guard" and _mastery_ready(sim, actor):
		_use_mastery(sim, actor)
		sim._grant_mastery_guard(actor, actor, tile_id, int(actor.mastery.amount), actor.mastery.label)


static func on_guard_block(sim, carrier: Dictionary, amount: int) -> void:
	var ward: Dictionary = carrier.get("six_resonance", {})
	if amount > 0 and _live(sim, ward):
		ward.amount = mini(int(ward.cap), int(ward.get("amount", 0)) + amount)


static func on_heal(sim, actor: Dictionary, recipient: Dictionary, tile_id: String, amount: int) -> void:
	if amount >= 4 and actor.get("mastery", {}).get("trigger") == "six_restorative_guard" \
			and _mastery_ready(sim, actor) and sim.TILES.has(tile_id):
		_use_mastery(sim, actor)
		sim._grant_mastery_guard(actor, recipient, tile_id, int(actor.mastery.amount), actor.mastery.label)


static func on_motion(sim, unit: Dictionary, from: Vector2, to: Vector2, impulse: Vector2) -> void:
	if unit.side != "enemy" or impulse.is_zero_approx():
		return
	var actual := clampf((to - from).dot(impulse.normalized()), 0.0, impulse.length() / sim.TICKS_PER_SECOND)
	_record_displacement(sim, unit, actual)


static func record_instant_displacement(sim, target: Dictionary, from: Vector2, to: Vector2) -> void:
	_record_displacement(sim, target, from.distance_to(to))


static func on_teleport(sim, actor: Dictionary, from: Vector2, to: Vector2) -> void:
	var distance := from.distance_to(to)
	if distance >= 1.0:
		actor["six_teleport_tick"] = sim.tick
		actor["six_teleport_distance"] = distance


static func recent_displacement(sim, target: Dictionary, beats: int) -> float:
	var steps: Array = target.get("six_displacements", [])
	var oldest: int = sim.tick - beats * sim.TICKS_PER_BEAT
	var distance := 0.0
	for step: Dictionary in steps:
		if int(step.tick) >= oldest:
			distance += float(step.distance)
	return distance


static func mastery_bonus(sim, actor: Dictionary, target: Dictionary, _tile_id: String, mastery: Dictionary) -> int:
	if sim._activation.get("target", "") != target.id:
		return 0
	var ctx: Dictionary = sim._activation.get("six_context", {})
	var ready := false
	match str(mastery.trigger):
		"six_far_displaced": ready = recent_displacement(sim, target, 3) >= 60.0
		"six_lonely_hit": ready = _other_enemies(sim, actor, target, 140.0).is_empty()
		"six_crossing_hit": ready = bool(ctx.get("crossed", _crossed(actor, target, sim._attack_origin(actor))))
		"six_healthy_party": ready = sim.units.all(func(ally: Dictionary): return ally.side != actor.side or ally.hp <= 0 or int(ally.hp) * 5 >= int(ally.max_hp) * 4)
		"six_width_triad": ready = ctx.get("widths", []).size() >= 3
	if ready:
		_use_mastery(sim, actor)
		sim._record_mastery("%s adds %d damage." % [mastery.label, mastery.amount])
		return int(mastery.amount)
	return 0


static func _contact_mastery(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	if not _mastery_ready(sim, actor):
		return
	var mastery: Dictionary = actor.get("mastery", {})
	var trigger: String = mastery.get("trigger", "")
	var ctx: Dictionary = sim._activation.get("six_context", {})
	match trigger:
		"six_pair_hit":
			var others := _other_enemies(sim, actor, target, 170.0)
			if not others.is_empty():
				_use_mastery(sim, actor)
				_fixed_hit(sim, actor, others[0], int(mastery.amount), tile_id, mastery.label, {"six_contact": "mastery_pair"})
		"six_distance_step":
			var previous := int(ctx.get("prior_teleport_tick", -1))
			if previous >= 0 and previous < sim.tick and sim.tick - previous <= 3 * sim.TICKS_PER_BEAT \
					and float(ctx.get("prior_teleport_distance", 0.0)) >= 90.0:
				_use_mastery(sim, actor)
				sim._grant_mastery_guard(actor, actor, tile_id, int(mastery.amount), mastery.label)
		"six_ensemble_guard":
			if _ensemble(sim, actor, 3) >= 2:
				_use_mastery(sim, actor)
				for ally: Dictionary in sim.units:
					if ally.side == actor.side and ally.hp > 0:
						sim._grant_mastery_guard(actor, ally, tile_id, int(mastery.amount), mastery.label)
		"six_varied_refrain":
			if ctx.get("widths", []).size() >= 2:
				_use_mastery(sim, actor)
				sim._restore_mastery_health(actor, _most_injured(sim, actor), tile_id, int(mastery.amount), mastery.label)
		"six_quick_guard":
			if int(sim.TILES[tile_id].width) == 1:
				_use_mastery(sim, actor)
				sim._grant_mastery_guard(actor, actor, tile_id, int(mastery.amount), mastery.label)


static func _mastery_ready(sim, actor: Dictionary) -> bool:
	return actor.hp > 0 and actor.get("mastery", {}).get("trigger", "") in NEW_MASTERY_TRIGGERS \
		and int(actor.get("mastery_loop", -1)) != sim._loop_index()


static func _use_mastery(sim, actor: Dictionary) -> void:
	actor["mastery_loop"] = sim._loop_index()


static func _crossed(actor: Dictionary, target: Dictionary, origin: Vector2) -> bool:
	var prior: Vector2 = actor.get("six_directions", {}).get(target.id, Vector2.ZERO)
	var current := origin - Vector2(target.pos)
	return not prior.is_zero_approx() and not current.is_zero_approx() and prior.normalized().dot(current.normalized()) <= 0.0


static func _ensemble(sim, actor: Dictionary, beats: int) -> int:
	var count := 0
	for ally: Dictionary in sim.units:
		if ally.side == actor.side and ally.hp > 0 and int(ally.get("six_primary_tick", -99999)) >= sim.tick - beats * sim.TICKS_PER_BEAT \
				and int(ally.get("six_primary_order", -1)) != int(sim._activation.get("order", -1)):
			count += 1
	return count


static func _record_displacement(sim, target: Dictionary, distance: float) -> void:
	if distance <= 0.001:
		return
	var samples: Array = target.get_or_add("six_displacements", [])
	while not samples.is_empty() and int(samples[0].tick) < sim.tick - 12 * sim.TICKS_PER_BEAT:
		samples.pop_front()
	if not samples.is_empty() and int(samples.back().tick) == sim.tick:
		samples.back().distance += distance
	else:
		samples.append({"tick": sim.tick, "distance": distance})


static func _enemy_slide(sim, actor: Dictionary, target: Dictionary, tile_id: String, direction: Vector2, distance: float, motion: String) -> bool:
	if target.hp <= 0 or direction.is_zero_approx():
		return false
	var resistance := clampf(float(target.get("attack", {}).get("displacement", 1.0)), 0.0, 1.0)
	var origin: Vector2 = target.pos
	var available := distance * resistance
	if motion == "shunt" and sim._has_relic(actor, "copper_compass") and sim._compass_loop != sim._loop_index():
		var force := sqrt(2.0 * sim.IMPULSE_DECAY * available) + 145.0 * resistance
		available = force * force / (2.0 * sim.IMPULSE_DECAY)
	elif motion == "orbit" and actor.get("class") == "hexwright":
		var force := sqrt(2.0 * sim.IMPULSE_DECAY * available) + 90.0 * resistance
		available = force * force / (2.0 * sim.IMPULSE_DECAY)
	var desired: Vector2 = sim._bounded(origin + direction.normalized() * available, target.radius)
	var landing: Vector2 = sim._slide_landing(target, desired)
	if origin.distance_squared_to(landing) < 1.0:
		return false
	_move_enemy(sim, actor, target, tile_id, origin, landing, motion)
	return true


static func _move_enemy(sim, actor: Dictionary, target: Dictionary, tile_id: String, origin: Vector2, landing: Vector2, motion: String) -> void:
	# Existing displacement hooks still interrupt bosses and break links. Start
	# with zero impulse so the legal measured segment, not an old launch, wins.
	target.impulse = Vector2.ZERO
	var resistance := maxf(0.001, float(target.get("attack", {}).get("displacement", 1.0)))
	var force := sqrt(2.0 * sim.IMPULSE_DECAY * origin.distance_to(landing)) / resistance
	var first_event: int = sim.trace.size()
	sim._displace("pull" if motion in ["orbit", "exchange"] else "push", actor, target, tile_id, landing - origin, force, landing)
	target.pos = landing
	target.prev_pos = landing
	target.impulse = Vector2.ZERO
	target.velocity = Vector2.ZERO
	for index in range(first_event, sim.trace.size()):
		var event: Dictionary = sim.trace[index]
		if event.actor == actor.id and event.target == target.id and event.tile == tile_id and event.kind in ["push", "pull"]:
			event["to"] = landing
			event["six_motion"] = motion
			event["six_distance"] = origin.distance_to(landing)
			break
	_path(sim, origin, landing, motion)


static func _exchange(sim, actor: Dictionary, target: Dictionary, tile_id: String, radius: float) -> void:
	var candidates := _other_enemies(sim, actor, target, radius)
	for other: Dictionary in candidates:
		var first: Vector2 = target.pos
		var second: Vector2 = other.pos
		var a := first.lerp(second, clampf(float(target.get("attack", {}).get("displacement", 1.0)), 0.0, 1.0))
		var b := second.lerp(first, clampf(float(other.get("attack", {}).get("displacement", 1.0)), 0.0, 1.0))
		if a.distance_squared_to(first) < 1.0 or b.distance_squared_to(second) < 1.0 \
				or a.distance_to(b) < target.radius + other.radius + 5.0:
			continue
		if not _exchange_free(sim, a, target, other) or not _exchange_free(sim, b, other, target):
			continue
		_move_enemy(sim, actor, target, tile_id, first, a, "exchange")
		_move_enemy(sim, actor, other, tile_id, second, b, "exchange")
		return


static func _exchange_free(sim, point: Vector2, mover: Dictionary, partner: Dictionary) -> bool:
	if not sim._bounded(point, mover.radius).is_equal_approx(point):
		return false
	for unit: Dictionary in sim.units:
		if unit.id not in [mover.id, partner.id] and unit.hp > 0 and point.distance_to(unit.pos) < mover.radius + unit.radius + 5.0:
			return false
	return true


static func _path(sim, from: Vector2, to: Vector2, motion: String) -> void:
	if from.distance_squared_to(to) >= 1.0:
		sim._activation.get("six_context", {}).get_or_add("paths", []).append({"from": from, "to": to, "motion": motion})


static func _ray_endpoint(sim, origin: Vector2, direction: Vector2, reach: float) -> Vector2:
	# Clip distance along the original ray. Clamping x/y independently rotates
	# diagonal cleaves and can hit bodies beyond the wall intersection.
	var distance := maxf(0.0, reach)
	if absf(direction.x) > 0.000001:
		var wall_x: float = sim.ARENA_SIZE.x - sim.WALL_MARGIN if direction.x > 0.0 else sim.WALL_MARGIN
		distance = minf(distance, maxf(0.0, (wall_x - origin.x) / direction.x))
	if absf(direction.y) > 0.000001:
		var wall_y: float = sim.ARENA_SIZE.y - sim.WALL_MARGIN if direction.y > 0.0 else sim.WALL_MARGIN
		distance = minf(distance, maxf(0.0, (wall_y - origin.y) / direction.y))
	return origin + direction * distance


static func _segment_hits(sim, actor: Dictionary, tile_id: String, from: Vector2, to: Vector2, amount: int, radius: float, excluded: Array, contact: String) -> void:
	if from.distance_squared_to(to) < 1.0:
		return
	var visited: Array = sim._activation.get_or_add("six_segment_targets", [])
	for enemy: Dictionary in sim.units:
		if enemy.side == actor.side or enemy.hp <= 0 or enemy.id in excluded or enemy.id in visited:
			continue
		if enemy.pos.distance_to(Geometry2D.get_closest_point_to_segment(enemy.pos, from, to)) <= radius + float(enemy.radius):
			visited.append(enemy.id)
			_fixed_hit(sim, actor, enemy, amount, tile_id, "Swept strike", {"six_contact": contact, "strike_origin": from, "path_from": from, "path_to": to})


static func _procession(sim, actor: Dictionary, first: Dictionary, tile_id: String, tile: Dictionary) -> void:
	var visited: Array = [first.id]
	for index in range(clampi(int(tile.six_procession_targets), 0, 5)):
		var candidates: Array = sim._enemies_in_area(actor, actor.pos, float(tile.six_procession_range)).filter(func(enemy: Dictionary): return enemy.id not in visited)
		sim._sort_by_distance(candidates, actor.pos)
		var advanced := false
		for enemy: Dictionary in candidates:
			visited.append(enemy.id)
			var departure: Vector2 = actor.pos
			if not sim._blink_to_target(actor, enemy, tile_id, 0.0):
				continue
			_path(sim, departure, actor.pos, "procession")
			_fixed_hit(sim, actor, enemy, int(tile.six_procession_damage), tile_id, "Procession cut", {"six_contact": "procession", "six_index": index + 1})
			advanced = true
			break
		if not advanced or actor.hp <= 0:
			break


static func _prime_link(sim, actor: Dictionary, target: Dictionary, tile_id: String, tile: Dictionary) -> void:
	var others := _other_enemies(sim, actor, target, float(tile.six_link_radius))
	if others.is_empty():
		return
	var partner: Dictionary = others[0]
	var link := _source(sim, actor, tile_id, int(tile.six_link_beats))
	link.merge({"first": target.id, "second": partner.id, "ratio": float(tile.six_link_ratio),
		"cap": int(tile.six_link_cap), "charges": int(tile.six_link_charges)})
	actor["six_link"] = link
	sim._emit("six_link", "A bounded link joins two enemies.", actor, target, tile_id, 0, target.pos, partner.pos)


static func _trigger_links(sim, triggering: Dictionary, target: Dictionary, trigger_tile: String, dealt: int) -> void:
	if dealt <= 0:
		return
	for owner: Dictionary in sim.units:
		var link: Dictionary = owner.get("six_link", {})
		if owner.side != triggering.side or owner.hp <= 0 or not _live(sim, link) \
				or int(link.get("order", -1)) == int(sim._activation.order) or int(link.get("charges", 0)) <= 0:
			continue
		var partner_id: String = link.second if target.id == link.first else link.first if target.id == link.second else ""
		var partner: Dictionary = sim._find_unit(partner_id)
		if partner.get("hp", 0) <= 0:
			continue
		link.charges -= 1
		var amount := mini(int(link.cap), ceili(dealt * float(link.ratio)))
		var actual := _fixed_hit(sim, owner, partner, amount, str(link.tile), "Hex link", {
			"six_contact": "link", "six_origin_order": int(link.order), "trigger_actor": triggering.id, "trigger_tile": trigger_tile, "strike_origin": target.pos})
		_credit_origin(sim, link, actual)
		_supplemental(sim, owner, partner, str(link.tile), target.pos, actual)


static func _trigger_lattice(sim, triggering: Dictionary, target: Dictionary, trigger_tile: String) -> void:
	var inscriptions: Dictionary = target.get("six_lattices", {})
	for owner_id: String in inscriptions.keys():
		var mark: Dictionary = inscriptions[owner_id]
		if not _live(sim, mark):
			inscriptions.erase(owner_id)
			continue
		if int(mark.order) == int(sim._activation.order) or int(sim.TILES[trigger_tile].width) < int(mark.min_width):
			continue
		var owner: Dictionary = sim._find_unit(owner_id)
		if owner.get("hp", 0) <= 0 or owner.side != triggering.side:
			continue
		inscriptions.erase(owner_id)
		for enemy: Dictionary in _other_enemies(sim, owner, target, float(mark.radius)):
			var actual := _fixed_hit(sim, owner, enemy, int(mark.damage), str(mark.tile), "Lattice burst", {
				"six_contact": "lattice", "six_origin_order": int(mark.order), "trigger_actor": triggering.id, "trigger_tile": trigger_tile, "strike_origin": target.pos})
			_credit_origin(sim, mark, actual)
			_supplemental(sim, owner, enemy, str(mark.tile), target.pos, actual)


static func _trigger_sigils(sim, actor: Dictionary, primary: Dictionary, trigger_tile: String) -> void:
	var sigil: Dictionary = actor.get("six_sigil", {})
	if not _live(sim, sigil) or int(sigil.order) == int(sim._activation.order) or int(sigil.get("hits", 0)) <= 0:
		return
	var others: Array = sim._enemies_in_area(actor, actor.pos, float(sigil.radius)).filter(func(enemy: Dictionary): return enemy.id != primary.id)
	if others.is_empty():
		return
	sim._sort_by_distance(others, actor.pos)
	sigil.hits -= 1
	var actual := _fixed_hit(sim, actor, others[0], int(sigil.damage), str(sigil.tile), "Orbiting sigil", {
		"six_contact": "sigil", "six_origin_order": int(sigil.order), "trigger_actor": actor.id, "trigger_tile": trigger_tile})
	_credit_origin(sim, sigil, actual)
	_supplemental(sim, actor, others[0], str(sigil.tile), actor.pos, actual)


static func _trigger_notes(sim, triggering: Dictionary, trigger_tile: String) -> void:
	var note: Dictionary = triggering.get("six_note", {})
	if not _live(sim, note) or int(note.order) == int(sim._activation.order) or int(note.get("hits", 0)) <= 0:
		return
	var owner: Dictionary = sim._find_unit(str(note.owner))
	if owner.get("hp", 0) <= 0:
		return
	note.hits -= 1
	_heal(sim, owner, _most_injured(sim, owner), str(note.tile), int(note.heal), "Sustaining note", {
		"trigger_actor": triggering.id, "trigger_tile": trigger_tile, "six_origin_order": int(note.order)})


static func _triage(sim, actor: Dictionary, tile_id: String, tile: Dictionary) -> void:
	var remaining := int(tile.six_triage_budget)
	var allies: Array = sim.units.filter(func(ally: Dictionary): return ally.side == actor.side and ally.hp > 0)
	allies.sort_custom(func(a: Dictionary, b: Dictionary): return int(a.max_hp) - int(a.hp) > int(b.max_hp) - int(b.hp))
	for ally: Dictionary in allies:
		remaining -= _heal(sim, actor, ally, tile_id, remaining, "Prism triage")
		if remaining <= 0:
			break
	if remaining > 0:
		sim.DiscoveryRelicEffects.on_heal_attempt(sim, actor, actor, tile_id, remaining, 0)
		sim._guard_from_tile(actor, actor, mini(remaining, int(tile.get("six_triage_overflow_guard", 0))), tile_id)


static func _heal(sim, actor: Dictionary, recipient: Dictionary, tile_id: String, amount: int, label: String, details: Dictionary = {}) -> int:
	if amount <= 0 or actor.hp <= 0 or recipient.is_empty() or recipient.hp <= 0:
		return 0
	var restored := mini(amount, int(recipient.max_hp) - int(recipient.hp))
	if label != "Prism triage":
		sim.DiscoveryRelicEffects.on_heal_attempt(sim, actor, recipient, tile_id, amount, restored, details)
	if restored > 0:
		recipient.hp += restored
		var event_details := details.duplicate()
		event_details["six_heal"] = true
		sim._emit("heal", "%s restores %d HP to %s." % [label, restored, recipient.name], actor, recipient, tile_id, restored,
			Vector2.INF, Vector2.INF, event_details)
		if details.has("trigger_actor"):
			_supplemental(sim, actor, recipient, tile_id, actor.pos, 0, true)
	return restored


static func _lowest_hp(sim, actor: Dictionary) -> Dictionary:
	var selected := actor
	for ally: Dictionary in sim.units:
		if ally.side == actor.side and ally.hp > 0 and ally.hp < selected.hp:
			selected = ally
	return selected


static func _most_injured(sim, actor: Dictionary) -> Dictionary:
	var selected := actor
	var missing := int(actor.max_hp) - int(actor.hp)
	for ally: Dictionary in sim.units:
		if ally.side == actor.side and ally.hp > 0 and int(ally.max_hp) - int(ally.hp) > missing:
			selected = ally
			missing = int(ally.max_hp) - int(ally.hp)
	return selected


static func _other_enemies(sim, actor: Dictionary, target: Dictionary, radius: float) -> Array:
	var others: Array = sim._enemies_in_area(actor, target.pos, radius).filter(func(enemy: Dictionary): return enemy.id != target.id)
	sim._sort_by_distance(others, target.pos)
	return others


static func _source(sim, actor: Dictionary, tile_id: String, beats: int) -> Dictionary:
	return {"owner": actor.id, "tile": tile_id, "until": sim.tick + beats * sim.TICKS_PER_BEAT,
		"order": sim._activation.get("order", -1), "activation": sim._activation}


static func _prime_amount(sim, actor: Dictionary, key: String, amount: int, beats: int) -> void:
	if amount <= 0:
		return
	var old: Dictionary = actor.get(key, {})
	actor[key] = {"amount": maxi(amount, int(old.get("amount", 0)) if _live(sim, old) else 0),
		"until": maxi(sim.tick + beats * sim.TICKS_PER_BEAT, int(old.get("until", -1))), "order": sim._activation.order}


static func _prime_charged(sim, carrier: Dictionary, key: String, tile_id: String, values: Dictionary, beats: int, source: Dictionary = {}) -> void:
	var owner := carrier if source.is_empty() else source
	var next := _source(sim, owner, tile_id, beats)
	next.merge(values)
	var previous: Dictionary = carrier.get(key, {})
	if _live(sim, previous):
		var payload_key: String = {"six_note": "heal", "six_sigil": "damage", "six_anthem": "reach", "six_resonance": "cap"}.get(key, "")
		var retain_source := float(previous.get(payload_key, 0.0)) > float(values.get(payload_key, 0.0)) \
			or (key == "six_resonance" and int(previous.get("amount", 0)) > 0)
		if retain_source:
			# A weak refresh cannot relabel a stronger earlier instrument's work.
			# Counts and lifetime refresh positively; the winning source stays intact.
			next = previous.duplicate()
		for property: String in values:
			next[property] = maxf(float(values[property]), float(previous.get(property, 0)))
		next.until = maxi(sim.tick + beats * sim.TICKS_PER_BEAT, int(previous.until))
	carrier[key] = next


static func _live(sim, state: Dictionary) -> bool:
	return not state.is_empty() and int(state.get("until", -1)) >= sim.tick


static func _fixed_hit(sim, actor: Dictionary, target: Dictionary, amount: int, tile_id: String, label: String, details: Dictionary = {}) -> int:
	if amount <= 0 or actor.hp <= 0 or target.hp <= 0:
		return -1
	var before := int(target.hp)
	var metadata := details.duplicate()
	metadata["six_secondary"] = true
	metadata["six_kind"] = sim.TILES.get(tile_id, {}).get("six_kind", "")
	sim._damage(actor, target, amount, tile_id, label, metadata)
	return before - int(target.hp)


static func _credit_origin(sim, state: Dictionary, dealt: int) -> void:
	var activation: Dictionary = state.get("activation", {})
	if dealt > 0 and not activation.is_empty() and activation.get("order", -1) != sim._activation.get("order", -1):
		activation.damage += dealt
		activation.reason = sim._activation_result(activation)


static func _supplemental(sim, actor: Dictionary, target: Dictionary, tile_id: String, from: Vector2, actual: int, healing := false) -> void:
	if actual < 0:
		return
	sim.visual_cues.append({"kind": "hero_cast", "tick": sim.tick, "actor": actor.id, "side": actor.side,
		"tile": tile_id, "target": target.id, "from": from, "to": target.pos, "strike_from": from,
		"arrival": actor.pos, "from_afterimage": false,
		"contact_points": [target.pos], "landed": true, "radius": 0.0, "six_supplemental": true,
		"six_kind": sim.TILES.get(tile_id, {}).get("six_kind", ""), "six_paths": [], "six_contact_count": 0 if healing else 1})
