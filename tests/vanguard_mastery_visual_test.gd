extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Masteries = preload("res://scripts/class_masteries.gd")
const Visuals = preload("res://scripts/vanguard_mastery_visuals.gd")
const Particles = preload("res://scripts/combat_particles.gd")
const Icons = preload("res://scripts/game_icons.gd")
const View = preload("res://scripts/arena_view.gd")
const Audio = preload("res://scripts/combat_audio.gd")
const BEAT := Sim.TICKS_PER_BEAT
const IDS := ["counterweight", "shieldcast", "shelter_reprisal", "wardline", "farpoint", "escort_pennant"]
const CLASSES := ["warden", "warden", "bulwark", "bulwark", "lancer", "lancer"]
const CELL := Vector2i(360, 180)
const PHASES := [0.0, 0.12, 0.32, 0.62, 0.88, 1.0]
var failures: Array[String] = []
var real_effects := {}

class EffectCell extends Node2D:
	var effect: Dictionary
	var phase := 0.0
	func _draw() -> void:
		var route := PackedVector2Array()
		var actual: PackedVector2Array = effect.get("mastery_path", PackedVector2Array())
		if actual.size() >= 2:
			var departure := actual[0]
			var offset := actual[-1] - departure
			for point: Vector2 in actual:
				route.append(Vector2(70, 120) + (point - departure).rotated(-offset.angle()) * 195.0 / maxf(1.0, offset.length()))
		Visuals.draw(self, effect, Vector2(70, 120), Vector2(265, 120), phase, 1.0, {}, route)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_assets()
	var stage := Control.new()
	root.add_child(stage)
	current_scene = stage
	var view := View.new()
	stage.add_child(view)
	view.size = Vector2(856, 500)
	view.set_process(false)
	view._combat_audio.allow_playback = false
	_check_endpoints(view)
	_check_body_and_preparation(view)
	if DisplayServer.get_name() != "headless":
		await _render_gallery()
		await _real_mixer(view)
	else:
		print("Vanguard mastery assets, actual endpoints and body/preparation checked headlessly; GPU pixels and real mixer require the GPU pass.")
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Six vanguard masteries: six SVGs, ten actual passive motifs, normal/final-slot1x3x endpoint events, native body/preparation isolation and two legal three-hero mixer scenarios passed." if DisplayServer.get_name() != "headless" else "Vanguard mastery deterministic presentation checks passed.")
	quit(0 if failures.is_empty() else 1)


func _check_assets() -> void:
	_check(Particles.available() and Visuals.RECIPES.size() == 10, "Ten mastery motifs use the existing original pixel materials.")
	var hashes := {}
	for index in range(IDS.size()):
		var id: String = IDS[index]
		var spec := Masteries.for_class(CLASSES[index], id)
		var key := id.replace("_", "-")
		_check(not spec.is_empty() and spec.get("icon") == key, "%s has its own catalog icon." % id)
		var icon := Icons.icon(key)
		_check(icon != null and icon.resource_path == "res://assets/icons/%s.svg" % key, "%s loads its own actual SVG asset." % id)
		if icon == null:
			continue
		var pixels := icon.get_image()
		var digest := pixels.get_data().hex_encode().sha256_text()
		_check(not hashes.has(digest) and pixels.get_pixel(0, 0).a < 0.05, "%s has distinct art and transparent corners." % id)
		hashes[digest] = id
	for kind: String in Visuals.RECIPES:
		var recipe: Array = Visuals.RECIPES[kind]
		_check(Particles.MATERIALS.has(recipe[0]) and Particles.MATERIALS.has(recipe[1]), "%s selects actual authored pixel materials." % kind)


func _check_endpoints(view: Control) -> void:
	for id: String in IDS:
		for final_slot: bool in [false, true]:
			var traces := []
			for speed in [1, 3]:
				var fixture := _fixture(id, final_slot)
				var sim: Sim = fixture.sim
				var end: int = fixture.end
				view.reset_view(sim.units, fixture.lanes)
				while sim.tick < end - 1:
					var events := sim.step()
					view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
					_collect(events)
				_check(view._effects.all(func(effect: Dictionary):
					return effect.get("mastery_effect") != id), "%s release waits for the real final tile edge." % id)
				var events := sim.step()
				view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
				_collect(events)
				var releases: Array = events.filter(func(event: Dictionary): return event.kind == "vanguard_mastery" and event.get("mastery_effect") == id)
				_check(not releases.is_empty(), "%s has its actual mastery release at%s1x3x endpoint." % [id, "final-slot" if final_slot else "ordinary"])
				for event: Dictionary in releases:
					_check(event.tick == end and event.get("source_tile", "") in Sim.TILES and event.has("trigger_actor") and event.has("trigger_tile"),
						"%s preserves source and trigger metadata at its real edge." % id)
					_check(view._effects.any(func(effect: Dictionary): return effect.get("mastery_effect") == id and effect.age == 0.0),
						"%s enters the passive renderer at age zero on release." % id)
				_check(view._actor_casts.keys().filter(func(actor: String): return actor.begins_with("hero_")).size() <= fixture.lanes.size()
					and view._attack_casts.all(func(cast: Dictionary): return cast.kind != "vanguard_mastery"),
					"Mastery releases never add another animated hero body; real enemy windups retain their own bodies.")
				traces.append(sim.trace.duplicate(true))
			_check(traces[0] == traces[1], "%s normal/final-slot simulation event trace is equal at1x and3x." % id)
	_check(real_effects.size() == 10, "All ten readiness/release motifs came from actual legal casts and blocks (seen%s)." % str(real_effects.keys()))


