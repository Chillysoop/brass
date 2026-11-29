extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Catalog = preload("res://scripts/tile_enchantments.gd")
const Visuals = preload("res://scripts/class_enchantment_visuals.gd")
const Particles = preload("res://scripts/combat_particles.gd")
const Icons = preload("res://scripts/game_icons.gd")
const View = preload("res://scripts/arena_view.gd")
const CELL := Vector2i(280, 140)
const PHASES := [0.0, 0.15, 0.4, 0.7, 1.0]
var failures: Array[String] = []

class EffectCell extends Node2D:
	var effect: Dictionary
	var phase := 0.0
	func _draw() -> void:
		Visuals.draw(self, effect, Vector2(50, 100), Vector2(225, 100), phase, 1.0,
			PackedVector2Array([Vector2(50, 100), Vector2(120, 75), Vector2(225, 100)]),
			[Vector2(180, 80), Vector2(225, 100)])


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_check_catalog()
	await _check_passive_isolation()
	if DisplayServer.get_name() != "headless":
		await _render_gallery()
	else:
		print("Class enchantment catalogue and passive isolation checked; GPU pixels require the GPU pass.")
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Thirty enchantments, twenty-four distinct sigils and finite textured motifs, retained textures and passive body isolation pass.")
	quit(0 if failures.is_empty() else 1)


func _check_catalog() -> void:
	_check(Catalog.IDS.size() == 30 and Catalog.CLASS_IDS.size() == 12 and Visuals.RECIPES.size() == 24,
		"Six shared and twenty-four class-inspired enchantments have a complete presentation catalogue.")
	var seen := {}
	var art_hashes := {}
	for hero_id: String in Sim.HERO_CLASSES:
		var ids: Array = Catalog.CLASS_IDS.get(hero_id, [])
		_check(ids.size() == 2, "%s supplies two enchantments." % hero_id)
		for id: String in ids:
			var info := Catalog.info(id)
			_check(not seen.has(id) and info.get("class") == hero_id and not str(info.get("description", "")).is_empty(),
				"%s has a unique identity, class theme and complete rules." % id)
			seen[id] = true
			_check(Visuals.RECIPES.has(id), "%s has an authored particle motif." % id)
			var fits := false
			for tile_id: String in Sim.TILES:
				fits = fits or Catalog.is_eligible(id, Sim.TILES[tile_id], tile_id)
			_check(fits, "%s can attach to real equipment." % id)
			var texture := Icons.icon(str(info.get("icon", "")))
			_check(texture != null and texture.resource_path.ends_with(".svg"), "%s loads its own SVG." % id)
			if texture != null:
				var pixels := texture.get_image()
				var digest := pixels.get_data().hex_encode().sha256_text()
				_check(not art_hashes.has(digest) and pixels.get_pixel(0, 0).a < 0.05,
					"%s has distinct artwork with transparent corners." % id)
				art_hashes[digest] = id
	for id: String in Visuals.RECIPES:
		var recipe: Array = Visuals.RECIPES[id]
		_check(Particles.MATERIALS.has(recipe[0]) and Particles.MATERIALS.has(recipe[1]) and int(recipe[3]) <= 24,
			"%s uses bounded original particle textures." % id)


