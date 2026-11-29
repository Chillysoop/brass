extends SceneTree

const Audio = preload("res://scripts/combat_audio.gd")
const Sim = preload("res://scripts/arena_sim.gd")
const View = preload("res://scripts/arena_view.gd")
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_assets()
	_check_preferences()
	_check_event_policy()
	_check_live_endpoints()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("36 original combat instruments passed import, headroom, preference, real-event, and exact 1x/3x endpoint tests.")
	quit(0 if failures.is_empty() else 1)


func _check_assets() -> void:
	var hashes := {}
	for sound: String in Audio.SOUNDS:
		var path := "res://assets/audio/" + sound + ".wav"
		var stream := load(path) as AudioStreamWAV
		check(stream != null and stream.mix_rate == 44100 and stream.format == AudioStreamWAV.FORMAT_16_BITS,
			"%s imports as native 44.1kHz PCM16." % sound)
		if stream == null:
			continue
		check(stream.get_length() >= .15 and stream.get_length() <= .75, "%s is a compact instrument with a feathered tail." % sound)
		var peak := 0
		for at in range(0, stream.data.size(), 2):
			peak = maxi(peak, absi(stream.data.decode_s16(at)))
		check(peak <= 26870 and peak >= 26800, "%s retains safe normalized headroom without clipping." % sound)
		var hash := FileAccess.get_sha256(path)
		check(not hashes.has(hash), "%s is a distinct original instrument." % sound)
		hashes[hash] = true
	check(hashes.size() == 36, "All thirty-six sound instruments are distinct files.")
	var class_player := Audio.new()
	for root_id: String in Audio.CLASS_RELEASES:
		check(Sim.TILES.has(root_id) and Audio.CLASS_RELEASES[root_id] in Audio.SOUNDS,
			root_id + " selects an imported original class instrument.")
		for tier: Array in Sim.FORGE_FAMILIES[root_id]:
			for tile_id: String in tier:
				check(class_player._release_sound(tile_id, {"style": "shot"}) == Audio.CLASS_RELEASES[root_id],
					tile_id + " keeps its family instrument through all upgrade choices.")
	class_player.free()
	check(.82 * db_to_linear(Audio.MAX_VOICE_DB) * Audio.MAX_VOICES < 1.0,
		"Even ten aligned maximum-gain voices at100percent stay below full scale.")
	var metadata: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/provenance.json"))
	check(metadata.sounds.size() == Audio.SOUNDS.size(), "Repeatable original synthesis provenance covers every sound.")


func _check_preferences() -> void:
	var original_enabled := Audio.enabled()
	var original_volume := Audio.volume_percent()
	Audio.set_enabled(false)
	Audio.set_volume_percent(140)
	check(not Audio.enabled() and Audio.volume_percent() == 100, "Preferences are safely callable before a scene or voice exists, and clamp high volume.")
	var config := ConfigFile.new()
	check(config.load(Audio.SETTINGS_PATH) == OK and config.get_value("combat", "enabled", true) == false
		and config.get_value("combat", "volume", 0) == 100, "Mute and volume save outside expedition slots.")
	Audio.set_volume_percent(-5)
	check(Audio.volume_percent() == 0, "Zero volume is a quiet valid preference.")
	Audio.set_enabled(original_enabled)
	Audio.set_volume_percent(original_volume)


