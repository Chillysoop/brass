extends RefCounted

const TileTraits = preload("res://scripts/enchantment_tile_traits.gd")

# Class names describe the origin of an enchantment, never an attachment lock.
const IDS := ["oathseal", "ringing_plate", "steadfast", "last_plate", "ferric_shards", "split_fault",
	"clearing_wake", "rallypoint", "parting_edge", "closing_cut", "rearward_round", "threading"]
const BY_CLASS := {
	"warden": ["oathseal", "ringing_plate"], "bulwark": ["steadfast", "last_plate"],
	"breaker": ["ferric_shards", "split_fault"], "lancer": ["clearing_wake", "rallypoint"],
	"duelist": ["parting_edge", "closing_cut"], "starshot": ["rearward_round", "threading"],
}
const ENCHANTMENTS := {
	"oathseal": {"id": "oathseal", "label": "Oathseal", "class": "warden", "icon": "enchant-oathseal",
		"description": "Once per loop, the main hit seals its foe for 3 beats. Before that foe's next attack, its victim gains up to 4 Guard."},
	"ringing_plate": {"id": "ringing_plate", "label": "Ringing Plate", "class": "warden", "icon": "enchant-ringing-plate",
		"description": "Once per loop, heroes who actually gain Guard from this tile are warded for 4 beats. Their first enemy hit absorbed by Guard strips up to 4 Guard from the attacker."},
	"steadfast": {"id": "steadfast", "label": "Steadfast", "class": "bulwark", "icon": "enchant-steadfast",
		"description": "Once per loop, heroes who actually gain Guard from this tile resist half of enemy pushes and pulls for 4 beats. Their own movement is unaffected."},
	"last_plate": {"id": "last_plate", "label": "Last Plate", "class": "bulwark", "icon": "enchant-last-plate",
		"description": "Once per loop, heroes who actually gain Guard from this tile are warded for 4 beats. If an enemy hit breaks their Guard, restore up to 3 HP after they survive the hit."},
	"ferric_shards": {"id": "ferric_shards", "label": "Ferric Shards", "class": "breaker", "icon": "enchant-ferric-shards",
		"description": "Once per loop, stripping the main target's Guard scatters that many shards, up to 4 damage, into one other foe within 120 units that is closer to you."},
	"split_fault": {"id": "split_fault", "label": "Split Fault", "class": "breaker", "icon": "enchant-split-fault",
		"description": "Once per loop, the main hit cracks a line toward the nearest other foe within 160 units. Deal 4 damage to up to 2 other enemies along that line."},
	"clearing_wake": {"id": "clearing_wake", "label": "Clearing Wake", "class": "lancer", "icon": "enchant-clearing-wake",
		"description": "Once per loop, a charge that travels at least 60 units sweeps up to 2 other foes beside its actual path sideways by up to 45 units."},
	"rallypoint": {"id": "rallypoint", "label": "Rallypoint", "class": "lancer", "icon": "enchant-rallypoint",
		"description": "Once per loop, a charging hit marks its foe for 4 beats. Another hero's next main hit on it restores up to 4 HP to the charger. When alone, a later main hit can release it."},
	"parting_edge": {"id": "parting_edge", "label": "Parting Edge", "class": "duelist", "icon": "enchant-parting-edge",
		"description": "Once per loop, a main hit that kills sends its excess damage after defenses, up to 6, into one other foe within 140 units. Extra cuts cannot trigger this."},
	"closing_cut": {"id": "closing_cut", "label": "Closing Cut", "class": "duelist", "icon": "enchant-closing-cut",
		"description": "Once per loop, if this melee attack has no target in reach, dash up to 80 units to bring its selected foe into reach before striking. The approach needs a clear path."},
	"rearward_round": {"id": "rearward_round", "label": "Rearward Round", "class": "starshot", "icon": "enchant-rearward-round",
		"description": "Once per loop, the main ranged hit also fires a 5-damage round at one other foe within 200 units behind the shooter."},
	"threading": {"id": "threading", "label": "Threading", "class": "starshot", "icon": "enchant-threading",
		"description": "Once per loop, the main ranged hit deals 4 damage to up to 2 other enemy bodies crossed between its origin and its target."},
}
const TARGETS := ["nearest", "farthest", "lowest_hp", "highest_hp"]
const GUARD_ENCHANTMENTS := ["ringing_plate", "steadfast", "last_plate"]
const LEGACY_RANGED := ["pull", "gravity_hook", "hook_bash", "graviton", "event_horizon", "meteor_seal",
	"ward_step", "mirror_step", "prism_stride", "sanctuary_gate"]


