extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const View = preload("res://scripts/arena_view.gd")
const Sheet = preload("res://scripts/combat_sprite_sheet.gd")
const Choreography = preload("res://scripts/hero_attack_choreography.gd")
const Catalog = preload("res://scripts/tile_animation_catalog.gd")
const AttackAnimation = preload("res://scripts/attack_animation.gd")
const Shields = preload("res://scripts/shield_identity_tiles.gd")
const Mobile = preload("res://scripts/mobile_identity_tiles.gd")
const HEROES := ["warden", "bulwark", "lancer", "duelist"]
const SAMPLE_PHASES := [0.04, 0.18, 0.34, 0.52, 0.72, 0.91]
const SAMPLE_SIZE := Vector2i(320, 220)

var failures: Array[String] = []
var forms := 0


class ReleaseSamples extends Node2D:
	var tiles: Array[Dictionary] = []
	func _draw() -> void:
		for row: int in tiles.size():
			var profile: Dictionary = tiles[row].profile
			for column: int in SAMPLE_PHASES.size():
				var offset := Vector2(column * SAMPLE_SIZE.x, row * SAMPLE_SIZE.y)
				var start := offset + Vector2(72, 165)
				var target := offset + Vector2(225, 165)
				AttackAnimation.draw_cast_back(self, profile, start, target, offset + Vector2(190, 165), SAMPLE_PHASES[column], 29.0, true)
				AttackAnimation.draw_cast(self, profile, start, target, offset + Vector2(190, 165), SAMPLE_PHASES[column], 29.0, true)


