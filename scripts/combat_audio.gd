extends Node

# Original, fixed-pitch instruments. Simulation events decide when a sound can
# begin; visual windup clocks never cause a hit, block or critical sound.
const Sim = preload("res://scripts/arena_sim.gd")
const Hero = preload("res://scripts/hero_attack_choreography.gd")
const Enemy = preload("res://scripts/enemy_attack_choreography.gd")
const MAX_VOICES := 10
const MAX_VOICE_DB := -18.5
const DEFAULT_VOLUME := 55
const SETTINGS_PATH := "user://combat-audio.cfg"
const SOUNDS := ["blade_swish", "blade_heavy", "rifle_shot", "volley_shot", "flame_whoosh", "flame_burst",
	"metal_impact", "body_impact", "heavy_impact", "shield_block", "ward_gain", "critical", "teleport",
	"dash", "tether", "heal", "charge_metal", "charge_magic", "burn_tick", "double_shot", "volley_four", "volley_five", "volley_six",
	"seismic_swing", "fracture_crack", "gravity_weave", "orbit_chime", "veil_cut", "veil_wisp",
	"brass_crescendo", "choral_note", "tonic_chime", "siphon_draw", "flask_bloom", "rune_hammer", "sigil_spark"]
const CLASS_RELEASES := {
	"fault_cleaver": "seismic_swing", "fracture_driver": "fracture_crack", "thunder_roll": "seismic_swing", "avalanche_maul": "fracture_crack",
	"twin_hex": "gravity_weave", "orbit_lance": "orbit_chime", "gravity_exchange": "gravity_weave", "tether_shear": "orbit_chime",
	"ghost_return": "veil_cut", "horizon_skip": "veil_wisp", "phase_needle": "veil_cut", "mirror_procession": "veil_wisp",
	"brass_crescendo": "brass_crescendo", "sustaining_note": "choral_note", "resonance_bell": "choral_note", "marching_anthem": "brass_crescendo",
	"renewal_dart": "tonic_chime", "vital_siphon": "siphon_draw", "prism_tonic": "tonic_chime", "bloom_flask": "flask_bloom",
	"runic_repeater": "sigil_spark", "orbiting_sigil": "sigil_spark", "keystone_blow": "rune_hammer", "lattice_bolt": "sigil_spark",
}
const FIRE_ROOTS := ["cinder_dash", "ember_chain", "furnace_orb", "pyreheart", "cinder_brand", "wildfire_globe", "sear",
	"furnace_burst", "cinder_wave", "watchfire", "short_fuse"]
const VOLLEY_ROOTS := ["slipstream_volley", "scattershot", "crossfire", "meteor_volley", "ghost_volley"]
static var _preferences_ready := false
static var _enabled := true
static var _volume := DEFAULT_VOLUME
static var _instances: Array[WeakRef] = []

var trace: Array[Dictionary] = []
var allow_playback := true
var _voices: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _last_tick := 0
var _preparations: Dictionary = {}
var _last_played: Dictionary = {}
var _paused := false


static func enabled() -> bool:
	_load_preferences()
	return _enabled


static func volume_percent() -> int:
	_load_preferences()
	return _volume


static func set_enabled(value: bool) -> void:
	_load_preferences()
	_enabled = value
	_save_preferences()
	_refresh_instances()


static func set_volume_percent(value: int) -> void:
	_load_preferences()
	_volume = clampi(value, 0, 100)
	_save_preferences()
	_refresh_instances()


static func _load_preferences() -> void:
	if _preferences_ready:
		return
	_preferences_ready = true
	var settings := ConfigFile.new()
	if settings.load(SETTINGS_PATH) == OK:
		_enabled = bool(settings.get_value("combat", "enabled", true))
		_volume = clampi(int(settings.get_value("combat", "volume", DEFAULT_VOLUME)), 0, 100)


static func _save_preferences() -> void:
	var settings := ConfigFile.new()
	settings.set_value("combat", "enabled", _enabled)
	settings.set_value("combat", "volume", _volume)
	settings.save(SETTINGS_PATH)


