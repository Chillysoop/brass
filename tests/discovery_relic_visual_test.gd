extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Catalog = preload("res://scripts/discovery_relics.gd")
const Visuals = preload("res://scripts/discovery_relic_visuals.gd")
const Particles = preload("res://scripts/combat_particles.gd")
const Icons = preload("res://scripts/game_icons.gd")
const View = preload("res://scripts/arena_view.gd")
const Audio = preload("res://scripts/combat_audio.gd")
const BEAT := Sim.TICKS_PER_BEAT
const CELL := Vector2i(360, 180)
const PHASES := [0.0, 0.12, 0.32, 0.62, 0.88, 1.0]
const IDS_BY_EFFECT := {"wake": "wakehook_spool", "overflow": "overflow_lantern", "mercy": "mercy_distiller",
	"echo": "echo_prism", "palimpsest_ready": "palimpsest_seal", "palimpsest": "palimpsest_seal",
	"cadence_ready": "cadence_wheel", "cadence": "cadence_wheel", "breakwater": "breakwater_seed",
	"sanctuary_ready": "sanctuary_censer", "sanctuary": "sanctuary_censer"}
var failures: Array[String] = []
var real_effects := {}

class EffectCell extends Node2D:
	var effect: Dictionary
	var phase := 0.0
	func _draw() -> void:
		Visuals.draw(self, effect, Vector2(70, 120), Vector2(265, 120), phase, 1.0)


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
	_check_real_endpoints(view)
	_check_passive_body_and_preparation(view)
	if DisplayServer.get_name() != "headless":
		await _render_gallery()
		await _real_mixer(view)
	else:
		print("Discovery relic assets and real endpoint/body/audio plans checked headlessly; separate GPU pixels/mixer required.")
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Eight discovery relics: actual8-ID/11-motif endpoints at1x/3x, native body/preparation isolation, distinct transparent icons/portraits, bounded texture fades and real three-hero mixer passed." if DisplayServer.get_name() != "headless" else "Discovery relic deterministic asset/endpoint/presentation checks passed.")
	quit(0 if failures.is_empty() else 1)


func _check_assets() -> void:
	_check(Particles.available() and Visuals.RECIPES.size() == 11, "The eleven passive motifs use the installed original textured particle atlas.")
	var icon_hashes := {}
	var portrait_hashes := {}
	for id: String in Catalog.IDS:
		var key := id.replace("_", "-")
		var path := "res://assets/relics/%s.png" % key
		var art := Icons.relic_art(id)
		var icon := Icons.icon(Icons.relic(id))
		_check(ResourceLoader.exists(path, "Texture2D") and art != null and art.resource_path == path,
			"%s has its own actual painted portrait, not a fallback icon." % id)
		_check(icon != null and Icons.relic(id) == key, "%s has its own compact SVG icon." % id)
		if art == null or icon == null:
			continue
		for entry: Array in [[icon, icon_hashes, "icon"], [art, portrait_hashes, "portrait"]]:
			var pixels: Image = entry[0].get_image()
			var digest := pixels.get_data().hex_encode().sha256_text()
			_check(not entry[1].has(digest), "%s has a distinct%s." % [id, entry[2]])
			entry[1][digest] = id
			_check(pixels.detect_alpha() != Image.ALPHA_NONE and pixels.get_pixel(0, 0).a < 0.05,
				"%s%s has transparent outside pixels." % [id, entry[2]])
	for kind: String in Visuals.RECIPES:
		var recipe: Array = Visuals.RECIPES[kind]
		_check(Particles.MATERIALS.has(recipe[0]) and Particles.MATERIALS.has(recipe[1]) and IDS_BY_EFFECT.has(kind),
			"%s selects valid authored pixel materials and a real relic identity." % kind)