static func info(id: String) -> Dictionary:
	return ENCHANTMENTS.get(id, {})


static func is_eligible(id: String, spec: Dictionary, tile_id := "") -> bool:
	if spec.is_empty() or id not in IDS:
		return false
	if id in GUARD_ENCHANTMENTS:
		return TileTraits.grants_guard(spec, tile_id)
	var enemy_target := false
	for rule: String in spec.get("targets", []):
		enemy_target = enemy_target or rule in TARGETS
	if int(spec.get("damage", 0)) <= 0 or not enemy_target:
		return false
	var ranged: bool = bool(spec.get("ranged", false)) or spec.get("family") == "shot" or tile_id in LEGACY_RANGED
	var charge: bool = bool(spec.get("charge", false)) or spec.get("family") == "charge" or tile_id == "bulwark_charge"
	match id:
		"oathseal": return true
		"ferric_shards": return int(spec.get("guard_break", 0)) > 0
		"split_fault": return not ranged and int(spec.get("width", 1)) >= 3 \
			and not spec.has("radius") and not spec.has("splash")
		"clearing_wake", "rallypoint": return charge
		"parting_edge": return not ranged
		"closing_cut": return not ranged and not charge \
			and spec.get("family") != "blink" and not spec.get("blink_strike", false) \
			and not spec.has("blink_on_hit_retreat")
		"rearward_round", "threading": return ranged
	return false


static func begin_activation(sim, _actor: Dictionary, _tile_id: String) -> void:
	sim._activation["martial_enchant_context"] = {"guard_armed": false, "charge_event": {}}


static func prepare_cast(sim, actor: Dictionary, tile_id: String, rule: String, reach: float) -> void:
	if not _selected(sim, actor, tile_id, "closing_cut") or not _ready(sim, actor, "closing_cut") \
			or actor.has("afterimage") or not sim._select(actor, rule, reach).is_empty():
		return
	var target: Dictionary = sim._select(actor, rule, reach + 80.0)
	if target.is_empty():
		return
	var origin: Vector2 = actor.pos
	var distance: float = origin.distance_to(target.pos)
	var desired: Vector2 = sim._bounded(origin.move_toward(target.pos, minf(80.0, distance - reach + 0.5)), actor.radius)
	var landing: Vector2 = sim._slide_landing(actor, desired)
	if landing.distance_to(target.pos) > reach or landing.distance_to(origin) < 1.0 \
			or landing.distance_to(origin) > 80.001 or not sim._free_position(landing, actor):
		return
	_spend(sim, actor, "closing_cut")
	var source := _source(sim, actor, tile_id)
	actor.pos = landing
	actor.prev_pos = landing
	actor.velocity = Vector2.ZERO
	actor.impulse = Vector2.ZERO
	actor["last_dash_tick"] = sim.tick
	var details := _metadata(sim, source, "closing_cut")
	details["route"] = PackedVector2Array([origin, landing])
	sim._emit("charge", "Closing Cut closes the distance.", actor, target, tile_id,
		roundi(origin.distance_to(landing)), origin, landing, details)
	_cue(sim, "closing_cut", source, target, roundi(origin.distance_to(landing)), origin,
		PackedVector2Array([origin, landing]))


static func before_damage(sim, actor: Dictionary, target: Dictionary, tile_id: String, amount: int,
		_primary: bool, _source_details: Dictionary) -> int:
	if _primary:
		var context: Dictionary = sim._activation.get("martial_enchant_context", {})
		context["primary_origin"] = sim._attack_origin(actor)
		context["primary_impact"] = target.pos
	if amount <= 0 or actor.get("side") != "enemy" or target.get("side") != "hero" \
			or target.get("hp", 0) <= 0:
		return amount
	var seals: Dictionary = actor.get("martial_oathseals", {})
	for key: String in seals.keys():
		var source: Dictionary = seals[key]
		seals.erase(key)
		if not _live_owner(sim, source):
			continue
		source["trigger_actor"] = actor.id
		source["trigger_tile"] = tile_id
		var actual := _guard(sim, source, target, 4, "oathseal")
		_cue(sim, "oathseal", source, target, actual, actor.pos)
	return amount


