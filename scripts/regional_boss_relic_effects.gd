extends RefCounted

const Catalog = preload("res://scripts/regional_boss_relics.gd")
const TileTraits = preload("res://scripts/enchantment_tile_traits.gd")
const FLYWHEEL := "overrun_flywheel"
const WRECK := "wreckseed_dynamo"
const GANTRY := "counterweight_gantry"
const ORRERY := "prism_orrery"
const FORK := "refraction_fork"
const CASKET := "mercury_casket"
const STANDARD := "processional_standard"
const SCEPTRE := "threefold_sceptre"
const PASSAGE := "crown_of_safe_passage"
const ANCHOR := "keelstone_anchor"
const CONCH := "parting_conch"
const OAR := "ferrymans_oar"


static func begin_activation(sim, actor: Dictionary, _tile_id: String) -> void:
	sim._activation["regional_context"] = {"event_start": sim.trace.size(), "origin": actor.pos,
		"impact": actor.pos, "primary": false, "primary_target": "", "guard_recipients": [],
		"native_kill": false, "native_index": 0, "native_kind": ""}


static func prepare_primary(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	if not _current(sim, actor, tile_id) or target.get("side") != "enemy":
		return
	var context: Dictionary = sim._activation.get("regional_context", {})
	if not context.get("primary", false):
		context.merge({"primary": true, "primary_target": target.id,
			"origin": sim._attack_origin(actor), "impact": target.pos,
			"reach": float(sim._activation.get("regional_reach", sim.TILES[tile_id].range))}, true)


static func on_damage(sim, actor: Dictionary, target: Dictionary, tile_id: String, dealt: int,
		primary: bool, details: Dictionary) -> void:
	if _supplemental(details) or not _current(sim, actor, tile_id) or target.get("side") != "enemy":
		return
	var context: Dictionary = sim._activation.get("regional_context", {})
	if target.id != sim._activation.get("target"):
		return
	var native_defeat := bool(details.get("native_target_defeated", dealt > 0 and target.hp <= 0))
	var native_cut := primary or bool(details.get("slash_followup", false)) or bool(details.get("volley_followup", false))
	if native_cut and dealt > 0 and native_defeat:
		context["native_kill"] = true
		context["native_index"] = int(details.get("cut_index", details.get("volley_index", 1)))
		context["native_kind"] = "slash" if int(sim.TILES[tile_id].get("slash_hits", 1)) > 1 else "volley"
	if not primary or dealt + int(details.get("blocked", 0)) <= 0:
		return
	context["landed_primary"] = true
	_release_wreck(sim, actor, tile_id)
	_release_crown(sim, actor, target, tile_id)
	_release_mooring(sim, actor, target, tile_id)
	if native_defeat and dealt > 0 and _party_ready(sim, WRECK):
		var state: Dictionary = sim._regional_relic_state.get("wreck", {})
		if not _live(sim, state):
			state = _source(sim, actor, tile_id, 6)
			state["point"] = context.get("impact", target.pos)
			sim._regional_relic_state["wreck"] = state
			_spend_party(sim, WRECK)
			_cue(sim, WRECK, state, target, 1, "wreckseed_ready", state.point)
	if _ranged(sim, tile_id) and _hero_ready(sim, actor, ORRERY):
		_orrery(sim, actor, target, tile_id, context)
	if not _ranged(sim, tile_id) and _hero_ready(sim, actor, FORK) and target.hp > 0:
		context["fork"] = true
	if _ranged(sim, tile_id) and _party_ready(sim, CONCH):
		context["conch"] = true
	var escort: Dictionary = actor.get("regional_escort", {})
	if _live(sim, escort) and int(escort.get("order", -1)) != int(sim._activation.order):
		context["escort"] = escort
	_arm_crown(sim, actor, target, tile_id)


static func on_event(sim, event: Dictionary, actor: Dictionary, target: Dictionary) -> void:
	# Mercury records the real provider even when Guard came from a passive or
	# enchantment. A missing source activation remains unknown rather than being
	# attributed to whichever tile happens to be active now.
	if event.kind == "guard" and int(event.get("amount", 0)) > 0 and target.get("side") == "hero":
		target["regional_guard_provider"] = _guard_provider(sim, actor, event)
	if event.has("regional_boss_relic"):
		return
	if event.kind == "hit" and actor.get("side") == "enemy" and target.get("side") == "hero" \
			and int(event.get("blocked", 0)) > 0 and int(target.get("guard", 0)) == 0 and _party_ready(sim, CASKET):
		var old: Dictionary = sim._regional_relic_state.get("casket", {})
		if not _live(sim, old):
			var state: Dictionary = target.get("regional_guard_provider", {}).duplicate()
			state.merge({"point": target.pos, "until": sim.tick + 4 * sim.TICKS_PER_BEAT,
				"armed_tick": sim.tick, "broken_hero": target.id}, true)
			sim._regional_relic_state["casket"] = state
			_spend_party(sim, CASKET)
			_cue(sim, CASKET, state, target, 1, "mercury_ready", target.pos,
				{"trigger_actor": actor.id, "trigger_tile": str(event.tile)})
	if event.kind == "defeat_unit" and target.get("side") == "hero" and _party_has(sim, OAR) \
			and not sim._regional_relic_state.get("oar_spent", false) \
			and str(sim._regional_relic_state.get("fallen", "")).is_empty() and not _heroes(sim).is_empty():
		sim._regional_relic_state["fallen"] = target.id
		var waiting := {"owner": target.id, "tile": "", "order": -1, "activation": {}, "until": -1}
		_cue(sim, OAR, waiting, target, 1, "ferryman_ready", target.pos,
			{"trigger_actor": actor.id, "trigger_tile": str(event.tile)})
	if event.kind in ["push", "pull"]:
		_capture_displacement(sim, event, actor, target)
	if _supplemental(event):
		return
	var tile_id := str(event.get("source_tile", event.get("tile", "")))
	if not _current(sim, actor, tile_id) or int(event.get("six_origin_order", sim._activation.order)) != int(sim._activation.order):
		return
	if event.kind == "guard" and target.get("side") == "hero" and actor.id != target.id \
			and target.hp > 0 and int(event.amount) > 0 and TileTraits.grants_guard(sim.TILES[tile_id], tile_id):
		var context: Dictionary = sim._activation.get("regional_context", {})
		var recipients: Array = context.get_or_add("guard_recipients", [])
		if target.id not in recipients:
			recipients.append(target.id)
		if _party_ready(sim, PASSAGE):
			var source := _source(sim, actor, tile_id, 4)
			target["regional_escort"] = source
			_spend_party(sim, PASSAGE)
			_cue(sim, PASSAGE, source, target, 1, "safe_passage_ready", actor.pos)


static func on_motion(sim, unit: Dictionary, from: Vector2, to: Vector2, impulse: Vector2) -> void:
	if unit.get("hp", 0) <= 0 or from.is_equal_approx(to):
		return
	if unit.side == "hero" and _has(sim, unit, GANTRY):
		var movement: Dictionary = unit.get("regional_gantry_motion", {})
		if _live(sim, movement) and not impulse.is_zero_approx():
			movement.distance = float(movement.get("distance", 0.0)) + _forced_step(sim, movement, from, to, impulse)
			if float(movement.distance) >= 35.0 and _hero_ready(sim, unit, GANTRY):
				_ready_return(sim, unit, movement)
	if unit.side != "enemy":
		return
	_cross_standard(sim, unit, from, to)
	var shove: Dictionary = unit.get("regional_wall_motion", {})
	if _live(sim, shove) and not impulse.is_zero_approx() and _at_wall(sim, unit, to) \
			and _forced_step(sim, shove, from, to, impulse) > 0.001 and _party_ready(sim, ANCHOR):
		var previous: Dictionary = sim._regional_relic_state.get("mooring", {})
		if not _live(sim, previous):
			var source: Dictionary = shove.duplicate()
			source.merge({"point": to, "until": sim.tick + 5 * sim.TICKS_PER_BEAT, "armed_tick": sim.tick}, true)
			sim._regional_relic_state["mooring"] = source
			_spend_party(sim, ANCHOR)
			_cue(sim, ANCHOR, source, unit, 1, "mooring_ready", to,
				{"trigger_actor": source.owner, "trigger_tile": source.tile, "trigger_target": unit.id})


static func finish_activation(sim, actor: Dictionary, tile_id: String) -> void:
	if not _current(sim, actor, tile_id) or sim._activation.get("status") != "landed":
		return
	var context: Dictionary = sim._activation.get("regional_context", {})
	if bool(context.get("native_kill", false)) and _hero_ready(sim, actor, FLYWHEEL):
		_overrun(sim, actor, tile_id, context)
	if bool(context.get("fork", false)):
		_refraction(sim, actor, tile_id, context)
	if bool(context.get("conch", false)):
		_part_pair(sim, actor, tile_id, context)
	if bool(context.get("landed_primary", false)):
		_release_return(sim, actor, tile_id)
		_release_escort(sim, actor, tile_id, context)
	_arm_standard(sim, actor, tile_id, context)
	if int(sim.TILES[tile_id].damage) == 0:
		_revive(sim, actor, tile_id)
		_release_casket(sim, actor, tile_id)


static func _overrun(sim, actor: Dictionary, tile_id: String, context: Dictionary) -> void:
	var spec: Dictionary = sim.TILES[tile_id]
	var slash := str(context.get("native_kind", "")) == "slash"
	var total := int(spec.get("slash_hits" if slash else "volley_hits", 1))
	var amount := int(spec.get("slash_damage" if slash else "volley_damage", 0))
	var unused := mini(2, total - int(context.get("native_index", total)))
	if unused <= 0 or amount <= 0:
		return
	var origin: Vector2 = context.get("origin", actor.pos)
	var candidates: Array = _foes(sim, actor, origin, float(context.get("reach", spec.range)))
	candidates = candidates.filter(func(foe: Dictionary): return foe.id != context.get("primary_target", ""))
	if candidates.is_empty():
		return
	_spend_hero(sim, actor, FLYWHEEL)
	var source := _source(sim, actor, tile_id)
	var target: Dictionary = candidates[0]
	var actual := 0
	var pieces := 0
	for index in range(unused):
		if target.hp <= 0:
			break
		actual += _fixed(sim, source, target, amount, FLYWHEEL, origin,
			{"overrun_index": index + 1, "overrun_kind": "slash" if slash else "volley"})
		pieces += 1
	_cue(sim, FLYWHEEL, source, target, actual, "overrun", origin, {"pieces": pieces})


static func _release_wreck(sim, actor: Dictionary, tile_id: String) -> void:
	var state: Dictionary = sim._regional_relic_state.get("wreck", {})
	if not _live(sim, state) or int(state.order) == int(sim._activation.order) or actor.pos.distance_to(state.point) > 150.0:
		return
	sim._regional_relic_state.erase("wreck")
	var actual := 0
	var contacts: Array = []
	for foe: Dictionary in _foes(sim, actor, state.point, 90.0).slice(0, 3):
		actual += _fixed(sim, state, foe, 5, WRECK, state.point)
		contacts.append(foe.pos)
	_cue(sim, WRECK, state, actor, actual, "wreckseed", state.point, {"contact_points": contacts})


static func _orrery(sim, actor: Dictionary, primary: Dictionary, tile_id: String, context: Dictionary) -> void:
	var impact: Vector2 = context.get("impact", primary.pos)
	var direction: Vector2 = Vector2(context.get("origin", actor.pos)).direction_to(impact)
	if direction.is_zero_approx():
		return
	var normal := direction.orthogonal()
	var hits: Array = []
	for side in [1.0, -1.0]:
		var ray: Vector2 = normal * float(side)
		var found: Array = _foes(sim, actor, impact, 165.0).filter(func(foe: Dictionary):
			var offset: Vector2 = foe.pos - impact
			return foe.id != primary.id and offset.dot(ray) > 0.0 and offset.dot(ray) <= 160.0 \
				and absf(offset.cross(ray)) <= 35.0)
		found.sort_custom(func(a: Dictionary, b: Dictionary):
			var ad: float = (Vector2(a.pos) - impact).dot(ray)
			var bd: float = (Vector2(b.pos) - impact).dot(ray)
			return a.id < b.id if is_equal_approx(ad, bd) else ad < bd)
		if not found.is_empty() and found[0] not in hits:
			hits.append(found[0])
	if hits.is_empty():
		return
	_spend_hero(sim, actor, ORRERY)
	var source := _source(sim, actor, tile_id)
	var amount := 0
	var points: Array = []
	for foe: Dictionary in hits:
		amount += _fixed(sim, source, foe, 5, ORRERY, impact)
		points.append(foe.pos)
	_cue(sim, ORRERY, source, hits[0], amount, "orrery", impact, {"contact_points": points})


static func _refraction(sim, actor: Dictionary, tile_id: String, context: Dictionary) -> void:
	var target: Dictionary = sim._find_unit(str(context.get("primary_target", "")))
	if target.get("hp", 0) <= 0:
		return
	var origin: Vector2 = target.pos
	var direction: Vector2 = Vector2(context.get("origin", actor.pos)).direction_to(context.get("impact", origin)).orthogonal()
	if direction.is_zero_approx():
		direction = Vector2.UP
	var best := origin
	for side in [1.0, -1.0]:
		var candidate := _shunt_landing(sim, target, direction * float(side), 55.0)
		if origin.distance_squared_to(candidate) > origin.distance_squared_to(best) + 0.001:
			best = candidate
	if origin.distance_to(best) < 1.0:
		return
	_spend_hero(sim, actor, FORK)
	var source := _source(sim, actor, tile_id)
	var actual := _shunt(sim, source, target, best, FORK, "push")
	_cue(sim, FORK, source, target, roundi(actual), "refraction", origin,
		{"route": PackedVector2Array([origin, target.pos])})


static func _release_casket(sim, actor: Dictionary, tile_id: String) -> void:
	var state: Dictionary = sim._regional_relic_state.get("casket", {})
	if not _live(sim, state) or sim.tick <= int(state.get("armed_tick", sim.tick)) or not _party_has(sim, CASKET):
		return
	sim._regional_relic_state.erase("casket")
	var source: Dictionary = state
	if not _source_exists(sim, source):
		source = _source(sim, actor, tile_id)
	var provider := {"guard_provider": state.get("owner", ""), "guard_relic": state.get("provider_tile", ""),
		"trigger_actor": actor.id, "trigger_tile": tile_id,
		"regional_key": state.get("regional_key", CASKET + ":" + str(state.get("owner", "")))}
	var living: Array = _heroes(sim).filter(func(ally: Dictionary):
		return ally.hp < ally.max_hp and ally.pos.distance_to(state.point) <= 120.0)
	living.sort_custom(_missing_first)
	var healed := 0
	var contact: Dictionary = actor
	if not living.is_empty():
		contact = living[0]
		healed = _heal(sim, source, contact, 5, CASKET, provider)
	var moved := 0.0
	var points: Array = []
	for foe: Dictionary in _foes(sim, actor, state.point, 90.0).slice(0, 3):
		var landing := _shunt_landing(sim, foe, Vector2(state.point).direction_to(foe.pos), 35.0)
		moved += _shunt(sim, source, foe, landing, CASKET, "push", provider)
		points.append(foe.pos)
	_cue(sim, CASKET, source, contact, healed, "mercury", state.point,
		provider.merged({"moved": moved, "contact_points": points}))


static func _arm_standard(sim, actor: Dictionary, tile_id: String, context: Dictionary) -> void:
	if not _party_ready(sim, STANDARD) or _live(sim, sim._regional_relic_state.get("standard", {})):
		return
	var candidates: Array = []
	for id: String in context.get("guard_recipients", []):
		var recipient: Dictionary = sim._find_unit(id)
		if recipient.get("hp", 0) > 0 and recipient.id != actor.id:
			candidates.append(recipient)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary):
		var ad: float = a.pos.distance_squared_to(actor.pos)
		var bd: float = b.pos.distance_squared_to(actor.pos)
		return a.id < b.id if is_equal_approx(ad, bd) else ad > bd)
	if candidates.is_empty() or actor.pos.distance_to(candidates[0].pos) < 1.0:
		return
	var source := _source(sim, actor, tile_id, 4)
	source.merge({"from": actor.pos, "to": candidates[0].pos, "recipient": candidates[0].id}, true)
	sim._regional_relic_state["standard"] = source
	_spend_party(sim, STANDARD)
	_cue(sim, STANDARD, source, candidates[0], 1, "standard_ready", actor.pos,
		{"route": PackedVector2Array([actor.pos, candidates[0].pos])})


