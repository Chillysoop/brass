extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Choreography = preload("res://scripts/hero_attack_choreography.gd")
const Effects = preload("res://scripts/ronin_blade_effects.gd")
const Attack = preload("res://scripts/attack_animation.gd")
const Sheet = preload("res://scripts/combat_sprite_sheet.gd")
const View = preload("res://scripts/arena_view.gd")
const Catalog = preload("res://scripts/tile_animation_catalog.gd")
const PHASES := [0.0, 0.04, 0.18, 0.34, 0.52, 0.72]
const CELL := Vector2i(400, 240)
const START := Vector2(80, 180)
const TARGET := Vector2(300, 180)
const SOCKETS := {"blade": Vector2(122, 137), "hand": Vector2(95, 151)}

var failures: Array[String] = []
var forms: Array[Dictionary] = []
var stopped_profiles: Array[Dictionary] = []


class ReleaseCell extends Node2D:
	var profile: Dictionary
	var phase := 0.0
	var landed := true
	var preparation := false
	var visual_size := 29.0
	func _draw() -> void:
		if preparation:
			Attack.draw_hero_anticipation(self, START, 1.0, visual_size, phase, profile, profile.tile_animation.beats)
		else:
			Attack.draw_cast_back(self, profile, START, TARGET, Vector2(240, 180), phase, visual_size, landed)
			Attack.draw_cast(self, profile, START, TARGET, Vector2(240, 180), phase, visual_size, landed)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var sheet: RefCounted = Sheet.for_identity("hero", "duelist")
	var view := View.new()
	view.size = Vector2(850, 357)
	root.add_child(view)
	view.set_process(false)
	var recipes := {}
	var emissions := {}
	var actions := {}
	for id: String in Effects.ROOTS:
		_check(Catalog.MOTIFS.has(id), "%s has an authored sword motif." % id)
		for tier: Array in Sim.FORGE_FAMILIES.get(id, []):
			for form: String in tier:
				var tile: Dictionary = Sim.TILES[form]
				var profile := Choreography.profile(form, tile)
				profile.emission_sockets = SOCKETS
				var recipe := Attack._emission_recipe(profile)
				_check(recipe.get("ronin_root") == id and Effects.handles(recipe), "%s selects its actual Ronin root." % form)
				_check(recipe.get("beats") == tile.width, "%s retains its complete preparation width." % form)
				_check(recipe.get("ronin_hits") == tile.get("slash_hits", 1), "%s reads real cut count without inventing hits." % form)
				_check(profile.style in ["slash", "spin", "dash"] and profile.sprite_fusion == "slash", "%s remains a sword effect even when heavy or mobile." % form)
				var action: String = sheet.action_for(profile, "duelist")
				actions[action] = true
				_check(sheet.is_animated(action), "%s uses a native Duelist action." % form)
				_check(sheet.attack_frame(0.999, false, action) < sheet.attack_frame(0.0, true, action), "%s's native body does not contact before release." % form)
				for name: String in ["hand", "blade"]:
					_check(sheet.has_socket(action, sheet.attack_frame(0.0, true, action), name), "%s has a reviewed native %s anchor." % [form, name])
				var raster_identity: Array = []
				for phase: float in PHASES:
					var stamps := Effects.release_stamps(recipe, START, TARGET, Vector2(240, 180), phase, 29.0, true)
					_check(stamps.size() <= 64, "%s keeps its slash sprites bounded." % form)
					raster_identity.append(stamps)
					if phase == 0.0:
						_check(stamps.any(func(stamp: Dictionary): return stamp.at.distance_to(TARGET - Vector2(0, 29 * 0.8)) < 1.0), "%s has exact endpoint contact at release zero." % form)
					for layer: String in ["front", "back"]:
						var miss := Effects.release_stamps(recipe, START, TARGET, Vector2(240, 180), phase, 29.0, false, layer)
						_check(miss.all(func(stamp: Dictionary): return stamp.at.distance_to(SOCKETS.blade) < 65.0), "%s's miss stays by its weapon." % form)
				var signature := JSON.stringify(raster_identity)
				_check(not emissions.has(signature), "%s has a distinct authored slash sequence from %s." % [form, emissions.get(signature, "")])
				emissions[signature] = form
				for phase: float in [0.0, 0.45, 0.98]:
					var setup := Effects.anticipation_stamps(recipe, START, 1.0, 29.0, phase, tile.width)
					_check(not setup.is_empty() and setup.all(func(stamp: Dictionary): return stamp.material != "slash"), "%s has full-width blade preparation without early cuts." % form)
				forms.append({"id": form, "profile": profile, "root": id, "width": tile.width})
		_check(not Sim.FORGE_FAMILIES.get(id, []).is_empty(), "%s is a real runtime family." % id)
		var key := JSON.stringify(Catalog.MOTIFS[id].particles)
		_check(not recipes.has(key), "%s has its own sword prescription." % id)
		recipes[key] = id
		for speed in [1, 3]:
			_check_release(view, id, speed)
	_check_actual_cuts(view)
	view.queue_free()
	_check(forms.size() == 72 and emissions.size() == 72, "Eight Ronin roots and all64upgrades have distinct releases.")
	_check(["ronin_quick", "ronin_flurry", "ronin_heavy", "ronin_counter", "ronin_draw"].all(
		func(action: String) -> bool: return actions.has(action)),
		"Quick cuts, flurries, cleaves, counters and draw cuts use five dedicated native katana actions.")
	_check(not Effects.handles(Choreography.profile("sweep", Sim.TILES.sweep).tile_animation), "Existing slashes keep their established rendering path.")
	if DisplayServer.get_name() != "headless":
		await _render_checks()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("All72Roninforms have sword-specific releases, native actions and weapon anchors; full preparation, endpoint contact, local misses and unique sequences passed.")
	quit(0 if failures.is_empty() else 1)


