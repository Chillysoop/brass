extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Choreography = preload("res://scripts/hero_attack_choreography.gd")
const Attack = preload("res://scripts/attack_animation.gd")
const Sheet = preload("res://scripts/combat_sprite_sheet.gd")
const View = preload("res://scripts/arena_view.gd")
const Catalog = preload("res://scripts/tile_animation_catalog.gd")
const Six = preload("res://scripts/six_class_tiles.gd")
const ROOTS := Six.ROOTS
const NATIVE := {"breaker": ["six_cleave", "six_drive"], "hexwright": ["six_link", "six_exchange"], "wayfarer": ["six_return", "six_procession"], "cantor": ["six_crescendo", "six_sustain"], "apothecary": ["six_dart", "six_bloom"], "rune_smith": ["six_inscribe", "six_keystone"]}
const PHASES := [0.0, 0.08, 0.23, 0.4, 0.65, 0.88]
const CELL := Vector2i(500, 240)
const SOURCE := Vector2(80, 180)
const TARGET := Vector2(365, 180)
const SOCKETS := {"hand": Vector2(110, 140), "cast": Vector2(110, 140), "muzzle": Vector2(145, 140), "blade": Vector2(145, 140)}
var failures: Array[String] = []
var forms: Array[Dictionary] = []

class EffectCell extends Node2D:
	var profile: Dictionary
	var phase := 0.0
	var landed := true
	var prepare := false
	var visual_size := 26.0
	func _draw() -> void:
		if prepare:
			Attack.draw_hero_anticipation(self, SOURCE, 1.0, visual_size, phase, profile, profile.tile_animation.beats)
		else:
			Attack.draw_cast_back(self, profile, SOURCE, TARGET, SOURCE, phase, visual_size, landed)
			Attack.draw_cast(self, profile, SOURCE, TARGET, SOURCE, phase, visual_size, landed)

class Pose extends Node2D:
	var sheet: RefCounted
	var state: String
	var frame := 0
	func _draw() -> void:
		sheet.draw_frame(self, state, frame, 100.0, 1.0, Color.WHITE)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var view := View.new()
	view.size = Vector2(1000, 600)
	root.add_child(view)
	view.set_process(false)
	var signatures := {}
	for root_id: String in ROOTS:
		check(Catalog.MOTIFS.has(root_id), "%s has an authored emitter." % root_id)
		var hero := identity(root_id)
		var sheet: RefCounted = Sheet.for_identity("hero", hero)
		for tier: Array in Sim.FORGE_FAMILIES.get(root_id, []):
			for id: String in tier:
				var tile: Dictionary = Sim.TILES[id]
				var profile := Choreography.profile(id, tile)
				profile.emission_sockets = SOCKETS
				check(profile.get("six_class_root") == root_id, "%s keeps its actual root identity." % id)
				check(profile.tile_animation.get("beats") == tile.width, "%s prepares over its full tile width." % id)
				check(profile.sprite_fusion == Choreography.SIX_CLASS_VFX[root_id], "%s has the right native VFX foundation." % id)
				var action: String = sheet.action_for(profile, hero)
				check(sheet.is_animated(action), "%s selects a physical native body action." % id)
				check(action == Choreography.SIX_CLASS_CLIPS[root_id], "%s selects the reviewed action for its own class." % id)
				check(sheet.attack_frame(0.999, false, action) < sheet.attack_frame(0.0, true, action), "%s never contacts during body preparation." % id)
				for other: String in ["warden", "duelist"]:
					var other_sheet: RefCounted = Sheet.for_identity("hero", other)
					check(not other_sheet.action_for(profile, other).begins_with("six_"), "%s cannot borrow another class's native body." % id)
				forms.append({"id": id, "profile": profile, "root": root_id})
				for speed in [1, 3]:
					check_endpoint(view, id, hero, speed)
		var signature := JSON.stringify(Catalog.MOTIFS[root_id].particles)
		check(not signatures.has(signature), "%s has a unique textured emitter." % root_id)
		signatures[signature] = true
	check(forms.size() == 216, "Twenty-four exclusive families supply exactly 216 rendered forms.")
	check_native_frames()
	check_route_projection_and_supplements(view)
	check_post_hit_origins(view)
	view.queue_free()
	if DisplayServer.get_name() != "headless":
		await render_effects()
		await render_roots_gallery()
		await render_native_gallery()
	else:
		print("Six-class asset and endpoint checks passed headlessly; separate GPU pixels required.")
	for failure: String in failures.slice(0, 40):
		printerr(failure)
	if failures.is_empty():
		print("Six-class visuals: 216 forms, 12 native actions, 138 anchored runtime frames, full-width preparation, beat 12 endpoints at 1x/3x, actual route projection and supplemental body isolation passed." + (" Local misses and distinct GPU releases passed." if DisplayServer.get_name() != "headless" else ""))
	quit(0 if failures.is_empty() else 1)

