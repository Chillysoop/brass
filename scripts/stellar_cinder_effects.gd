extends RefCounted

const Tiles = preload("res://scripts/stellar_cinder_tiles.gd")
const Artifice = preload("res://scripts/artifice_specialties.gd")
const NEW_MASTERY_TRIGGERS := ["stellar_cadence", "crosswind_hit", "ember_conduit", "living_furnace"]


static func begin_attack(sim, actor: Dictionary, target: Dictionary, tile: Dictionary,
		prior_dash: int, prior_teleport: int) -> int:
	var burning := Artifice.is_burning(target)
	var count := 0
	if tile.has("pyre_bonus_radius"):
		count = _burning_count(sim, actor, target.pos, float(tile.pyre_bonus_radius), int(tile.pyre_bonus_cap))
	sim._activation["stellar_cinder_context"] = {"was_burning": burning, "pyre_count": count,
		"prior_dash": prior_dash, "prior_teleport": prior_teleport}
	return count * int(tile.get("pyre_bonus_per_burning", 0))


static func after_opening(sim, actor: Dictionary, target: Dictionary, tile_id: String, tile: Dictionary) -> void:
	if actor.hp <= 0:
		return
	var context: Dictionary = sim._activation.get("stellar_cinder_context", {})
	for index in range(1, clampi(int(tile.get("volley_hits", 1)), 1, 6)):
		if actor.hp <= 0 or target.hp <= 0:
			break
		_fixed_hit(sim, actor, target, int(tile.get("volley_damage", 0)), tile_id, "Volley round", {
			"volley_followup": true, "volley_index": index + 1,
		})
	var critical: bool = sim._activation.get("critical", false)
	var bounces := int(tile.get("ricochet_targets", 0)) + (int(tile.get("critical_ricochet_bonus_targets", 0)) if critical else 0)
	if bounces > 0:
		_chain_hits(sim, actor, target, tile_id, tile, bounces, int(tile.ricochet_damage), float(tile.ricochet_radius), false)
	_fan_hits(sim, actor, target, tile_id, tile)
	if critical and target.hp > 0 and actor.hp > 0 and int(tile.get("critical_echo_damage", 0)) > 0:
		_fixed_hit(sim, actor, target, int(tile.critical_echo_damage), tile_id, "Critical follow-up", {"critical_followup": true})
	if critical and target.hp <= 0 and actor.hp > 0 and int(tile.get("critical_kill_retarget_damage", 0)) > 0:
		var others: Array = sim._enemies_in_area(actor, sim._attack_origin(actor), float(tile.range))
		if not others.is_empty():
			sim._sort_by_distance(others, sim._attack_origin(actor))
			_fixed_hit(sim, actor, others[0], int(tile.critical_kill_retarget_damage), tile_id,
				"Critical retarget", {"critical_retarget": true})
	if target.hp <= 0 and actor.hp > 0 and int(tile.get("killshot_blast_damage", 0)) > 0:
		_blast(sim, actor, target, tile_id, int(tile.killshot_blast_damage), float(tile.killshot_blast_radius), "Finishing blast")
	var links := int(tile.get("ember_chain_targets", 0))
	if links > 0 and actor.hp > 0:
		if context.get("was_burning", false):
			links += int(tile.get("ember_chain_burning_bonus_targets", 0))
		_chain_hits(sim, actor, target, tile_id, tile, links, int(tile.ember_chain_damage), float(tile.ember_chain_radius), true)


