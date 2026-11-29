extends SceneTree

# Separate real AudioServer evidence; headless regression passes must not be
# mistaken for an audible mixer check. Uses an isolated APPDATA when invoked.
const Audio = preload("res://scripts/combat_audio.gd")
const Sim = preload("res://scripts/arena_sim.gd")
const View = preload("res://scripts/arena_view.gd")
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if DisplayServer.get_name() == "headless":
		print("Combat audio real-mixer checks require a non-headless AudioServer run; use combat_audio_test for deterministic event coverage.")
		quit(0)
		return
	var original_enabled := Audio.enabled()
	var original_volume := Audio.volume_percent()
	Audio.set_enabled(true)
	Audio.set_volume_percent(55)
	var stage := Control.new()
	root.add_child(stage)
	current_scene = stage
	var view := View.new()
	stage.add_child(view)
	view.size = Vector2(850, 550)
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	var samples := PackedVector2Array()
	var lanes := [_lane(["reed_cut", "crossed_steel", "still_moon", "petal_storm"]),
		_lane(["ricochet_round", "comet_fan", "slipstream_volley"]),
		_lane(["cinder_dash", "ember_chain", "furnace_orb"])]
	var sim := Sim.new()
	sim.start(lanes, "duo", {"seed": 776, "encounter": "elite", "heroes": [
		{"hero": "duelist", "hp": 1000, "max_hp": 1000},
		{"hero": "starshot", "hp": 1000, "max_hp": 1000},
		{"hero": "cinder_mage", "hp": 1000, "max_hp": 1000}]})
	for unit: Dictionary in sim.units:
		unit.speed = 0
		unit.next_attack = 999999
		unit.pos = Vector2(400 if unit.side == "hero" else 470, 250)
		if unit.side == "enemy":
			unit.hp = 10000
			unit.max_hp = 10000
	view.reset_view(sim.units, lanes)
	var maximum_voices := 0
	while sim.tick < Sim.LOOP_TICKS * 3:
		await physics_frame
		for step in range(3):
			var events := sim.step()
			view.present(sim.units, events, sim.tick, sim.visual_cues, 3)
		maximum_voices = maxi(maximum_voices, view._combat_audio._voices.size())
		if capture.get_frames_available() > 0:
			samples.append_array(capture.get_buffer(capture.get_frames_available()))
	check(maximum_voices > 0 and maximum_voices <= Audio.MAX_VOICES, "Three-hero3x actual simulation uses the bounded audio pool.")
	for voice: AudioStreamPlayer in view._combat_audio._voices:
		check(is_equal_approx(voice.pitch_scale, 1.0), "3x playback never pitch-shifts combat instruments.")
	# Force a dense attack wall at100percent to exercise voice replacement and
	# the analytical ceiling, independently from the quieter normal mix.
	Audio.set_volume_percent(100)
	for repeat in range(8):
		for index in range(Audio.SOUNDS.size()):
			view._combat_audio._play({"sound": Audio.SOUNDS[index], "actor": "stress_%d" % index,
				"tick": repeat, "priority": 5 + index % 6, "gain": 0.0, "preparation": false})
		await create_timer(.065).timeout
		maximum_voices = maxi(maximum_voices, view._combat_audio._voices.size())
		if capture.get_frames_available() > 0:
			samples.append_array(capture.get_buffer(capture.get_frames_available()))
	check(maximum_voices <= Audio.MAX_VOICES, "Dense release/hit/critical walls cannot exceed ten simultaneous instruments.")
	view._combat_audio.set_paused(true)
	check(view._combat_audio._voices.all(func(voice: AudioStreamPlayer): return voice.stream_paused), "Pause freezes current audio tails.")
	view._combat_audio.set_paused(false)
	Audio.set_enabled(false)
	check(view._combat_audio._voices.all(func(voice: AudioStreamPlayer): return not voice.playing), "Muting immediately stops all voices.")
	var peak := 0.0
	var energy := 0.0
	for sample: Vector2 in samples:
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		energy += sample.length_squared()
	var rms := sqrt(energy / maxf(1.0, samples.size() * 2.0))
	check(samples.size() > AudioServer.get_mix_rate() * 2 and rms > .0001, "The real AudioServer captured an actual non-silent mix.")
	check(peak < .99, "Normal3xcombat and max-volume dense stress are free of mixer clipping.")
	check(capture.get_discarded_frames() == 0, "The capture ring buffer loses no mixer frames.")
	var pcm := PackedByteArray()
	pcm.resize(samples.size() * 4)
	for index in range(samples.size()):
		pcm.encode_s16(index * 4, roundi(clampf(samples[index].x, -1, 1) * 32767))
		pcm.encode_s16(index * 4 + 2, roundi(clampf(samples[index].y, -1, 1) * 32767))
	var recording := AudioStreamWAV.new()
	recording.format = AudioStreamWAV.FORMAT_16_BITS
	recording.stereo = true
	recording.mix_rate = roundi(AudioServer.get_mix_rate())
	recording.data = pcm
	recording.save_to_wav("user://combat-audio-runtime-mix.wav")
	var proof := {"frames": samples.size(), "peak": peak, "rms": rms, "max_voices": maximum_voices,
		"three_hero_speed": 3, "dense_stress_volume_percent": 100, "discarded_frames": capture.get_discarded_frames(),
		"new_families_in_actual_simulation": ["ricochet_round", "comet_fan", "slipstream_volley", "cinder_dash", "ember_chain", "furnace_orb"],
		"failures": failures}
	var out := FileAccess.open("user://combat-audio-runtime.json", FileAccess.WRITE)
	out.store_string(JSON.stringify(proof, "\t"))
	out.close()
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	Audio.set_enabled(original_enabled)
	Audio.set_volume_percent(original_volume)
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Real AudioServer3xthree-hero playback and100percent dense stress passed: %d voices, peak %.4f, RMS %.4f, no lost samples." % [maximum_voices, peak, rms])
	quit(0 if failures.is_empty() else 1)


func _lane(ids: Array) -> Array:
	var lane := []
	var at := 0
	for id: String in ids:
		var width: int = Sim.TILES[id].width
		if at + width <= Sim.BEATS:
			lane.append({"id": id, "start": at, "target": "nearest"})
			at += width
	return lane


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