func _collect(events: Array) -> void:
	for event: Dictionary in events:
		if event.kind == "vanguard_mastery":
			var kind := str(event.get("mastery_effect", ""))
			_check(Visuals.RECIPES.has(kind) and event.get("vanguard_mastery", "") in IDS,
				"Every real mastery event has an authored motif and known identity.")
			real_effects[kind] = event.duplicate()


func _check_body_and_preparation(view: Control) -> void:
	var lanes := [_lane(["slam"], Sim.BEATS - int(Sim.TILES.slam.width))]
	var sim := _sim(lanes, ["warden"], ["counterweight"])
	view.reset_view(sim.units, lanes)
	var actor := str(sim.units[0].id)
	view._actor_casts[actor] = {"tile": "slam", "age": 0.17, "lifetime": 0.8}
	var body: Dictionary = view._actor_casts[actor]
	var tick := 9 * BEAT
	view._combat_audio._last_tick = tick - 1
	view._combat_audio.present(sim.units, [], [], tick, view._hero_clips)
	var preparation: String = view._combat_audio._preparations.get(actor, "")
	_check(not preparation.is_empty(), "A real late wide tile has an active cancellable preparation.")
	if not real_effects.has("shieldcast_ready"):
		return
	var utility: Dictionary = real_effects.shieldcast_ready.duplicate()
	utility.actor = actor
	utility.tick = tick + 1
	var before: int = view._attack_casts.size()
	view.present(sim.units, [utility], tick + 1, [], 3)
	_check(is_same(view._actor_casts.get(actor, {}), body) and view._attack_casts.size() == before,
		"A passive mastery cue never starts another body action or resets current recovery.")
	_check(view._combat_audio._preparations.get(actor, "") == preparation,
		"Quiet mastery readiness preserves another tile's preparation audio.")
	view.playback_paused = true
	var count: int = view._effects.size()
	view._process(2.0)
	_check(view._effects.size() == count, "Pause freezes mastery particles.")
	view.playback_paused = false
	view._actor_casts.clear()
	view._process(2.0)
	_check(view._effects.is_empty(), "Every passive mastery flourish expires after its finite display lifetime.")


func _render_gallery() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CELL.x * PHASES.size(), CELL.y * real_effects.size())
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var kinds: Array = real_effects.keys()
	for row in range(kinds.size()):
		for column in range(PHASES.size()):
			var cell := EffectCell.new()
			cell.effect = real_effects[kinds[row]]
			cell.phase = PHASES[column]
			cell.position = Vector2(column * CELL.x, row * CELL.y)
			viewport.add_child(cell)
			var label := Label.new()
			label.text = "%s · %.2f" % [kinds[row], cell.phase]
			label.position = Vector2(10, 2)
			label.add_theme_font_size_override("font_size", 16)
			label.add_theme_color_override("font_color", Color("#e9c37c"))
			cell.add_child(label)
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var pixels := viewport.get_texture().get_image()
	var signatures := {}
	for row in range(kinds.size()):
		var region := Rect2i(0, row * CELL.y + 30, CELL.x * (PHASES.size() - 1), CELL.y - 30)
		var digest := pixels.get_region(region).get_data().hex_encode().sha256_text()
		_check(not signatures.has(digest), "%s has a distinct textured motion sequence." % kinds[row])
		signatures[digest] = kinds[row]
		_check(_visible(pixels, Rect2i(0, row * CELL.y + 30, CELL.x, CELL.y - 30)) > 15, "%s is visible on its real release frame." % kinds[row])
		_check(_colored(pixels, Rect2i(43, row * CELL.y + 78, 23, 23)) >= 8,
			"%s renders its retained colored SVG, not a freed-texture white placeholder." % kinds[row])
		_check(_visible(pixels, Rect2i(CELL.x * (PHASES.size() - 1), row * CELL.y + 30, CELL.x, CELL.y - 30)) == 0,
			"%s is completely transparent at the finite end." % kinds[row])
	_check(Visuals._icons.size() == 6 and Visuals._icons.values().all(func(texture: Variant): return texture is Texture2D),
		"All six mastery icon Texture2D references remain alive while their canvas commands render.")
	pixels.save_png("user://vanguard-mastery-ten-motifs.png")
	viewport.queue_free()
	await process_frame


