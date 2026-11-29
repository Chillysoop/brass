extends RefCounted

# Original blade choreography built from textured pixel materials. Every real cut
# belongs to the simulation's single endpoint; these short wakes are afterimages.
# There are no wireframe lines, screen-wide flashes, or delayed simulated hits.
const Particles = preload("res://scripts/combat_particles.gd")
const ROOTS := ["reed_cut", "crossed_steel", "crescent_cut", "windstep_cut", "counterdraw", "still_moon", "petal_storm", "moonfall"]
const ANGLES := {
	"reed_cut": [-0.55], "crossed_steel": [-0.78, 0.78], "crescent_cut": [0.12],
	"windstep_cut": [-0.35, -0.05], "counterdraw": [0.62, -0.48], "still_moon": [-0.95],
	"petal_storm": [-1.05, 0.86, -0.3, 1.5], "moonfall": [-1.52, -1.15],
}


static func handles(recipe: Dictionary) -> bool:
	return recipe.get("ronin_root", "") in ROOTS


static func draw_release(canvas: CanvasItem, recipe: Dictionary, start: Vector2, target: Vector2,
		arrival: Vector2, progress: float, size: float, hit: bool, layer: String) -> void:
	for stamp: Dictionary in release_stamps(recipe, start, target, arrival, progress, size, hit, layer):
		Particles.stamp(canvas, stamp.material, stamp.at, stamp.age, stamp.diameter,
			stamp.angle, stamp.tint, stamp.aspect)


static func release_stamps(recipe: Dictionary, start: Vector2, target: Vector2,
		arrival: Vector2, progress: float, size: float, hit: bool, layer := "front") -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not handles(recipe) or progress < 0.0 or progress >= 1.0:
		return result
	var id: String = recipe.ronin_root
	var p := clampf(progress, 0.0, 0.999)
	var unit := clampf(size, 13.0, 55.0)
	var rank := clampi(int(recipe.get("rank", 0)), 0, 4)
	var technique: bool = recipe.get("branch", "base") == "technique"
	var direction := start.direction_to(target) if start.distance_squared_to(target) > 0.01 else Vector2.RIGHT
	var source := _socket(recipe, "blade", start - Vector2(0, unit * 0.8))
	var hand := _socket(recipe, "hand", start - Vector2(0, unit * 0.65))
	var at := target - Vector2(0, unit * 0.8) if hit else source + direction * unit * 0.35
	var landing := arrival - Vector2(0, unit * 0.75)
	if layer == "back":
		if hit and id == "windstep_cut":
			_ribbon(result, source, landing, direction, p, unit, rank, technique)
		elif hit and id == "moonfall":
			_fallout(result, at, direction, p, unit, rank)
		return result
	if not hit:
		# A missed target never receives a distant slash, regardless of rarity or
		# the skill's nominal charge range. Keep the entire whiff by the actor.
		_stroke(result, at, direction.angle() - 0.4, p, unit * 0.68, 0, false, 0.62, 0.0, 0.0)
		return result
	# The first contact is visible even at exact progress zero. Later cut streaks
	# decorate hits that have already happened at the same combat endpoint.
	if p < 0.25:
		_add(result, "spark", at, p * 2.4, unit * (0.63 + rank * 0.03), direction.angle(), _steel(1.0 - p * 2.4), Vector2(1.0, 0.65))
	var angles: Array = ANGLES[id]
	var cuts := clampi(int(recipe.get("ronin_hits", 1)), 1, 6)
	var breadth := 1.0 + rank * (0.075 if technique else 0.105)
	for cut in range(cuts):
		var delay := float(cut) * (0.055 if id == "petal_storm" else 0.075)
		var q := (p - delay) / (1.0 - delay)
		if q < 0.0 or q >= 1.0:
			continue
		var angle: float = float(angles[cut % angles.size()]) + direction.angle()
		var offset := Vector2.ZERO
		var stretch := 1.0
		match id:
			"reed_cut":
				offset = direction * unit * (q * 0.25 - 0.1)
				stretch = 0.85
			"crossed_steel":
				offset = direction.orthogonal() * unit * (0.09 if cut % 2 == 0 else -0.09)
			"crescent_cut":
				angle += q * 0.48
				offset = direction * unit * -0.18
				stretch = 1.5
			"windstep_cut":
				offset = direction * unit * (0.2 + q * 0.4) + direction.orthogonal() * unit * (cut - 0.5) * 0.16
				stretch = 1.12
			"counterdraw":
				offset = (source - at).limit_length(unit * 0.45) * (0.25 if cut == 0 else 0.0)
				stretch = 0.95
			"still_moon":
				angle += 0.12 if technique else -0.1
				stretch = 1.8
			"petal_storm":
				angle += float(cut) * 0.08 + q * 0.35
				offset = Vector2.RIGHT.rotated(angle) * unit * (0.16 + cut * 0.035)
				stretch = 1.1 + cut * 0.04
			"moonfall":
				offset = Vector2(direction.x * -0.12, q * 0.45 - 0.2) * unit
				stretch = 1.65
		_stroke(result, at + offset, angle, q, unit * breadth, rank, technique,
			stretch, float(cut), float(cuts))
	if p < 0.4:
		# A small attached glint keeps the blade's origin visible even when the
		# contact is farther out. This reads the actual animated socket.
		_add(result, "spark", source, p * 1.8, unit * 0.44, hand.direction_to(source).angle(), _steel((1.0 - p * 2.0) * 0.85), Vector2(1.4, 0.45))
	return result


