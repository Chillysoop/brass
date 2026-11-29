extends RefCounted

const Catalog = preload("res://scripts/class_masteries.gd")
const IDS := ["counterweight", "shieldcast", "shelter_reprisal", "wardline", "farpoint", "escort_pennant"]
const TRIGGERS := ["vanguard_counterweight", "vanguard_shieldcast", "vanguard_shelter_reprisal",
	"vanguard_wardline", "vanguard_farpoint", "vanguard_escort_pennant"]
const OWNERS := {"counterweight": "warden", "shieldcast": "warden", "shelter_reprisal": "bulwark",
	"wardline": "bulwark", "farpoint": "lancer", "escort_pennant": "lancer"}
const WINDOW_BEATS := 4
const PIERCE_REACH := 150.0
const PIERCE_HALF_WIDTH := 45.0
const CHARGE_DISTANCE := 90.0


static func begin_activation(sim, _actor: Dictionary, _tile_id: String) -> void:
	sim._activation["vanguard_context"] = {"event_start": sim.trace.size(), "actual_guard": false,
		"primary": false, "origin": Vector2.ZERO, "impact": Vector2.ZERO, "target": ""}


static func attack_reach(sim, actor: Dictionary, tile_id: String, reach: float) -> float:
	if _selected(actor, "shieldcast") and _melee(sim, tile_id) \
			and _live(sim, actor.get("vanguard_shieldcast", {})):
		return reach + 120.0
	return reach


static func on_tile_guard(sim, actor: Dictionary, recipient: Dictionary, tile_id: String, gained: int) -> void:
	if gained <= 0 or actor.get("side") != "hero" or recipient.get("side") != "hero" \
			or actor.get("hp", 0) <= 0 or recipient.get("hp", 0) <= 0 \
			or sim._activation.get("actor") != actor.get("id") or sim._activation.get("tile") != tile_id:
		return
	var context: Dictionary = sim._activation.get("vanguard_context", {})
	context["actual_guard"] = true
	var id := str(actor.get("mastery", {}).get("id", ""))
	if id not in ["shelter_reprisal", "wardline"] or not _selected(actor, id):
		return
	var loop: int = sim._loop_index()
	var order: int = sim._activation.order
	if int(actor.get("vanguard_guard_loop", -1)) != loop:
		actor["vanguard_guard_loop"] = loop
		actor["vanguard_guard_order"] = order
	if int(actor.get("vanguard_guard_order", -1)) != order:
		return
	# Every actual recipient of the first tile is eligible, but repeated grants
	# from that same activation cannot replenish an already readied recipient.
	var key := "vanguard_shelter_marks" if id == "shelter_reprisal" else "vanguard_wardline_marks"
	var marks: Dictionary = recipient.get_or_add(key, {})
	var prior: Dictionary = marks.get(actor.id, {})
	if _live(sim, prior) and int(prior.get("order", -1)) == order:
		return
	var source := _source(sim, actor, tile_id, WINDOW_BEATS)
	marks[actor.id] = source
	if id == "wardline":
		actor["mastery_loop"] = loop
		_cue(sim, id, source, recipient, 1, "wardline_ready", actor.pos)


static func on_guard_block(sim, carrier: Dictionary, blocked: int) -> void:
	if blocked <= 0 or carrier.get("side") != "hero":
		return
	if _selected(carrier, "counterweight") and _ready(sim, carrier):
		if int(carrier.get("vanguard_counter_loop", -1)) != sim._loop_index():
			carrier["vanguard_counter_loop"] = sim._loop_index()
			carrier["vanguard_counter_bank"] = 0
		var before := int(carrier.get("vanguard_counter_bank", 0))
		carrier["vanguard_counter_bank"] = mini(10, before + blocked)
		if before == 0:
			var source := {"owner": carrier.id, "tile": "", "order": -1}
			_cue(sim, "counterweight", source, carrier, int(carrier.vanguard_counter_bank), "counterweight_ready", carrier.pos)
	var marks: Dictionary = carrier.get("vanguard_shelter_marks", {})
	for owner_id: String in marks.keys():
		var source: Dictionary = marks[owner_id]
		if not _live(sim, source):
			marks.erase(owner_id)
			continue
		var owner: Dictionary = sim._find_unit(owner_id)
		if not _selected(owner, "shelter_reprisal") or not _ready(sim, owner) \
				or _live(sim, owner.get("vanguard_reprisal", {})):
			continue
		marks.erase(owner_id)
		var readied: Dictionary = source.duplicate()
		readied["until"] = sim.tick + WINDOW_BEATS * sim.TICKS_PER_BEAT
		owner["vanguard_reprisal"] = readied
		owner["mastery_loop"] = sim._loop_index()
		_cue(sim, "shelter_reprisal", readied, owner, 8, "shelter_reprisal_ready", carrier.pos)