func identity(id: String) -> String:
	for hero: String in Six.BY_CLASS:
		if id in Six.BY_CLASS[hero]:
			return hero
	return ""

func setup(id: String, hero: String, hp := 10000, start_override := -1) -> Sim:
	var sim := Sim.new()
	var start: int = start_override if start_override >= 0 else Sim.BEATS - int(Sim.TILES[id].width)
	sim.start([[{"id": id, "start": start, "target": "nearest"}]], "solo", {"seed": 42, "heroes": [{"hero": hero, "hp": 5000, "max_hp": 10000}]})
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

func check_endpoint(view: View, id: String, hero_id: String, speed: int) -> void:
	var sim := setup(id, hero_id)
	view.reset_view(sim.units, [[{"id": id, "start": Sim.BEATS - int(Sim.TILES[id].width), "target": "nearest"}]])
	var hero: Dictionary = sim.units[0]
	var sheet: RefCounted = Sheet.for_identity("hero", hero_id)
	var start := (Sim.BEATS - int(Sim.TILES[id].width)) * Sim.TICKS_PER_BEAT
	while sim.tick < Sim.LOOP_TICKS:
		var events := sim.step()
		view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
		if sim.tick in [start + 1, Sim.LOOP_TICKS - 1]:
			var prepare: Dictionary = view._windup_details(hero)
			var native: Dictionary = view._sheet_frame(sheet, hero, prepare, {}, 0.0)
			var state: String = native.get("state", "")
			check(not prepare.is_empty() and sheet._clips.has(state) and native.get("frame", 99) < sheet._clips[state].contact, "%s has full-width preparation at%dx." % [id, speed])
		if sim.tick < Sim.LOOP_TICKS:
			check(not view._actor_casts.has(hero.id), "%s has no release before its final edge." % id)
	var cast: Dictionary = view._actor_casts.get(hero.id, {})
	check(not cast.is_empty() and cast.tick == Sim.LOOP_TICKS, "%s releases exactly at beat12." % id)
	var native: Dictionary = view._sheet_frame(sheet, hero, {}, cast, 0.0)
	var expected_action: String = sheet.action_for(cast.get("profile", {}), hero_id)
	check(native.get("state", "") == expected_action and native.get("frame", -1) == sheet._clips[expected_action].contact, "%s uses its genuine contact pose at the endpoint." % id)

func check_native_frames() -> void:
	var total_frames := 0
	for hero: String in NATIVE:
		var sheet: RefCounted = Sheet.for_identity("hero", hero)
		for state: String in NATIVE[hero]:
			var expected_frames := 9 if state == "six_inscribe" else 10 if state == "six_keystone" else 11 if state == "six_bloom" else 12
			total_frames += sheet.frame_count(state)
			check(sheet.frame_count(state) == expected_frames, "%s has its reviewed genuine native frames." % state)
			if not sheet._clips.has(state):
				continue
			var clip: Dictionary = sheet._clips[state]
			var source: Texture2D = clip.source
			var pixels := source.get_image()
			var fingerprints := {}
			for index in range(expected_frames):
				var bounds: Rect2 = clip.frames[index].rect
				fingerprints[pixels.get_region(Rect2i(bounds)).get_data().hex_encode()] = true
				for socket: String in ["hand", "cast", "blade"]:
					var at: Vector2 = sheet.socket_pixel(state, index, socket)
					check(bounds.has_point(bounds.position + at) and pixels.get_pixelv(Vector2i(bounds.position + at)).a >= 0.4, "%s frame%d has its %s on real native pixels." % [state, index, socket])
			check(fingerprints.size() >= 5, "%s contains changing body poses." % state)
	check(total_frames == 138, "The twelve native actions retain 138 reviewed runtime frames.")

