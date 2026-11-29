extends RefCounted

# Combat-only particle flourishes and short-lived readiness markers. These never
# create damage, body actions, environmental props, or another weapon release.
const Particles = preload("res://scripts/combat_particles.gd")
const Fusion = preload("res://scripts/sprite_fusion_vfx.gd")
const Icons = preload("res://scripts/game_icons.gd")
static var _icons: Dictionary = {}
const RECIPES := {
	"overrun_flywheel": ["brass", "slash", "overrun", Color("#f3cc8b"), 20],
	"wreckseed_dynamo": ["ember", "brass", "wreck", Color("#efb77b"), 24],
	"counterweight_gantry": ["brass", "phase", "return", Color("#c7e6d5"), 18],
	"prism_orrery": ["crystal", "arc", "prism", Color("#addff6"), 22],
	"refraction_fork": ["phase", "crystal", "fork", Color("#afd9ef"), 20],
	"mercury_casket": ["heal", "shield", "recovery", Color("#b6f0dc"), 20],
	"processional_standard": ["brass", "shield", "procession", Color("#e6d0a4"), 22],
	"threefold_sceptre": ["aether", "crystal", "sceptre", Color("#d4baf1"), 24],
	"crown_of_safe_passage": ["shield", "phase", "escort", Color("#c8e8e6"), 18],
	"keelstone_anchor": ["brass", "aether", "mooring", Color("#8ed9c8"), 22],
	"parting_conch": ["aether", "arc", "conch", Color("#b7dfed"), 24],
	"ferrymans_oar": ["heal", "phase", "revive", Color("#c7efd4"), 28],
}


static func draw(canvas: CanvasItem, effect: Dictionary, origin: Vector2, contact: Vector2,
		progress: float, scale: float, route := PackedVector2Array(), contacts: Array = [], layer := "back") -> void:
	var id := str(effect.get("regional_boss_relic", ""))
	if not RECIPES.has(id) or progress < 0.0 or progress >= 1.0:
		return
	var recipe: Array = RECIPES[id]
	var ready := str(effect.get("regional_boss_effect", "")).ends_with("_ready")
	var tint: Color = recipe[3]
	var lift := Vector2(0.0, -18.0 * scale)
	var from := origin + lift
	var to := contact + lift
	var direction := from.direction_to(to)
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	var normal := direction.orthogonal()
	var fade := 1.0 - smoothstep(0.55, 1.0, progress)
	var phase := fmod(float(effect.get("age", 0.0)) * 1.4, 1.0) if ready else progress
	if not ready:
		var clip := ""
		var at := to
		var spread := 0.48
		match id:
			"overrun_flywheel": clip = "impact"; spread = 0.34
			"wreckseed_dynamo": clip = "explosion"; at = from; spread = 0.68
			"prism_orrery": clip = "energy"; spread = 0.37
			"refraction_fork": clip = "blink"; spread = 0.38
			"mercury_casket": clip = "heal"; spread = 0.42
			"threefold_sceptre": clip = "energy"; spread = 0.55
			"ferrymans_oar": clip = "holy_light"; spread = 0.64
		if not clip.is_empty():
			Fusion.draw_clip(canvas, clip, at, progress, spread * scale, layer, 0.0,
				Color(Color.WHITE.lerp(tint, 0.30), fade * 0.78))
	if layer == "back":
		for index in range(int(recipe[4])):
			var seed := float(index) * 2.39996
			var age := clampf(phase - float(index % 4) * 0.023, 0.0, 0.999)
			var at := to
			var angle := seed + phase
			var aspect := Vector2.ONE
			if ready:
				if id == "processional_standard" and route.size() >= 2:
					at = _path_at(route, float(index) / float(recipe[4] - 1)) + lift
					at += Vector2(0.0, -sin(phase * TAU + seed) * 3.0) * scale
				else:
					at += Vector2(cos(seed), sin(seed) * 0.52) * (13.0 + phase * 4.0) * scale
			else:
				match str(recipe[2]):
					"overrun", "prism", "sceptre":
						var end: Vector2 = contacts[index % contacts.size()] + lift if not contacts.is_empty() else to
						var along := clampf(progress * 1.8 - float(index % 7) * 0.05, 0.0, 1.0)
						at = from.lerp(end, along)
						at += normal * sin(seed) * (2.5 if id == "prism_orrery" else 6.0) * scale
						angle = from.direction_to(end).angle()
						aspect = Vector2(1.8, 0.65)
					"wreck":
						at = from + Vector2(cos(seed), sin(seed) * 0.56) * (6.0 + progress * 49.0) * scale
						at.y -= sin(progress * PI) * 15.0 * scale
					"return", "escort", "procession":
						var along := clampf(float(index) / float(recipe[4]) + progress * 0.25, 0.0, 1.0)
						at = _path_at(route, along) + lift if route.size() >= 2 else from.lerp(to, along)
						at += normal * sin(seed) * (4.0 + progress * 9.0) * scale
						aspect = Vector2(1.5, 0.75)
					"fork", "conch":
						var sign_value := -1.0 if index % 2 == 0 else 1.0
						at = from.lerp(to, progress * 0.75) + normal * sign_value * (4.0 + progress * 29.0) * scale
						at += direction * sin(seed) * 7.0 * scale
						aspect = Vector2(1.5, 0.7)
					"recovery", "revive":
						at += Vector2(sin(seed) * (8.0 + progress * 12.0), -progress * (28.0 + float(index % 4) * 5.0)) * scale
						angle = -PI * 0.5
					"mooring":
						at = to.lerp(from, clampf(progress * 1.6 - float(index) * 0.035, 0.0, 1.0))
						at += normal * sin(seed) * 5.0 * scale
						aspect = Vector2(1.45, 0.8)
			var material: String = recipe[index % 2]
			Particles.stamp(canvas, material, at, age, (8.0 + float(index % 3) * 2.0) * scale,
				angle, Particles.tint(tint, fade * (0.50 if ready else 0.86), material), aspect)
	if layer == "front":
		if not _icons.has(id):
			_icons[id] = Icons.icon(id.replace("_", "-"))
		var texture: Texture2D = _icons[id]
		if texture != null:
			var side := (18.0 if ready else 21.0) * scale
			var badge := (to if ready else from) + Vector2(-19.0, -19.0 - phase * 5.0) * scale
			canvas.draw_texture_rect(texture, Rect2(badge - Vector2.ONE * side * 0.5, Vector2.ONE * side), false,
				Color(1.0, 1.0, 1.0, fade))


static func _path_at(route: PackedVector2Array, fraction: float) -> Vector2:
	var length := 0.0
	for index in range(1, route.size()):
		length += route[index - 1].distance_to(route[index])
	var remaining := length * fraction
	for index in range(1, route.size()):
		var step := route[index - 1].distance_to(route[index])
		if remaining <= step and step > 0.001:
			return route[index - 1].lerp(route[index], remaining / step)
		remaining -= step
	return route[-1]
