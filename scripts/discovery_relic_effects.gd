extends RefCounted

const Catalog = preload("res://scripts/discovery_relics.gd")
const WAKE := "wakehook_spool"
const OVERFLOW := "overflow_lantern"
const MERCY := "mercy_distiller"
const ECHO := "echo_prism"
const PALIMPSEST := "palimpsest_seal"
const CADENCE := "cadence_wheel"
const BREAKWATER := "breakwater_seed"
const SANCTUARY := "sanctuary_censer"
const SPENT_EVENTS := ["mark_spent", "chorus_mark_spent", "chorus_guard", "rune_charge_spent",
	"ranged_followup_spent", "duel_kill_spent", "lance_return_spent", "lance_travel_spent"]


static func attack_reach(sim, actor: Dictionary, tile_id: String, reach: float) -> float:
	if int(sim.TILES.get(tile_id, {}).get("damage", 0)) <= 0:
		return reach
	var blessing: Dictionary = actor.get("discovery_reach", {})
	if _live(sim, blessing) and int(blessing.get("hits", 0)) > 0:
		return reach + 80.0
	return reach


static func prepare_primary(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	if not _hero_contact(sim, actor, target, tile_id):
		return
	if sim._has_relic(actor, PALIMPSEST):
		sim._activation["discovery_marked"] = _marked(sim, target)
	if sim._has_relic(actor, ECHO):
		var charges := {}
		for key: String in ["six_fracture", "six_skip_bonus", "six_resonance"]:
			var state: Dictionary = actor.get(key, {})
			if _live(sim, state) and int(state.get("amount", 0)) > 0:
				charges[key] = true
		sim._activation["discovery_prior_charges"] = charges
		sim._activation["discovery_passive_rune"] = bool(actor.get("rune_charged", false))
	if not _ready(sim, actor, WAKE) or _recent_displacement(sim, target, 3) < 50.0:
		return
	var others := _others(sim, actor, target, 180.0)
	if others.is_empty():
		return
	var other: Dictionary = others[0]
	var resistance := clampf(float(other.get("attack", {}).get("displacement", 1.0)), 0.0, 1.0)
	if resistance <= 0.0:
		return
	var departure: Vector2 = other.pos
	var desired: Vector2 = sim._bounded(departure + departure.direction_to(target.pos) * 60.0 * resistance, other.radius)
	var landing: Vector2 = sim._slide_landing(other, desired)
	if departure.distance_squared_to(landing) < 1.0:
		return
	_spend(sim, actor, WAKE)
	var preserved_push: Dictionary = other.get("collision_push", {}).duplicate()
	var force := sqrt(2.0 * sim.IMPULSE_DECAY * departure.distance_to(landing)) / resistance
	var first_event: int = sim.trace.size()
	sim._displace("pull", actor, other, tile_id, landing - departure, force, landing)
	for index in range(first_event, sim.trace.size()):
		var event: Dictionary = sim.trace[index]
		if event.kind == "pull" and event.actor == actor.id and event.target == other.id and event.tile == tile_id:
			event["discovery_relic"] = WAKE
			event["source_tile"] = tile_id
			break
	# A free extra pull cannot cancel an already earned collision payload.
	if not preserved_push.is_empty():
		other["collision_push"] = preserved_push
	other.pos = landing
	other.prev_pos = landing
	other.velocity = Vector2.ZERO
	other.impulse = Vector2.ZERO
	_proc(sim, WAKE, _source(sim, actor, tile_id), other, roundi(departure.distance_to(landing)),
		"wake", "Pulled a neighboring foe along the wake", departure)


static func finish_activation(sim, actor: Dictionary, tile_id: String) -> void:
	if actor.hp <= 0 or sim._activation.get("status") != "landed":
		return
	var tile: Dictionary = sim.TILES[tile_id]
	if _ready(sim, actor, SANCTUARY) and int(tile.damage) == 0:
		_spend(sim, actor, SANCTUARY)
		actor["discovery_sanctuary"] = _source(sim, actor, tile_id, 8)
		_proc(sim, SANCTUARY, actor.discovery_sanctuary, actor, 1, "sanctuary_ready", "Readied a later splash")
	if not sim._has_relic(actor, CADENCE):
		return
	if int(actor.get("discovery_width_loop", -1)) != sim._loop_index():
		actor["discovery_width_loop"] = sim._loop_index()
		actor["discovery_widths"] = []
	var widths: Array = actor.discovery_widths
	if int(tile.width) not in widths:
		widths.append(int(tile.width))
	if widths.size() >= 3 and _ready(sim, actor, CADENCE):
		_spend(sim, actor, CADENCE)
		actor["discovery_cadence"] = _source(sim, actor, tile_id, 8)
		_proc(sim, CADENCE, actor.discovery_cadence, actor, 1, "cadence_ready", "Readied a later repeating strike")


static func on_event(sim, event: Dictionary, actor: Dictionary, target: Dictionary) -> void:
	if event.has("discovery_relic"):
		return
	var tile_id := str(event.get("source_tile", event.get("tile", "")))
	if str(event.kind) in SPENT_EVENTS and actor.get("side") == "hero" and sim._has_relic(actor, ECHO) \
			and sim._activation.get("actor") == actor.get("id") and sim._activation.get("tile") == tile_id:
		sim._activation["discovery_spent_charge"] = true
	if event.kind != "heal" or int(event.get("amount", 0)) <= 0 \
			or not sim.TILES.has(tile_id) or (not sim.TILES.has(str(event.tile)) and event.tile != "apothecary") \
			or actor.get("side") != "hero" or target.get("side") != "hero" or not _ready(sim, actor, MERCY):
		return
	var candidates: Array = sim.units.filter(func(ally: Dictionary):
		return ally.side == actor.side and ally.hp > 0 and ally.id != target.id and ally.hp < ally.max_hp)
	if candidates.is_empty():
		return
	candidates.sort_custom(_more_missing)
	_spend(sim, actor, MERCY)
	var amount := mini(4, ceili(int(event.amount) * 0.5))
	var source := _source(sim, actor, tile_id, 0, event)
	var actual := _heal(sim, source, candidates[0], amount, MERCY)
	_proc(sim, MERCY, source, candidates[0], actual, "mercy", "Relayed %d HP to a different hero" % actual, target.pos)


static func on_heal_attempt(sim, actor: Dictionary, recipient: Dictionary, tile_id: String,
		attempted: int, restored: int, details: Dictionary = {}) -> void:
	if attempted <= restored or attempted <= 0 or actor.get("side") != "hero" \
			or actor.get("hp", 0) <= 0 or recipient.get("hp", 0) <= 0 or not sim.TILES.has(tile_id) \
			or details.has("discovery_relic") or not _ready(sim, actor, OVERFLOW):
		return
	_spend(sim, actor, OVERFLOW)
	var next := _source(sim, actor, tile_id, 8, details)
	next["hits"] = 2
	var previous: Dictionary = recipient.get("discovery_reach", {})
	if _live(sim, previous):
		next.hits = maxi(2, int(previous.get("hits", 0)))
		next.until = maxi(int(next.until), int(previous.until))
	recipient["discovery_reach"] = next
	_proc(sim, OVERFLOW, next, recipient, attempted - restored, "overflow", "Surplus healing readies 80 extra reach for 2 hits")


static func on_strip(sim, actor: Dictionary, victim: Dictionary, tile_id: String, amount: int) -> void:
	if amount <= 0 or not _hero_contact(sim, actor, victim, tile_id) or not _ready(sim, actor, BREAKWATER):
		return
	var candidates: Array = sim.units.filter(func(ally: Dictionary):
		return ally.side == actor.side and ally.hp > 0 and ally.hp < ally.max_hp and ally.pos.distance_to(victim.pos) <= 180.0)
	if candidates.is_empty():
		return
	candidates.sort_custom(_more_missing)
	_spend(sim, actor, BREAKWATER)
	var source := _source(sim, actor, tile_id)
	var actual := _heal(sim, source, candidates[0], 4, BREAKWATER)
	_proc(sim, BREAKWATER, source, candidates[0], actual, "breakwater", "Stripped Guard blooms into %d HP" % actual, victim.pos)


static func on_damage(sim, actor: Dictionary, target: Dictionary, tile_id: String, dealt: int,
		primary: bool, details: Dictionary) -> void:
	if actor.get("side") != "hero" or actor.get("hp", 0) <= 0 or target.get("side") != "enemy" \
			or not sim.TILES.has(tile_id) or details.has("discovery_relic"):
		return
	if primary:
		var primary_killed: bool = target.hp <= 0
		_consume_reach(sim, actor)
		if dealt > 0:
			_release_phantoms(sim, actor, target, tile_id)
			_release_cadence(sim, actor, target, tile_id, dealt)
			_release_sanctuary(sim, actor, target, tile_id)
			if primary_killed and bool(sim._activation.get("discovery_marked", false)):
				_inherit_mark(sim, actor, target, tile_id)
	var stored := bool(details.get("chorus_echo", false)) \
		or str(details.get("six_contact", "")) in ["repeater", "link", "lattice", "sigil"]
	if primary:
		stored = stored or bool(sim._activation.get("discovery_spent_charge", false)) \
			or (bool(sim._activation.get("discovery_passive_rune", false)) and not bool(actor.get("rune_charged", false)))
		var before: Dictionary = sim._activation.get("discovery_prior_charges", {})
		for key: String in before:
			stored = stored or not actor.has(key)
	if dealt <= 0 or not stored or not _ready(sim, actor, ECHO):
		return
	var others := _others(sim, actor, target, 140.0)
	if others.is_empty():
		return
	_spend(sim, actor, ECHO)
	var source := _source(sim, actor, tile_id, 0, details)
	var actual := _fixed(sim, source, others[0], mini(6, ceili(dealt * 0.5)), ECHO, target.pos)
	_proc(sim, ECHO, source, others[0], actual, "echo", "Forked %d HP damage" % actual, target.pos)


static func _consume_reach(sim, actor: Dictionary) -> void:
	var blessing: Dictionary = actor.get("discovery_reach", {})
	if not _live(sim, blessing):
		actor.erase("discovery_reach")
		return
	if int(blessing.order) == int(sim._activation.order):
		return
	blessing.hits -= 1
	if blessing.hits <= 0:
		actor.erase("discovery_reach")


static func _release_cadence(sim, actor: Dictionary, target: Dictionary, trigger_tile: String, dealt: int) -> void:
	var state: Dictionary = actor.get("discovery_cadence", {})
	if not _later(sim, state) or target.hp <= 0:
		return
	actor.erase("discovery_cadence")
	var actual := _fixed(sim, state, target, mini(8, ceili(dealt * 0.5)), CADENCE, sim._attack_origin(actor), trigger_tile)
	_proc(sim, CADENCE, state, target, actual, "cadence", "Repeated %d HP damage" % actual, sim._attack_origin(actor))


static func _release_sanctuary(sim, actor: Dictionary, target: Dictionary, trigger_tile: String) -> void:
	var state: Dictionary = actor.get("discovery_sanctuary", {})
	if not _later(sim, state):
		return
	var others := _others(sim, actor, target, 110.0)
	if others.is_empty():
		return
	actor.erase("discovery_sanctuary")
	var actual := _fixed(sim, state, others[0], 4, SANCTUARY, target.pos, trigger_tile)
	_proc(sim, SANCTUARY, state, others[0], actual, "sanctuary", "A readied splash dealt %d HP damage" % actual, target.pos)


static func _release_phantoms(sim, triggering: Dictionary, target: Dictionary, trigger_tile: String) -> void:
	var marks: Dictionary = target.get("discovery_phantoms", {})
	for owner_id: String in marks.keys():
		var state: Dictionary = marks[owner_id]
		if not _live(sim, state):
			marks.erase(owner_id)
			continue
		if not _later(sim, state) or target.hp <= 0:
			continue
		var owner: Dictionary = sim._find_unit(owner_id)
		if owner.get("hp", 0) <= 0 or owner.side != triggering.side:
			continue
		marks.erase(owner_id)
		var actual := _fixed(sim, state, target, 8, PALIMPSEST, target.pos, trigger_tile)
		_proc(sim, PALIMPSEST, state, target, actual, "palimpsest", "A phantom mark released %d HP damage" % actual, target.pos)


static func _inherit_mark(sim, actor: Dictionary, defeated: Dictionary, tile_id: String) -> void:
	if not _ready(sim, actor, PALIMPSEST):
		return
	var others := _others(sim, actor, defeated, 220.0)
	if others.is_empty():
		return
	_spend(sim, actor, PALIMPSEST)
	var state := _source(sim, actor, tile_id, 4)
	others[0].get_or_add("discovery_phantoms", {})[actor.id] = state
	_proc(sim, PALIMPSEST, state, others[0], 1, "palimpsest_ready", "A phantom mark passes to another foe", defeated.pos)


static func _marked(sim, target: Dictionary) -> bool:
	for key: String in ["arsenal_mark", "ally_mark", "cantor_mark", "chorus_echo"]:
		var mark: Dictionary = target.get(key, {})
		if not mark.is_empty() and int(mark.get("expires", -1)) >= sim.tick:
			return true
	for mark: Dictionary in target.get("six_lattices", {}).values():
		if _live(sim, mark):
			return true
	for mark: Dictionary in target.get("discovery_phantoms", {}).values():
		if _live(sim, mark):
			return true
	for owner: Dictionary in sim.units:
		var link: Dictionary = owner.get("six_link", {})
		if owner.get("hp", 0) > 0 and _live(sim, link) and int(link.get("charges", 0)) > 0 \
				and target.id in [link.get("first", ""), link.get("second", "")]:
			return true
	return sim._towline_mark.get("target", "") == target.id and int(sim._towline_mark.get("expires", -1)) >= sim.tick


static func _recent_displacement(sim, target: Dictionary, beats: int) -> float:
	var distance := 0.0
	for step: Dictionary in target.get("six_displacements", []):
		if int(step.tick) >= sim.tick - beats * sim.TICKS_PER_BEAT:
			distance += float(step.distance)
	return distance


static func _others(sim, actor: Dictionary, target: Dictionary, radius: float) -> Array:
	var enemies: Array = sim.units.filter(func(enemy: Dictionary):
		return enemy.side != actor.side and enemy.hp > 0 and enemy.id != target.id and enemy.pos.distance_to(target.pos) <= radius)
	enemies.sort_custom(func(a: Dictionary, b: Dictionary):
		var ad: float = a.pos.distance_squared_to(target.pos)
		var bd: float = b.pos.distance_squared_to(target.pos)
		return a.id < b.id if is_equal_approx(ad, bd) else ad < bd)
	return enemies


static func _more_missing(a: Dictionary, b: Dictionary) -> bool:
	var am := int(a.max_hp) - int(a.hp)
	var bm := int(b.max_hp) - int(b.hp)
	return a.id < b.id if am == bm else am > bm


static func _hero_contact(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> bool:
	return actor.get("side") == "hero" and target.get("side") == "enemy" and actor.get("hp", 0) > 0 \
		and target.get("hp", 0) > 0 \
		and sim.TILES.has(tile_id) and sim._activation.get("actor") == actor.get("id") \
		and sim._activation.get("tile") == tile_id


static func _ready(sim, actor: Dictionary, id: String) -> bool:
	return actor.get("hp", 0) > 0 and sim._has_relic(actor, id) \
		and int(actor.get("discovery_spent", {}).get(id, -1)) != sim._loop_index()


static func _spend(sim, actor: Dictionary, id: String) -> void:
	actor.get_or_add("discovery_spent", {})[id] = sim._loop_index()


static func _live(sim, state: Dictionary) -> bool:
	return not state.is_empty() and int(state.get("until", -1)) >= sim.tick


static func _later(sim, state: Dictionary) -> bool:
	return _live(sim, state) and int(state.get("order", -1)) != int(sim._activation.get("order", -1))


static func _source(sim, actor: Dictionary, tile_id: String, beats := 0, details: Dictionary = {}) -> Dictionary:
	var order := int(details.get("six_origin_order", details.get("discovery_origin_order", sim._activation.get("order", -1))))
	var activation: Dictionary = {}
	if sim._activation.get("actor") == actor.get("id") and sim._activation.get("tile") == tile_id \
			and int(sim._activation.get("order", -1)) == order:
		activation = sim._activation
	else:
		for entry: Dictionary in sim.activations:
			if entry.get("actor") == actor.get("id") and entry.get("tile") == tile_id and int(entry.get("order", -2)) == order:
				activation = entry
				break
	return {"owner": actor.id, "tile": tile_id, "order": order, "activation": activation,
		"until": sim.tick + beats * sim.TICKS_PER_BEAT}


static func _fixed(sim, state: Dictionary, target: Dictionary, amount: int, id: String,
		origin: Vector2, trigger_tile := "") -> int:
	var actor: Dictionary = sim._find_unit(str(state.owner))
	if amount <= 0 or actor.get("hp", 0) <= 0 or target.get("hp", 0) <= 0:
		return 0
	var before := int(target.hp)
	var details := {"discovery_relic": id, "source_tile": state.tile, "six_origin_order": int(state.order),
		"trigger_tile": trigger_tile if not trigger_tile.is_empty() else sim._activation.get("tile", ""),
		"trigger_actor": sim._activation.get("actor", ""), "strike_origin": origin}
	sim._damage(actor, target, amount, str(state.tile), str(Catalog.RELICS[id].label), details)
	var actual := before - int(target.hp)
	var activation: Dictionary = state.get("activation", {})
	if actual > 0 and not activation.is_empty() and int(activation.order) != int(sim._activation.get("order", -1)):
		activation.damage += actual
		activation.reason = sim._activation_result(activation)
	return actual


static func _heal(sim, state: Dictionary, recipient: Dictionary, amount: int, id: String) -> int:
	var actor: Dictionary = sim._find_unit(str(state.owner))
	if actor.get("hp", 0) <= 0 or recipient.get("hp", 0) <= 0:
		return 0
	var restored := mini(amount, int(recipient.max_hp) - int(recipient.hp))
	if restored > 0:
		recipient.hp += restored
		sim._emit("heal", "%s restores %d HP to %s." % [Catalog.RELICS[id].label, restored, recipient.name],
			actor, recipient, id, restored, Vector2.INF, Vector2.INF,
			{"discovery_relic": id, "source_tile": state.tile, "six_origin_order": int(state.order)})
	return restored


static func _proc(sim, id: String, state: Dictionary, recipient: Dictionary, amount: int,
		effect: String, message: String, origin := Vector2.INF) -> void:
	var actor: Dictionary = sim._find_unit(str(state.owner))
	var source: String = str(state.tile)
	var metadata := {"discovery_relic": id, "discovery_effect": effect, "source_tile": source,
		"discovery_origin_order": int(state.order), "trigger_tile": sim._activation.get("tile", ""),
		"trigger_actor": sim._activation.get("actor", ""), "contact_points": [recipient.pos]}
	sim._relic_proc(id, str(Catalog.RELICS[id].label), amount, actor, recipient,
		str(sim.TILES.get(source, {}).get("label", "Tile")), sim._beat(), message, origin, metadata)
	# The generic proc reporter defaults to the currently triggering tile; stored
	# discovery effects retain the tile that originally readied them instead.
	var event: Dictionary = sim.trace.back()
	event["source_tile"] = source