static func _stroke(result: Array[Dictionary], at: Vector2, angle: float, p: float,
		unit: float, rank: int, technique: bool, stretch: float, cut: float, cuts: float) -> void:
	var fade := 1.0 - smoothstep(0.28, 0.92, p)
	var lean := -0.11 if technique else 0.08
	var drift := Vector2.RIGHT.rotated(angle + PI * 0.5) * unit * p * (0.08 + rank * 0.04)
	var diameter := unit * (2.0 + rank * 0.10) * stretch
	var width := 0.44 + rank * 0.025 + (0.04 if technique else 0.0)
	_add(result, "slash", at + drift + Vector2(0, unit * 0.06), p * 0.86, diameter * 1.08,
		angle + lean, Color(0.93, 0.12, 0.23, fade * 0.68), Vector2(1.0, width * 1.2))
	# The shared material is painted in warm metal colors. Multiplying its
	# channels above1 balances its bright core to steel white without replacing
	# or repainting the common atlas used by every other ability.
	_add(result, "slash", at + drift, p * 0.77, diameter, angle,
		_steel(fade), Vector2(1.0, width))
	var fragments := 3 + rank + int(technique)
	for shard in range(fragments):
		var fraction := float(shard + 1) / (fragments + 1)
		var theta := angle - 0.85 + fraction * 1.7 + cut * 0.12
		var reach := unit * (0.4 + p * (1.1 + rank * 0.12))
		var pos := at + Vector2.RIGHT.rotated(theta) * Vector2(1.0, 0.65) * reach
		var tint := _steel(fade * 0.8) if shard % 2 == 0 else Color(0.9, 0.15, 0.26, fade * 0.75)
		_add(result, "spark" if shard % 2 == 0 else "crystal", pos, p * 0.85,
			unit * (0.18 + rank * 0.016), theta + PI * 0.5, tint,
			Vector2(1.7 if technique else 1.0, 0.6))
	if technique and cuts >= 1.0:
		var tail := at - Vector2.RIGHT.rotated(angle) * unit * (0.2 + p * 0.7)
		_add(result, "slash", tail, p * 0.9, diameter * 0.62, angle - 0.2,
			Color(0.8, 0.18, 0.3, fade * 0.38), Vector2(1.0, width * 0.65))


static func _ribbon(result: Array[Dictionary], source: Vector2, landing: Vector2,
		direction: Vector2, p: float, unit: float, rank: int, technique: bool) -> void:
	if source.distance_squared_to(landing) < unit * unit:
		return
	var count := 5 + rank
	for index in range(count):
		var t := float(index + 1) / (count + 1)
		var at := source.lerp(landing, t) - direction * unit * p * 0.5
		at += direction.orthogonal() * sin(t * PI) * unit * (0.22 if technique else -0.12)
		_add(result, "slash", at, p * 0.82, unit * (0.65 + t * 0.35), direction.angle() - 0.5,
			_steel((1.0 - p) * t * 0.7), Vector2(1.5, 0.22))