static func _refresh_instances() -> void:
	for index in range(_instances.size() - 1, -1, -1):
		var instance: Node = _instances[index].get_ref()
		if instance == null:
			_instances.remove_at(index)
		else:
			instance.refresh_mix()


func _init() -> void:
	_load_preferences()
	_instances.append(weakref(self))


func _exit_tree() -> void:
	for index in range(_instances.size() - 1, -1, -1):
		var instance: Node = _instances[index].get_ref()
		if instance == null or instance == self:
			_instances.remove_at(index)


func reset() -> void:
	stop_all()
	_last_tick = 0
	_preparations.clear()
	_last_played.clear()
	trace.clear()


func stop_all() -> void:
	for voice: AudioStreamPlayer in _voices:
		voice.stop()


func refresh_mix() -> void:
	if not enabled() or volume_percent() == 0:
		stop_all()
	for voice: AudioStreamPlayer in _voices:
		voice.volume_db = _gain(float(voice.get_meta("gain", -6.0)))


func set_paused(value: bool) -> void:
	if value == _paused:
		return
	_paused = value
	for voice: AudioStreamPlayer in _voices:
		voice.stream_paused = value


func present(units: Array, events: Array, cues: Array, tick: int, clips: Array = []) -> Array[Dictionary]:
	var planned: Array[Dictionary] = []
	# Repainting menus, reward screens, or a replay checkpoint cannot play old
	# events. Seeking silently establishes the new position, without a burst.
	if tick <= 0 or tick <= _last_tick:
		return planned
	var seeking := tick - _last_tick > 3
	_last_tick = tick
	if seeking:
		stop_all()
		_preparations.clear()
		return planned
	var actors := {}
	for unit: Dictionary in units:
		actors[str(unit.id)] = unit
	# A quiet, cancellable charge is the only sound allowed before activation.
	for unit: Dictionary in units:
		if int(unit.get("hp", 0)) <= 0:
			_stop_preparation(str(unit.id))
			continue
		var preparation := _preparation(unit, tick, clips)
		var previous: String = _preparations.get(str(unit.id), "")
		var key: String = preparation.get("key", "")
		if previous != key:
			_stop_preparation(str(unit.id))
			if not key.is_empty():
				_preparations[str(unit.id)] = key
				_append(planned, preparation.sound, str(unit.id), tick, 1, -12.0, true)
	for cue: Dictionary in cues:
		# A persistent link or sigil can answer another attack without its
		# original hero swinging or cancelling a newly preparing ability.
		if cue.get("six_supplemental", false):
			continue
		_stop_preparation(str(cue.actor))
		var profile := _profile(cue)
		var sound := _release_sound(str(cue.tile), profile, int(cue.get("volley_hits_landed", -1)))
		if not sound.is_empty():
			_append(planned, sound, str(cue.actor), int(cue.get("tick", tick)), 5,
				0.0 if cue.kind == "hero_cast" else -5.0)
	var grouped := {}
	for event: Dictionary in events:
		var actor: String = event.get("actor", "")
		var tile: String = event.get("tile", "")
		var amount := int(event.get("amount", 0))
		var kind: String = event.get("kind", "")
		var event_tick := int(event.get("tick", tick))
		var group := "%s|%s|%d|" % [actor, tile, event_tick]
		if kind == "vanguard_mastery":
			# Stored mastery readiness is a quiet utility note, not another body
			# or weapon release. Actual hit/Guard events keep their normal sound.
			var effect := str(event.get("mastery_effect", ""))
			var sound: String = {"counterweight_ready": "charge_metal", "shieldcast_ready": "sigil_spark",
				"shelter_reprisal_ready": "orbit_chime"}.get(effect, "")
			if not sound.is_empty():
				_group(planned, grouped, group + effect, sound, actor, event_tick, 2, -12.0)
		elif kind == "relic_proc" and event.has("discovery_relic"):
			# Quiet utility/readiness notes never cancel an attack's preparation.
			# Actual relic damage/healing keeps the ordinary event-driven impact.
			var effect := str(event.get("discovery_effect", ""))
			var sound: String = {"wake": "gravity_weave", "overflow": "tonic_chime",
				"palimpsest_ready": "sigil_spark", "cadence_ready": "orbit_chime",
				"sanctuary_ready": "choral_note"}.get(effect, "")
			if not sound.is_empty():
				_group(planned, grouped, group + effect, sound, actor, event_tick, 2, -11.0)
		elif kind == "hit":
			if amount > 0:
				var sound := _impact_sound(event, actors)
				_group(planned, grouped, group + "impact", sound, actor, event_tick, 7, -4.0)
				if bool(event.get("critical", false)):
					_group(planned, grouped, group + "critical", "critical", actor, event_tick, 10, -4.0)
			if int(event.get("blocked", 0)) > 0:
				_group(planned, grouped, group + "block", "shield_block", actor, event_tick, 8, -4.0)
		elif kind == "guard" and amount > 0:
			_group(planned, grouped, group + "ward", "ward_gain", actor, event_tick, 3, -9.0)
		elif kind == "heal" and amount > 0:
			_group(planned, grouped, group + "heal", "heal", actor, event_tick, 4, -7.0)
		elif kind in ["teleport", "charge", "retreat"]:
			# Only real movement events carry different endpoints.
			if Vector2(event.get("from", Vector2.ZERO)).distance_squared_to(event.get("to", Vector2.ZERO)) > 1.0:
				_group(planned, grouped, group + "move", "teleport" if kind == "teleport" else "dash", actor, event_tick, 4, -7.0)
	planned.sort_custom(func(a: Dictionary, b: Dictionary): return a.priority > b.priority)
	for intent: Dictionary in planned:
		trace.append(intent)
		if trace.size() > 128:
			trace.pop_front()
		_play(intent)
	return planned