func check_route_projection_and_supplements(view: View) -> void:
	var cached := Choreography.profile("twin_hex", Sim.TILES.twin_hex)
	var field := Rect2(20, 30, 900, 470)
	var world_route := PackedVector2Array([Vector2(300, 200), Vector2(500, 280)])
	var packet := {"six_paths": [world_route], "contact_points": [Vector2(500, 280)],
		"from": Vector2(200, 100), "strike_from": world_route[0],
		"six_contact_count": 1, "six_supplemental": true, "six_kind": "twin_hex"}
	var projected := view._six_profile_for_cast(cached, packet, field)
	check(projected.tile_animation.six_paths[0][0].is_equal_approx(view._project(world_route[0], field)), "A real route starts at the actual projected simulation point.")
	check(projected.tile_animation.six_contact_points[0].is_equal_approx(view._project(world_route[1], field)), "A real linked contact is projected once without a guessed victim.")
	check(projected.tile_animation.six_origin.is_equal_approx(view._project(world_route[0], field)), "A stored link emits from its real triggering contact rather than the owner's current hand.")
	check(not cached.tile_animation.has("six_paths") and not cached.tile_animation.has("six_supplemental"), "Per-cast paths and supplemental flags never mutate the cached authored recipe.")
	var sim := setup("twin_hex", "hexwright")
	view.reset_view(sim.units, [[{"id": "twin_hex", "start": 10, "target": "nearest"}]])
	while sim.tick < Sim.LOOP_TICKS:
		var events := sim.step()
		view.present(sim.units, events, sim.tick, sim.visual_cues)
	var actor: String = sim.units[0].id
	var original: Dictionary = view._actor_casts.get(actor, {})
	check(not original.is_empty(), "The original physical cast is active before a later stored effect triggers.")
	var supplemental := original.duplicate()
	supplemental.erase("profile")
	supplemental["tile"] = "gravity_exchange"
	supplemental["six_supplemental"] = true
	supplemental["six_paths"] = [world_route]
	supplemental["six_contact_count"] = 1
	supplemental["contact_points"] = [world_route[1]]
	var before := view._attack_casts.size()
	view.present(sim.units, [], sim.tick + 1, [supplemental])
	check(view._attack_casts.size() == before + 1, "A supplemental link/inscription emits its real VFX.")
	check(view._actor_casts.get(actor, {}).get("tile") == "twin_hex", "Supplemental stored effects do not restart or replace the caster's physical animation.")

func check_post_hit_origins(view: View) -> void:
	var sheet: RefCounted = Sheet.for_identity("hero", "wayfarer")
	var field := Rect2(20, 30, 900, 470)
	for family: String in ["ghost_return", "horizon_skip", "mirror_procession"]:
		for tier: Array in Sim.FORGE_FAMILIES[family]:
			for id: String in tier:
				for final_slot: bool in [false, true]:
					for speed in [1, 3]:
						var start: int = Sim.BEATS - int(Sim.TILES[id].width) if final_slot else 0
						var sim := setup(id, "wayfarer", 10000, start)
						sim._add_campaign_enemy("scout", Vector2(600, 370))
						sim._add_campaign_enemy("scout", Vector2(680, 220))
						for unit: Dictionary in sim.units:
							unit.speed = 0.0
							unit.next_attack = 999999
							if unit.side == "enemy":
								unit.hp = 100000
								unit.max_hp = 100000
						var lanes := [[{"id": id, "start": start, "target": "nearest"}]]
						view.reset_view(sim.units, lanes)
						var edge := (start + int(Sim.TILES[id].width)) * Sim.TICKS_PER_BEAT
						while sim.tick < edge:
							var events := sim.step()
							view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
						var primary: Array = sim.trace.filter(func(event: Dictionary): return event.kind == "hit" and event.tile == id and not event.get("six_secondary", false))
						if primary.is_empty():
							check(false, id + " produces a real primary contact in the historical-anchor fixture.")
							continue
						var hero: Dictionary = sim.units[0]
						var cast: Dictionary = view._actor_casts.get(hero.id, {})
						var origin: Vector2 = primary[0].from
						check(cast.get("strike_from", Vector2.INF).is_equal_approx(origin), id + " preserves the actual primary strike origin after movement.")
						if origin.is_equal_approx(hero.pos):
							continue
						check(cast.get("six_historical_sockets", false), id + " requests historical weapon anchors when its body has already moved away.")
						check(not cast.get("from_afterimage", false), id + " preserves the real native body without inventing an afterimage attack.")
						var projected := view._profile_for_cast(cast, field, 1.0)
						var point := view._project(origin, field)
						var height := maxf(39.0, sheet.display_height(132.0))
						var facing := -1.0 if cast.to.x < origin.x else 1.0
						var action: String = sheet.action_for(cast.profile, "wayfarer")
						var contact: int = sheet.attack_frame(0.0, true, action)
						for socket: String in ["hand", "cast", "blade"]:
							var expected: Vector2 = point + sheet.socket_offset(action, contact, socket, height, facing)
							var actual: Variant = projected.get("emission_sockets", {}).get(socket)
							check(actual is Vector2 and actual.is_equal_approx(expected), "%s uses its actual historical %s at the contact frame." % [id, socket])

