extends RefCounted

# Shared positive relics and Duelist mastery rules. All calls happen in the
# existing real-contact pipeline, never from a visual or preparation timer.
const FLURRY := "flurry_spindle"
const BROAD := "broad_edge"
const WIND := "windthread_spool"
const RIPOSTE := "riposte_charm"
const FLURRY_GUARD := 5
const BROAD_BONUS := 4
const BROAD_SPLASH := 6
const BROAD_RADIUS := 110.0
const WIND_GUARD := 6
const RIPOSTE_BONUS := 6
const WINDOW_BEATS := 3
const FLOWING_BONUS := 8
const DRAW_BONUS := 10


static func primary_bonus(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> int:
	var bonus := 0
	var loop: int = sim._loop_index()
	if sim._has_relic(actor, BROAD) and int(sim.TILES[tile_id].width) >= 3 \
			and int(actor.get("broad_edge_loop", -1)) != loop:
		actor["broad_edge_loop"] = loop
		sim._activation["broad_edge_target"] = target.id
		bonus += BROAD_BONUS
		sim._relic_proc(BROAD, "Broad Edge", BROAD_BONUS, actor, target, sim.TILES[tile_id].label,
			0, "+%d damage; strike a nearby enemy for %d" % [BROAD_BONUS, BROAD_SPLASH])
	if sim._has_relic(actor, RIPOSTE) and int(actor.get("riposte_charm_loop", -1)) != loop:
		var blocked_at := int(actor.get("riposte_charm_block_tick", -1))
		if blocked_at >= 0 and sim.tick - blocked_at <= WINDOW_BEATS * sim.TICKS_PER_BEAT:
			actor["riposte_charm_loop"] = loop
			bonus += RIPOSTE_BONUS
			sim._relic_proc(RIPOSTE, "Riposte Charm", RIPOSTE_BONUS, actor, target,
				"Guard absorbed enemy damage", 0, "+%d damage after a Guard block" % RIPOSTE_BONUS)
	return bonus


static func on_contact(sim, actor: Dictionary, target: Dictionary, tile_id: String,
		primary: bool, source_details: Dictionary) -> void:
	if actor.side != "hero" or target.side != "enemy" or actor.hp <= 0 \
			or (not primary and not source_details.get("slash_followup", false)):
		return
	var loop: int = sim._loop_index()
	if sim._has_relic(actor, FLURRY) and int(actor.get("flurry_spindle_loop", -1)) != loop:
		var counts := _loop_counts(actor, "flurry_spindle", loop)
		counts[target.id] = int(counts.get(target.id, 0)) + 1
		if int(counts[target.id]) >= 3:
			actor["flurry_spindle_loop"] = loop
			_grant_relic_guard(sim, actor, target, tile_id, FLURRY, "Flurry Spindle", FLURRY_GUARD)
	if primary and sim._has_relic(actor, WIND) and int(actor.get("windthread_spool_loop", -1)) != loop:
		var moved_at := maxi(int(actor.get("last_dash_tick", -1)), int(actor.get("last_teleport_tick", -1)))
		if moved_at >= 0 and sim.tick - moved_at <= WINDOW_BEATS * sim.TICKS_PER_BEAT:
			actor["windthread_spool_loop"] = loop
			_grant_relic_guard(sim, actor, target, tile_id, WIND, "Windthread Spool", WIND_GUARD)


static func finish_primary(sim, actor: Dictionary, target: Dictionary, tile_id: String) -> void:
	if actor.hp <= 0 or sim._activation.get("broad_edge_target", "") != target.id:
		return
	# Consume before the fixed extra hit so no nested damage can repeat it.
	sim._activation.erase("broad_edge_target")
	var neighbors: Array = sim._splash_neighbors(actor, target, BROAD_RADIUS)
	if neighbors.is_empty():
		return
	sim._sort_by_distance(neighbors, target.pos)
	var neighbor: Dictionary = neighbors[0]
	sim._damage(actor, neighbor, BROAD_SPLASH, tile_id, "Broad Edge", {
		"relic": BROAD, "source_tile": tile_id,
	})


static func on_guard_block(sim, hero: Dictionary, blocked: int) -> void:
	if blocked > 0 and hero.hp > 0 and sim._has_relic(hero, RIPOSTE):
		hero["riposte_charm_block_tick"] = sim.tick


static func mastery_bonus(sim, actor: Dictionary, target: Dictionary, tile_id: String, mastery: Dictionary) -> int:
	if sim._activation.get("target", "") != target.id:
		return 0
	var bonus := 0
	match str(mastery.trigger):
		"same_target_third":
			# Interleaved targets retain their own counts within this loop. A flurry
			# reaches this primary-only hook once, regardless of its cut count.
			var counts := _loop_counts(actor, "flowing_steel", sim._loop_index())
			counts[target.id] = int(counts.get(target.id, 0)) + 1
			if int(counts[target.id]) == 3:
				bonus = FLOWING_BONUS
		"prepared_windup":
			if int(sim.TILES[tile_id].width) >= 4 and not str(target.intent).is_empty() and int(target.intent_tick) >= sim.tick:
				bonus = DRAW_BONUS
	if bonus > 0:
		actor["mastery_loop"] = sim._loop_index()
		sim._record_mastery("%s adds %d damage." % [mastery.label, bonus])
	return bonus


static func _loop_counts(actor: Dictionary, key: String, loop: int) -> Dictionary:
	var epoch := key + "_count_loop"
	var counts_key := key + "_counts"
	if int(actor.get(epoch, -1)) != loop:
		actor[epoch] = loop
		actor[counts_key] = {}
	return actor[counts_key]


static func _grant_relic_guard(sim, actor: Dictionary, target: Dictionary, tile_id: String,
		id: String, label: String, amount: int) -> void:
	var gain := mini(amount, sim.MAX_GUARD - int(actor.guard))
	sim._guard(actor, amount, tile_id, actor, false)
	sim._relic_proc(id, label, gain, actor, target, sim.TILES[tile_id].label,
		0, "Gained %d Guard" % gain)
