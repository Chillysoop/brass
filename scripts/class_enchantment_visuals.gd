extends RefCounted

# Finite, textured accents. No wireframes, extra native body actions, or fake
# damage contacts are introduced by a ward becoming ready or a stored mark firing.
const Particles = preload("res://scripts/combat_particles.gd")
const Icons = preload("res://scripts/game_icons.gd")
const Catalog = preload("res://scripts/tile_enchantments.gd")
static var _icons: Dictionary = {}
# material pair, movement motif, particle count, footprint, angular offset
const RECIPES := {
	"oathseal": ["shield", "brass", "seal", 13, 18.0, 0.0],
	"ringing_plate": ["brass", "arc", "ring", 15, 24.0, 0.2],
	"steadfast": ["shield", "crystal", "brace", 12, 19.0, 0.4],
	"last_plate": ["shield", "heal", "rise", 14, 16.0, 0.6],
	"ferric_shards": ["brass", "spark", "scatter", 15, 21.0, 0.8],
	"split_fault": ["dust", "crystal", "fork", 18, 23.0, 1.0],
	"clearing_wake": ["dust", "brass", "wake", 18, 23.0, 1.2],
	"rallypoint": ["heal", "brass", "relay", 14, 18.0, 1.4],
	"parting_edge": ["slash", "spark", "fork", 13, 16.0, 1.6],
	"closing_cut": ["slash", "phase", "wake", 15, 14.0, 1.8],
	"rearward_round": ["spark", "brass", "relay", 12, 13.0, 2.0],
	"threading": ["crystal", "spark", "thread", 18, 12.0, 2.2],
	"gravemark": ["aether", "crystal", "seal", 16, 22.0, 2.4],
	"reelstep": ["aether", "phase", "wake", 14, 20.0, 2.6],
	"phase_pocket": ["phase", "aether", "relay", 17, 21.0, 2.8],
	"evasive_step": ["phase", "dust", "wake", 12, 19.0, 3.0],
	"steadfast_note": ["shield", "aether", "brace", 16, 23.0, 3.2],
	"shelter_chime": ["heal", "brass", "ring", 18, 28.0, 3.4],
	"rescue_dose": ["heal", "phase", "relay", 16, 17.0, 3.6],
	"restorative_reserve": ["heal", "crystal", "rise", 16, 21.0, 3.8],
	"prism_rail": ["crystal", "arc", "thread", 20, 15.0, 4.0],
	"mirror_rune": ["shield", "arc", "scatter", 14, 20.0, 4.2],
	"cinder_crown": ["ember", "spark", "ring", 22, 34.0, 4.4],
	"phoenix_wake": ["ember", "phase", "wake", 21, 25.0, 4.6],
}


static func draw(canvas: CanvasItem, effect: Dictionary, origin: Vector2, contact: Vector2,
		progress: float, scale: float, route := PackedVector2Array(), contacts: Array = []) -> void:
	var id := str(effect.get("class_enchantment", ""))
	if not RECIPES.has(id) or progress < 0.0 or progress >= 1.0:
		return
	var recipe: Array = RECIPES[id]
	var ready := str(effect.get("enchantment_effect", "")).ends_with("_ready")
	var lift := Vector2(0.0, -19.0 * scale)
	var from := origin + lift
	var to := contact + lift
	var direction := from.direction_to(to)
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	var normal := direction.orthogonal()
	var tint := Icons.enchantment_color(id)
	var fade := (1.0 - smoothstep(0.35, 1.0, progress)) * 0.83
	for index in range(int(recipe[3])):
		var seed := float(index) * 2.39996 + float(recipe[5])
		var age := clampf(progress - float(index % 4) * 0.025, 0.0, 0.999)
		var footprint := float(recipe[4]) * scale
		var at := to
		var angle := seed + progress
		var aspect := Vector2.ONE
		var motif: String = "seal" if ready else str(recipe[2])
		match motif:
			"seal", "ring":
				var radius := footprint * (0.58 + progress * (0.30 if ready else 0.85))
				at += Vector2(cos(seed), sin(seed) * 0.54) * radius
				at.y -= progress * 8.0 * scale
				aspect = Vector2(1.35, 0.8)
			"brace":
				at += Vector2((float(index % 4) - 1.5) * 6.0, -floorf(float(index) / 4.0) * 5.0) * scale
				at += normal * sin(seed) * progress * 5.0 * scale
				aspect = Vector2(0.75, 1.4)
			"rise":
				at += Vector2(sin(seed) * footprint * 0.55, -progress * footprint * 1.5)
			"scatter":
				at += Vector2(cos(seed), sin(seed)) * footprint * progress
				aspect = Vector2(1.5, 0.65)
			"fork":
				var end: Vector2 = contacts[index % contacts.size()] + lift if not contacts.is_empty() else to
				at = from.lerp(end, clampf(progress * 1.8 - float(index % 6) * 0.055, 0.0, 1.0))
				at += normal * sin(seed) * 4.0 * scale
				angle = from.direction_to(end).angle()
				aspect = Vector2(1.7, 0.6)
			"wake":
				var along := clampf(float(index) / float(recipe[3]) + progress * 0.26, 0.0, 1.0)
				at = _path_at(route, along) + lift if route.size() >= 2 else from.lerp(to, along)
				at += normal * sin(seed) * (3.0 + progress * 10.0) * scale
				angle = direction.angle()
				aspect = Vector2(1.5, 0.75)
			"relay", "thread":
				var along := clampf(progress * 1.7 - float(index) * 0.027, 0.0, 1.0)
				at = from.lerp(to, along)
				at += normal * sin(seed + along * 5.0) * (2.0 if motif == "thread" else 10.0) * scale
				angle = direction.angle()
				aspect = Vector2(2.0 if motif == "thread" else 1.1, 0.6)
		var material: String = recipe[index % 2]
		Particles.stamp(canvas, material, at, age, (7.0 + float(index % 3) * 2.0) * scale,
			angle, Particles.tint(tint, fade, material), aspect)
	if not _icons.has(id):
		_icons[id] = Icons.icon(str(Catalog.info(id).get("icon", "")))
	var texture: Texture2D = _icons[id]
	if texture != null:
		var side := 17.0 * scale
		var badge := origin + Vector2(-15.0, -34.0 - progress * 8.0) * scale
		canvas.draw_texture_rect(texture, Rect2(badge - Vector2.ONE * side * 0.5, Vector2.ONE * side), false,
			Color(1.0, 1.0, 1.0, fade))


static func _path_at(route: PackedVector2Array, fraction: float) -> Vector2:
	var length := 0.0
	for index in range(1, route.size()):
		length += route[index - 1].distance_to(route[index])
	var remaining := fraction * length
	for index in range(1, route.size()):
		var step := route[index - 1].distance_to(route[index])
		if remaining <= step and step > 0.001:
			return route[index - 1].lerp(route[index], remaining / step)
		remaining -= step
	return route[-1]