func _preparation(unit: Dictionary, tick: int, clips: Array) -> Dictionary:
	if unit.get("side") == "hero":
		var lane := int(unit.get("lane", 0))
		if lane < 0 or lane >= clips.size():
			return {}
		var loop_tick := posmod(tick - 1, Sim.LOOP_TICKS) + 1
		for clip: Dictionary in clips[lane]:
			if float(clip.get("beats", 0)) < 3 or loop_tick < int(clip.ready) or loop_tick >= int(clip.right_edge):
				continue
			var style: String = clip.profile.get("style", "heavy")
			var fire: bool = str(clip.profile.get("stellar_cinder_root", "")) in FIRE_ROOTS
			return {"key": "%d:%d" % [tick - loop_tick, clip.right_edge],
				"sound": "charge_magic" if fire or style in ["burst", "mine", "bolt", "heal", "ward", "blink"] else "charge_metal"}
	else:
		var finish := int(unit.get("intent_tick", 0))
		var start := int(unit.get("intent_start_tick", tick))
		if str(unit.get("intent", "")).is_empty() or finish <= tick or finish - start < 3 * Sim.TICKS_PER_BEAT:
			return {}
		return {"key": str(finish), "sound": "charge_metal"}
	return {}


func _profile(cue: Dictionary) -> Dictionary:
	if cue.kind == "hero_cast" and Sim.TILES.has(cue.tile):
		return Hero.profile(cue.tile, Sim.TILES[cue.tile])
	return Enemy.profile(str(cue.tile), cue.get("attack", {}))


func _release_sound(tile_id: String, profile: Dictionary, landed_shots := -1) -> String:
	var spec: Dictionary = Sim.TILES.get(tile_id, {})
	var base: String = spec.get("base_tile", tile_id)
	var style: String = profile.get("style", "slash")
	var width := int(spec.get("width", 2))
	if CLASS_RELEASES.has(base):
		return CLASS_RELEASES[base]
	if base in FIRE_ROOTS or int(spec.get("ember_damage", 0)) > 0 or int(spec.get("burn", 0)) > 0:
		return "flame_burst" if width >= 4 else "flame_whoosh"
	if base in VOLLEY_ROOTS or int(spec.get("volley_hits", 1)) > 1:
		if landed_shots >= 0:
			return ["rifle_shot", "rifle_shot", "double_shot", "volley_shot", "volley_four", "volley_five", "volley_six"][clampi(landed_shots, 0, 6)]
		return "volley_shot"
	match style:
		"shot", "bolt": return "rifle_shot"
		"slash", "thrust", "spin": return "blade_heavy" if width >= 4 else "blade_swish"
		"heavy": return "blade_heavy"
		"burst", "mine": return "flame_burst"
		"pull": return "tether"
		"blink", "dash", "guard", "ward", "heal": return ""
	return "blade_swish"


