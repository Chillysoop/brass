extends RefCounted

# A single entry point keeps attachment rules separate from combat hooks. Each
# family only handles real contacts and tagged, non-recursive secondary effects.
const Martial = preload("res://scripts/martial_enchantments.gd")
const Arcane = preload("res://scripts/arcane_enchantments.gd")


static func begin_activation(sim, actor: Dictionary, tile_id: String) -> void:
	Martial.begin_activation(sim, actor, tile_id)
	Arcane.begin_activation(sim, actor, tile_id)


static func prepare_cast(sim, actor: Dictionary, tile_id: String, rule: String, reach: float) -> void:
	Martial.prepare_cast(sim, actor, tile_id, rule, reach)
	Arcane.prepare_cast(sim, actor, tile_id, rule, reach)


static func before_damage(sim, actor: Dictionary, target: Dictionary, tile_id: String,
		amount: int, primary: bool, details: Dictionary) -> int:
	amount = Martial.before_damage(sim, actor, target, tile_id, amount, primary, details)
	return maxi(0, Arcane.before_damage(sim, actor, target, tile_id, amount, primary, details))


static func on_primary_hit(sim, actor: Dictionary, target: Dictionary, tile_id: String,
		dealt: int, blocked: int, hp_before: int, unblocked_amount: int) -> void:
	Martial.on_primary_hit(sim, actor, target, tile_id, dealt, blocked, hp_before, unblocked_amount)
	Arcane.on_primary_hit(sim, actor, target, tile_id, dealt, blocked, hp_before, unblocked_amount)


static func on_event(sim, event: Dictionary, actor: Dictionary, target: Dictionary) -> void:
	Martial.on_event(sim, event, actor, target)
	Arcane.on_event(sim, event, actor, target)


static func finish_activation(sim, actor: Dictionary, tile_id: String) -> void:
	Martial.finish_activation(sim, actor, tile_id)
	Arcane.finish_activation(sim, actor, tile_id)


static func forced_motion_scale(sim, actor: Dictionary, target: Dictionary) -> float:
	return clampf(Martial.forced_motion_scale(sim, actor, target)
		* Arcane.forced_motion_scale(sim, actor, target), 0.0, 1.0)


static func on_motion(sim, unit: Dictionary, origin: Vector2, landing: Vector2, impulse: Vector2) -> void:
	Arcane.on_motion(sim, unit, origin, landing, impulse)
