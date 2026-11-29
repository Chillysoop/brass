extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Catalog = preload("res://scripts/regional_boss_relics.gd")
const Visuals = preload("res://scripts/regional_boss_relic_visuals.gd")
const Particles = preload("res://scripts/combat_particles.gd")
const Icons = preload("res://scripts/game_icons.gd")
const View = preload("res://scripts/arena_view.gd")
const CELL := Vector2i(280, 145)
const PHASES := [0.0, 0.18, 0.45, 0.72, 1.0]
var failures: Array[String] = []

class EffectCell extends Control:
	var effect: Dictionary
	var phase := 0.0
	func _draw() -> void:
		for layer: String in ["back", "front"]:
			Visuals.draw(self, effect, Vector2(55, 108), Vector2(225, 108), phase, 1.0,
				PackedVector2Array([Vector2(55, 108), Vector2(125, 78), Vector2(225, 108)]),
				[Vector2(180, 80), Vector2(225, 108)], layer)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_catalog()
	await _view_state()
	if DisplayServer.get_name() != "headless":
		await _gallery()
	else:
		print("Regional relic identities and presentation state checked; rendered pixels require the GPU pass.")
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Twelve distinct native portraits and HUD sigils, finite release/readiness flourishes, passive isolation, pause, and revival body/cast ordering pass.")
	quit(0 if failures.is_empty() else 1)


func _catalog() -> void:
	_check(Catalog.IDS.size() == 12 and Visuals.RECIPES.size() == 12, "All twelve regional relics have authored presentation.")
	var portraits := {}
	var sigils := {}
	var motifs := {}
	for id: String in Catalog.IDS:
		var portrait := Icons.relic_art(id)
		_check(portrait != null and portrait.resource_path == "res://assets/relics/%s.png" % id.replace("_", "-"),
			id + " loads its native transparent painted portrait, without a fallback.")
		if portrait != null:
			var image := portrait.get_image()
			var digest := image.get_data().hex_encode().sha256_text()
			_check(not portraits.has(digest) and image.get_pixel(0, 0).a < 0.05
				and image.get_pixel(image.get_width() - 1, image.get_height() - 1).a < 0.05,
				id + " has unique painted art and transparent corners.")
			portraits[digest] = id
		var sigil := Icons.icon(Icons.relic(id))
		_check(sigil != null and sigil.resource_path.ends_with(id.replace("_", "-") + ".svg"), id + " has its own HUD sigil.")
		if sigil != null:
			var image := sigil.get_image()
			var digest := image.get_data().hex_encode().sha256_text()
			_check(not sigils.has(digest) and image.get_pixel(0, 0).a < 0.05, id + " has distinct transparent HUD art.")
			sigils[digest] = id
		var recipe: Array = Visuals.RECIPES[id]
		_check(Particles.MATERIALS.has(recipe[0]) and Particles.MATERIALS.has(recipe[1])
			and int(recipe[4]) <= 28 and not motifs.has(recipe[2]), id + " has a bounded distinct textured motion.")
		motifs[recipe[2]] = id


func _view_state() -> void:
	var stage := Control.new()
	root.add_child(stage)
	current_scene = stage
	var view := View.new()
	stage.add_child(view)
	view.hide() # State-only fixtures below deliberately omit native cast art data.
	view.size = Vector2(856, 500)
	view.set_process(false)
	view._combat_audio.allow_playback = false
	var lanes := [[{"id": "slam", "start": 9, "target": "nearest"}], []]
	var sim := Sim.new()
	sim.start(lanes, "duo", {"seed": 42, "encounter": "opening",
		"heroes": [{"hero": "apothecary", "hp": 100, "max_hp": 100}, {"hero": "warden", "hp": 100, "max_hp": 100}]})
	view.reset_view(sim.units, lanes)
	var actor := str(sim.units[0].id)
	var ally := str(sim.units[1].id)
	var native := {"tile": "slam", "actor": actor, "tick": 1, "age": 0.17, "lifetime": 0.8}
	view._actor_casts[actor] = native
	for id: String in Catalog.IDS:
		var cue := _cue(id)
		cue.actor = actor
		cue.tick = 1
		view.present(sim.units, [cue], 1, [], 3)
		_check(is_same(view._actor_casts.get(actor, {}), native) and view._attack_casts.is_empty(),
			id + " does not replay or replace the actual weapon or body animation.")
		_check(view._effects.any(func(effect: Dictionary):
			return effect.kind == "regional_boss_relic" and effect.regional_boss_relic == id and effect.age == 0.0),
			id + " enters the finite renderer at the real release.")
	view._effects.clear()
	var ready := _cue("wreckseed_dynamo", true)
	ready.tick = 10
	ready.regional_until = 136
	view.present(sim.units, [ready], 10, [], 3)
	_check(view._effects.size() == 1 and is_equal_approx(view._effects[0].lifetime, 2.1), "Readiness uses the actual six-beat state expiry.")
	view.present(sim.units, [], 100, [], 3)
	_check(view._effects.size() == 1, "Stored readiness stays present before actual expiry.")
	view.present(sim.units, [], 137, [], 3)
	_check(view._effects.is_empty(), "Accelerated simulation clears readiness at actual expiry.")
	view.present(sim.units, [ready], 10, [], 1)
	view.present(sim.units, [_cue("wreckseed_dynamo")], 20, [], 1)
	_check(view._effects.size() == 1 and not str(view._effects[0].regional_boss_effect).ends_with("_ready"),
		"Releasing a stored effect removes its matching readiness marker.")
	var move := _cue("crown_of_safe_passage")
	move.kind = "retreat"
	move.actor = actor
	move.target = ally
	move["mover"] = ally
	view.present(sim.units, [move], 21, [], 3)
	_check(view._movement_recoveries.has(ally) and not view._movement_recoveries.has(actor), "Escort recovery follows the actual recipient, not the credited Guard giver.")
	view.playback_paused = true
	var before: Array = view._effects.duplicate(true)
	view._process(1.0)
	_check(view._effects == before, "Pause freezes regional particle ages.")
	view.playback_paused = false
	view._actor_casts.clear()
	view._process(3.0)
	_check(view._effects.is_empty(), "Regional effects have no permanent particle residue.")
	var waiting := _cue("ferrymans_oar", true)
	view.present(sim.units, [waiting], 22, [], 1)
	view._process(3.0)
	_check(view._effects.size() == 1, "Ferryman readiness waits for a real support tile without inventing a time limit.")
	view.present(sim.units, [_cue("ferrymans_oar")], 24, [], 1)
	view._process(1.0)
	_check(view._effects.is_empty(), "A real revival clears Ferryman readiness and its finite release expires.")
	# The view receives all casts before processing events. A revived later lane
	# can legitimately attack later on that same simulation tick.
	var stale := {"actor": ally, "tile": "slam", "tick": 21, "activation_order": 3, "age": 0.2, "lifetime": 1.0}
	var later := {"actor": ally, "tile": "slam", "tick": 22, "activation_order": 5, "age": 0.0, "lifetime": 1.0}
	view._sprite_deaths[ally] = {"age": 0.1, "duration": 1.0}
	view._sprite_reactions[ally] = {"age": 0.0}
	view._sprite_hits[ally] = 0.0
	view._actor_casts[ally] = stale
	view._attack_casts = [stale]
	view._clear_revived_body(ally, Vector2(260, 190), 22, 4)
	_check(not view._sprite_deaths.has(ally) and not view._sprite_reactions.has(ally)
		and not view._sprite_hits.has(ally) and not view._actor_casts.has(ally) and view._attack_casts.is_empty()
		and view._positions[ally] == Vector2(260, 190), "Revival removes stale death, recoil, position and attack state.")
	view._actor_casts[ally] = later
	view._attack_casts = [stale, later]
	view._clear_revived_body(ally, Vector2(260, 190), 22, 4)
	_check(is_same(view._actor_casts.get(ally, {}), later) and view._attack_casts.size() == 1
		and is_same(view._attack_casts[0], later), "Revival retains a real later-lane cast on that same tick.")
	stage.queue_free()
	await process_frame