func render_effects() -> void:
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var signatures := {}
	for size: float in [26.0, 55.0]:
		for first in range(0, forms.size(), 8):
			for child in viewport.get_children():
				viewport.remove_child(child)
				child.queue_free()
			var count := mini(8, forms.size() - first)
			viewport.size = Vector2i(CELL.x * 11, CELL.y * count)
			for row in range(count):
				for column in range(11):
					var clip := Control.new()
					clip.position = Vector2(column * CELL.x, row * CELL.y)
					clip.size = Vector2(CELL)
					clip.clip_contents = true
					viewport.add_child(clip)
					var cell := EffectCell.new()
					cell.profile = forms[first + row].profile
					cell.phase = PHASES[column] if column < 6 else 0.0 if column == 6 else 0.45 if column in [7, 9] else 0.98
					cell.landed = column < 6 or column >= 9
					cell.prepare = column >= 9
					cell.visual_size = size
					clip.add_child(cell)
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			await process_frame
			await RenderingServer.frame_post_draw
			var pixels := viewport.get_texture().get_image()
			for row in range(count):
				var id: String = forms[first + row].id
				var target_region := Rect2i(Vector2i(TARGET) + Vector2i(-80, -130 + row * CELL.y), Vector2i(160, 160))
				check(visible(pixels, target_region, 12) >= 12, "%s contacts at releasezero,scale%.0f." % [id, size])
				for column in range(6, 11):
					var remote := Rect2i(column * CELL.x + 265, row * CELL.y, CELL.x - 265, CELL.y)
					check(visible(pixels, remote, 1) == 0, "%s has no remote%s pixels,scale%.0f." % [id, " setup" if column >= 9 else " miss", size])
				var whiff := Rect2i(6 * CELL.x, row * CELL.y, 255, CELL.y)
				check(visible(pixels, whiff, 8) >= 8, "%s has a visible local whiff." % id)
				for column in [9, 10]:
					check(visible(pixels, Rect2i(column * CELL.x, row * CELL.y, 255, CELL.y), 2) >= 2, "%s has a visible local long setup." % id)
				if size == 26.0:
					var sequence := pixels.get_region(Rect2i(0, row * CELL.y, CELL.x * 6, CELL.y))
					var digest := sequence.get_data().hex_encode().sha256_text()
					check(not signatures.has(digest), "%s has a distinct release from%s." % [id, signatures.get(digest, "")])
					signatures[digest] = id
			if size == 26.0 and first in [0, 64, 128, 192]:
				pixels.save_png("user://six-class-effects-%d.png" % first)
	viewport.queue_free()
	await process_frame

func render_roots_gallery() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CELL.x * PHASES.size(), CELL.y * ROOTS.size())
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	for row in range(ROOTS.size()):
		var profile := Choreography.profile(ROOTS[row], Sim.TILES[ROOTS[row]])
		profile.emission_sockets = SOCKETS
		for column in range(PHASES.size()):
			var cell := EffectCell.new()
			cell.profile = profile
			cell.phase = PHASES[column]
			cell.position = Vector2(column * CELL.x, row * CELL.y)
			viewport.add_child(cell)
	await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("user://six-class-twenty-four-roots.png")
	viewport.queue_free()
	await process_frame

func render_native_gallery() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1200, 2160)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var row := 0
	for hero: String in NATIVE:
		var sheet: RefCounted = Sheet.for_identity("hero", hero)
		for state: String in NATIVE[hero]:
			var frames := [sheet.attack_frame(0.0, false, state), sheet.attack_frame(0.999, false, state), sheet.attack_frame(0.0, true, state), sheet.attack_frame(0.85, true, state)]
			for col in range(4):
				var pose := Pose.new()
				pose.sheet = sheet
				pose.state = state
				pose.frame = frames[col]
				pose.position = Vector2(150 + col * 280, 160 + row * 170)
				viewport.add_child(pose)
			row += 1
	await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("user://six-class-native-gallery.png")
	viewport.queue_free()
	await process_frame

func visible(pixels: Image, region: Rect2i, stop_at: int) -> int:
	var image := pixels.get_region(region)
	image.convert(Image.FORMAT_RGBA8)
	var data := image.get_data()
	var count := 0
	for offset in range(3, data.size(), 4):
		if data[offset] >= 7:
			count += 1
			if count >= stop_at:
				return count
	return count

func check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