static func on_primary_hit(sim, actor: Dictionary, target: Dictionary, tile_id: String,
		dealt: int, _blocked: int, hp_before: int, unblocked_amount: int) -> void:
	if not _primary(sim, actor, target, tile_id):
		return
	_release_rallypoints(sim, actor, target)
	var id := str(sim._activation.get("enchantment", ""))
	if not _selected(sim, actor, tile_id, id) or not _ready(sim, actor, id):
		return
	var source := _source(sim, actor, tile_id)
	var context: Dictionary = sim._activation.get("martial_enchant_context", {})
	var origin: Vector2 = context.get("primary_origin", sim._attack_origin(actor))
	var impact: Vector2 = context.get("primary_impact", target.pos)
	match id:
		"oathseal":
			if target.hp > 0:
				_spend(sim, actor, id)
				source.until = sim.tick + 3 * sim.TICKS_PER_BEAT
				target.get_or_add("martial_oathseals", {})[source.key] = source
				_cue(sim, id, source, target, 1, origin, PackedVector2Array(), true)
		"rallypoint":
			if target.hp > 0:
				_spend(sim, actor, id)
				source.until = sim.tick + 4 * sim.TICKS_PER_BEAT
				target.get_or_add("martial_rallypoints", {})[source.key] = source
				_cue(sim, id, source, target, 1, origin, PackedVector2Array(), true)
		"split_fault":
			var others := _others(sim, actor, target, 160.0)
			if not others.is_empty():
				var contacts := _line_foes(sim, actor, target, impact, others[0].pos, 18.0, true)
				_release_hits(sim, actor, source, id, contacts, 4, impact)
		"parting_edge":
			var excess := mini(6, maxi(0, unblocked_amount - hp_before))
			if dealt > 0 and target.hp <= 0 and excess > 0:
				var others := _others(sim, actor, target, 140.0)
				if not others.is_empty():
					_release_hits(sim, actor, source, id, [others[0]], excess, target.pos)
		"rearward_round":
			var direction: Vector2 = origin.direction_to(impact)
			if direction.is_zero_approx():
				return
			var others: Array = sim.units.filter(func(foe: Dictionary):
				return foe.side != actor.side and foe.hp > 0 and foe.id != target.id \
					and foe.pos.distance_to(origin) <= 200.0 and (foe.pos - origin).dot(direction) < 0.0)
			_sort_near(others, origin)
			if not others.is_empty():
				_release_hits(sim, actor, source, id, [others[0]], 5, origin)
		"threading":
			var contacts := _line_foes(sim, actor, target, origin, impact, 12.0)
			_release_hits(sim, actor, source, id, contacts, 4, origin)


static func on_event(sim, event: Dictionary, actor: Dictionary, target: Dictionary) -> void:
	if event.has("class_enchantment"):
		return
	if event.kind == "hit" and actor.get("side") == "enemy" and target.get("side") == "hero" \
			and int(event.get("blocked", 0)) > 0:
		_release_plates(sim, actor, target, str(event.get("tile", "")))
	var tile_id := str(event.get("source_tile", event.get("tile", "")))
	if not _activation_owner(sim, actor, tile_id) or not sim.TILES.has(tile_id) \
			or int(event.get("six_origin_order", sim._activation.order)) != int(sim._activation.order):
		return
	var id := str(sim._activation.get("enchantment", ""))
	if not _selected(sim, actor, tile_id, id):
		return
	var context: Dictionary = sim._activation.get("martial_enchant_context", {})
	if event.kind == "charge" and id == "clearing_wake":
		context["charge_event"] = event
	if event.kind == "guard" and int(event.amount) > 0 and target.get("side") == "hero" \
			and target.get("hp", 0) > 0 and id in GUARD_ENCHANTMENTS:
		if not _ready(sim, actor, id) and not bool(context.get("guard_armed", false)):
			return
		if not bool(context.get("guard_armed", false)):
			_spend(sim, actor, id)
			context["guard_armed"] = true
		var source := _source(sim, actor, tile_id, 4)
		var marks: Dictionary = target.get_or_add("martial_" + id, {})
		if marks.has(source.key) and int(marks[source.key].order) == int(source.order):
			return
		marks[source.key] = source
		_cue(sim, id, source, target, int(event.amount), actor.pos, PackedVector2Array(), true)
	if event.kind == "guard_break" and id == "ferric_shards" and int(event.amount) > 0 \
			and target.get("id") == sim._activation.get("target") and _ready(sim, actor, id):
		var origin: Vector2 = sim._attack_origin(actor)
		var others := _others(sim, actor, target, 120.0).filter(func(foe: Dictionary):
			return foe.pos.distance_squared_to(origin) < target.pos.distance_squared_to(origin))
		if not others.is_empty():
			_release_hits(sim, actor, _source(sim, actor, tile_id), id, [others[0]], mini(4, int(event.amount)), target.pos)