func _gallery() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(CELL.x * PHASES.size(), CELL.y * Catalog.IDS.size() * 2)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	for row in range(Catalog.IDS.size() * 2):
		var id: String = Catalog.IDS[row % Catalog.IDS.size()]
		var ready := row >= Catalog.IDS.size()
		for column in range(PHASES.size()):
			var cell := EffectCell.new()
			cell.size = Vector2(CELL)
			cell.clip_contents = true
			cell.effect = _cue(id, ready)
			cell.effect.age = PHASES[column]
			cell.phase = PHASES[column]
			cell.position = Vector2(column * CELL.x, row * CELL.y)
			viewport.add_child(cell)
			var label := Label.new()
			label.text = "%s%s · %.2f" % [id, " ready" if ready else "", cell.phase]
			label.position = Vector2(7, 2)
			label.add_theme_font_size_override("font_size", 13)
			cell.add_child(label)
	await process_frame
	await RenderingServer.frame_post_draw
	await process_frame
	await RenderingServer.frame_post_draw
	var pixels := viewport.get_texture().get_image()
	var signatures := {}
	for row in range(Catalog.IDS.size() * 2):
		var region := pixels.get_region(Rect2i(0, row * CELL.y + 26, CELL.x * 4, CELL.y - 26))
		var digest := region.get_data().hex_encode().sha256_text()
		_check(not signatures.has(digest), "Distinct regional release/readiness pixels: " + str(row))
		signatures[digest] = row
		_check(_visible(pixels, Rect2i(0, row * CELL.y + 26, CELL.x, CELL.y - 26)) > 15, "Regional flourish is visible at release: " + str(row))
		_check(_visible(pixels, Rect2i(CELL.x * 4, row * CELL.y + 26, CELL.x, CELL.y - 26)) == 0, "No pixels remain after regional lifetime: " + str(row))
	_check(Visuals._icons.size() == 12 and Visuals._icons.values().all(func(texture: Variant): return texture is Texture2D),
		"All twelve sigil Texture2D references survive the render thread.")
	pixels.save_png("user://regional-boss-12-release-ready-motifs.png")
	viewport.queue_free()
	await process_frame


func _cue(id: String, ready := false) -> Dictionary:
	return {"kind": "relic_proc", "regional_boss_relic": id, "regional_boss_effect": id + ("_ready" if ready else ""),
		"regional_key": id + ":hero_0", "regional_until": -1, "source_tile": "slam", "tile": "slam",
		"actor": "hero_0", "target": "target", "tick": 0, "beat": 1, "amount": 1,
		"from": Vector2(100, 250), "to": Vector2(450, 250), "six_origin_order": 1,
		"trigger_actor": "hero_0", "trigger_tile": "slam", "age": 0.0}


func _visible(pixels: Image, region: Rect2i) -> int:
	var count := 0
	for y in range(region.position.y, region.end.y):
		for x in range(region.position.x, region.end.x):
			if pixels.get_pixel(x, y).a > 0.03:
				count += 1
	return count


func _check(value: bool, message: String) -> bool:
	if not value:
		failures.append(message)
	return value