func _check_real_endpoints(view: Control) -> void:
	var rows := [
		{"id": "wakehook_spool", "effect": "wake", "classes": ["breaker"], "tiles": [["thunder_roll"]]},
		{"id": "overflow_lantern", "effect": "overflow", "classes": ["warden"], "tiles": [["first_aid"]]},
		{"id": "mercy_distiller", "effect": "mercy", "classes": ["warden", "duelist"], "tiles": [["first_aid"], []]},
		{"id": "echo_prism", "effect": "echo", "classes": ["warden"], "tiles": [["signal_flare", "shot"]]},
		{"id": "palimpsest_seal", "effect": "palimpsest", "classes": ["warden"], "tiles": [["signal_flare", "shot", "shot"]]},
		{"id": "cadence_wheel", "effect": "cadence", "classes": ["warden"], "tiles": [["phase_needle", "shot", "brass_crescendo", "shot"]]},
		{"id": "breakwater_seed", "effect": "breakwater", "classes": ["warden", "duelist"], "tiles": [["breaker_maul"], []]},
		{"id": "sanctuary_censer", "effect": "sanctuary", "classes": ["warden"], "tiles": [["guard", "shot"]]},
	]
	for row: Dictionary in rows:
		for final_slot: bool in [false, true]:
			for speed in [1, 3]:
				var width := 0
				for id: String in row.tiles[0]:
					width += int(Sim.TILES[id].width)
				var start: int = Sim.BEATS - width if final_slot else 0
				var lanes := []
				for tiles: Array in row.tiles:
					lanes.append(_lane(tiles, start))
				var sim := _sim(lanes, row.classes, [row.id])
				if row.id == "wakehook_spool":
					_enemy(sim, Vector2(610, 260))
				elif row.id in ["echo_prism", "sanctuary_censer", "palimpsest_seal"]:
					_enemy(sim, Vector2(500, 260))
					if row.id == "palimpsest_seal":
						sim.units[1].hp = 25
				elif row.id == "mercy_distiller":
					sim.units[0].hp = 95
					sim.units[1].hp = 50
				elif row.id == "breakwater_seed":
					sim.units[1].hp = 50
					sim.units[2].guard = 5
				var end: int = (start + width) * BEAT
				view.reset_view(sim.units, lanes)
				while sim.tick < end - 1:
					var events := sim.step()
					view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
				_check(view._effects.all(func(effect: Dictionary):
					return effect.get("discovery_effect") != row.effect), "%s has no final effect before its true endpoint." % row.id)
				var events := sim.step()
				view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
				var effects: Array = view._effects.filter(func(effect: Dictionary):
					return effect.get("discovery_effect") == row.effect and int(effect.tick) == end)
				_check(effects.size() == 1 and effects[0].kind == "discovery_relic", "%s has one correctly timed dedicated relic flourish at%d×." % [row.id, speed])
				for event: Dictionary in sim.trace:
					if event.kind == "relic_proc" and event.has("discovery_relic"):
						var kind: String = event.discovery_effect
						_check(event.source_tile in Sim.TILES and event.has("contact_points") and Visuals.RECIPES.has(kind),
							"%s uses real source/contact metadata for%s." % [row.id, kind])
						real_effects[kind] = event.duplicate()
				_check(view._actor_casts.size() <= row.classes.size(), "Passive relics never add another animated hero body.")
	_check(real_effects.size() == 11, "All eleven passive release/readiness motifs came from actual legal combat casts.")


