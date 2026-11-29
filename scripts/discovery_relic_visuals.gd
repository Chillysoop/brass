extends RefCounted

# Passive relic flourishes use the authored pixel materials. They never create
# another body animation or infer a hit that the simulation did not report.
const Particles = preload("res://scripts/combat_particles.gd")
const Icons = preload("res://scripts/game_icons.gd")
static var _icons: Dictionary = {}
const RECIPES := {
	"wake": ["brass", "arc", Color("#8ee9dd")],
	"overflow": ["heal", "aether", Color("#b6f8bf")],
	"mercy": ["heal", "crystal", Color("#f4b7dc")],
	"echo": ["phase", "crystal", Color("#c8a7ff")],
	"palimpsest_ready": ["aether", "brass", Color("#cab6ec")],
	"palimpsest": ["crystal", "phase", Color("#c7a5f6")],
	"cadence_ready": ["brass", "crystal", Color("#a8eaf2")],
	"cadence": ["brass", "spark", Color("#ffe3a1")],
	"breakwater": ["heal", "shield", Color("#a8e9bd")],
	"sanctuary_ready": ["smoke", "aether", Color("#f5c7bb")],
	"sanctuary": ["aether", "shield", Color("#f7d9ac")],
}


static func draw(canvas: CanvasItem, effect: Dictionary, origin: Vector2, contact: Vector2,
		progress: float, scale: float) -> void:
	var kind := str(effect.get("discovery_effect", ""))
	if not RECIPES.has(kind):
		return
	var recipe: Array = RECIPES[kind]
	var ready := kind.ends_with("_ready")
	var lift := Vector2(0.0, -17.0 * scale)
	var from := origin + lift
	var to := contact + lift
	var color: Color = recipe[2]
	var fade := (1.0 - smoothstep(0.48, 1.0, progress)) * 0.83
	var travel := kind in ["wake", "mercy", "echo", "breakwater"]
	var direction := from.direction_to(to)
	var normal := direction.orthogonal()
	for index in range(14 if travel else 11):
		var seed := float(index) * 2.39996
		var age := clampf(progress - float(index % 4) * 0.037, 0.0, 0.999)
		var at := to
		var radius := (7.0 + float(index % 5) * 2.1) * scale
		if travel:
			var along := clampf(progress * 1.6 - float(index) * 0.045, 0.0, 1.0)
			var bend := sin(along * PI) * (12.0 if kind != "wake" else -9.0) * scale
			at = from.lerp(to, along) + normal * bend
			if kind == "echo":
				at += normal * sin(seed + progress * 9.0) * 4.5 * scale
		elif ready:
			at += Vector2(cos(seed + progress * 3.0), sin(seed + progress * 3.0) * 0.55) * radius
			at.y -= progress * 9.0 * scale
		elif kind == "overflow":
			at += Vector2(sin(seed) * radius * progress, -progress * (18.0 + float(index % 3) * 5.0) * scale)
		else:
			at += Vector2.RIGHT.rotated(seed) * radius * (0.2 + progress * 1.5)
		var material: String = recipe[index % 2]
		Particles.stamp(canvas, material, at, age, (6.0 + float(index % 3) * 2.0) * scale,
			seed + progress * 1.8, Particles.tint(color, fade, material))
	var icon_id := str(effect.get("discovery_relic", effect.get("tile", ""))).replace("_", "-")
	if not _icons.has(icon_id):
		_icons[icon_id] = Icons.icon(icon_id)
	var texture: Texture2D = _icons[icon_id]
	if texture != null:
		var side := 15.0 * scale
		var icon_at := from - Vector2(16.0, 13.0 + progress * 8.0) * scale
		canvas.draw_texture_rect(texture, Rect2(icon_at - Vector2.ONE * side * 0.5, Vector2.ONE * side), false,
			Color(1.0, 1.0, 1.0, fade))