static func finish_activation(sim, actor: Dictionary, tile_id: String) -> void:
	if not _selected(sim, actor, tile_id, "clearing_wake") or not _ready(sim, actor, "clearing_wake") \
			or sim._activation.get("status") != "landed":
		return
	var event: Dictionary = sim._activation.get("martial_enchant_context", {}).get("charge_event", {})
	var route := PackedVector2Array(event.get("route", []))
	if route.size() < 2 or not route[-1].is_equal_approx(event.get("to", Vector2.INF)):
		return
	var length := 0.0
	for index in range(route.size()):
		if not route[index].is_finite() or not sim._bounded(route[index], actor.radius).is_equal_approx(route[index]):
			return
		if index > 0:
			length += route[index - 1].distance_to(route[index])
	if length < 60.0:
		return
	var primary_id := str(sim._activation.get("target", ""))
	var candidates: Array = sim.units.filter(func(foe: Dictionary):
		return foe.side != actor.side and foe.hp > 0 and foe.id != primary_id \
			and _closest_route_point(foe.pos, route).distance_to(foe.pos) <= 45.0 + float(foe.radius))
	_sort_near(candidates, route[0])
	var source := _source(sim, actor, tile_id)
	var total := 0.0
	var moved := 0
	for foe: Dictionary in candidates:
		var start: Vector2 = foe.pos
		var nearest := _closest_route_point(start, route)
		var direction := nearest.direction_to(start)
		if direction.is_zero_approx():
			var forward: Vector2 = route[0].direction_to(route[-1])
			direction = Vector2(-forward.y, forward.x)
		var resistance := clampf(float(foe.get("attack", {}).get("displacement", 1.0)), 0.0, 1.0)
		if resistance <= 0.0:
			continue
		var landing: Vector2 = sim._slide_landing(foe, sim._bounded(start + direction * 45.0 * resistance, foe.radius))
		var distance := start.distance_to(landing)
		if distance < 1.0:
			continue
		if moved == 0:
			_spend(sim, actor, "clearing_wake")
		var preserved: Dictionary = foe.get("collision_push", {}).duplicate()
		var force := sqrt(2.0 * sim.IMPULSE_DECAY * distance) / resistance
		sim._displace("push", actor, foe, tile_id, direction, force, landing, _metadata(sim, source, "clearing_wake"))
		if not preserved.is_empty():
			foe["collision_push"] = preserved
		total += start.distance_to(foe.pos)
		moved += 1
		if moved >= 2:
			break
	if moved > 0:
		_cue(sim, "clearing_wake", source, actor, roundi(total), route[0], route)


static func forced_motion_scale(sim, actor: Dictionary, target: Dictionary) -> float:
	if actor.get("side") != "enemy" or target.get("side") != "hero" or target.get("hp", 0) <= 0:
		return 1.0
	var marks: Dictionary = target.get("martial_steadfast", {})
	var warded := false
	for key: String in marks.keys():
		if not _live_owner(sim, marks[key]):
			marks.erase(key)
		else:
			warded = true
	return 0.5 if warded else 1.0


static func _release_plates(sim, attacker: Dictionary, recipient: Dictionary, trigger_tile: String) -> void:
	for id: String in ["ringing_plate", "last_plate"]:
		var marks: Dictionary = recipient.get("martial_" + id, {})
		for key: String in marks.keys():
			var source: Dictionary = marks[key]
			if not _live_owner(sim, source):
				marks.erase(key)
				continue
			if id == "last_plate" and (int(recipient.guard) != 0 or recipient.hp <= 0):
				continue
			marks.erase(key)
			source["trigger_actor"] = attacker.id
			source["trigger_tile"] = trigger_tile
			if id == "ringing_plate":
				var actual := mini(4, maxi(0, int(attacker.guard)))
				if actual > 0 and attacker.hp > 0:
					attacker.guard -= actual
					var owner: Dictionary = sim._find_unit(str(source.owner))
					sim._emit("guard_break", "Ringing Plate strips %d Guard." % actual, owner, attacker,
						str(source.tile), actual, Vector2.INF, Vector2.INF, _metadata(sim, source, id))
				_cue(sim, id, source, attacker, actual, recipient.pos)
			else:
				var actual := _heal(sim, source, recipient, 3, id)
				_cue(sim, id, source, recipient, actual, attacker.pos)