static func finish_attack(sim, actor: Dictionary, target: Dictionary, tile_id: String, tile: Dictionary, route: PackedVector2Array) -> void:
	if actor.hp <= 0:
		return
	if int(tile.get("dash_ignite_damage", 0)) > 0 and route.size() >= 2:
		for enemy: Dictionary in sim.units:
			if enemy.side == actor.side or enemy.hp <= 0:
				continue
			var nearest := INF
			for index in range(1, route.size()):
				nearest = minf(nearest, enemy.pos.distance_to(Geometry2D.get_closest_point_to_segment(enemy.pos, route[index - 1], route[index])))
			if nearest <= float(tile.dash_ignite_radius):
				sim._ignite_ember(actor, enemy, tile_id, int(tile.dash_ignite_damage), int(tile.dash_ignite_ticks))
	var count := int(sim._activation.get("stellar_cinder_context", {}).get("pyre_count", 0))
	if count > 0:
		if int(tile.get("pyre_party_guard", 0)) > 0:
			sim._guard_allies(actor, tile_id, count * int(tile.pyre_party_guard), INF, true)
		if int(tile.get("pyre_heal_per_burning", 0)) > 0:
			var restored := mini(count * int(tile.pyre_heal_per_burning), int(actor.max_hp) - int(actor.hp))
			sim.DiscoveryRelicEffects.on_heal_attempt(sim, actor, actor, tile_id, count * int(tile.pyre_heal_per_burning), restored)
			if restored > 0:
				actor.hp += restored
				sim._emit("heal", "%s restores %d HP." % [tile.label, restored], actor, actor, tile_id, restored)


static func _chain_hits(sim, actor: Dictionary, first: Dictionary, tile_id: String, tile: Dictionary,
		limit: int, damage: int, radius: float, ignite: bool) -> void:
	var visited: Array = [first.id]
	var previous := first
	for index in range(clampi(limit, 0, 8)):
		if actor.hp <= 0:
			break
		var candidates: Array = sim._enemies_in_area(actor, previous.pos, radius).filter(
			func(enemy: Dictionary): return enemy.id not in visited)
		if candidates.is_empty():
			break
		sim._sort_by_distance(candidates, previous.pos)
		var enemy: Dictionary = candidates[0]
		visited.append(enemy.id)
		_fixed_hit(sim, actor, enemy, damage, tile_id, "Ember chain" if ignite else "Ricochet", {
			"ember_chain": ignite, "ricochet": not ignite, "chain_index": index + 1, "strike_origin": previous.pos,
		})
		if ignite and actor.hp > 0:
			if enemy.hp > 0:
				sim._ignite_ember(actor, enemy, tile_id, int(tile.get("ember_burn_damage", 2)), int(tile.get("ember_burn_ticks", 2)))
			elif int(tile.get("ember_chain_death_blast_damage", 0)) > 0:
				_blast(sim, actor, enemy, tile_id, int(tile.ember_chain_death_blast_damage), float(tile.ember_chain_death_blast_radius), "Ember funeral")
			if int(tile.get("ember_chain_guard", 0)) > 0:
				sim._guard_from_tile(actor, actor, int(tile.ember_chain_guard), tile_id)
		previous = enemy


static func _fan_hits(sim, actor: Dictionary, target: Dictionary, tile_id: String, tile: Dictionary) -> void:
	if int(tile.get("stellar_fan_targets", 0)) <= 0 or actor.hp <= 0:
		return
	var origin: Vector2 = sim._attack_origin(actor)
	var direction: Vector2 = origin.direction_to(target.pos)
	var candidates: Array = sim._splash_neighbors(actor, target, float(tile.stellar_fan_radius)).filter(
		func(enemy: Dictionary): return origin.direction_to(enemy.pos).dot(direction) >= float(tile.get("stellar_fan_dot", 0.25)))
	sim._sort_by_distance(candidates, target.pos)
	for index in range(mini(int(tile.stellar_fan_targets), candidates.size())):
		if actor.hp <= 0:
			break
		var enemy: Dictionary = candidates[index]
		if enemy.hp <= 0:
			continue
		_fixed_hit(sim, actor, enemy, int(tile.stellar_fan_damage), tile_id, "Comet fan", {"stellar_fan": true, "fan_index": index + 1})
		if enemy.hp > 0 and int(tile.get("stellar_fan_burn_damage", 0)) > 0:
			sim._ignite_ember(actor, enemy, tile_id, int(tile.stellar_fan_burn_damage), int(tile.stellar_fan_burn_ticks))


static func _blast(sim, actor: Dictionary, target: Dictionary, tile_id: String, amount: int, radius: float, label: String) -> void:
	for enemy: Dictionary in sim._splash_neighbors(actor, target, radius):
		if actor.hp <= 0:
			break
		_fixed_hit(sim, actor, enemy, amount, tile_id, label, {"stellar_blast": true})