func _render_checks() -> void:
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var exact_images := {}
	for scale: float in [26.0, 55.0]:
		for first in range(0, forms.size(), 8):
			for child in viewport.get_children():
				viewport.remove_child(child)
				child.queue_free()
			var count := mini(8, forms.size() - first)
			viewport.size = Vector2i(CELL.x * 9, CELL.y * count)
			for row in range(count):
				for column in range(9):
					var cell := ReleaseCell.new()
					cell.profile = forms[first + row].profile
					cell.position = Vector2(column * CELL.x, row * CELL.y)
					cell.phase = PHASES[column] if column < 6 else (0.0 if column == 6 else 0.45 if column == 7 else 0.98)
					cell.preparation = column >= 7
					cell.landed = column != 6
					cell.visual_size = scale
					viewport.add_child(cell)
			viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
			await process_frame
			await RenderingServer.frame_post_draw
			var picture := viewport.get_texture().get_image()
			for row in range(count):
				var id: String = forms[first + row].id
				var target_box := Rect2i(Vector2i(TARGET) + Vector2i(-80, -120 + row * CELL.y), Vector2i(160, 150))
				_check(_visible(picture, target_box, 12) >= 12, "%s visibly hits at exact release zero,scale%.0f." % [id, scale])
				var missed := Rect2i(6 * CELL.x + 230, row * CELL.y + 10, CELL.x - 230, CELL.y - 10)
				_check(_visible(picture, missed, 1) == 0, "%s paints no remote miss contact,scale%.0f." % [id, scale])
				var whiff := Rect2i(6 * CELL.x, row * CELL.y + 10, 220, CELL.y - 10)
				_check(_visible(picture, whiff, 8) >= 8, "%s has a visible local sword whiff." % id)
				for column in [7, 8]:
					var local := Rect2i(column * CELL.x, row * CELL.y, 200, CELL.y)
					_check(_visible(picture, local, 2) >= 2, "%s has a visible full-block setup at phase%.2f,scale%.0f." % [id, PHASES[column] if column < 6 else 0.45 if column == 7 else 0.98, scale])
					var remote := Rect2i(column * CELL.x + 225, row * CELL.y + 10, CELL.x - 225, CELL.y - 10)
					_check(_visible(picture, remote, 1) == 0, "%s does not hit a target during preparation." % id)
				if scale == 26.0:
					var sequence := picture.get_region(Rect2i(0, row * CELL.y, CELL.x * 6, CELL.y))
					var digest := sequence.get_data().hex_encode().sha256_text()
					_check(not exact_images.has(digest), "%s renders a distinct release sequence from%s." % [id, exact_images.get(digest, "")])
					exact_images[digest] = id
			if first == 0 and scale == 26.0:
				picture.save_png("user://ronin-release-first-family.png")
	viewport.queue_free()
	await _render_stopped_bursts()
	await _render_gallery()


func _render_gallery() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CELL.x * PHASES.size(), CELL.y * Effects.ROOTS.size())
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	for row in range(Effects.ROOTS.size()):
		var id: String = Effects.ROOTS[row]
		var profile := Choreography.profile(id, Sim.TILES[id])
		profile.emission_sockets = SOCKETS
		for column in range(PHASES.size()):
			var cell := ReleaseCell.new()
			cell.profile = profile
			cell.position = Vector2(column * CELL.x, row * CELL.y)
			cell.phase = PHASES[column]
			viewport.add_child(cell)
	await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("user://ronin-eight-roots.png")
	viewport.queue_free()
	await process_frame