func _check_passive_body_and_preparation(view: Control) -> void:
	var lanes := [_lane(["keystone_blow"], 7)]
	var sim := _sim(lanes, ["rune_smith"], [])
	view.reset_view(sim.units, lanes)
	var actor := str(sim.units[0].id)
	view._actor_casts[actor] = {"tile": "keystone_blow", "age": 0.17, "lifetime": 0.8}
	var body: Dictionary = view._actor_casts[actor]
	var tick := 9 * BEAT
	view._combat_audio._last_tick = tick - 1
	view._combat_audio.present(sim.units, [], [], tick, view._hero_clips)
	var preparation: String = view._combat_audio._preparations.get(actor, "")
	_check(not preparation.is_empty(), "A real long hammer timeline has an active cancellable preparation.")
	var utility: Dictionary = real_effects["cadence_ready"].duplicate()
	utility.actor = actor
	utility.tick = tick + 1
	var before: int = view._attack_casts.size()
	view.present(sim.units, [utility], tick + 1, [], 3)
	_check(is_same(view._actor_casts.get(actor, {}), body) and view._attack_casts.size() == before,
		"A stored relic flourish neither creates a body nor resets the actor's current pose/recovery.")
	_check(view._combat_audio._preparations.get(actor, "") == preparation,
		"A quiet relic readiness note preserves another ability's full preparation sound.")
	view.playback_paused = true
	var count: int = view._effects.size()
	view._process(2.0)
	_check(view._effects.size() == count, "Paused passive particles retain their finite clock.")
	view.playback_paused = false
	view._actor_casts.clear()
	view._process(2.0)
	_check(view._effects.is_empty(), "Relic flourishes expire after their bounded0.52-second display lifetime.")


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
		_check(not signatures.has(digest), "%s has a distinct rendered textured motion sequence." % kinds[row])
		signatures[digest] = kinds[row]
		_check(_visible(pixels, Rect2i(0, row * CELL.y + 30, CELL.x, CELL.y - 30)) > 15, "%s is visible on the actual release frame." % kinds[row])
		_check(_colored(pixels, Rect2i(44, row * CELL.y + 80, 21, 21)) >= 8,
			"%s renders its actual colored SVG rather than a freed-texture white placeholder." % kinds[row])
		_check(_visible(pixels, Rect2i(CELL.x * (PHASES.size() - 1), row * CELL.y + 30, CELL.x, CELL.y - 30)) == 0,
			"%s is fully transparent at its finite end, without lingering geometry." % kinds[row])
	pixels.save_png("user://discovery-relic-eleven-motifs.png")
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
	var lanes := [_lane(["breaker_maul", "thunder_roll", "guard", "shot"]),
		_lane(["twin_hex", "shot", "lattice_bolt", "orbiting_sigil", "shot"]),
		_lane(["prism_tonic", "renewal_dart", "first_aid", "shot"])]
	var sim := _sim(lanes, ["breaker", "hexwright", "apothecary"], Catalog.IDS)
	sim.units[0].hp = 95
	sim.units[1].hp = 90
	var first: Dictionary = sim.units[3]
	first.hp = 30
	first.guard = 20
	first.pos = Vector2(420, 260)
	var second := _enemy(sim, Vector2(600, 260))
	second.guard = 100
	_enemy(sim, Vector2(800, 260))
	for hero: Dictionary in sim.units:
		if hero.side == "hero":
			hero.speed = 165.0
	view.reset_view(sim.units, lanes)
	var samples := PackedVector2Array()
	var max_voices := 0
	var seen := {}
	while sim.tick < 3 * Sim.LOOP_TICKS:
		await physics_frame
		for step in range(3):
			var events := sim.step()
			view.present(sim.units, events, sim.tick, sim.visual_cues, 3)
			view._process(1.0 / Sim.TICKS_PER_SECOND / 3.0)
			for event: Dictionary in events:
				if event.kind == "relic_proc" and event.has("discovery_relic"):
					seen[event.tile] = true
		max_voices = maxi(max_voices, view._combat_audio._voices.size())
		if capture.get_frames_available() > 0:
			samples.append_array(capture.get_buffer(capture.get_frames_available()))
	_check(seen.size() == 8, "All eight equipped relics really proc in the three-hero3x mixer battle (seen%s)." % str(seen.keys()))
	_check(max_voices > 0 and max_voices <= Audio.MAX_VOICES, "Real relic utility plus weapons and impacts stay inside the ten-voice pool.")
	var peak := 0.0
	var energy := 0.0
	for sample: Vector2 in samples:
		peak = maxf(peak, maxf(absf(sample.x), absf(sample.y)))
		energy += sample.length_squared()
	var rms := sqrt(energy / maxf(1.0, samples.size() * 2.0))
	_check(samples.size() > AudioServer.get_mix_rate() and rms > 0.0001 and peak < 0.99,
		"The real100-percent relic combat mix is non-silent and unclipped.")
	_check(capture.get_discarded_frames() == 0, "The real mixer capture loses no sample frames.")
	var proof := {"seen_relics": seen.keys(), "speed": 3, "heroes": 3, "volume_percent": 100,
		"max_voices": max_voices, "frames": samples.size(), "peak": peak, "rms": rms,
		"discarded_frames": capture.get_discarded_frames(), "failures": failures}
	var file := FileAccess.open("user://discovery-relic-runtime-mix.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(proof, "\t"))
	file.close()
	AudioServer.remove_bus_effect(0, AudioServer.get_bus_effect_count(0) - 1)
	Audio.set_enabled(enabled)
	Audio.set_volume_percent(volume)
	view._combat_audio.stop_all()


func _sim(lanes: Array, classes: Array, relics: Array) -> Sim:
	var heroes := []
	for id: String in classes:
		heroes.append({"hero": id, "hp": 100, "max_hp": 100})
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": 42, "encounter": "opening", "heroes": heroes, "relics": relics})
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


func _lane(ids: Array, start := 0) -> Array:
	var lane := []
	for id: String in ids:
		lane.append({"id": id, "start": start, "target": "nearest"})
		start += int(Sim.TILES[id].width)
	return lane


func _enemy(sim: Sim, point: Vector2) -> Dictionary:
	sim._add_campaign_enemy("scout", point)
	var enemy: Dictionary = sim.units.back()
	enemy.hp = 100000
	enemy.max_hp = 100000
	enemy.speed = 0.0
	enemy.next_attack = 999999
	return enemy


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
