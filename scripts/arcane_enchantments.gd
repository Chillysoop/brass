extends RefCounted

const TileTraits = preload("res://scripts/enchantment_tile_traits.gd")

# Class themes describe the folio, not who may attach the enchantment. Runtime
# state belongs to the enchanted placement and keeps its original attribution.
const IDS := ["gravemark", "reelstep", "phase_pocket", "evasive_step", "steadfast_note", "shelter_chime",
	"rescue_dose", "restorative_reserve", "prism_rail", "mirror_rune", "cinder_crown", "phoenix_wake"]
const BY_CLASS := {
	"hexwright": ["gravemark", "reelstep"], "wayfarer": ["phase_pocket", "evasive_step"],
	"cantor": ["steadfast_note", "shelter_chime"], "apothecary": ["rescue_dose", "restorative_reserve"],
	"rune_smith": ["prism_rail", "mirror_rune"], "cinder_mage": ["cinder_crown", "phoenix_wake"],
}
const ENCHANTMENTS := {
	"gravemark": {"id": "gravemark", "label": "Gravemark", "class": "hexwright", "icon": "enchant-gravemark",
		"description": "Pin the primary enemy's position for 6 beats. A later primary hit reels it back toward that point by up to 80 units if it moved at least 35. One release; walls, bodies and resistance limit travel."},
	"reelstep": {"id": "reelstep", "label": "Reelstep", "class": "hexwright", "icon": "enchant-reelstep",
		"description": "Once this activation actually pushes or pulls a foe at least 30 units, sidestep up to 70 units across its travel direction, choosing the clearer side. Predicted or blocked travel does not count."},
	"phase_pocket": {"id": "phase_pocket", "label": "Phase Pocket", "class": "wayfarer", "icon": "enchant-phase-pocket",
		"description": "Your first successful teleport each activation draws the nearest other living hero within 160 of your departure toward that point by up to 60 units. Walls and bodies limit travel."},
	"evasive_step": {"id": "evasive_step", "label": "Evasive Step", "class": "wayfarer", "icon": "enchant-evasive-step",
		"description": "After this non-damaging tile succeeds, step up to 85 units away from the nearest foe within 160. Seek a clear path that increases your distance from it."},
	"steadfast_note": {"id": "steadfast_note", "label": "Steadfast Note", "class": "cantor", "icon": "enchant-steadfast-note",
		"description": "Each hero granted Guard also gains one brace for 6 beats. It prevents their next enemy push or pull, then expires. Their Guard remains intact."},
	"shelter_chime": {"id": "shelter_chime", "label": "Shelter Chime", "class": "cantor", "icon": "enchant-shelter-chime",
		"description": "Your first primary hit each loop places a sanctuary at impact for 6 beats. The next enemy hit against a hero within 100 of that point is reduced by up to 6 damage. One shared protection."},
	"rescue_dose": {"id": "rescue_dose", "label": "Rescue Dose", "class": "apothecary", "icon": "enchant-rescue-dose",
		"description": "When this tile restores HP, that recipient steps up to 65 units away from its nearest enemy within 150. Once per recipient each activation; walls and bodies limit travel."},
	"restorative_reserve": {"id": "restorative_reserve", "label": "Restorative Reserve", "class": "apothecary", "icon": "enchant-restorative-reserve",
		"description": "Actual HP restored banks the same amount of restoration on its recipient, up to 6, for 6 beats. After a later nonlethal enemy hit, restore up to that amount once. This restoration cannot re-bank itself."},
	"prism_rail": {"id": "prism_rail", "label": "Prism Rail", "class": "rune_smith", "icon": "enchant-prism-rail",
		"description": "A single-target ranged primary extends a 200-unit ray beyond its impact. The first other foe within 35 of the ray takes 4 fixed damage. The extra hit cannot critically hit or trigger enchantments."},
	"mirror_rune": {"id": "mirror_rune", "label": "Mirror Rune", "class": "rune_smith", "icon": "enchant-mirror-rune",
		"description": "Each hero granted Guard holds one mirror rune for 6 beats. Their next enemy hit returns 4 fixed damage to the attacker, without spending Guard. The return cannot critically hit or trigger enchantments."},
	"cinder_crown": {"id": "cinder_crown", "label": "Cinder Crown", "class": "cinder_mage", "icon": "enchant-cinder-crown",
		"description": "The primary impact flares an outer ring. Up to 3 other foes 90–170 units from impact take 4 fixed damage each. Enemies inside 90 are untouched; extra hits cannot critically hit or trigger enchantments."},
	"phoenix_wake": {"id": "phoenix_wake", "label": "Phoenix Wake", "class": "cinder_mage", "icon": "enchant-phoenix-wake",
		"description": "At this tile's release, actual dashes, charges and teleports trace a wake. Up to 3 foes within 30 of the traveled path take 4 fixed damage each, once per activation. Extra hits cannot critically hit or trigger enchantments."},
}