func _check_event_policy() -> void:
	var player := Audio.new()
	root.add_child(player)
	player.allow_playback = false
	var units := [{"id": "hero_1", "side": "hero", "lane": 0, "hp": 100}, {"id": "enemy_1", "side": "enemy", "hp": 100}]
	var hit := {"kind": "hit", "tick": 1, "actor": "hero_1", "target": "enemy_1", "tile": "shot", "amount": 14, "critical": false, "blocked": 0}
	var cue := {"kind": "hero_cast", "tick": 1, "actor": "hero_1", "target": "enemy_1", "tile": "shot"}
	var plans := player.present(units, [hit, hit.duplicate()], [cue], 1)
	check(_sounds(plans).count("rifle_shot") == 1 and _sounds(plans).count("metal_impact") == 1,
		"Multiple real contacts from one activation aggregate to one release and one impact, without a thundering duplicate.")
	check(player.present(units, [hit], [cue], 1).is_empty(), "Repainting the same tick never replays a sound.")
	player.reset()
	var miss := {"kind": "miss", "tick": 1, "actor": "hero_1", "target": "enemy_1", "tile": "shot", "amount": 0}
	plans = player.present(units, [miss], [cue], 1)
	check(_sounds(plans) == ["rifle_shot"], "A missed shot can discharge but cannot invent an impact or critical.")
	for count in range(1, 7):
		var sound: String = player._release_sound("slipstream_volley", {"style": "shot"}, count)
		check(sound == ["rifle_shot", "double_shot", "volley_shot", "volley_four", "volley_five", "volley_six"][count - 1],
			"A real%d-shot volley selects exactly its landed gunshot count, with no shots after an early kill." % count)
	player.reset()
	hit.amount = 0
	hit.blocked = 10
	hit.critical = true
	plans = player.present(units, [hit], [], 1)
	check(_sounds(plans) == ["shield_block"], "A completely absorbed hit sounds like a block, without wounded/critical sounds.")
	player.reset()
	hit.amount = 24
	hit.blocked = 4
	plans = player.present(units, [hit], [], 1)
	check(_sounds(plans).has("critical") and _sounds(plans).has("shield_block") and _sounds(plans).has("metal_impact"),
		"A real critical partially absorbed by Guard layers its three actual results.")
	player.reset()
	var move := {"kind": "teleport", "tick": 1, "actor": "hero_1", "tile": "blink", "from": Vector2(0, 0), "to": Vector2(0, 0)}
	check(player.present(units, [move], [], 1).is_empty(), "A failed or zero-distance teleport is silent.")
	move.to = Vector2(100, 0)
	move.tick = 2
	check(_sounds(player.present(units, [move], [], 2)) == ["teleport"], "Only actual movement emits a mobility sound.")
	check(player.present(units, [hit], [cue], 200).is_empty(), "Seeking a replay position cannot burst old attack audio.")
	player.reset()
	var clips := [[{"beats": 4, "ready": 0, "right_edge": 84, "profile": {"style": "bolt"}}]]
	player.present(units, [], [], 1, clips)
	var preparation_key: String = player._preparations.get("hero_1", "")
	var supplemental := cue.duplicate()
	supplemental.six_supplemental = true
	supplemental.tick = 2
	supplemental.tile = "twin_hex"
	var linked_hit := hit.duplicate()
	linked_hit.tick = 2
	linked_hit.tile = "twin_hex"
	linked_hit.amount = 4
	linked_hit.blocked = 0
	linked_hit.critical = false
	plans = player.present(units, [linked_hit], [supplemental], 2, clips)
	check(not preparation_key.is_empty() and player._preparations.get("hero_1", "") == preparation_key,
		"A later persistent effect cannot cancel its original hero's currently preparing attack.")
	check(_sounds(plans) == ["metal_impact"],
		"A supplemental contact plays only its real impact, without inventing a new weapon release.")
	check(player._voices.is_empty(), "Headless and disabled rendering fixtures create no audio voices.")
	player.free()


func _check_live_endpoints() -> void:
	var view := View.new()
	root.add_child(view)
	view.set_process(false)
	view._combat_audio.allow_playback = false
	var ids := ["shot", "petal_storm", "moonfall", "guard", "wildfire_globe", "blink"]
	var new_forms := 0
	for candidate: String in Sim.TILES:
		if Sim.TILES[candidate].get("base_tile", candidate) in ["ricochet_round", "comet_fan", "slipstream_volley", "killshot", "cinder_dash", "ember_chain", "furnace_orb", "pyreheart"]:
			ids.append(candidate)
			new_forms += 1
	check(new_forms == 72, "All72newupgradeforms have real audio endpoint coverage.")
	for id: String in ids:
		for playback_speed in [1, 3]:
			var tile: Dictionary = Sim.TILES[id]
			var width := int(tile.width)
			var lanes := [[{"id": id, "start": Sim.BEATS - width, "target": "self" if tile.targets == ["self"] else "nearest"}]]
			var sim := Sim.new()
			sim.start(lanes, "solo", {"seed": 43, "heroes": [{"hero": "warden", "hp": 5000, "max_hp": 10000}]})
			for unit: Dictionary in sim.units:
				unit.speed = 0.0
				unit.next_attack = 999999
				unit.pos = Vector2(400 if unit.side == "hero" else 460, 265)
				if unit.side == "enemy":
					unit.hp = 10000
					unit.max_hp = 10000
			view.reset_view(sim.units, lanes)
			var early := false
			while sim.tick < Sim.LOOP_TICKS:
				for step in range(playback_speed):
					if sim.tick >= Sim.LOOP_TICKS:
						break
					var events := sim.step()
					view.present(sim.units, events, sim.tick, sim.visual_cues, playback_speed)
					if sim.tick < Sim.LOOP_TICKS:
						for intent: Dictionary in view._combat_audio.trace:
							early = early or not bool(intent.preparation)
			check(not early, "%s at%dx has no release/impact/movement before the exact beat12 edge." % [id, playback_speed])
			var contacts: Array = view._combat_audio.trace.filter(func(intent: Dictionary): return not bool(intent.preparation))
			check(not contacts.is_empty() and contacts.all(func(intent: Dictionary): return int(intent.tick) == Sim.LOOP_TICKS),
				"%s at%dx gets actual release/effect audio at its final-slot activation." % [id, playback_speed])
			check(view._combat_audio._preparations.is_empty(), "%s cancels preparation at its real activation." % id)
	view.free()


func _sounds(plans: Array[Dictionary]) -> Array:
	return plans.map(func(intent: Dictionary): return intent.sound)


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