func _check_passive_isolation() -> void:
	var stage := Control.new()
	root.add_child(stage)
	current_scene = stage
	var view := View.new()
	stage.add_child(view)
	view.size = Vector2(856, 500)
	view.set_process(false)
	view._combat_audio.allow_playback = false
	var lanes := [[{"id": "slam", "start": 9, "target": "nearest"}], []]
	var sim := Sim.new()
	sim.start(lanes, "duo", {"seed": 42, "encounter": "opening",
		"heroes": [{"hero": "apothecary", "hp": 100, "max_hp": 100},
			{"hero": "warden", "hp": 100, "max_hp": 100}]})
	view.reset_view(sim.units, lanes)
	var actor := str(sim.units[0].id)
	view._actor_casts[actor] = {"tile": "slam", "age": 0.17, "lifetime": 0.8}
	var body: Dictionary = view._actor_casts[actor]
	for id: String in Visuals.RECIPES:
		var cue := _cue(id)
		cue.actor = actor
		cue.tick = 1
		view.present(sim.units, [cue], 1, [], 3)
		_check(is_same(view._actor_casts.get(actor, {}), body) and view._attack_casts.is_empty(),
			"%s passive never replays or replaces a native weapon action." % id)
		_check(view._effects.any(func(effect: Dictionary):
			return effect.kind == "class_enchantment" and effect.class_enchantment == id and effect.age == 0.0),
			"%s enters the finite renderer at age zero." % id)
	var moving_ally := str(sim.units[1].id)
	var movement := _cue("rescue_dose")
	movement.kind = "retreat"
	movement.actor = actor
	movement.target = moving_ally
	movement["mover"] = moving_ally
	movement.tick = 2
	view.present(sim.units, [movement], 2, [], 3)
	_check(view._movement_recoveries.has(moving_ally) and not view._movement_recoveries.has(actor),
		"Rescue Dose and Phase Pocket animate the actual moved ally while retaining their owner's source credit.")
	view.playback_paused = true
	var count: int = view._effects.size()
	view._process(1.0)
	_check(view._effects.size() == count, "Pause freezes enchantment particles.")
	view.playback_paused = false
	view._actor_casts.clear()
	view._process(2.0)
	_check(view._effects.is_empty(), "All enchantment particles expire.")
	stage.queue_free()
	await process_frame


func _render_gallery() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CELL.x * PHASES.size(), CELL.y * Visuals.RECIPES.size())
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var ids: Array = Visuals.RECIPES.keys()
	for row in range(ids.size()):
		for column in range(PHASES.size()):
			var cell := EffectCell.new()
			cell.effect = _cue(ids[row])
			cell.phase = PHASES[column]
			cell.position = Vector2(column * CELL.x, row * CELL.y)
			viewport.add_child(cell)
			var label := Label.new()
			label.text = "%s · %.2f" % [ids[row], cell.phase]
			label.position = Vector2(8, 2)
			label.add_theme_font_size_override("font_size", 14)
			label.add_theme_color_override("font_color", Color("#e9c37c"))
			cell.add_child(label)
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var pixels := viewport.get_texture().get_image()
	var signatures := {}
	for row in range(ids.size()):
		var region := pixels.get_region(Rect2i(0, row * CELL.y + 27, CELL.x * 4, CELL.y - 27))
		var digest := region.get_data().hex_encode().sha256_text()
		_check(not signatures.has(digest), "%s has a distinct rendered textured motion." % ids[row])
		signatures[digest] = ids[row]
		_check(_visible(pixels, Rect2i(0, row * CELL.y + 27, CELL.x, CELL.y - 27)) > 15,
			"%s is visible at release." % ids[row])
		_check(_colored(pixels, Rect2i(25, row * CELL.y + 55, 22, 23)) > 8,
			"%s retains its colored SVG instead of a white texture placeholder." % ids[row])
		_check(_visible(pixels, Rect2i(CELL.x * 4, row * CELL.y + 27, CELL.x, CELL.y - 27)) == 0,
			"%s is transparent when its finite lifetime ends." % ids[row])
	_check(Visuals._icons.size() == 24 and Visuals._icons.values().all(func(texture: Variant): return texture is Texture2D),
		"All twenty-four canvas Texture2D references stay alive.")
	pixels.save_png("user://class-enchantment-24-motifs.png")
	viewport.queue_free()
	await process_frame


func _cue(id: String) -> Dictionary:
	return {"kind": "class_enchantment", "class_enchantment": id, "enchantment_effect": id,
		"enchantment": id, "source_tile": "slam", "tile": "slam", "actor": "hero_0", "target": "target",
		"tick": 0, "beat": 1, "amount": 1, "from": Vector2(100, 250), "to": Vector2(450, 250),
		"six_origin_order": 1, "trigger_actor": "hero_0", "trigger_tile": "slam"}


func _visible(pixels: Image, region: Rect2i) -> int:
	var count := 0
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			if pixels.get_pixel(x, y).a > 0.03:
				count += 1
	return count


func _colored(pixels: Image, region: Rect2i) -> int:
	var count := 0
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			var pixel := pixels.get_pixel(x, y)
			if pixel.a > 0.1 and maxf(pixel.r, maxf(pixel.g, pixel.b)) - minf(pixel.r, minf(pixel.g, pixel.b)) > 0.08:
				count += 1
	return count


func _check(value: bool, message: String) -> bool:
	if not value:
		failures.append(message)
	return value