func _impact_sound(event: Dictionary, actors: Dictionary) -> String:
	var tile: String = event.get("tile", "")
	if tile == "cinder_mage":
		return "burn_tick"
	var spec: Dictionary = Sim.TILES.get(tile, {})
	if int(spec.get("width", 0)) >= 4 or int(event.get("amount", 0)) >= 26:
		return "heavy_impact"
	var target: Dictionary = actors.get(str(event.get("target", "")), {})
	return "body_impact" if target.get("side") == "hero" else "metal_impact"


func _append(list: Array[Dictionary], sound: String, actor: String, tick: int, priority: int,
		gain: float, preparation := false) -> void:
	list.append({"sound": sound, "actor": actor, "tick": tick, "priority": priority,
		"gain": minf(gain, 0.0), "preparation": preparation})


func _group(list: Array[Dictionary], grouped: Dictionary, key: String, sound: String, actor: String,
		tick: int, priority: int, gain: float) -> void:
	if grouped.has(key):
		return
	grouped[key] = true
	_append(list, sound, actor, tick, priority, gain)


func _stop_preparation(actor: String) -> void:
	_preparations.erase(actor)
	for voice: AudioStreamPlayer in _voices:
		if str(voice.get_meta("actor", "")) == actor and bool(voice.get_meta("preparation", false)):
			voice.stop()


func _gain(gain: float) -> float:
	return MAX_VOICE_DB + minf(gain, 0.0) + linear_to_db(maxf(.00001, float(volume_percent()) / 100.0))


func _play(intent: Dictionary) -> void:
	# Standalone render fixtures are deliberately quiet. Actual main-scene
	# campaign and practice battles both opt in automatically.
	if not allow_playback or not is_inside_tree() or get_tree().current_scene == null \
			or DisplayServer.get_name() == "headless" or not enabled() or volume_percent() == 0:
		return
	var now := Time.get_ticks_msec()
	var key := str(intent.actor) + ":" + str(intent.sound)
	var cooldown := 90 if intent.sound == "burn_tick" else 35
	if now - int(_last_played.get(key, -1000)) < cooldown:
		return
	var voice: AudioStreamPlayer
	for candidate: AudioStreamPlayer in _voices:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null and _voices.size() < MAX_VOICES:
		voice = AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	elif voice == null:
		# Important hit/critical cues can replace quiet preparation/support;
		# a new low-priority cue never interrupts a stronger impact.
		for candidate: AudioStreamPlayer in _voices:
			if voice == null or int(candidate.get_meta("priority", 0)) < int(voice.get_meta("priority", 0)) \
					or (int(candidate.get_meta("priority", 0)) == int(voice.get_meta("priority", 0))
					and int(candidate.get_meta("started", 0)) < int(voice.get_meta("started", 0))):
				voice = candidate
		if int(voice.get_meta("priority", 0)) > int(intent.priority):
			return
		voice.stop()
	var sound: String = intent.sound
	if not _streams.has(sound):
		_streams[sound] = load("res://assets/audio/" + sound + ".wav") as AudioStreamWAV
	voice.stream = _streams[sound]
	voice.pitch_scale = 1.0
	voice.volume_db = _gain(float(intent.gain))
	for property: String in ["actor", "priority", "preparation", "gain"]:
		voice.set_meta(property, intent[property])
	voice.set_meta("started", now)
	voice.stream_paused = _paused
	_last_played[key] = now
	voice.play()