static func is_eligible(id: String, spec: Dictionary, tile_id := "") -> bool:
	if spec.is_empty() or id not in IDS:
		return false
	var damage := int(spec.get("damage", 0))
	match id:
		"gravemark", "shelter_chime": return damage > 0
		"reelstep": return damage > 0 and _displacing(spec, tile_id)
		"phase_pocket": return _teleporting(spec, tile_id)
		"evasive_step": return damage == 0 and (_guarding(spec, tile_id) or TileTraits.restores_hp(spec) or spec.has("support"))
		"steadfast_note", "mirror_rune": return _guarding(spec, tile_id)
		"rescue_dose", "restorative_reserve": return TileTraits.restores_hp(spec)
		"prism_rail": return damage > 0 and (bool(spec.get("ranged", false)) or spec.get("family") == "shot") \
			and not _area(spec) and "nearest" in spec.get("targets", [])
		"cinder_crown": return damage > 0 and _fiery(spec)
		"phoenix_wake": return damage > 0 and (_teleporting(spec, tile_id) or bool(spec.get("charge", false)) \
			or float(spec.get("retreat", 0.0)) > 0.0 or spec.get("family") == "charge")
	return false


static func begin_activation(sim, _actor: Dictionary, _tile_id: String) -> void:
	sim._activation["arcane_used"] = {}
	sim._activation["arcane_paths"] = []


static func prepare_cast(_sim, _actor: Dictionary, _tile_id: String, _rule: String, _reach: float) -> void:
	pass


static func before_damage(sim, actor: Dictionary, target: Dictionary, _tile_id: String, amount: int,
		_primary: bool, details: Dictionary) -> int:
	if _primary:
		sim._activation["arcane_impact"] = target.pos
		sim._activation["arcane_origin"] = sim._attack_origin(actor)
	if amount <= 0 or actor.get("side") != "enemy" or target.get("side") != "hero" \
			or details.has("class_enchantment"):
		return amount
	for owner: Dictionary in sim.units:
		if owner.get("side") != "hero" or owner.get("hp", 0) <= 0:
			continue
		var shelters: Dictionary = owner.get("arcane_shelters", {})
		for key: String in shelters.keys():
			var state: Dictionary = shelters[key]
			if not _live(sim, state):
				shelters.erase(key)
				continue
			if target.pos.distance_to(state.point) > 100.0:
				continue
			shelters.erase(key)
			var prevented := mini(6, amount)
			_cue(sim, "shelter_chime", state, target, prevented, "shelter_chime", state.point,
				{"trigger_actor": actor.id, "trigger_tile": _tile_id})
			return amount - prevented
	return amount


static func on_primary_hit(sim, actor: Dictionary, target: Dictionary, tile_id: String, dealt: int,
		blocked: int, _hp_before: int, _unblocked_amount: int) -> void:
	if actor.get("side") != "hero" or actor.get("hp", 0) <= 0 or dealt + blocked <= 0:
		return
	_release_gravemarks(sim, actor, target, tile_id)
	var enchantment := _current(sim, actor, tile_id)
	match enchantment:
		"gravemark":
			if target.get("hp", 0) <= 0:
				return
			var state := _source(sim, actor, tile_id, 6)
			state["point"] = target.pos
			var marks: Dictionary = target.get_or_add("arcane_gravemarks", {})
			var key := _placement(sim, actor)
			# Keeping an unspent anchor preserves its position and original source.
			if not _live(sim, marks.get(key, {})):
				marks[key] = state
				_cue(sim, enchantment, state, target, 1, "gravemark_ready")
		"shelter_chime":
			if _once_loop(sim, actor, enchantment):
				var state := _source(sim, actor, tile_id, 6)
				state["point"] = sim._activation.get("arcane_impact", target.pos)
				actor.get_or_add("arcane_shelters", {})[_placement(sim, actor)] = state
				_cue(sim, enchantment, state, target, 1, "shelter_chime_ready")
		"prism_rail": _prism_rail(sim, actor, target, tile_id)
		"cinder_crown": _cinder_crown(sim, actor, target, tile_id)