static func on_primary_hit(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	if not _primary(sim, actor, target, tile_id):
		return
	var context: Dictionary = sim._activation.get("vanguard_context", {})
	context.merge({"primary": true, "origin": sim._attack_origin(actor), "impact": target.pos, "target": target.id}, true)
	_release_wardlines(sim, actor)
	if _selected(actor, "counterweight") and _ready(sim, actor) and target.hp > 0 \
			and int(sim.TILES[tile_id].width) >= 3 \
			and int(actor.get("vanguard_counter_loop", -1)) == sim._loop_index():
		var bank := int(actor.get("vanguard_counter_bank", 0))
		if bank > 0:
			actor["vanguard_counter_bank"] = 0
			actor["mastery_loop"] = sim._loop_index()
			var source := _source(sim, actor, tile_id)
			var actual := _fixed(sim, source, target, bank, "counterweight", sim._attack_origin(actor))
			_cue(sim, "counterweight", source, target, actual, "counterweight", sim._attack_origin(actor))
	if _selected(actor, "shieldcast") and _melee(sim, tile_id):
		var source: Dictionary = actor.get("vanguard_shieldcast", {})
		if _later(sim, source):
			actor.erase("vanguard_shieldcast")
			var other := _behind(sim, actor, target, context.origin, context.impact)
			var actual := 0
			var contact: Dictionary = target
			var points: Array = [context.impact]
			if not other.is_empty():
				actual = _fixed(sim, source, other, 6, "shieldcast", context.impact)
				contact = other
				points.append(other.pos)
			_cue(sim, "shieldcast", source, contact, actual, "shieldcast", context.origin, PackedVector2Array(), points)
	if _selected(actor, "shelter_reprisal") and target.hp > 0:
		var source: Dictionary = actor.get("vanguard_reprisal", {})
		if _later(sim, source):
			actor.erase("vanguard_reprisal")
			actor["mastery_loop"] = sim._loop_index()
			var actual := _fixed(sim, source, target, 8, "shelter_reprisal", sim._attack_origin(actor))
			_cue(sim, "shelter_reprisal", source, target, actual, "shelter_reprisal", sim._attack_origin(actor))


static func finish_activation(sim, actor: Dictionary, tile_id: String) -> void:
	if actor.get("hp", 0) <= 0 or sim._activation.get("status") != "landed":
		return
	var context: Dictionary = sim._activation.get("vanguard_context", {})
	if _selected(actor, "shieldcast") and _ready(sim, actor) \
			and int(sim.TILES[tile_id].damage) == 0 and bool(context.get("actual_guard", false)):
		var source := _source(sim, actor, tile_id, WINDOW_BEATS)
		actor["vanguard_shieldcast"] = source
		actor["mastery_loop"] = sim._loop_index()
		_cue(sim, "shieldcast", source, actor, 120, "shieldcast_ready", actor.pos)
	var id := str(actor.get("mastery", {}).get("id", ""))
	if id not in ["farpoint", "escort_pennant"] or not _selected(actor, id) \
			or not _ready(sim, actor) or not bool(context.get("primary", false)):
		return
	var route := _charge_route(sim, actor, tile_id, context)
	if _route_length(route) < CHARGE_DISTANCE:
		return
	var source := _source(sim, actor, tile_id)
	if id == "farpoint":
		var primary: Dictionary = sim._find_unit(str(context.target))
		if primary.is_empty():
			return
		var other := _behind(sim, actor, primary, context.origin, context.impact)
		if other.is_empty():
			return
		actor["mastery_loop"] = sim._loop_index()
		var actual := _fixed(sim, source, other, 7, id, context.impact)
		_cue(sim, id, source, other, actual, id, context.impact, route, [context.impact, other.pos])
	else:
		var recipients: Array = sim.units.filter(func(ally: Dictionary):
			return ally.side == actor.side and ally.hp > 0 and (ally.id == actor.id \
				or _near_route(ally.pos, route, 60.0 + float(ally.radius))))
		var total := 0
		var contacts: Array = []
		for recipient: Dictionary in recipients:
			var actual := _guard(sim, source, recipient, 6, id)
			if actual > 0:
				total += actual
				contacts.append(recipient.pos)
		if total > 0:
			actor["mastery_loop"] = sim._loop_index()
			_cue(sim, id, source, actor, total, id, route[0], route, contacts)


static func _release_wardlines(sim, triggering: Dictionary) -> void:
	var marks: Dictionary = triggering.get("vanguard_wardline_marks", {})
	for owner_id: String in marks.keys():
		var source: Dictionary = marks[owner_id]
		if not _live(sim, source):
			marks.erase(owner_id)
			continue
		var owner: Dictionary = sim._find_unit(owner_id)
		if not _selected(owner, "wardline") or not _later(sim, source):
			continue
		var living: Array = sim.units.filter(func(ally: Dictionary): return ally.side == triggering.side and ally.hp > 0)
		var nearby: Array = living.filter(func(ally: Dictionary):
			return ally.id != triggering.id and ally.pos.distance_to(triggering.pos) <= 160.0)
		nearby.sort_custom(func(a: Dictionary, b: Dictionary):
			var ad: float = a.pos.distance_squared_to(triggering.pos)
			var bd: float = b.pos.distance_squared_to(triggering.pos)
			return a.id < b.id if is_equal_approx(ad, bd) else ad < bd)
		var recipient: Dictionary = nearby[0] if not nearby.is_empty() else (triggering if living.size() == 1 else {})
		if recipient.is_empty() or int(recipient.guard) >= sim.MAX_GUARD:
			continue
		marks.erase(owner_id)
		var actual := _guard(sim, source, recipient, 4, "wardline")
		_cue(sim, "wardline", source, recipient, actual, "wardline", triggering.pos)


static func _charge_route(sim, actor: Dictionary, tile_id: String, context: Dictionary) -> PackedVector2Array:
	if not sim.TILES[tile_id].get("charge", false) and tile_id != "bulwark_charge":
		return PackedVector2Array()
	for index in range(int(context.get("event_start", sim.trace.size())), sim.trace.size()):
		var event: Dictionary = sim.trace[index]
		if event.kind != "charge" or event.actor != actor.id or event.tile != tile_id or int(event.tick) != sim.tick:
			continue
		var route := PackedVector2Array(event.get("route", []))
		for point: Vector2 in route:
			if not point.is_finite() or not sim._bounded(point, actor.radius).is_equal_approx(point):
				return PackedVector2Array()
		if route.size() >= 2 and route[-1].is_equal_approx(event.to):
			return route
	return PackedVector2Array()


static func _route_length(route: PackedVector2Array) -> float:
	var result := 0.0
	for index in range(1, route.size()):
		result += route[index - 1].distance_to(route[index])
	return result


static func _near_route(point: Vector2, route: PackedVector2Array, radius: float) -> bool:
	for index in range(1, route.size()):
		if Geometry2D.get_closest_point_to_segment(point, route[index - 1], route[index]).distance_to(point) <= radius:
			return true
	return false


static func _behind(sim, actor: Dictionary, primary: Dictionary, origin: Vector2, impact: Vector2) -> Dictionary:
	var direction := origin.direction_to(impact)
	if not direction.is_finite() or direction.is_zero_approx():
		return {}
	var others: Array = sim.units.filter(func(enemy: Dictionary):
		if enemy.side == actor.side or enemy.hp <= 0 or enemy.id == primary.id:
			return false
		var offset: Vector2 = enemy.pos - impact
		var projection := offset.dot(direction)
		return projection > 0.0 and projection <= PIERCE_REACH \
			and absf(offset.cross(direction)) <= PIERCE_HALF_WIDTH + float(enemy.radius))
	others.sort_custom(func(a: Dictionary, b: Dictionary):
		var ad: float = (a.pos - impact).dot(direction)
		var bd: float = (b.pos - impact).dot(direction)
		return a.id < b.id if is_equal_approx(ad, bd) else ad < bd)
	return {} if others.is_empty() else others[0]


static func _melee(sim, tile_id: String) -> bool:
	return int(sim.TILES.get(tile_id, {}).get("damage", 0)) > 0 and not sim.is_ranged_tile(tile_id)


static func _selected(actor: Dictionary, id: String) -> bool:
	return actor.get("side") == "hero" and int(actor.get("hp", 0)) > 0 \
		and actor.get("class") == OWNERS.get(id, "") and actor.get("mastery", {}).get("id") == id


static func _ready(sim, actor: Dictionary) -> bool:
	return int(actor.get("mastery_loop", -1)) != sim._loop_index()


static func _primary(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> bool:
	return actor.get("side") == "hero" and actor.get("hp", 0) > 0 and target.get("side") == "enemy" \
		and sim.TILES.has(tile_id) and sim._activation.get("actor") == actor.get("id") \
		and sim._activation.get("target") == target.get("id") and sim._activation.get("tile") == tile_id


static func _live(sim, source: Dictionary) -> bool:
	return not source.is_empty() and int(source.get("until", -1)) >= sim.tick


static func _later(sim, source: Dictionary) -> bool:
	return _live(sim, source) and int(source.get("order", -1)) != int(sim._activation.get("order", -1))


static func _source(sim, actor: Dictionary, tile_id: String, beats := 0) -> Dictionary:
	return {"owner": actor.id, "tile": tile_id, "order": int(sim._activation.get("order", -1)),
		"activation": sim._activation, "until": sim.tick + beats * sim.TICKS_PER_BEAT}


static func _metadata(sim, source: Dictionary, id: String) -> Dictionary:
	return {"vanguard_mastery": id, "source_tile": source.tile, "six_origin_order": int(source.order),
		"trigger_actor": sim._activation.get("actor", ""), "trigger_tile": sim._activation.get("tile", "")}


static func _fixed(sim, source: Dictionary, target: Dictionary, amount: int, id: String, origin: Vector2) -> int:
	var owner: Dictionary = sim._find_unit(str(source.owner))
	if amount <= 0 or owner.get("hp", 0) <= 0 or target.get("hp", 0) <= 0:
		return 0
	var before := int(target.hp)
	var details := _metadata(sim, source, id)
	details["strike_origin"] = origin
	sim._damage(owner, target, amount, str(source.tile), str(Catalog.info(id).label), details)
	var actual := before - int(target.hp)
	_credit(sim, source, actual, "damage")
	return actual


static func _guard(sim, source: Dictionary, recipient: Dictionary, amount: int, id: String) -> int:
	var owner: Dictionary = sim._find_unit(str(source.owner))
	if owner.get("hp", 0) <= 0 or recipient.get("hp", 0) <= 0:
		return 0
	var actual := mini(amount, sim.MAX_GUARD - int(recipient.guard))
	if actual > 0:
		recipient.guard += actual
		sim._emit("guard", "%s gives %s %d Guard." % [Catalog.info(id).label, recipient.name, actual],
			owner, recipient, str(source.tile), actual, Vector2.INF, Vector2.INF, _metadata(sim, source, id))
		_credit(sim, source, actual, "guard")
	return actual


static func _credit(sim, source: Dictionary, actual: int, key: String) -> void:
	var activation: Dictionary = source.get("activation", {})
	if actual > 0 and not activation.is_empty() and int(source.order) != int(sim._activation.get("order", -1)):
		activation[key] += actual
		activation.reason = sim._activation_result(activation)


static func _cue(sim, id: String, source: Dictionary, recipient: Dictionary, amount: int, effect: String,
		origin: Vector2, path := PackedVector2Array(), contacts: Array = []) -> void:
	var owner: Dictionary = sim._find_unit(str(source.owner))
	var details := _metadata(sim, source, id)
	details.merge({"mastery_effect": effect, "mastery_path": path,
		"contact_points": contacts if not contacts.is_empty() else [recipient.pos]})
	sim._emit("vanguard_mastery", str(Catalog.info(id).label), owner, recipient, str(source.tile), amount,
		origin, recipient.pos, details)