static func _cross_standard(sim, enemy: Dictionary, from: Vector2, to: Vector2) -> void:
	var state: Dictionary = sim._regional_relic_state.get("standard", {})
	if not _live(sim, state) or not _source_exists(sim, state) or not _party_has(sim, STANDARD):
		return
	var crossing: Variant = Geometry2D.segment_intersects_segment(from, to, state.from, state.to)
	if not crossing is Vector2:
		var before := Geometry2D.get_closest_point_to_segment(from, state.from, state.to)
		var after := Geometry2D.get_closest_point_to_segment(to, state.from, state.to)
		var radius := float(enemy.radius) + 3.0
		if before.distance_to(from) <= radius or after.distance_to(to) > radius:
			return
		crossing = after
	sim._regional_relic_state.erase("standard")
	var actual := _fixed(sim, state, enemy, 6, STANDARD, crossing)
	for id: String in [str(state.owner), str(state.recipient)]:
		_guard(sim, state, sim._find_unit(id), 3, STANDARD)
	_cue(sim, STANDARD, state, enemy, actual, "standard", crossing,
		{"route": PackedVector2Array([state.from, state.to]), "trigger_actor": enemy.id, "trigger_tile": "movement"})


static func _arm_crown(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	if not _party_ready(sim, SCEPTRE) or _live(sim, sim._regional_relic_state.get("crown", {})):
		return
	var focus: Dictionary = sim._regional_relic_state.get("crown_focus", {})
	if not _live(sim, focus) or focus.get("target") != target.id:
		focus = {"target": target.id, "contributors": [], "until": sim.tick + 4 * sim.TICKS_PER_BEAT}
		sim._regional_relic_state["crown_focus"] = focus
	var identity: String = actor.id if _heroes(sim).size() > 1 else "%s:%s" % [actor.id, sim._activation.get("start", -1)]
	if identity not in focus.contributors:
		focus.contributors.append(identity)
	if focus.contributors.size() < 2:
		return
	var source := _source(sim, actor, tile_id, 4)
	source.merge({"target": target.id, "point": target.pos}, true)
	sim._regional_relic_state["crown"] = source
	sim._regional_relic_state.erase("crown_focus")
	_spend_party(sim, SCEPTRE)
	_cue(sim, SCEPTRE, source, target, 1, "sceptre_ready", target.pos)


static func _release_crown(sim, actor: Dictionary, target: Dictionary, _tile_id: String) -> void:
	var state: Dictionary = sim._regional_relic_state.get("crown", {})
	if not _live(sim, state) or not _source_exists(sim, state) or state.target == target.id \
			or int(state.order) == int(sim._activation.order):
		return
	sim._regional_relic_state.erase("crown")
	var marked: Dictionary = sim._find_unit(str(state.target))
	var center: Vector2 = marked.get("pos", state.point)
	var actual := 0
	var points: Array = []
	if marked.get("hp", 0) > 0:
		actual += _fixed(sim, state, marked, 6, SCEPTRE, center)
		points.append(marked.pos)
	var others: Array = _foes(sim, actor, center, 75.0).filter(func(foe: Dictionary): return foe.id != state.target)
	for foe: Dictionary in others.slice(0, 2):
		actual += _fixed(sim, state, foe, 6, SCEPTRE, center)
		points.append(foe.pos)
	_cue(sim, SCEPTRE, state, marked if not marked.is_empty() else actor, actual, "sceptre", center,
		{"contact_points": points})


static func _release_escort(sim, actor: Dictionary, tile_id: String, context: Dictionary) -> void:
	var state: Dictionary = context.get("escort", {})
	if not _live(sim, state):
		return
	actor.erase("regional_escort")
	var giver: Dictionary = sim._find_unit(str(state.owner))
	var foe: Dictionary = sim._find_unit(str(context.get("primary_target", "")))
	if giver.get("hp", 0) <= 0 or foe.is_empty():
		return
	var start: Vector2 = actor.pos
	var behind: Vector2 = giver.pos + Vector2(foe.pos).direction_to(giver.pos) * (float(giver.radius) + float(actor.radius) + 20.0)
	var desired: Vector2 = sim._bounded(start.move_toward(behind, 70.0), float(actor.radius))
	var landing := _hero_landing(sim, actor, desired)
	if landing.distance_squared_to(foe.pos) <= start.distance_squared_to(foe.pos) + 0.001:
		return
	var extra := {"trigger_actor": actor.id, "trigger_tile": tile_id}
	_move_hero(sim, state, actor, landing, PASSAGE, extra)


static func _release_return(sim, actor: Dictionary, tile_id: String) -> void:
	var ready: Dictionary = actor.get("regional_return", {})
	if not _live(sim, ready):
		return
	actor.erase("regional_return")
	var start: Vector2 = actor.pos
	var desired: Vector2 = sim._bounded(start.move_toward(ready.point, 70.0), float(actor.radius))
	var landing := _hero_landing(sim, actor, desired)
	if start.distance_to(landing) < 1.0:
		return
	var source := _source(sim, actor, tile_id)
	_move_hero(sim, source, actor, landing, GANTRY)
	var actual := 0
	var points: Array = []
	for foe: Dictionary in _foes(sim, actor, start, 180.0):
		var nearest := Geometry2D.get_closest_point_to_segment(foe.pos, start, landing)
		if nearest.distance_to(foe.pos) <= 20.0 + float(foe.radius):
			actual += _fixed(sim, source, foe, 4, GANTRY, start)
			points.append(foe.pos)
			if points.size() >= 2:
				break
	_cue(sim, GANTRY, source, actor, actual, "gantry", start,
		{"route": PackedVector2Array([start, landing]), "contact_points": points})


static func _capture_displacement(sim, event: Dictionary, actor: Dictionary, target: Dictionary) -> void:
	if int(event.get("amount", 0)) <= 0 or Vector2(event.from).is_equal_approx(event.to):
		return
	if actor.get("side") == "enemy" and target.get("side") == "hero" and _hero_ready(sim, target, GANTRY):
		target["regional_gantry_motion"] = {"point": event.from, "until": sim.tick + 4 * sim.TICKS_PER_BEAT,
			"distance": 0.0, "direction": Vector2(event.from).direction_to(event.to),
			"enemy": actor.id, "enemy_tile": str(event.tile)}
		if Vector2(target.pos).is_equal_approx(event.to) and Vector2(event.from).distance_to(event.to) >= 35.0:
			_ready_return(sim, target, target.regional_gantry_motion)
	if actor.get("side") != "hero" or target.get("side") != "enemy" or _supplemental(event) or not _party_ready(sim, ANCHOR):
		return
	var tile_id := str(event.get("source_tile", event.get("tile", "")))
	if not sim.TILES.has(tile_id):
		return
	var source := _source(sim, actor, tile_id, 5, event)
	source["direction"] = Vector2(event.from).direction_to(event.to)
	target["regional_wall_motion"] = source
	# Instant measured shunts can arm immediately; ordinary impulse predictions
	# cannot masquerade as actual contact with a wall.
	if Vector2(target.pos).is_equal_approx(event.to) and _at_wall(sim, target, target.pos):
		var previous: Dictionary = sim._regional_relic_state.get("mooring", {})
		if not _live(sim, previous):
			source.merge({"point": target.pos, "armed_tick": sim.tick}, true)
			sim._regional_relic_state["mooring"] = source
			_spend_party(sim, ANCHOR)
			_cue(sim, ANCHOR, source, target, 1, "mooring_ready", target.pos)


static func _ready_return(sim, hero: Dictionary, movement: Dictionary) -> void:
	var state := {"owner": hero.id, "tile": "", "order": -1, "activation": {},
		"point": movement.point, "until": sim.tick + 4 * sim.TICKS_PER_BEAT}
	hero["regional_return"] = state
	_spend_hero(sim, hero, GANTRY)
	hero.erase("regional_gantry_motion")
	_cue(sim, GANTRY, state, hero, 1, "gantry_ready", hero.pos,
		{"trigger_actor": movement.get("enemy", ""), "trigger_tile": movement.get("enemy_tile", "enemy_attack")})


static func _release_mooring(sim, actor: Dictionary, target: Dictionary, _tile_id: String) -> void:
	var state: Dictionary = sim._regional_relic_state.get("mooring", {})
	if not _live(sim, state) or not _source_exists(sim, state) or sim.tick <= int(state.get("armed_tick", sim.tick)) \
			or target.pos.distance_to(state.point) > 130.0:
		return
	var candidates: Array = _foes(sim, actor, state.point, 170.0).filter(func(foe: Dictionary): return foe.id != target.id)
	var total := 0.0
	var contacts: Array = []
	for foe: Dictionary in candidates.slice(0, 2):
		var start: Vector2 = foe.pos
		var landing := _shunt_landing(sim, foe, start.direction_to(state.point), 40.0)
		var distance := _shunt(sim, state, foe, landing, ANCHOR, "pull")
		if distance > 0.0:
			total += distance
			contacts.append(foe.pos)
	if total > 0.0:
		sim._regional_relic_state.erase("mooring")
		_cue(sim, ANCHOR, state, target, roundi(total), "mooring", state.point, {"contact_points": contacts})


static func _part_pair(sim, actor: Dictionary, tile_id: String, context: Dictionary) -> void:
	if not _party_ready(sim, CONCH):
		return
	var center: Vector2 = context.get("impact", actor.pos)
	var candidates: Array = _foes(sim, actor, center, 140.0).filter(func(foe: Dictionary):
		return foe.id != context.get("primary_target", ""))
	if candidates.size() < 2:
		return
	var first: Dictionary = candidates[0]
	var second: Dictionary = candidates[1]
	var direction: Vector2 = Vector2(second.pos).direction_to(first.pos)
	if direction.is_zero_approx():
		direction = Vector2.UP
	var source := _source(sim, actor, tile_id)
	var amount := 0.0
	for part: Array in [[first, direction], [second, -direction]]:
		var foe: Dictionary = part[0]
		amount += _shunt(sim, source, foe, _shunt_landing(sim, foe, part[1], 45.0), CONCH, "push")
	if amount > 0.0:
		_spend_party(sim, CONCH)
		_cue(sim, CONCH, source, first, roundi(amount), "parting", center,
			{"route": PackedVector2Array([first.pos, second.pos]), "contact_points": [first.pos, second.pos]})


static func _revive(sim, actor: Dictionary, tile_id: String) -> void:
	if not _party_has(sim, OAR) or sim._regional_relic_state.get("oar_spent", false):
		return
	var fallen: Dictionary = sim._find_unit(str(sim._regional_relic_state.get("fallen", "")))
	if fallen.is_empty() or fallen.get("side") != "hero" or fallen.hp > 0 or _heroes(sim).is_empty():
		return
	var threat: Dictionary = sim._select(actor, "nearest")
	var away := Vector2.LEFT if threat.is_empty() else Vector2(threat.pos).direction_to(actor.pos)
	if away.is_zero_approx():
		away = Vector2.LEFT
	var landing := Vector2.INF
	var clearance := float(actor.radius) + float(fallen.radius) + 12.0
	for angle in [0.0, 0.7, -0.7, 1.4, -1.4, PI]:
		var point: Vector2 = sim._bounded(Vector2(actor.pos) + away.rotated(float(angle)) * clearance, float(fallen.radius))
		if sim._free_position(point, fallen):
			landing = point
			break
	if not landing.is_finite():
		return
	var source := _source(sim, actor, tile_id)
	var before: Vector2 = fallen.pos
	var amount := maxi(1, ceili(float(fallen.max_hp) * 0.2))
	fallen.hp = mini(int(fallen.max_hp), amount)
	fallen.pos = landing
	fallen.prev_pos = landing
	fallen.velocity = Vector2.ZERO
	fallen.impulse = Vector2.ZERO
	fallen["drive_velocity"] = Vector2.ZERO
	fallen.intent = ""
	sim._regional_relic_state["oar_spent"] = true
	sim._regional_relic_state.erase("fallen")
	var details := _metadata(sim, OAR, source, {"mover": fallen.id, "restored_hp": int(fallen.hp),
		"regional_key": OAR + ":" + str(fallen.id)})
	sim._emit("heal", "Ferryman's Oar restores %d HP." % int(fallen.hp), actor, fallen, tile_id,
		int(fallen.hp), actor.pos, landing, details)
	sim._emit("revive", "Ferryman's Oar returns %s." % fallen.name, actor, fallen, tile_id,
		int(fallen.hp), before, landing, details)
	_cue(sim, OAR, source, fallen, int(fallen.hp), "ferryman", actor.pos,
		{"route": PackedVector2Array([before, landing]), "restored_hp": int(fallen.hp),
			"regional_key": OAR + ":" + str(fallen.id)})


static func _guard_provider(sim, actor: Dictionary, event: Dictionary) -> Dictionary:
	var tile_id := str(event.get("source_tile", event.get("tile", "")))
	var provider := {"owner": str(actor.get("id", "")), "tile": "", "order": -1,
		"activation": {}, "provider_tile": str(event.get("tile", ""))}
	if actor.get("side") == "hero" and sim.TILES.has(tile_id):
		provider = _source(sim, actor, tile_id, 0, event)
		provider["provider_tile"] = str(event.get("tile", ""))
	return provider


static func _source(sim, actor: Dictionary, tile_id: String, beats := 0, details: Dictionary = {}) -> Dictionary:
	var own_current := _current(sim, actor, tile_id)
	var order := int(details.get("six_origin_order", sim._activation.get("order", -1) if own_current else -1))
	var activation: Dictionary = {}
	if own_current and order == int(sim._activation.order):
		activation = sim._activation
	elif order >= 0:
		for candidate: Dictionary in sim.activations:
			if candidate.get("actor") == actor.get("id") and candidate.get("tile") == tile_id \
					and int(candidate.get("order", -2)) == order:
				activation = candidate
				break
	return {"owner": actor.id, "tile": tile_id, "order": order, "activation": activation,
		"until": sim.tick + beats * sim.TICKS_PER_BEAT, "tick": sim.tick,
		"lane": int(activation.get("lane", actor.get("lane", -1))), "start": int(activation.get("start", -1))}


static func _metadata(sim, id: String, source: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var result := {"regional_boss_relic": id, "source_tile": source.get("tile", ""),
		"six_origin_order": int(source.get("order", -1)),
		"regional_until": int(source.get("until", -1)),
		"regional_key": source.get("regional_key", id + ":" + str(source.get("owner", ""))),
		"trigger_actor": sim._activation.get("actor", ""), "trigger_tile": sim._activation.get("tile", "")}
	result.merge(extra, true)
	return result


static func _fixed(sim, source: Dictionary, target: Dictionary, amount: int, id: String, origin: Vector2,
		extra: Dictionary = {}) -> int:
	if amount <= 0 or not _source_exists(sim, source) or target.get("hp", 0) <= 0:
		return 0
	var actor: Dictionary = sim._find_unit(str(source.owner))
	var before := int(target.hp)
	var details := _metadata(sim, id, source, extra)
	details["strike_origin"] = origin
	sim._damage(actor, target, amount, str(source.tile), str(Catalog.RELICS[id].label), details)
	var actual := before - int(target.hp)
	_credit(sim, source, actual, "damage")
	return actual


static func _heal(sim, source: Dictionary, recipient: Dictionary, amount: int, id: String, extra: Dictionary = {}) -> int:
	if not _source_exists(sim, source) or recipient.get("hp", 0) <= 0:
		return 0
	var actual := mini(amount, maxi(0, int(recipient.max_hp) - int(recipient.hp)))
	if actual > 0:
		recipient.hp += actual
		sim._emit("heal", "%s restores %d HP." % [Catalog.RELICS[id].label, actual],
			sim._find_unit(str(source.owner)), recipient, str(source.tile), actual, Vector2.INF, Vector2.INF,
			_metadata(sim, id, source, extra))
	return actual


static func _guard(sim, source: Dictionary, recipient: Dictionary, amount: int, id: String) -> int:
	if not _source_exists(sim, source) or recipient.get("hp", 0) <= 0:
		return 0
	var actual := mini(amount, maxi(0, sim.MAX_GUARD - int(recipient.guard)))
	if actual > 0:
		recipient.guard += actual
		sim._emit("guard", "%s grants %d Guard." % [Catalog.RELICS[id].label, actual],
			sim._find_unit(str(source.owner)), recipient, str(source.tile), actual, Vector2.INF, Vector2.INF,
			_metadata(sim, id, source))
		_credit(sim, source, actual, "guard")
	return actual


static func _credit(sim, source: Dictionary, amount: int, field: String) -> void:
	var activation: Dictionary = source.get("activation", {})
	if amount > 0 and not activation.is_empty() and int(activation.get("order", -1)) != int(sim._activation.get("order", -1)):
		activation[field] = int(activation.get(field, 0)) + amount
		activation.reason = sim._activation_result(activation)


static func _cue(sim, id: String, source: Dictionary, recipient: Dictionary, amount: int, effect: String,
		origin := Vector2.INF, extra: Dictionary = {}) -> void:
	var actor: Dictionary = sim._find_unit(str(source.get("owner", "")))
	if actor.is_empty():
		actor = recipient
	var details := _metadata(sim, id, source, extra)
	details["regional_boss_effect"] = id + ("_ready" if effect.ends_with("_ready") else "")
	details["regional_phase"] = effect
	if extra.has("route"):
		details["regional_path"] = extra.route
	if effect.ends_with("_ready"):
		source["regional_key"] = details.regional_key
	if not details.has("contact_points"):
		details["contact_points"] = [recipient.get("pos", Vector2.ZERO)]
	sim._relic_proc(id, str(Catalog.RELICS[id].label), amount, actor, recipient,
		str(sim.TILES.get(source.get("tile", ""), {}).get("label", "Relic")), sim._beat(),
		str(Catalog.RELICS[id].label), origin, details)
	# The generic proc reporter defaults to the current trigger. Restore the
	# genuine source of a stored world-point effect after reporting its flourish.
	var event: Dictionary = sim.trace.back()
	event["source_tile"] = source.get("tile", "")
	event["six_origin_order"] = int(source.get("order", -1))
	event["lane"] = int(source.get("lane", actor.get("lane", -1)))
	event["start"] = int(source.get("start", -1))


static func _shunt_landing(sim, target: Dictionary, direction: Vector2, distance: float) -> Vector2:
	if target.get("hp", 0) <= 0 or direction.is_zero_approx():
		return target.pos
	var resistance := clampf(float(target.get("attack", {}).get("displacement", 1.0)), 0.0, 1.0)
	var desired: Vector2 = sim._bounded(Vector2(target.pos) + direction.normalized() * distance * resistance, float(target.radius))
	return sim._slide_landing(target, desired)


static func _shunt(sim, source: Dictionary, target: Dictionary, landing: Vector2, id: String,
		kind: String, extra: Dictionary = {}) -> float:
	if not _source_exists(sim, source) or target.get("hp", 0) <= 0:
		return 0.0
	var before: Vector2 = target.pos
	var distance := before.distance_to(landing)
	var resistance := clampf(float(target.get("attack", {}).get("displacement", 1.0)), 0.0, 1.0)
	if distance < 1.0 or resistance <= 0.0:
		return 0.0
	var impulse: Vector2 = target.impulse
	var velocity: Vector2 = target.velocity
	var payload: Dictionary = target.get("collision_push", {}).duplicate()
	var force := sqrt(2.0 * sim.IMPULSE_DECAY * distance) / resistance
	sim._displace(kind, sim._find_unit(str(source.owner)), target, str(source.tile), landing - before,
		force, landing, _metadata(sim, id, source, extra))
	target.impulse = impulse
	target.velocity = velocity
	if not payload.is_empty():
		target["collision_push"] = payload
	return before.distance_to(target.pos)


static func _hero_landing(sim, hero: Dictionary, desired: Vector2) -> Vector2:
	var start: Vector2 = hero.pos
	var landing: Vector2 = sim._slide_landing(hero, desired)
	if sim._free_position(landing, hero):
		return landing
	var distance := start.distance_to(landing)
	var direction := start.direction_to(landing)
	for attempt in range(1, ceili(distance / 2.1) + 1):
		var progress := maxf(0.0, distance - float(attempt) * 2.1)
		if progress < 1.0:
			return start
		var point := start + direction * progress
		if sim._free_position(point, hero):
			return point
	return start


static func _move_hero(sim, source: Dictionary, hero: Dictionary, landing: Vector2, id: String,
		extra: Dictionary = {}) -> float:
	var start: Vector2 = hero.pos
	if start.distance_to(landing) < 1.0 or not sim._free_position(landing, hero):
		return 0.0
	hero.pos = landing
	hero.prev_pos = landing
	hero.velocity = Vector2.ZERO
	hero.impulse = Vector2.ZERO
	hero["drive_velocity"] = Vector2.ZERO
	hero["last_dash_tick"] = sim.tick
	var details := _metadata(sim, id, source, extra.merged({"mover": hero.id}))
	sim._emit("retreat", str(Catalog.RELICS[id].label), sim._find_unit(str(source.owner)), hero,
		str(source.tile), roundi(start.distance_to(landing)), start, landing, details)
	if id == PASSAGE:
		_cue(sim, id, source, hero, roundi(start.distance_to(landing)), "safe_passage", start,
			extra.merged({"route": PackedVector2Array([start, landing])}))
	return start.distance_to(landing)


static func _forced_step(sim, state: Dictionary, from: Vector2, to: Vector2, impulse: Vector2) -> float:
	var direction: Vector2 = state.get("direction", Vector2.ZERO)
	return clampf((to - from).dot(direction), 0.0, impulse.length() / sim.TICKS_PER_SECOND)


static func _at_wall(sim, unit: Dictionary, point: Vector2) -> bool:
	var margin: float = sim.WALL_MARGIN + float(unit.radius)
	return point.x <= margin + 4.0 or point.y <= margin + 4.0 \
		or point.x >= sim.ARENA_SIZE.x - margin - 4.0 or point.y >= sim.ARENA_SIZE.y - margin - 4.0


static func _foes(sim, actor: Dictionary, center: Vector2, radius: float) -> Array:
	var result: Array = sim.units.filter(func(foe: Dictionary):
		return foe.side != actor.get("side", "hero") and foe.hp > 0 and foe.pos.distance_to(center) <= radius)
	result.sort_custom(func(a: Dictionary, b: Dictionary):
		var ad: float = a.pos.distance_squared_to(center)
		var bd: float = b.pos.distance_squared_to(center)
		return a.id < b.id if is_equal_approx(ad, bd) else ad < bd)
	return result


static func _heroes(sim) -> Array:
	return sim.units.filter(func(unit: Dictionary): return unit.side == "hero" and unit.hp > 0)


static func _missing_first(a: Dictionary, b: Dictionary) -> bool:
	var am := int(a.max_hp) - int(a.hp)
	var bm := int(b.max_hp) - int(b.hp)
	return a.id < b.id if am == bm else am > bm


static func _ranged(sim, tile_id: String) -> bool:
	return tile_id in sim.RANGED_TILES or bool(sim.TILES.get(tile_id, {}).get("ranged", false))


static func _current(sim, actor: Dictionary, tile_id: String) -> bool:
	return actor.get("side") == "hero" and actor.get("hp", 0) > 0 and sim.TILES.has(tile_id) \
		and sim._activation.get("actor") == actor.get("id") and sim._activation.get("tile") == tile_id


static func _supplemental(details: Dictionary) -> bool:
	return details.has("regional_boss_relic") or details.has("discovery_relic") \
		or details.has("class_enchantment") or details.has("vanguard_mastery")


static func _has(sim, actor: Dictionary, id: String) -> bool:
	return actor.get("side") == "hero" and sim._has_relic(actor, id)


static func _party_has(sim, id: String) -> bool:
	return sim.units.any(func(unit: Dictionary): return unit.side == "hero" and unit.hp > 0 and _has(sim, unit, id))


static func _hero_ready(sim, actor: Dictionary, id: String) -> bool:
	return actor.get("hp", 0) > 0 and _has(sim, actor, id) \
		and int(actor.get("regional_spent", {}).get(id, -1)) != sim._loop_index()


static func _spend_hero(sim, actor: Dictionary, id: String) -> void:
	actor.get_or_add("regional_spent", {})[id] = sim._loop_index()


static func _party_ready(sim, id: String) -> bool:
	return _party_has(sim, id) and int(sim._regional_relic_state.get("spent", {}).get(id, -1)) != sim._loop_index()


static func _spend_party(sim, id: String) -> void:
	sim._regional_relic_state.get_or_add("spent", {})[id] = sim._loop_index()


static func _live(sim, state: Dictionary) -> bool:
	return not state.is_empty() and int(state.get("until", -1)) >= sim.tick


static func _source_exists(sim, source: Dictionary) -> bool:
	return not source.is_empty() and sim.TILES.has(str(source.get("tile", ""))) \
		and sim._find_unit(str(source.get("owner", ""))).get("side") == "hero"