static func on_event(sim, event: Dictionary, actor: Dictionary, target: Dictionary) -> void:
	if event.has("class_enchantment"):
		return
	var kind := str(event.get("kind", ""))
	var tile_id := str(event.get("source_tile", event.get("tile", "")))
	var enchantment := _current(sim, actor, tile_id, event)
	if kind in ["push", "pull"] and target.get("side") == "enemy" and enchantment != "reelstep":
		# A later unrelated launch must not be mistaken for this tile's travel.
		target.erase("arcane_reels")
	if kind == "hit" and actor.get("side") == "enemy" and target.get("side") == "hero":
		_on_enemy_hit(sim, event, actor, target)
		return
	if enchantment.is_empty():
		return
	if kind == "guard" and target.get("side") == "hero" and int(event.get("amount", 0)) > 0:
		if enchantment in ["steadfast_note", "mirror_rune"]:
			var state := _source(sim, actor, tile_id, 6, event)
			var key := "arcane_brace" if enchantment == "steadfast_note" else "arcane_mirror"
			if not _live(sim, target.get(key, {})):
				target[key] = state
			else:
				target[key].until = maxi(int(target[key].until), int(state.until))
			_cue(sim, enchantment, target[key], target, 1, enchantment + "_ready")
	if kind == "heal" and target.get("side") == "hero" and int(event.get("amount", 0)) > 0:
		if enchantment == "rescue_dose" and _once_activation(sim, "rescue:" + str(target.id)):
			var foe := _nearest_foe(sim, target, 150.0)
			if not foe.is_empty():
				var start: Vector2 = target.pos
				var landing := _away_landing(sim, target, foe, 65.0)
				_move_hero(sim, _source(sim, actor, tile_id, 0, event), target, landing, enchantment, start)
		elif enchantment == "restorative_reserve":
			var state := _source(sim, actor, tile_id, 6, event)
			state["amount"] = mini(6, int(event.amount))
			var reserves: Dictionary = target.get_or_add("arcane_reserves", {})
			var key := _placement(sim, actor)
			var old: Dictionary = reserves.get(key, {})
			if _live(sim, old):
				old.until = maxi(int(old.until), int(state.until))
				if int(old.amount) < int(state.amount):
					state.until = old.until
					reserves[key] = state
			else:
				reserves[key] = state
			_cue(sim, enchantment, reserves[key], target, int(reserves[key].amount), "restorative_reserve_ready")
	if kind == "teleport" and enchantment == "phase_pocket" and _actual_event_motion(event, actor) \
			and _once_activation(sim, "phase_pocket"):
		_phase_pocket(sim, actor, tile_id, event)
	if kind in ["charge", "retreat", "teleport"] and enchantment == "phoenix_wake" and _actual_event_motion(event, actor):
		# A carrying charge can append its final waypoints to this same event.
		sim._activation.get_or_add("arcane_paths", []).append(event)
	if kind in ["push", "pull"] and enchantment == "reelstep" and target.get("side") == "enemy":
		var state := _source(sim, actor, tile_id, 3, event)
		state["from"] = event.get("from", target.pos)
		state["distance"] = 0.0
		state["direction"] = Vector2(event.get("from", target.pos)).direction_to(event.get("to", target.pos))
		if _actual_event_motion(event, target):
			state.distance = Vector2(event.from).distance_to(event.to)
			state.direction = Vector2(event.from).direction_to(event.to)
			_try_reelstep(sim, state, target)
		else:
			target.get_or_add("arcane_reels", {})[_placement(sim, actor)] = state


