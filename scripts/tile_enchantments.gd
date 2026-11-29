extends RefCounted

const Martial = preload("res://scripts/martial_enchantments.gd")
const Arcane = preload("res://scripts/arcane_enchantments.gd")
const LEGACY_IDS := ["guarded", "longshot", "splash"]
const BASE_IDS := LEGACY_IDS + ["piercing", "embered", "mending"]
const IDS := BASE_IDS + Martial.IDS + Arcane.IDS
const CLASS_IDS := {
	"warden": Martial.BY_CLASS.warden, "bulwark": Martial.BY_CLASS.bulwark,
	"breaker": Martial.BY_CLASS.breaker, "lancer": Martial.BY_CLASS.lancer,
	"duelist": Martial.BY_CLASS.duelist, "starshot": Martial.BY_CLASS.starshot,
	"hexwright": Arcane.BY_CLASS.hexwright, "wayfarer": Arcane.BY_CLASS.wayfarer,
	"cantor": Arcane.BY_CLASS.cantor, "apothecary": Arcane.BY_CLASS.apothecary,
	"rune_smith": Arcane.BY_CLASS.rune_smith, "cinder_mage": Arcane.BY_CLASS.cinder_mage,
}
const FOLIO_CLASSES := {
	"enchant_bastion": ["warden", "bulwark"],
	"enchant_vanguard": ["breaker", "lancer"],
	"enchant_precision": ["duelist", "starshot"],
	"enchant_phase": ["hexwright", "wayfarer"],
	"enchant_solace": ["cantor", "apothecary"],
	"enchant_arcana": ["rune_smith", "cinder_mage"],
}
const GUARD_AMOUNT := 5
const RANGE_BONUS := 100.0
const SPLASH_RADIUS := 85.0
const SPLASH_RATIO := 0.35
const PIERCING_RATIO := 0.25
const EMBER_DAMAGE := 2
const EMBER_BEATS := 2
const MENDING_AMOUNT := 4

const ENCHANTMENTS := {
	"guarded": {"id": "guarded", "label": "Guarded",
		"description": "Gain %d Guard when this tile fires." % GUARD_AMOUNT},
	"longshot": {"id": "longshot", "label": "Longshot",
		"description": "Add %d reach to a ranged attack." % int(RANGE_BONUS)},
	"splash": {"id": "splash", "label": "Splash",
		"description": "When a single-target attack hits, deal %d%% of its base damage to one enemy within %d of the target." % [int(SPLASH_RATIO * 100), int(SPLASH_RADIUS)]},
	"piercing": {"id": "piercing", "label": "Piercing",
		"description": "%d%% of damage blocked by Guard also reaches the target's HP." % int(PIERCING_RATIO * 100)},
	"embered": {"id": "embered", "label": "Embered",
		"description": "The main hit applies Burn for %d damage each beat for %d beats." % [EMBER_DAMAGE, EMBER_BEATS]},
	"mending": {"id": "mending", "label": "Mending",
		"description": "Once per fight, when this tile restores HP, heal a different living hero for up to %d HP." % MENDING_AMOUNT},
}


static func info(id: String) -> Dictionary:
	if ENCHANTMENTS.has(id):
		return ENCHANTMENTS[id]
	return Martial.ENCHANTMENTS.get(id, Arcane.ENCHANTMENTS.get(id, {}))


static func unlocked_ids(meta: Array) -> Array:
	if "enchantments" not in meta:
		return []
	var result := BASE_IDS.duplicate()
	for folio: String in FOLIO_CLASSES:
		if folio in meta:
			for hero_id: String in FOLIO_CLASSES[folio]:
				result.append_array(CLASS_IDS[hero_id])
	return result


static func is_eligible(id: String, spec: Dictionary, tile_id := "") -> bool:
	if spec.is_empty():
		return false
	if id in Martial.IDS:
		return Martial.is_eligible(id, spec, tile_id)
	if id in Arcane.IDS:
		return Arcane.is_eligible(id, spec, tile_id)
	if id == "guarded":
		return true
	if id == "mending":
		return int(spec.get("heal", 0)) > 0
	if spec.get("damage", 0) <= 0:
		return false
	if id in ["piercing", "embered"]:
		return "nearest" in spec.get("targets", []) and (id != "embered" or not spec.has("ember_burn_damage"))
	if id == "longshot":
		return spec.get("ranged", false) or spec.get("family") == "shot" or tile_id in [
			"pull", "gravity_hook", "hook_bash", "graviton", "event_horizon", "meteor_seal",
			"ward_step", "mirror_step", "prism_stride", "sanctuary_gate",
		]
	if id == "splash":
		return not spec.has("radius") and not spec.has("splash") and not spec.has("ember_burn_radius") \
			and tile_id not in ["sunwall", "graviton", "dawn_bastion", "event_horizon", "meteor_seal"]
	return false


static func keep_if_eligible(item: Dictionary, spec: Dictionary) -> void:
	if item.has("enchantment") and not is_eligible(item.enchantment, spec, item.id):
		item.erase("enchantment")
