extends RefCounted

# Readiness and answers are small, finite textured flourishes. Their simulation
# events never imply another weapon release, body action or cosmetic extra hit.
const Particles = preload("res://scripts/combat_particles.gd")
const Icons = preload("res://scripts/game_icons.gd")
static var _icons: Dictionary = {}
const RECIPES := {
	"counterweight_ready": ["brass", "shield", Color("#e5c793")],
	"counterweight": ["brass", "spark", Color("#f7d293")],
	"shieldcast_ready": ["shield", "aether", Color("#9ce8e4")],
	"shieldcast": ["shield", "crystal", Color("#b8eff1")],
	"shelter_reprisal_ready": ["shield", "brass", Color("#edc0a9")],
	"shelter_reprisal": ["brass", "slash", Color("#f4b8a3")],
	"wardline_ready": ["shield", "heal", Color("#b3f1d5")],
	"wardline": ["shield", "aether", Color("#adf6d7")],
	"farpoint": ["slash", "crystal", Color("#a5e7f1")],
	"escort_pennant": ["brass", "shield", Color("#f5d6a0")],
}


static func draw(canvas: CanvasItem, effect: Dictionary, origin: Vector2, contact: Vector2,
		progress: float, scale: float, sockets: Dictionary = {}, route := PackedVector2Array()) -> void:
	var kind := str(effect.get("mastery_effect", ""))
	if not RECIPES.has(kind):
		return
	var recipe: Array = RECIPES[kind]
	var ready := kind.ends_with("_ready")
	var lift := Vector2(0.0, -17.0 * scale)
	var from := origin + lift
	var to := contact + lift
	# Use the current native hand/blade only for a release by the source hero.
	# Relay recipients and stored historical sources keep their real world point.
	if effect.get("trigger_actor", "") == effect.get("actor", ""):
		var socket: Variant = sockets.get("hand" if ready else "blade")
		if socket is Vector2:
			from = socket
	var tint: Color = recipe[2]
	var fade := (1.0 - smoothstep(0.40, 1.0, progress)) * 0.86
	var direction := from.direction_to(to)
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	var normal := direction.orthogonal()
	for index in range(17 if kind in ["shieldcast", "farpoint", "escort_pennant"] else 12):
		var seed := float(index) * 2.39996
		var age := clampf(progress - float(index % 4) * 0.032, 0.0, 0.999)
		var at := to
		var angle := seed + progress * 1.6
		var aspect := Vector2.ONE
		var diameter := (6.0 + float(index % 3) * 2.0) * scale
		if ready:
			var radius := (7.0 + float(index % 4) * 2.0) * scale
			at = to + Vector2(cos(seed), sin(seed) * 0.58) * radius * (0.7 + progress * 0.7)
			at.y -= progress * (7.0 if kind == "counterweight_ready" else 12.0) * scale
			if kind == "shieldcast_ready":
				at = from + Vector2((float(index % 3) - 1.0) * 5.0, -floorf(float(index) / 3.0) * 3.0 - progress * 8.0) * scale
		elif kind == "counterweight":
			at += Vector2(sin(seed) * (5.0 + progress * 15.0), -14.0 + progress * 28.0) * scale
			aspect = Vector2(0.65, 1.6)
		elif kind == "shelter_reprisal":
			at += direction * (progress * 25.0 + sin(seed) * 5.0) * scale
			at += normal * cos(seed) * (4.0 + progress * 13.0) * scale
			angle = direction.angle()
			aspect = Vector2(1.8, 0.75)
		elif kind == "escort_pennant" and route.size() >= 2:
			at = _path_at(route, clampf(float(index) / 18.0 + progress * 0.32, 0.0, 1.0)) + lift
			at += Vector2(sin(seed) * 3.0, -progress * 12.0) * scale
			aspect = Vector2(1.3, 0.85)
		else:
			var along := clampf(progress * 1.8 - float(index) * 0.042, 0.0, 1.0)
			at = from.lerp(to, along)
			if kind == "wardline":
				at += normal * sin(along * PI) * 13.0 * scale
			elif kind == "farpoint":
				at += normal * sin(seed) * 3.2 * scale
				aspect = Vector2(2.0, 0.55)
			else:
				at += normal * sin(seed + along * 5.0) * 5.5 * scale
				aspect = Vector2(1.45, 0.8)
			angle = direction.angle()
		var material: String = recipe[index % 2]
		Particles.stamp(canvas, material, at, age, diameter, angle, Particles.tint(tint, fade, material), aspect)
	var icon_id := str(effect.get("vanguard_mastery", "")).replace("_", "-")
	if not _icons.has(icon_id):
		_icons[icon_id] = Icons.icon(icon_id)
	var texture: Texture2D = _icons[icon_id]
	if texture != null:
		var side := 16.0 * scale
		var badge := origin + Vector2(-16.0, -31.0 - progress * 8.0) * scale
		canvas.draw_texture_rect(texture, Rect2(badge - Vector2.ONE * side * 0.5, Vector2.ONE * side), false,
			Color(1.0, 1.0, 1.0, fade))


static func _path_at(route: PackedVector2Array, fraction: float) -> Vector2:
	var length := 0.0
	for index in range(1, route.size()):
		length += route[index - 1].distance_to(route[index])
	var remaining := fraction * length
	for index in range(1, route.size()):
		var segment := route[index - 1].distance_to(route[index])
		if remaining <= segment and segment > 0.001:
			return route[index - 1].lerp(route[index], remaining / segment)
		remaining -= segment
	return route[-1]