static func _release_rallypoints(sim, triggering: Dictionary, target: Dictionary) -> void:
	var marks: Dictionary = target.get("martial_rallypoints", {})
	for key: String in marks.keys():
		var source: Dictionary = marks[key]
		if not _live_owner(sim, source):
			marks.erase(key)
			continue
		if int(source.order) == int(sim._activation.get("order", -1)):
			continue
		var owner: Dictionary = sim._find_unit(str(source.owner))
		if owner.id == triggering.id:
			var living: Array = sim.units.filter(func(ally: Dictionary): return ally.side == "hero" and ally.hp > 0)
			if living.size() != 1:
				continue
		marks.erase(key)
		var actual := _heal(sim, source, owner, 4, "rallypoint")
		_cue(sim, "rallypoint", source, owner, actual, target.pos)


static func _release_hits(sim, actor: Dictionary, source: Dictionary, id: String,
		contacts: Array, amount: int, origin: Vector2) -> void:
	if contacts.is_empty() or amount <= 0:
		return
	_spend(sim, actor, id)
	var total := 0
	var points: Array = []
	for foe: Dictionary in contacts.slice(0, 2):
		total += _fixed(sim, source, foe, amount, id, origin)
		points.append(foe.pos)
	_cue(sim, id, source, contacts[0], total, origin, PackedVector2Array(), false, points)


static func _line_foes(sim, actor: Dictionary, primary: Dictionary, origin: Vector2,
		end: Vector2, half_width: float, include_end := false) -> Array:
	var vector := end - origin
	var length := vector.length()
	if length < 1.0 or not vector.is_finite():
		return []
	var direction := vector / length
	var result: Array = sim.units.filter(func(foe: Dictionary):
		if foe.side == actor.side or foe.hp <= 0 or foe.id == primary.id:
			return false
		var offset: Vector2 = foe.pos - origin
		var projection := offset.dot(direction)
		return projection > 0.0 and (projection <= length if include_end else projection < length) \
			and absf(offset.cross(direction)) <= half_width + float(foe.radius))
	_sort_near(result, origin)
	return result.slice(0, 2)


static func _closest_route_point(point: Vector2, route: PackedVector2Array) -> Vector2:
	var closest: Vector2 = route[0]
	for index in range(1, route.size()):
		var candidate := Geometry2D.get_closest_point_to_segment(point, route[index - 1], route[index])
		if candidate.distance_squared_to(point) < closest.distance_squared_to(point):
			closest = candidate
	return closest


static func _others(sim, actor: Dictionary, primary: Dictionary, radius: float) -> Array:
	var result: Array = sim.units.filter(func(foe: Dictionary):
		return foe.side != actor.side and foe.hp > 0 and foe.id != primary.id and foe.pos.distance_to(primary.pos) <= radius)
	_sort_near(result, primary.pos)
	return result


static func _sort_near(candidates: Array, point: Vector2) -> void:
	candidates.sort_custom(func(a: Dictionary, b: Dictionary):
		var ad: float = a.pos.distance_squared_to(point)
		var bd: float = b.pos.distance_squared_to(point)
		return a.id < b.id if is_equal_approx(ad, bd) else ad < bd)


static func _activation_owner(sim, actor: Dictionary, tile_id: String) -> bool:
	return actor.get("side") == "hero" and actor.get("hp", 0) > 0 \
		and sim._activation.get("actor") == actor.get("id") and sim._activation.get("tile") == tile_id