class LabeledSamples extends Node2D:
	var source: Texture2D
	var labels: Array[String] = []
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, source.get_size()), Color("#17222d"))
		draw_texture(source, Vector2.ZERO)
		for row: int in labels.size():
			draw_string(ThemeDB.fallback_font, Vector2(10, row * SAMPLE_SIZE.y + 22), labels[row], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#f4e5c5"))


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var view := View.new()
	view.size = Vector2(1000, 520)
	root.add_child(view)
	view.set_process(false)
	var signatures := {}
	for hero: String in HEROES:
		var roots: Array = Shields.BY_CLASS.get(hero, Mobile.BY_CLASS.get(hero, []))
		var sheet: RefCounted = Sheet.for_identity("hero", hero)
		var actions := {}
		_check(roots.size() == 4, "%s has four class-specific visual roots." % hero)
		for id: String in roots:
			var motif: Dictionary = Catalog.MOTIFS.get(id, {})
			_check(not motif.is_empty(), "%s has an authored visual prescription." % id)
			var signature := JSON.stringify(motif.get("particles", {}))
			_check(not signatures.has(signature), "%s has a distinct particle trajectory, material and cadence." % id)
			signatures[signature] = true
			for tier: Array in Sim.FORGE_FAMILIES.get(id, []):
				for form: String in tier:
					var tile: Dictionary = Sim.TILES[form]
					var profile := Choreography.profile(form, tile)
					var recipe: Dictionary = profile.get("tile_animation", {})
					_check(recipe.get("motif") == motif and recipe.get("beats") == tile.width,
						"%s preserves its own root effect and full-width preparation." % form)
					var action: String = sheet.action_for(profile, hero)
					actions[action] = true
					_check(not action.is_empty() and sheet.is_animated(action), "%s selects an imported native %s action." % [form, hero])
					var before: int = sheet.attack_frame(0.999, false, action)
					var contact: int = sheet.attack_frame(0.0, true, action)
					_check(before < contact, "%s's native body stays before contact until its release." % form)
					for socket: String in ["hand", "blade", "muzzle", "cast", "feet"]:
						_check(sheet.has_socket(action, contact, socket), "%s's chosen native contact frame has its %s anchor." % [form, socket])
					if form != id:
						_check(not recipe.get("particle_layers", []).is_empty(), "%s exposes material responses for its actual upgraded mechanics." % form)
					forms += 1
			for speed: int in [1, 3]:
				_check_release(view, hero, id, speed)
		_check(actions.size() >= 2, "%s's new roots select distinct native body actions." % hero)
	_check(forms == 144 and signatures.size() == 16, "All sixteen roots and their 128 upgraded forms reach the real visual path.")
	_check(Sheet.action_family(Choreography.profile("banner_pierce", Sim.TILES.banner_pierce), "lancer") == "attack_heavy"
		and Sheet.action_family(Choreography.profile("citadel_step", Sim.TILES.citadel_step), "bulwark") == "attack_heavy",
		"The broad spear and protective rush use heavy native setup while retaining dash effects.")
	_check(Choreography.profile("banner_pierce", Sim.TILES.banner_pierce).style == "dash"
		and Choreography.profile("citadel_step", Sim.TILES.citadel_step).style == "dash",
		"Authored body selection does not replace the actual mobility effect family.")
	_check(Choreography.profile("guardian_hook", Sim.TILES.guardian_hook).sprite_fusion == "impact",
		"The Bulwark's mechanical hook uses a physical contact effect rather than a gravity spell.")
	_check(Sheet.action_family({"style": "slash", "action_family": "missing_or_arbitrary_clip"}, "duelist") == "attack_quick",
		"An unsupported authored body family follows the existing safe selection fallback.")
	if DisplayServer.get_name() != "headless":
		await _check_rendered_releases()
	view.queue_free()
	await process_frame
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("All 144 new class tile forms have authored effects, appropriate native bodies and contact anchors; all sixteen roots release at their exact right edge at 1x/3x.")
	quit(0 if failures.is_empty() else 1)


func _check_rendered_releases() -> void:
	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(viewport)
	var samples := ReleaseSamples.new()
	viewport.add_child(samples)
	var identities: Array[String] = []
	var roots: Array[String] = []
	for hero: String in HEROES:
		for id: String in Shields.BY_CLASS.get(hero, Mobile.BY_CLASS.get(hero, [])):
			roots.append(id)
			for tier: Array in Sim.FORGE_FAMILIES[id]:
				for form: String in tier:
					identities.append(form)
	var fingerprints := {}
	for first: int in range(0, identities.size(), 8):
		var batch := identities.slice(first, mini(first + 8, identities.size()))
		var image := await _render_batch(viewport, samples, batch)
		for row: int in batch.size():
			var pixels := PackedByteArray()
			var visible := 0
			for column: int in SAMPLE_PHASES.size():
				var frame := image.get_region(Rect2i(Vector2i(column * SAMPLE_SIZE.x, row * SAMPLE_SIZE.y), SAMPLE_SIZE))
				visible += int(frame.get_used_rect().has_area())
				pixels.append_array(frame.get_data())
			_check(visible >= 3, "%s has visible textured art over several release phases." % batch[row])
			var hash_context := HashingContext.new()
			hash_context.start(HashingContext.HASH_SHA256)
			hash_context.update(pixels)
			var signature := hash_context.finish().hex_encode()
			_check(not fingerprints.has(signature), "%s and %s must not render an identical release." % [batch[row], fingerprints.get(signature, "")])
			fingerprints[signature] = batch[row]
	for group: int in range(2):
		var batch := roots.slice(group * 8, group * 8 + 8)
		var image := await _render_batch(viewport, samples, batch)
		samples.hide()
		var labeled := LabeledSamples.new()
		labeled.source = ImageTexture.create_from_image(image)
		for id: String in batch:
			labeled.labels.append(Sim.TILES[id].label)
		viewport.add_child(labeled)
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		await process_frame
		await RenderingServer.frame_post_draw
		viewport.get_texture().get_image().save_png("user://identity-%s.png" % ("shields" if group == 0 else "mobile"))
		labeled.free()
		samples.show()
	viewport.queue_free()
	print("GPU rendered all %d new forms across six release phases, with no identical rendered sequences." % identities.size())


func _render_batch(viewport: SubViewport, samples: ReleaseSamples, ids: Array) -> Image:
	samples.tiles.clear()
	for id: String in ids:
		samples.tiles.append({"profile": Choreography.profile(id, Sim.TILES[id])})
	viewport.size = Vector2i(SAMPLE_SIZE.x * SAMPLE_PHASES.size(), SAMPLE_SIZE.y * ids.size())
	samples.queue_redraw()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	await process_frame
	await RenderingServer.frame_post_draw
	return viewport.get_texture().get_image()


func _check_release(view: View, hero_id: String, id: String, speed: int) -> void:
	var tile: Dictionary = Sim.TILES[id]
	var start := Sim.BEATS - int(tile.width)
	var target: String = "self" if tile.targets == ["self"] else "nearest"
	var lanes := [[{"id": id, "start": start, "target": target}]]
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": 42, "encounter": "battle", "heroes": [{"hero": hero_id, "hp": 5000, "max_hp": 10000}]})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 999999
		if unit.side == "enemy":
			unit.hp = 10000
			unit.max_hp = 10000
			unit.pos = Vector2(470 + (sim.units.find(unit) - 1) * 80, 265)
	sim.units[0].pos = Vector2(400, 265)
	view.reset_view(sim.units, lanes)
	var hero: Dictionary = sim.units[0]
	var early := false
	while sim.tick < Sim.LOOP_TICKS:
		var events := sim.step()
		view.present(sim.units, events, sim.tick, sim.visual_cues, speed)
		if sim.tick < Sim.LOOP_TICKS:
			early = early or view._actor_casts.has(hero.id)
	var releases: Array = sim.visual_cues.filter(func(cue: Dictionary): return cue.kind == "hero_cast" and cue.tile == id)
	_check(not early and releases.size() == 1 and releases[0].tick == Sim.LOOP_TICKS
		and view._actor_casts.get(hero.id, {}).get("tile", "") == id,
		"%s/%s starts no contact effect early and releases once at the loop's exact final tile edge at %dx." % [hero_id, id, speed])


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