static func on_motion(sim, unit: Dictionary, from: Vector2, to: Vector2, impulse: Vector2) -> void:
	if unit.get("side") != "enemy" or impulse.is_zero_approx():
		return
	var pending: Dictionary = unit.get("arcane_reels", {})
	for key: String in pending.keys():
		var state: Dictionary = pending[key]
		if not _live(sim, state) or state.get("spent", false):
			pending.erase(key)
			continue
		var direction: Vector2 = state.direction
		var actual := clampf((to - from).dot(direction), 0.0, impulse.length() / sim.TICKS_PER_SECOND)
		state.distance = float(state.distance) + actual
		_try_reelstep(sim, state, unit)
		if state.get("spent", false):
			pending.erase(key)


static func finish_activation(sim, actor: Dictionary, tile_id: String) -> void:
	var enchantment := _current(sim, actor, tile_id)
	if enchantment == "evasive_step" and sim._activation.get("status") == "landed" \
			and _once_activation(sim, enchantment):
		var foe := _nearest_foe(sim, actor, 160.0)
		if not foe.is_empty():
			var start: Vector2 = actor.pos
			_move_hero(sim, _source(sim, actor, tile_id), actor, _away_landing(sim, actor, foe, 85.0), enchantment, start)
	if enchantment == "phoenix_wake":
		_phoenix_wake(sim, actor, tile_id)


static func forced_motion_scale(sim, actor: Dictionary, target: Dictionary) -> float:
	if actor.get("side") != "enemy" or target.get("side") != "hero" or target.get("hp", 0) <= 0:
		return 1.0
	var state: Dictionary = target.get("arcane_brace", {})
	if not _live(sim, state) or sim._find_unit(str(state.get("owner", ""))).get("hp", 0) <= 0:
		target.erase("arcane_brace")
		return 1.0
	target.erase("arcane_brace")
	_cue(sim, "steadfast_note", state, target, 1, "steadfast_note", Vector2.INF,
		{"trigger_actor": actor.id, "trigger_tile": "enemy_attack"})
	return 0.0


