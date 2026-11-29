extends RefCounted

# Only Guard the tile can grant during its own activation qualifies here.
# Delayed wards, class passives and Guard-based damage do not establish this
# capability: their events do not belong to the current enchanted activation.
const IMMEDIATE_GUARD_KEYS := ["guard", "ally_guard", "guard_on_hit", "harmony_guard"]
const LEGACY_GUARD_TILES := ["sunwall", "dawn_bastion"]


static func grants_guard(spec: Dictionary, tile_id := "") -> bool:
	if spec.is_empty():
		return false
	for key: String in IMMEDIATE_GUARD_KEYS:
		if int(spec.get(key, 0)) > 0:
			return true
	if tile_id in LEGACY_GUARD_TILES:
		return true
	var healing := int(spec.get("heal", 0))
	if healing > 0 and int(spec.get("heal_party_guard", 0)) > 0:
		return true
	# Ordinary healing exits early at full HP; overflow needs a partial heal.
	if healing > 1 and (int(spec.get("heal_overflow_guard", 0)) > 0 or bool(spec.get("heal_overflow_on_hit", false))):
		return true
	if int(spec.get("six_triage_budget", 0)) > 0 and int(spec.get("six_triage_overflow_guard", 0)) > 0:
		return true
	if int(spec.get("ember_chain_targets", 0)) > 0 and int(spec.get("ember_chain_guard", 0)) > 0:
		return true
	if float(spec.get("pyre_bonus_radius", 0.0)) > 0.0 and int(spec.get("pyre_bonus_cap", 0)) > 0 \
			and int(spec.get("pyre_party_guard", 0)) > 0:
		return true
	return spec.get("family") == "guard" and spec.get("support") == "party" \
		and int(spec.get("weakest_bonus", 0)) > 0


static func restores_hp(spec: Dictionary) -> bool:
	if spec.is_empty():
		return false
	if int(spec.get("heal", 0)) > 0 or int(spec.get("six_renewal_heal", 0)) > 0 \
			or int(spec.get("six_triage_budget", 0)) > 0 or int(spec.get("six_bloom_heal", 0)) > 0:
		return true
	if float(spec.get("six_siphon_ratio", 0.0)) > 0.0 and int(spec.get("six_siphon_cap", 0)) > 0 \
			and int(spec.get("damage", 0)) > 0:
		return true
	return int(spec.get("pyre_heal_per_burning", 0)) > 0 and float(spec.get("pyre_bonus_radius", 0.0)) > 0.0 \
		and int(spec.get("pyre_bonus_cap", 0)) > 0