func _render_stopped_bursts() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CELL.x * PHASES.size(), CELL.y * stopped_profiles.size())
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	for row in range(stopped_profiles.size()):
		for column in range(PHASES.size()):
			var cell := ReleaseCell.new()
			cell.profile = stopped_profiles[row]
			cell.position = Vector2(column * CELL.x, row * CELL.y)
			cell.phase = PHASES[column]
			viewport.add_child(cell)
	await process_frame
	await RenderingServer.frame_post_draw
	var picture := viewport.get_texture().get_image()
	var signatures := {}
	for row in range(stopped_profiles.size()):
		var sequence := picture.get_region(Rect2i(0, row * CELL.y, CELL.x * PHASES.size(), CELL.y))
		var digest := sequence.get_data().hex_encode().sha256_text()
		_check(not signatures.has(digest), "First-cut kill,second-cut kill and complete four-cut bursts render different actual follow-through.")
		signatures[digest] = true
	picture.save_png("user://ronin-burst-stops.png")
	viewport.queue_free()
	await process_frame


func _visible(picture: Image, region: Rect2i, stop_at: int) -> int:
	var occupied := picture.get_region(region)
	occupied.convert(Image.FORMAT_RGBA8)
	var pixels := occupied.get_data()
	var count := 0
	for offset in range(3, pixels.size(), 4):
		if pixels[offset] >= 7:
			count += 1
			if count >= stop_at:
				return count
	return count


func _check_release(view: View, id: String, speed: int) -> void:
	var tile: Dictionary = Sim.TILES[id]
	var width := int(tile.width)
	var start := Sim.BEATS - width
	var ready := start * Sim.TICKS_PER_BEAT
	var release := Sim.LOOP_TICKS
	var lanes := [[{"id": id, "start": start, "target": "nearest"}]]
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": 42, "encounter": "battle", "heroes": [{"hero": "duelist", "hp": 5000, "max_hp": 10000}]})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 999999
		if unit.side == "enemy":
			unit.hp = 10000
			unit.max_hp = 10000
			unit.pos = Vector2(460 + (sim.units.find(unit) - 1) * 75, 265)
	sim.units[0].pos = Vector2(400, 265)
	view.reset_view(sim.units, lanes)
	var hero: Dictionary = sim.units[0]
	var early := false
	var preparation_samples := 0
	while sim.tick < release:
		var events := sim.step()
		view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
		if sim.tick < release:
			early = early or view._actor_casts.has(hero.id)
		if sim.tick in [ready + 1, ready + width * Sim.TICKS_PER_BEAT / 2, release - 1]:
			var windup: Dictionary = view._windup_details(hero)
			_check(not windup.is_empty() and windup.get("beats") == width and windup.get("charge", 1.0) < 1.0,
				"%s prepares across its complete%d-beat width at%dx." % [id, width, speed])
			preparation_samples += 1
	var cues: Array = sim.visual_cues.filter(func(cue: Dictionary): return cue.kind == "hero_cast" and cue.tile == id)
	_check(not early and cues.size() == 1 and cues[0].tick == release
		and view._actor_casts.get(hero.id, {}).get("tile") == id,
		"%s releases its sword art once at the exact beat12right edge at%dx." % [id, speed])
	_check(preparation_samples >= 2, "%s sampled early,middle and final preparation." % id)


func _check_actual_cuts(view: View) -> void:
	for health: int in [1, 15, 10000]:
		var lanes := [[{"id": "petal_storm", "start": Sim.BEATS - 5, "target": "nearest"}]]
		var sim := Sim.new()
		sim.start(lanes, "solo", {"seed": 42, "encounter": "battle", "heroes": [{"hero": "duelist", "hp": 5000, "max_hp": 10000}]})
		for unit: Dictionary in sim.units:
			unit.speed = 0.0
			unit.next_attack = 999999
			if unit.side == "enemy":
				unit.hp = health
				unit.max_hp = health
				unit.guard = 0
				unit.pos = Vector2(460 + (sim.units.find(unit) - 1) * 75, 265)
		sim.units[0].pos = Vector2(400, 265)
		view.reset_view(sim.units, lanes)
		while sim.tick < Sim.LOOP_TICKS and sim.outcome == "":
			var events := sim.step()
			view.present(sim.units, events, sim.tick, sim.visual_cues)
		var cues: Array = sim.visual_cues.filter(func(cue: Dictionary): return cue.kind == "hero_cast" and cue.tile == "petal_storm")
		var expected := 1 if health == 1 else 2 if health == 15 else 4
		_check(cues.size() == 1 and cues[0].get("slash_hits_landed") == expected,
			"PetalStorm's actual%d-cut burst is recorded after target HP%d." % [expected, health])
		var cast: Dictionary = view._actor_casts.get(sim.units[0].id, {})
		_check(cast.get("profile", {}).get("tile_animation", {}).get("ronin_hits") == expected,
			"The sword renderer only decorates the%d cuts that really landed." % expected)
		if cast.has("profile"):
			stopped_profiles.append(cast.profile.duplicate(true))
		_check(view._hero_profile("petal_storm").tile_animation.ronin_hits == 4,
			"A short burst does not mutate the cached four-cut authored profile.")


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