static func _release_gravemarks(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	var marks: Dictionary = target.get("arcane_gravemarks", {})
	for key: String in marks.keys():
		var state: Dictionary = marks[key]
		if not _live(sim, state):
			marks.erase(key)
			continue
		if target.get("hp", 0) <= 0 or int(state.order) == int(sim._activation.get("order", -1)) \
				or target.pos.distance_to(state.point) < 35.0:
			continue
		var owner: Dictionary = sim._find_unit(str(state.owner))
		if owner.get("hp", 0) <= 0:
			continue
		var resistance := clampf(float(target.get("attack", {}).get("displacement", 1.0)), 0.0, 1.0)
		var start: Vector2 = target.pos
		var desired: Vector2 = sim._bounded(start.move_toward(state.point, 80.0 * resistance), float(target.radius))
		var landing: Vector2 = sim._slide_landing(target, desired)
		if start.distance_squared_to(landing) < 1.0 or resistance <= 0.0:
			continue
		marks.erase(key)
		# Reuse the measured displacement path so bosses see actual travel. Ignore
		# this tagged pull in our own event observer and restore collision payloads.
		var old_push: Dictionary = target.get("collision_push", {}).duplicate()
		var force := sqrt(2.0 * sim.IMPULSE_DECAY * start.distance_to(landing)) / resistance
		var metadata := _metadata(sim, "gravemark", state, {"trigger_actor": actor.id, "trigger_tile": tile_id})
		sim._displace("pull", owner, target, str(state.tile), landing - start, force, landing, metadata)
		if not old_push.is_empty():
			target["collision_push"] = old_push
		_cue(sim, "gravemark", state, target, roundi(start.distance_to(target.pos)), "gravemark", start,
			{"trigger_actor": actor.id, "trigger_tile": tile_id})


static func _try_reelstep(sim, state: Dictionary, target: Dictionary) -> void:
	if float(state.get("distance", 0.0)) < 30.0 or state.get("spent", false):
		return
	var actor: Dictionary = sim._find_unit(str(state.owner))
	if actor.get("hp", 0) <= 0:
		return
	var activation: Dictionary = state.get("activation", {})
	var used: Dictionary = activation.get_or_add("arcane_used", {})
	if used.get("reelstep", false):
		state["spent"] = true
		return
	used["reelstep"] = true
	state["spent"] = true
	var direction: Vector2 = state.direction
	var across := Vector2(-direction.y, direction.x)
	var start: Vector2 = actor.pos
	var landing := start
	var longest := 0.0
	for sign_value in [1.0, -1.0]:
		var desired: Vector2 = sim._bounded(start + across * float(sign_value) * 70.0, float(actor.radius))
		var candidate := _safe_slide(sim, actor, desired)
		var traveled := start.distance_to(candidate)
		if traveled > longest + 0.001 and sim._free_position(candidate, actor):
			landing = candidate
			longest = traveled
	_move_hero(sim, state, actor, landing, "reelstep", start, {"trigger_target": target.id})


static func _phase_pocket(sim, actor: Dictionary, tile_id: String, event: Dictionary) -> void:
	var point: Vector2 = event.from
	var allies: Array = sim.units.filter(func(ally: Dictionary): return ally.get("side") == "hero" \
		and ally.get("hp", 0) > 0 and ally.id != actor.id and ally.pos.distance_to(point) <= 160.0)
	_sort_near(allies, point)
	if allies.is_empty():
		return
	var ally: Dictionary = allies[0]
	var start: Vector2 = ally.pos
	var desired: Vector2 = sim._bounded(start.move_toward(point, 60.0), float(ally.radius))
	var landing := _safe_slide(sim, ally, desired)
	_move_hero(sim, _source(sim, actor, tile_id), ally, landing, "phase_pocket", start)


static func _on_enemy_hit(sim, event: Dictionary, attacker: Dictionary, target: Dictionary) -> void:
	if target.get("hp", 0) <= 0 or int(event.get("amount", 0)) + int(event.get("blocked", 0)) <= 0:
		return
	var mirror: Dictionary = target.get("arcane_mirror", {})
	if _live(sim, mirror) and attacker.get("hp", 0) > 0:
		target.erase("arcane_mirror")
		var actual := _fixed(sim, mirror, attacker, 4, "mirror_rune", target.pos,
			{"trigger_actor": attacker.id, "trigger_tile": str(event.tile)})
		_cue(sim, "mirror_rune", mirror, attacker, actual, "mirror_rune", target.pos,
			{"trigger_actor": attacker.id, "trigger_tile": str(event.tile)})
	if int(event.get("amount", 0)) <= 0:
		return
	var reserves: Dictionary = target.get("arcane_reserves", {})
	for key: String in reserves.keys():
		var state: Dictionary = reserves[key]
		if not _live(sim, state):
			reserves.erase(key)
			continue
		if sim.tick <= int(state.get("tick", sim.tick)):
			continue
		var restored := _heal(sim, state, target, int(state.amount), "restorative_reserve",
			{"trigger_actor": attacker.id, "trigger_tile": str(event.tile)})
		if restored > 0:
			reserves.erase(key)
			_cue(sim, "restorative_reserve", state, target, restored, "restorative_reserve", Vector2.INF,
				{"trigger_actor": attacker.id, "trigger_tile": str(event.tile)})


static func _prism_rail(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	if not _once_activation(sim, "prism_rail"):
		return
	var start: Vector2 = sim._activation.get("arcane_impact", target.pos)
	var origin: Vector2 = sim._activation.get("arcane_origin", sim._attack_origin(actor))
	var direction := origin.direction_to(start)
	if direction.is_zero_approx():
		return
	var candidates: Array = []
	for foe: Dictionary in sim.units:
		if foe.get("side") != "enemy" or foe.get("hp", 0) <= 0 or foe.id == target.id:
			continue
		var offset: Vector2 = foe.pos - start
		var projection := offset.dot(direction)
		if projection > 0.0 and projection <= 200.0 and absf(offset.cross(direction)) <= 35.0:
			candidates.append(foe)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary):
		var ad: float = (Vector2(a.pos) - start).dot(direction)
		var bd: float = (Vector2(b.pos) - start).dot(direction)
		return str(a.id) < str(b.id) if is_equal_approx(ad, bd) else ad < bd)
	if not candidates.is_empty():
		var state := _source(sim, actor, tile_id)
		var amount := _fixed(sim, state, candidates[0], 4, "prism_rail", start)
		_cue(sim, "prism_rail", state, candidates[0], amount, "prism_rail", start,
			{"enchantment_path": PackedVector2Array([start, candidates[0].pos])})


