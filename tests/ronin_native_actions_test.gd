extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const View = preload("res://scripts/arena_view.gd")
const Sheets = preload("res://scripts/combat_sprite_sheet.gd")
const Choreography = preload("res://scripts/hero_attack_choreography.gd")
const Ronin = preload("res://scripts/ronin_tiles.gd")
const CONTACTS := {"ronin_quick": 7, "ronin_flurry": 2, "ronin_heavy": 5, "ronin_counter": 7, "ronin_draw": 7}
var failures: Array[String] = []

class Gallery:
	extends Node2D
	var sheet: RefCounted
	func _draw() -> void:
		draw_rect(Rect2(0, 0, 1280, 860), Color("#13232c"))
		var font := ThemeDB.fallback_font
		draw_string(font, Vector2(24, 24), "Native katana poses | early preparation / final preparation / contact / recovery", HORIZONTAL_ALIGNMENT_LEFT, -1, 18)
		var states := ["ronin_quick", "ronin_flurry", "ronin_heavy", "ronin_counter", "ronin_draw"]
		for row in range(states.size()):
			var state: String = states[row]
			draw_string(font, Vector2(20, 70 + row * 145), state, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
			draw_string(font, Vector2(20, 145 + row * 145), "contact frame %d" % sheet._clips[state].contact, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		draw_string(font, Vector2(24, 830), "All five actions are original Sprite Fusion frames; the katana-ready stance persists between sword actions.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16)

class Pose:
	extends Node2D
	var sheet: RefCounted
	var state: String
	var frame: int
	func _draw() -> void:
		sheet.draw_frame(self, state, frame, 80.0, 1.0, Color.WHITE)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var sheet := Sheets.for_identity("hero", "duelist")
	check(sheet != null, "The existing Duelist sheet loads.")
	if sheet == null:
		quit(1)
		return
	check(Sim.HERO_CLASSES.size() == 12, "The sword archetype keeps twelve classes.")
	var textures := {}
	for state: String in CONTACTS:
		check(sheet.frame_count(state) == 12 and sheet.is_animated(state), "%s has twelve genuine native frames." % state)
		var clip: Dictionary = sheet._clips.get(state, {})
		check(clip.get("contact") == CONTACTS[state], "%s has its reviewed contact frame." % state)
		check(sheet.attack_frame(0.999, false, state) < CONTACTS[state]
			and sheet.attack_frame(0.0, true, state) == CONTACTS[state], "%s never releases during preparation." % state)
		var source: Texture2D = clip.source
		var picture := source.get_image()
		check(picture != null and picture.get_size() == Vector2i(1536, 128), "%s imports its complete native atlas." % state)
		textures[source.resource_path] = true
		for index in range(12):
			var bounds: Rect2 = clip.frames[index].rect
			check(picture.get_pixelv(Vector2i(bounds.position)).a == 0.0,
				"%s frame%d preserves transparent canvas margins." % [state, index])
			for socket in ["hand", "blade"]:
				var pixel: Vector2 = sheet.socket_pixel(state, index, socket)
				var actual := Vector2i(bounds.position + pixel)
				check(sheet.has_socket(state, index, socket) and bounds.has_point(bounds.position + pixel)
					and picture.get_pixelv(actual).a >= 0.4, "%s frame%d %s is anchored on its real native pixels." % [state, index, socket])
	check(textures.size() == 5, "The five native actions have distinct art assets.")
	check(sheet.frame_count("ronin_ready") == 1 and sheet.frame_count("ronin_flurry_short") == 7,
		"Ready stance and early-kill shortened flurry load without inventing additional artwork.")
	var view := View.new()
	root.add_child(view)
	view.size = Vector2(1000, 600)
	view.set_process(false)
	var forms := 0
	for id: String in Sim.TILES:
		var spec: Dictionary = Sim.TILES[id]
		if spec.get("base_tile", id) not in Ronin.ROOTS:
			continue
		forms += 1
		var profile := Choreography.profile(id, spec)
		check(sheet.action_for(profile, "duelist") == profile.action_clip,
			"%s selects its authored sword action before combat." % id)
		check(not sheet.action_for(profile, "warden").begins_with("ronin_"),
			"%s cannot replace a different hero's native body art." % id)
		for speed in [1, 3]:
			check_endpoint(view, sheet, id, speed)
	check(forms == 72, "All seventy-two Ronin forms use native actions.")
	for hp in [1, 15, 10000]:
		check_early_kill(view, sheet, hp)
	check(sheet.action_for(Choreography.profile("jab", Sim.TILES.jab), "duelist") == "attack",
		"The ordinary Duelist Jab retains its existing rapier clip.")
	view.queue_free()
	if DisplayServer.get_name() != "headless":
		await render_gallery(sheet)
	else:
		print("Native asset/contact checks passed headlessly; gallery requires separate GPU verification.")
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Ronin native actions: five physical sword sheets, sixty reviewed socket frames,72 forms at beat12 at1x/3x, early-kill body stopping, persistent stance and legacy selection passed.")
	quit(0 if failures.is_empty() else 1)

func setup(id: String, hp := 10000) -> Sim:
	var spec: Dictionary = Sim.TILES[id]
	var sim := Sim.new()
	sim.start([[{"id": id, "start": Sim.BEATS - int(spec.width), "target": "nearest"}]], "solo",
		{"seed": 42, "heroes": [{"hero": "duelist", "hp": 5000, "max_hp": 10000}]})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 999999
		if unit.side == "enemy":
			unit.hp = hp
			unit.max_hp = hp
			unit.guard = 0
			unit.pos = Vector2(460, 265)
	sim.units[0].pos = Vector2(400, 265)
	return sim

func check_endpoint(view: View, sheet: RefCounted, id: String, speed: int) -> void:
	var sim := setup(id)
	view.reset_view(sim.units, [[{"id": id, "start": Sim.BEATS - int(Sim.TILES[id].width), "target": "nearest"}]])
	var hero: Dictionary = sim.units[0]
	var start := (Sim.BEATS - int(Sim.TILES[id].width)) * Sim.TICKS_PER_BEAT
	while sim.tick < Sim.LOOP_TICKS:
		var events := sim.step()
		view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
		if sim.tick in [start + 1, Sim.LOOP_TICKS - 1]:
			var prepare: Dictionary = view._windup_details(hero)
			var native: Dictionary = view._sheet_frame(sheet, hero, prepare, {}, 0.0)
			check(not prepare.is_empty() and native.get("state", "").begins_with("ronin_")
				and native.get("frame", 99) < sheet._clips[native.state].contact,
				"%s preserves full-width native preparation at%dx." % [id, speed])
		if sim.tick < Sim.LOOP_TICKS:
			check(not view._actor_casts.has(hero.id), "%s cannot release before its final right edge." % id)
	var cast: Dictionary = view._actor_casts.get(hero.id, {})
	check(not cast.is_empty() and cast.tick == Sim.LOOP_TICKS, "%s releases at exact beat12." % id)
	var native: Dictionary = view._sheet_frame(sheet, hero, {}, cast, 0.0)
	check(native.get("frame", -1) == sheet._clips[native.state].contact,
		"%s switches to its genuine contact frame at the same endpoint." % id)

func check_early_kill(view: View, sheet: RefCounted, hp: int) -> void:
	var sim := setup("petal_storm", hp)
	view.reset_view(sim.units, [[{"id": "petal_storm", "start": 7, "target": "nearest"}]])
	while sim.tick < Sim.LOOP_TICKS and sim.outcome.is_empty():
		var events := sim.step()
		view.present(sim.units, events, sim.tick, sim.visual_cues)
	var hero: Dictionary = sim.units[0]
	var cast: Dictionary = view._actor_casts.get(hero.id, {})
	var expected := "ronin_quick" if hp == 1 else "ronin_flurry_short" if hp == 15 else "ronin_flurry"
	check(sheet.action_for(cast.get("profile", {}), "duelist") == expected,
		"HP%d selects only the native burst that actually landed." % hp)
	check(view._hero_profile("petal_storm").tile_animation.ronin_hits == 4,
		"A shortened native burst keeps the cached four-cut profile intact.")
	view._process(2.0)
	check(not view._actor_casts.has(hero.id), "The sword cast expires normally.")
	check(view._sheet_frame(sheet, hero, {}, {}, 0.0).get("state") == "ronin_ready",
		"Katana ready stance remains after the cast expires.")
	view._sprite_hits[hero.id] = 0.05
	check(view._sheet_frame(sheet, hero, {}, {}, 0.0).get("state") == "hit", "Native hit reaction takes priority over the sword ready stance.")
	view._sprite_hits.clear()
	check(view._sheet_frame(sheet, hero, {}, {}, 1.0).get("state") == "run", "Native locomotion takes priority over the sword ready stance.")
	view.reset_view(sim.units, [])
	check(view._ronin_ready_actors.is_empty(), "Retry clears the purely cosmetic sword ready state.")

func render_gallery(sheet: RefCounted) -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 860)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var gallery := Gallery.new()
	gallery.sheet = sheet
	viewport.add_child(gallery)
	var row := 0
	for state: String in CONTACTS:
		var frames := [sheet.attack_frame(0.0, false, state), sheet.attack_frame(0.999, false, state),
			sheet.attack_frame(0.0, true, state), sheet.attack_frame(0.85, true, state)]
		for col in range(4):
			var pose := Pose.new()
			pose.sheet = sheet
			pose.state = state
			pose.frame = frames[col]
			pose.position = Vector2(350 + col * 245, 155 + row * 145)
			viewport.add_child(pose)
		row += 1
	await process_frame
	await process_frame
	var picture := viewport.get_texture().get_image()
	check(picture != null, "The GPU renders the native sword gallery.")
	if picture != null:
		picture.save_png("user://ronin-native-actions.png")
	viewport.queue_free()
	await process_frame

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