static func _fixed_hit(sim, actor: Dictionary, target: Dictionary, amount: int, tile_id: String, label: String, details: Dictionary) -> void:
	if amount > 0 and actor.hp > 0 and target.hp > 0:
		details["stellar_secondary"] = true
		sim._damage(actor, target, amount, tile_id, label, details)


static func mastery_bonus(sim, actor: Dictionary, target: Dictionary, tile_id: String, mastery: Dictionary) -> int:
	if sim._activation.get("target", "") != target.id:
		return 0
	var bonus := 0
	match str(mastery.trigger):
		"stellar_cadence":
			var ready: Dictionary = actor.get("stellar_cadence_ready", {})
			if sim.is_ranged_tile(tile_id) and int(ready.get("loop", -1)) == sim._loop_index() \
					and int(ready.get("order", -1)) != int(sim._activation.order):
				bonus = int(mastery.amount)
				actor.erase("stellar_cadence_ready")
		"crosswind_hit":
			var context: Dictionary = sim._activation.get("stellar_cinder_context", {})
			var moved_at := maxi(int(actor.get("last_dash_tick", -1)), int(actor.get("last_teleport_tick", -1)))
			if moved_at == sim.tick:
				moved_at = maxi(int(context.get("prior_dash", -1)), int(context.get("prior_teleport", -1)))
			if sim.is_ranged_tile(tile_id) and moved_at >= 0 and moved_at < sim.tick and sim.tick - moved_at <= 3 * sim.TICKS_PER_BEAT:
				bonus = int(mastery.amount)
		"ember_conduit":
			if Artifice.is_burning(target):
				sim._activation["stellar_mastery_target"] = target.id
		"living_furnace":
			if int(sim.TILES[tile_id].width) >= 3:
				sim._activation["stellar_mastery_target"] = target.id
	if bonus > 0:
		actor["mastery_loop"] = sim._loop_index()
		sim._record_mastery("%s adds %d damage." % [mastery.label, bonus])
	return bonus


static func on_primary_hit(sim, actor: Dictionary, tile_id: String, critical: bool) -> void:
	if actor.hp <= 0 or not critical or not sim.is_ranged_tile(tile_id) \
			or actor.get("mastery", {}).get("trigger") != "stellar_cadence" \
			or int(actor.get("mastery_loop", -1)) == sim._loop_index() \
			or int(actor.get("stellar_cadence_primed_loop", -1)) == sim._loop_index():
		return
	actor["stellar_cadence_primed_loop"] = sim._loop_index()
	actor["stellar_cadence_ready"] = {"loop": sim._loop_index(), "order": sim._activation.order}
	sim._record_mastery("Starfall Cadence readies your next ranged attack.")


static func finish_mastery(sim, actor: Dictionary, tile_id: String) -> void:
	var target_id: String = sim._activation.get("stellar_mastery_target", "")
	sim._activation.erase("stellar_mastery_target")
	if target_id.is_empty() or actor.hp <= 0 or int(actor.get("mastery_loop", -1)) == sim._loop_index():
		return
	var target: Dictionary = sim._find_unit(target_id)
	if target.is_empty():
		return
	var mastery: Dictionary = actor.get("mastery", {})
	match str(mastery.get("trigger", "")):
		"ember_conduit":
			actor["mastery_loop"] = sim._loop_index()
			var candidates: Array = sim._splash_neighbors(actor, target, 160.0).filter(func(enemy: Dictionary): return not Artifice.is_burning(enemy))
			if not candidates.is_empty():
				sim._sort_by_distance(candidates, target.pos)
				sim._ignite_ember(actor, candidates[0], tile_id, 3, 2)
				sim._record_mastery("Ember Conduit ignites %s." % candidates[0].name)
		"living_furnace":
			var count := _burning_count(sim, actor, target.pos, 180.0, 3)
			if count > 0:
				actor["mastery_loop"] = sim._loop_index()
				sim._grant_mastery_guard(actor, actor, tile_id, count * int(mastery.amount), mastery.label)


static func _burning_count(sim, actor: Dictionary, origin: Vector2, radius: float, cap: int) -> int:
	var count := 0
	for enemy: Dictionary in sim._enemies_in_area(actor, origin, radius):
		if Artifice.is_burning(enemy):
			count += 1
	return mini(count, cap)