static func _fallout(result: Array[Dictionary], at: Vector2, direction: Vector2,
		p: float, unit: float, rank: int) -> void:
	for index in range(5 + rank):
		var fraction := float(index) / (4 + rank)
		var side := direction.orthogonal() * (fraction - 0.5) * unit * (1.0 + p)
		var pos := at + side + Vector2(0, unit * (0.5 + p * 0.45))
		_add(result, "dust", pos, p * 0.9, unit * 0.5, fraction * PI,
			Color(0.86, 0.75, 0.72, (1.0 - p) * 0.38), Vector2(1.5, 0.4))


static func draw_anticipation(canvas: CanvasItem, recipe: Dictionary, at: Vector2,
		facing: float, size: float, progress: float, beats: float) -> void:
	for stamp: Dictionary in anticipation_stamps(recipe, at, facing, size, progress, beats):
		Particles.stamp(canvas, stamp.material, stamp.at, stamp.age, stamp.diameter,
			stamp.angle, stamp.tint, stamp.aspect)


static func anticipation_stamps(recipe: Dictionary, at: Vector2, facing: float,
		size: float, progress: float, beats: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not handles(recipe) or progress < 0.0 or progress >= 1.0:
		return result
	var p := clampf(progress, 0.0, 0.999)
	var unit := clampf(size, 13.0, 55.0)
	var hand := _socket(recipe, "hand", at + Vector2(facing * unit * 0.2, -unit * 0.7))
	var blade := _socket(recipe, "blade", hand + Vector2(facing * unit * 0.5, -unit * 0.3))
	var rank := clampi(int(recipe.get("rank", 0)), 0, 4)
	var deliberate := clampf((beats - 1.0) / 4.0, 0.0, 1.0)
	var gather := smoothstep(0.0, 0.6, p)
	var poised := smoothstep(0.68, 0.98, p)
	_add(result, "spark", blade, 0.06 + p * 0.14, unit * (0.32 + poised * 0.08),
		hand.direction_to(blade).angle(), _steel(0.42 + gather * 0.35), Vector2(1.25, 0.65))
	# Fine sparks run from the gripping hand to the real blade throughout the
	# complete setup. No enemy contact art or fake sheath sprite is drawn early.
	for index in range(2 + rank):
		var t := fposmod(p * (0.8 + deliberate * 0.25) + float(index) / (2 + rank), 1.0)
		var pos := hand.lerp(blade, t)
		var alpha := 0.25 + gather * 0.3 + poised * 0.4
		_add(result, "spark", pos, fposmod(p * 0.6 + t, 0.75), unit * (0.12 + poised * 0.09),
			hand.direction_to(blade).angle(), _steel(alpha), Vector2(1.5, 0.45))
	if deliberate > 0.4:
		var near_hilt := hand + Vector2(-facing * unit * 0.12, unit * 0.08)
		_add(result, "crystal", near_hilt, p * 0.8, unit * (0.14 + gather * 0.1),
			-float(facing) * 0.5, Color(0.95, 0.25, 0.35, 0.18 + poised * 0.5), Vector2(1.5, 0.5))
	if beats >= 4.0:
		# Long sword techniques gather separated steel glints into the live blade.
		# Keep every mote by the gripping hand: the cut itself still waits for release.
		var focus := smoothstep(0.18, 0.92, p)
		for index in range(3):
			var fraction := float(index + 1) / 4.0
			var origin := hand + Vector2(-facing * unit * (0.35 + fraction * 0.7), -unit * (0.15 + fraction * 0.6))
			var mote := origin.lerp(blade, focus)
			_add(result, "crystal" if index % 2 == 0 else "spark", mote,
				0.05 + fposmod(p * 0.23 + fraction * 0.2, 0.43), unit * (0.17 + poised * 0.11),
				hand.direction_to(blade).angle(), _steel(0.35 + focus * 0.3), Vector2(1.5, 0.65))
	return result


static func _steel(alpha: float) -> Color:
	return Color(0.88, 1.6, 3.5, clampf(alpha, 0.0, 1.0))


static func _socket(recipe: Dictionary, name: String, fallback: Vector2) -> Vector2:
	var point: Variant = recipe.get("emission_sockets", {}).get(name)
	return point if point is Vector2 else fallback


static func _add(result: Array[Dictionary], material: String, at: Vector2, age: float,
		diameter: float, angle: float, tint: Color, aspect := Vector2.ONE) -> void:
	if tint.a <= 0.005 or age >= 1.0:
		return
	result.append({"material": material, "at": at, "age": age, "diameter": diameter,
		"angle": angle, "tint": tint, "aspect": aspect})