static func _cinder_crown(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	if not _once_activation(sim, "cinder_crown"):
		return
	var impact: Vector2 = sim._activation.get("arcane_impact", target.pos)
	var candidates: Array = sim.units.filter(func(foe: Dictionary):
		var distance: float = foe.pos.distance_to(impact)
		return foe.get("side") == "enemy" and foe.get("hp", 0) > 0 and foe.id != target.id \
			and distance >= 90.0 and distance <= 170.0)
	_sort_near(candidates, impact)
	var state := _source(sim, actor, tile_id)
	for foe: Dictionary in candidates.slice(0, 3):
		var actual := _fixed(sim, state, foe, 4, "cinder_crown", impact)
		_cue(sim, "cinder_crown", state, foe, actual, "cinder_crown", impact)


static func _phoenix_wake(sim, actor: Dictionary, tile_id: String) -> void:
	var paths: Array = sim._activation.get("arcane_paths", [])
	if paths.is_empty() or not _once_activation(sim, "phoenix_wake"):
		return
	var candidates: Array = []
	for foe: Dictionary in sim.units:
		if foe.get("side") != "enemy" or foe.get("hp", 0) <= 0:
			continue
		for event: Dictionary in paths:
			var route: PackedVector2Array = event.get("route", PackedVector2Array([event.from, event.to]))
			var touched := false
			for index in range(1, route.size()):
				if route[index - 1].distance_squared_to(route[index]) >= 1.0 \
						and Geometry2D.get_closest_point_to_segment(foe.pos, route[index - 1], route[index]).distance_to(foe.pos) <= 30.0:
					touched = true
					break
			if touched:
				candidates.append(foe)
				break
	_sort_near(candidates, Vector2(paths[0].from))
	var state := _source(sim, actor, tile_id)
	var visual_path := PackedVector2Array()
	for event: Dictionary in paths:
		var route: PackedVector2Array = event.get("route", PackedVector2Array([event.from, event.to]))
		visual_path.append_array(route)
	for foe: Dictionary in candidates.slice(0, 3):
		var actual := _fixed(sim, state, foe, 4, "phoenix_wake", paths[0].from)
		_cue(sim, "phoenix_wake", state, foe, actual, "phoenix_wake", paths[0].from,
			{"enchantment_path": visual_path})


static func _current(sim, actor: Dictionary, tile_id: String, details: Dictionary = {}) -> String:
	if actor.get("side") != "hero" or actor.get("hp", 0) <= 0 or sim._activation.get("actor") != actor.get("id") \
			or sim._activation.get("tile") != tile_id \
			or int(details.get("six_origin_order", sim._activation.get("order", -1))) != int(sim._activation.get("order", -1)):
		return ""
	var id := str(sim._activation.get("enchantment", ""))
	return id if id in IDS and is_eligible(id, sim.TILES.get(tile_id, {}), tile_id) else ""


static func _once_activation(sim, key: String) -> bool:
	var used: Dictionary = sim._activation.get_or_add("arcane_used", {})
	if used.get(key, false):
		return false
	used[key] = true
	return true


static func _once_loop(sim, actor: Dictionary, id: String) -> bool:
	var used: Dictionary = actor.get_or_add("arcane_loop_used", {})
	var key := id + ":" + _placement(sim, actor)
	if int(used.get(key, -1)) == sim._loop_index():
		return false
	used[key] = sim._loop_index()
	return true


static func _placement(sim, actor: Dictionary) -> String:
	return "%s:%s:%s" % [actor.get("id", ""), sim._activation.get("lane", actor.get("lane", -1)), sim._activation.get("start", -1)]


static func _source(sim, actor: Dictionary, tile_id: String, beats := 0, details: Dictionary = {}) -> Dictionary:
	var order := int(details.get("six_origin_order", sim._activation.get("order", -1)))
	var activation: Dictionary = {}
	if sim._activation.get("actor") == actor.get("id") and sim._activation.get("tile") == tile_id \
			and int(sim._activation.get("order", -1)) == order:
		activation = sim._activation
	else:
		for candidate: Dictionary in sim.activations:
			if candidate.get("actor") == actor.get("id") and candidate.get("tile") == tile_id and int(candidate.get("order", -2)) == order:
				activation = candidate
				break
	return {"owner": actor.id, "tile": tile_id, "order": order, "activation": activation,
		"tick": sim.tick, "until": sim.tick + beats * sim.TICKS_PER_BEAT}


static func _live(sim, state: Dictionary) -> bool:
	return not state.is_empty() and int(state.get("until", -1)) >= sim.tick


static func _metadata(sim, id: String, state: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var details := {"class_enchantment": id, "enchantment": id, "source_tile": state.tile,
		"six_origin_order": int(state.order), "trigger_actor": sim._activation.get("actor", state.owner),
		"trigger_tile": sim._activation.get("tile", state.tile)}
	details.merge(extra, true)
	return details


static func _fixed(sim, state: Dictionary, target: Dictionary, amount: int, id: String, origin: Vector2,
		extra: Dictionary = {}) -> int:
	var actor: Dictionary = sim._find_unit(str(state.owner))
	if amount <= 0 or actor.get("hp", 0) <= 0 or target.get("hp", 0) <= 0:
		return 0
	var details := _metadata(sim, id, state, extra)
	details["strike_origin"] = origin
	var before := int(target.hp)
	sim._damage(actor, target, amount, str(state.tile), str(ENCHANTMENTS[id].label), details)
	var actual := before - int(target.hp)
	var activation: Dictionary = state.get("activation", {})
	if actual > 0 and not activation.is_empty() and int(activation.order) != int(sim._activation.get("order", -1)):
		activation.damage += actual
		activation.reason = sim._activation_result(activation)
	return actual


static func _heal(sim, state: Dictionary, recipient: Dictionary, amount: int, id: String, extra: Dictionary = {}) -> int:
	var actor: Dictionary = sim._find_unit(str(state.owner))
	if actor.get("hp", 0) <= 0 or recipient.get("hp", 0) <= 0:
		return 0
	var actual := mini(amount, int(recipient.max_hp) - int(recipient.hp))
	if actual > 0:
		recipient.hp += actual
		sim._emit("heal", "%s restores %d HP to %s." % [ENCHANTMENTS[id].label, actual, recipient.name],
			actor, recipient, id, actual, Vector2.INF, Vector2.INF, _metadata(sim, id, state, extra))
	return actual


static func _cue(sim, id: String, state: Dictionary, target: Dictionary, amount: int, effect: String,
		origin := Vector2.INF, extra: Dictionary = {}) -> void:
	var actor: Dictionary = sim._find_unit(str(state.owner))
	var details := _metadata(sim, id, state, extra)
	details["enchantment_effect"] = effect
	details["contact_points"] = [target.get("pos", Vector2.ZERO)]
	sim._emit("class_enchantment", str(ENCHANTMENTS[id].label), actor, target, str(state.tile), amount,
		origin, Vector2.INF, details)


static func _move_hero(sim, state: Dictionary, hero: Dictionary, landing: Vector2, id: String, start: Vector2,
		extra: Dictionary = {}) -> void:
	if start.distance_squared_to(landing) < 1.0 or not sim._free_position(landing, hero):
		return
	hero.pos = landing
	hero.prev_pos = landing
	hero.velocity = Vector2.ZERO
	hero.impulse = Vector2.ZERO
	hero["last_dash_tick"] = sim.tick
	var actor: Dictionary = sim._find_unit(str(state.owner))
	var motion_details := _metadata(sim, id, state, extra)
	motion_details["mover"] = hero.id
	sim._emit("retreat", str(ENCHANTMENTS[id].label), actor, hero, str(state.tile), roundi(start.distance_to(landing)),
		start, landing, motion_details)
	var cue_details := extra.duplicate()
	cue_details["enchantment_path"] = PackedVector2Array([start, landing])
	_cue(sim, id, state, hero, roundi(start.distance_to(landing)), id, start, cue_details)


static func _actual_event_motion(event: Dictionary, unit: Dictionary) -> bool:
	var start: Vector2 = event.get("from", unit.pos)
	var end: Vector2 = event.get("to", unit.pos)
	return start.distance_squared_to(end) >= 1.0 and Vector2(unit.pos).is_equal_approx(end)


static func _nearest_foe(sim, hero: Dictionary, radius: float) -> Dictionary:
	var foes: Array = sim.units.filter(func(foe: Dictionary): return foe.get("side") != hero.get("side") \
		and foe.get("hp", 0) > 0 and foe.pos.distance_to(hero.pos) <= radius)
	_sort_near(foes, hero.pos)
	return {} if foes.is_empty() else foes[0]


static func _sort_near(units: Array, point: Vector2) -> void:
	units.sort_custom(func(a: Dictionary, b: Dictionary):
		var ad: float = a.pos.distance_squared_to(point)
		var bd: float = b.pos.distance_squared_to(point)
		return str(a.id) < str(b.id) if is_equal_approx(ad, bd) else ad < bd)


static func _away_landing(sim, hero: Dictionary, foe: Dictionary, distance: float) -> Vector2:
	var start: Vector2 = hero.pos
	var direction := Vector2(foe.pos).direction_to(start)
	if direction.is_zero_approx():
		direction = Vector2.LEFT
	var landing := start
	var best_clearance := start.distance_squared_to(foe.pos)
	for angle in [0.0, 0.55, -0.55, 1.05, -1.05, PI * 0.5, -PI * 0.5]:
		var desired: Vector2 = sim._bounded(start + direction.rotated(float(angle)) * distance, float(hero.radius))
		var candidate := _safe_slide(sim, hero, desired)
		var clearance := candidate.distance_squared_to(foe.pos)
		if clearance > best_clearance + 0.001 and sim._free_position(candidate, hero):
			landing = candidate
			best_clearance = clearance
	return landing


static func _safe_slide(sim, hero: Dictionary, desired: Vector2) -> Vector2:
	var start: Vector2 = hero.pos
	var landing: Vector2 = sim._slide_landing(hero, desired)
	if sim._free_position(landing, hero):
		return landing
	# The native swept path stops 3 units from a body's radius, while a legal
	# hero landing needs 5. Back along the same tested route without reversing.
	var distance := start.distance_to(landing)
	var direction := start.direction_to(landing)
	for attempt in range(1, ceili(distance / 2.1) + 1):
		var progress := maxf(0.0, distance - float(attempt) * 2.1)
		if progress < 1.0:
			return start
		var candidate := start + direction * progress
		if sim._free_position(candidate, hero):
			return candidate
	return start


static func _guarding(spec: Dictionary, tile_id := "") -> bool:
	return TileTraits.grants_guard(spec, tile_id)


static func _teleporting(spec: Dictionary, tile_id: String) -> bool:
	return bool(spec.get("blink_strike", false)) or float(spec.get("blink_on_hit_retreat", 0.0)) > 0.0 \
		or float(spec.get("six_skip_distance", 0.0)) > 0.0 or spec.get("family") == "blink" \
		or tile_id in ["blink", "phase_cut", "ward_step", "rift_lunge", "mirror_step", "prism_stride", "sanctuary_gate"]


static func _displacing(spec: Dictionary, tile_id: String) -> bool:
	return float(spec.get("push", 0.0)) > 0.0 or float(spec.get("pull", 0.0)) > 0.0 \
		or float(spec.get("six_orbit_distance", 0.0)) > 0.0 or float(spec.get("six_exchange_radius", 0.0)) > 0.0 \
		or spec.get("family") in ["bash", "pull"] or tile_id in ["pull", "gravity_hook", "hook_bash", "graviton", "event_horizon", "meteor_seal"]


static func _area(spec: Dictionary) -> bool:
	return spec.has("radius") or spec.has("splash") or spec.has("ember_burn_radius") \
		or spec.has("six_tether_damage") or spec.has("stellar_fan_targets") or spec.has("ricochet_targets") \
		or spec.has("ember_chain_targets")


static func _fiery(spec: Dictionary) -> bool:
	for key: String in spec:
		if (key.begins_with("ember_") or key.begins_with("burn_") or key.begins_with("dash_ignite_") \
				or key.begins_with("stellar_fan_burn_")) and (spec[key] is int or spec[key] is float or spec[key] is bool) \
				and float(spec[key]) > 0.0:
			return true
	return false