func _real_mixer(view: Control) -> void:
	var enabled := Audio.enabled()
	var volume := Audio.volume_percent()
	Audio.set_enabled(true)
	Audio.set_volume_percent(100)
	view._combat_audio.allow_playback = true
	var capture := AudioEffectCapture.new()
	capture.buffer_length = 1.0
	AudioServer.add_bus_effect(0, capture)
	var samples := PackedVector2Array()
	var maximum := 0
	var seen := {}
	for second: bool in [false, true]:
		var fixture := _mixer_fixture(second)
		var sim: Sim = fixture.sim
		_check(sim.units.filter(func(unit: Dictionary): return unit.side == "hero" and unit.has("mastery")).size() == 3,
			"The real mixer uses exactly one legal equipped mastery per hero.")
		view.reset_view(sim.units, fixture.lanes)
		while sim.tick < 2 * Sim.LOOP_TICKS:
			await physics_frame
			for step in range(3):
				var events := sim.step()
				view.present(sim.units, events, sim.tick, sim.visual_cues, 3)
				view._process(1.0 / Sim.TICKS_PER_SECOND / 3.0)
				for event: Dictionary in events:
					if event.kind == "vanguard_mastery":
						seen[event.vanguard_mastery] = true
			maximum = maxi(maximum, view._combat_audio._voices.size())
			if capture.get_frames_available() > 0:
				samples.append_array(capture.get_buffer(capture.get_frames_available()))
	_check(seen.size() == 6, "All six actual masteries proc across the two legal three-hero3x scenarios (seen%s)." % str(seen.keys()))
	_check(maximum > 0 and maximum <= Audio.MAX_VOICES, "Mastery utility notes and actual impacts stay inside the ten-voice pool.")
	var peak := 0.0
	var energy := 0.0
	for sample: Vector2 in samples:
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		energy += sample.length_squared()
	var rms := sqrt(energy / maxf(1.0, samples.size() * 2.0))
	_check(samples.size() > AudioServer.get_mix_rate() and rms > 0.0001 and peak < 0.99, "Actual100-percent audio is non-silent and unclipped.")
	_check(capture.get_discarded_frames() == 0, "The mixer capture drops no sample frames.")
	var proof := {"seen_masteries": seen.keys(), "scenarios": 2, "heroes_per_scenario": 3, "one_mastery_per_hero": true,
		"speed": 3, "volume_percent": 100, "max_voices": maximum, "frames": samples.size(), "peak": peak, "rms": rms,
		"discarded_frames": capture.get_discarded_frames(), "failures": failures}
	var file := FileAccess.open("user://vanguard-mastery-runtime-mix.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(proof, "\t"))
	file.close()
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	Audio.set_enabled(enabled)
	Audio.set_volume_percent(volume)
	view._combat_audio.stop_all()


func _fixture(id: String, final_slot: bool) -> Dictionary:
	var ids := ["slam"] if id == "counterweight" else (["guard", "bash"] if id in ["shieldcast", "shelter_reprisal"] else ["bastion_pulse"] if id == "wardline" else ["phalanx_charge"])
	var width := 0
	for tile: String in ids:
		width += int(Sim.TILES[tile].width)
	var start: int = Sim.BEATS - width - (1 if id == "wardline" else 0) if final_slot else 0
	var classes := ["warden"] if id in ["counterweight", "shieldcast"] else ["bulwark"] if id in ["shelter_reprisal", "wardline"] else ["lancer"]
	var lanes := [_lane(ids, start)]
	if id == "wardline":
		classes.append("warden")
		lanes.append(_lane(["jab"], start + width))
	elif id == "escort_pennant":
		classes.append("warden")
		lanes.append([])
	var sim := _sim(lanes, classes, [id])
	var end: int = (start + width + (1 if id == "wardline" else 0)) * BEAT
	var enemy: Dictionary = sim.units[classes.size()]
	if id == "wardline":
		enemy.pos = Vector2(400, 305)
		enemy.prev_pos = enemy.pos
	elif id == "counterweight":
		sim.units[0].guard = Sim.MAX_GUARD
		_attack(sim, enemy, sim.units[0], end - 2 * BEAT, 10)
	elif id == "shelter_reprisal":
		_attack(sim, enemy, sim.units[0], end - BEAT, 16)
	elif id == "shieldcast":
		_enemy(sim, Vector2(520, 260))
	elif id in ["farpoint", "escort_pennant"]:
		enemy.pos = Vector2(620, 260)
		enemy.prev_pos = enemy.pos
		enemy.hp = 200000
		enemy.max_hp = 200000
		lanes[0][0].target = "highest_hp"
		sim._lanes[0][0].target = "highest_hp"
		if id == "farpoint":
			_enemy(sim, Vector2(745, 260))
		else:
			sim.units[1].pos = Vector2(440, 325)
			sim.units[1].prev_pos = sim.units[1].pos
	return {"sim": sim, "lanes": lanes, "end": end}


func _mixer_fixture(second: bool) -> Dictionary:
	var classes := ["warden", "bulwark", "lancer"]
	var masteries := ["shieldcast", "wardline", "escort_pennant"] if second else ["counterweight", "shelter_reprisal", "farpoint"]
	var lanes := [_lane(["guard", "bash"]), _lane(["bastion_pulse"]), _lane(["phalanx_charge"], 3)] if second \
		else [_lane(["slam"]), _lane(["guard", "bash"]), _lane(["phalanx_charge"], 2)]
	lanes[2][0].target = "highest_hp"
	var sim := _sim(lanes, classes, masteries)
	if second:
		sim.units[0].pos = Vector2(300, 300)
		sim.units[1].pos = Vector2(440, 455)
		sim.units[2].pos = Vector2(300, 390)
		sim.units[3].pos = Vector2(420, 300)
		_enemy(sim, Vector2(540, 300))
	else:
		sim.units[0].pos = Vector2(300, 100)
		sim.units[1].pos = Vector2(300, 300)
		sim.units[2].pos = Vector2(300, 430)
		sim.units[0].guard = Sim.MAX_GUARD
		sim.units[3].pos = Vector2(420, 100)
		_attack(sim, sim.units[3], sim.units[0], BEAT, 10)
		var first := _enemy(sim, Vector2(420, 335))
		_attack(sim, first, sim.units[1], int(BEAT * 0.5), 10)
		var later := _enemy(sim, Vector2(420, 280))
		_attack(sim, later, sim.units[1], 3 * BEAT, 10)
	var point := Vector2(620, 390 if second else 430)
	var charge_target := _enemy(sim, point)
	charge_target.hp = 200000
	charge_target.max_hp = 200000
	_enemy(sim, point + Vector2(125, 0))
	for unit: Dictionary in sim.units:
		unit.prev_pos = unit.pos
	return {"sim": sim, "lanes": lanes}


func _sim(lanes: Array, classes: Array, masteries: Array) -> Sim:
	var heroes := []
	for index in range(classes.size()):
		heroes.append({"hero": classes[index], "hp": 100, "max_hp": 100, "mastery": masteries[index] if index < masteries.size() else ""})
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": 42, "encounter": "opening", "heroes": heroes})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 999999
		unit.impulse = Vector2.ZERO
		unit.velocity = Vector2.ZERO
		unit.pos = Vector2(300, 260 + 45 * int(unit.get("lane", 0))) if unit.side == "hero" else Vector2(420, 260)
		unit.prev_pos = unit.pos
		if unit.side == "enemy":
			unit.hp = 100000
			unit.max_hp = 100000
	return sim


func _attack(sim: Sim, enemy: Dictionary, hero: Dictionary, at: int, damage: int) -> void:
	enemy.attack = {"reach": 180.0, "damage": damage, "cooldown": 999999, "push": 0.0}
	sim._start_enemy_intent(enemy, hero.id, at, "enemy_attack")


func _enemy(sim: Sim, point: Vector2) -> Dictionary:
	sim._add_campaign_enemy("scout", point)
	var enemy: Dictionary = sim.units.back()
	enemy.hp = 100000
	enemy.max_hp = 100000
	enemy.speed = 0.0
	enemy.next_attack = 999999
	return enemy


func _lane(ids: Array, start := 0) -> Array:
	var lane := []
	for id: String in ids:
		lane.append({"id": id, "start": start, "target": "nearest"})
		start += int(Sim.TILES[id].width)
	return lane


func _visible(pixels: Image, region: Rect2i) -> int:
	var image := pixels.get_region(region)
	image.convert(Image.FORMAT_RGBA8)
	var data := image.get_data()
	var count := 0
	for index in range(3, data.size(), 4):
		if data[index] >= 7:
			count += 1
	return count


func _colored(pixels: Image, region: Rect2i) -> int:
	var image := pixels.get_region(region)
	image.convert(Image.FORMAT_RGBA8)
	var data := image.get_data()
	var count := 0
	for index in range(0, data.size(), 4):
		var high := maxi(data[index], maxi(data[index + 1], data[index + 2]))
		var low := mini(data[index], mini(data[index + 1], data[index + 2]))
		if data[index + 3] >= 32 and high - low >= 12:
			count += 1
	return count


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures.append(message)