static func _primary(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> bool:
	return _activation_owner(sim, actor, tile_id) and target.get("side") == "enemy" \
		and sim._activation.get("target") == target.get("id")


static func _selected(sim, actor: Dictionary, tile_id: String, id: String) -> bool:
	return id in IDS and _activation_owner(sim, actor, tile_id) \
		and sim._activation.get("enchantment", "") == id and is_eligible(id, sim.TILES.get(tile_id, {}), tile_id)


static func _placement(sim, actor: Dictionary, id: String) -> String:
	return "%s:%d:%d:%s" % [actor.id, int(sim._activation.get("lane", actor.get("lane", -1))),
		int(sim._activation.get("start", -1)), id]


static func _ready(sim, actor: Dictionary, id: String) -> bool:
	return int(actor.get("martial_enchant_spent", {}).get(_placement(sim, actor, id), -1)) != sim._loop_index()


static func _spend(sim, actor: Dictionary, id: String) -> void:
	actor.get_or_add("martial_enchant_spent", {})[_placement(sim, actor, id)] = sim._loop_index()


static func _source(sim, actor: Dictionary, tile_id: String, beats := 0) -> Dictionary:
	var id := str(sim._activation.get("enchantment", ""))
	return {"owner": actor.id, "tile": tile_id, "order": int(sim._activation.get("order", -1)),
		"activation": sim._activation, "key": _placement(sim, actor, id),
		"until": sim.tick + beats * sim.TICKS_PER_BEAT}


static func _live_owner(sim, source: Dictionary) -> bool:
	return not source.is_empty() and int(source.get("until", -1)) >= sim.tick \
		and sim._find_unit(str(source.get("owner", ""))).get("hp", 0) > 0


static func _metadata(sim, source: Dictionary, id: String) -> Dictionary:
	return {"class_enchantment": id, "enchantment": id, "source_tile": source.tile,
		"six_origin_order": int(source.order), "trigger_actor": source.get("trigger_actor", sim._activation.get("actor", "")),
		"trigger_tile": source.get("trigger_tile", sim._activation.get("tile", ""))}


static func _fixed(sim, source: Dictionary, target: Dictionary, amount: int, id: String, origin: Vector2) -> int:
	var owner: Dictionary = sim._find_unit(str(source.owner))
	if amount <= 0 or owner.get("hp", 0) <= 0 or target.get("hp", 0) <= 0:
		return 0
	var before := int(target.hp)
	var details := _metadata(sim, source, id)
	details["strike_origin"] = origin
	sim._damage(owner, target, amount, str(source.tile), str(ENCHANTMENTS[id].label), details)
	var actual := before - int(target.hp)
	_credit(sim, source, actual, "damage")
	return actual


static func _guard(sim, source: Dictionary, target: Dictionary, amount: int, id: String) -> int:
	var owner: Dictionary = sim._find_unit(str(source.owner))
	if owner.get("hp", 0) <= 0 or target.get("hp", 0) <= 0:
		return 0
	var actual := mini(amount, maxi(0, sim.MAX_GUARD - int(target.guard)))
	if actual > 0:
		target.guard += actual
		sim._emit("guard", "%s gives %d Guard." % [ENCHANTMENTS[id].label, actual], owner, target,
			str(source.tile), actual, Vector2.INF, Vector2.INF, _metadata(sim, source, id))
		_credit(sim, source, actual, "guard")
	return actual


static func _heal(sim, source: Dictionary, target: Dictionary, amount: int, id: String) -> int:
	var owner: Dictionary = sim._find_unit(str(source.owner))
	if owner.get("hp", 0) <= 0 or target.get("hp", 0) <= 0:
		return 0
	var actual := mini(amount, maxi(0, int(target.max_hp) - int(target.hp)))
	if actual > 0:
		target.hp += actual
		sim._emit("heal", "%s restores %d HP." % [ENCHANTMENTS[id].label, actual], owner, target,
			str(source.tile), actual, Vector2.INF, Vector2.INF, _metadata(sim, source, id))
	return actual


static func _credit(sim, source: Dictionary, actual: int, field: String) -> void:
	var activation: Dictionary = source.get("activation", {})
	if actual > 0 and not activation.is_empty() and int(source.order) != int(sim._activation.get("order", -1)):
		activation[field] = int(activation.get(field, 0)) + actual
		activation.reason = sim._activation_result(activation)


static func _cue(sim, id: String, source: Dictionary, target: Dictionary, amount: int, origin: Vector2,
		path := PackedVector2Array(), ready := false, contacts: Array = []) -> void:
	var owner: Dictionary = sim._find_unit(str(source.owner))
	var details := _metadata(sim, source, id)
	details.merge({"enchantment_effect": id + ("_ready" if ready else ""), "enchantment_path": path,
		"contact_points": contacts if not contacts.is_empty() else [target.pos]})
	sim._emit("class_enchantment", str(ENCHANTMENTS[id].label), owner, target, str(source.tile), amount,
		origin, target.pos, details)
