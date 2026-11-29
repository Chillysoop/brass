extends RefCounted

const TileAnimation = preload("res://scripts/tile_animation.gd")
const RARITIES := ["common", "uncommon", "rare", "epic", "legendary"]
const WHITE := Color("#fff4d5")
const RONIN_STYLES := {
	"reed_cut": "slash", "crossed_steel": "slash", "crescent_cut": "spin", "windstep_cut": "dash",
	"counterdraw": "slash", "still_moon": "slash", "petal_storm": "spin", "moonfall": "slash",
}
const RONIN_ACTION_CLIPS := {
	"reed_cut": "ronin_quick", "crossed_steel": "ronin_quick", "crescent_cut": "ronin_heavy",
	"windstep_cut": "ronin_quick", "counterdraw": "ronin_counter", "still_moon": "ronin_draw",
	"petal_storm": "ronin_flurry", "moonfall": "ronin_heavy",
}
const STELLAR_CINDER_STYLES := {
	"ricochet_round": "shot", "comet_fan": "shot", "slipstream_volley": "shot", "killshot": "shot",
	"cinder_dash": "dash", "ember_chain": "bolt", "furnace_orb": "burst", "pyreheart": "burst",
}
const STELLAR_CINDER_CLIPS := {
	"ricochet_round": "attack_ranged", "comet_fan": "attack_ranged", "slipstream_volley": "stellar_volley", "killshot": "stellar_aim",
	"cinder_dash": "cinder_advance", "ember_chain": "attack_cast", "furnace_orb": "cinder_orb", "pyreheart": "cinder_orb",
}
const SIX_CLASS_STYLES := {
	"fault_cleaver": "heavy",
	"fracture_driver": "thrust",
	"thunder_roll": "heavy",
	"avalanche_maul": "heavy",
	"twin_hex": "pull",
	"orbit_lance": "bolt",
	"gravity_exchange": "pull",
	"tether_shear": "pull",
	"ghost_return": "blink",
	"horizon_skip": "blink",
	"phase_needle": "bolt",
	"mirror_procession": "blink",
	"brass_crescendo": "bolt",
	"sustaining_note": "ward",
	"resonance_bell": "ward",
	"marching_anthem": "ward",
	"renewal_dart": "bolt",
	"vital_siphon": "bolt",
	"prism_tonic": "heal",
	"bloom_flask": "burst",
	"runic_repeater": "bolt",
	"orbiting_sigil": "bolt",
	"keystone_blow": "heavy",
	"lattice_bolt": "bolt",
}
const SIX_CLASS_CLIPS := {
	"fault_cleaver": "six_cleave",
	"fracture_driver": "six_drive",
	"thunder_roll": "six_drive",
	"avalanche_maul": "six_cleave",
	"twin_hex": "six_link",
	"orbit_lance": "six_exchange",
	"gravity_exchange": "six_exchange",
	"tether_shear": "six_link",
	"ghost_return": "six_return",
	"horizon_skip": "six_return",
	"phase_needle": "six_procession",
	"mirror_procession": "six_procession",
	"brass_crescendo": "six_crescendo",
	"sustaining_note": "six_sustain",
	"resonance_bell": "six_crescendo",
	"marching_anthem": "six_sustain",
	"renewal_dart": "six_dart",
	"vital_siphon": "six_dart",
	"prism_tonic": "six_bloom",
	"bloom_flask": "six_bloom",
	"runic_repeater": "six_inscribe",
	"orbiting_sigil": "six_inscribe",
	"keystone_blow": "six_keystone",
	"lattice_bolt": "six_inscribe",
}
const SIX_CLASS_VFX := {
	"fault_cleaver": "impact",
	"fracture_driver": "impact",
	"thunder_roll": "impact",
	"avalanche_maul": "impact",
	"twin_hex": "black_hole",
	"orbit_lance": "energy",
	"gravity_exchange": "black_hole",
	"tether_shear": "black_hole",
	"ghost_return": "blink",
	"horizon_skip": "blink",
	"phase_needle": "energy",
	"mirror_procession": "blink",
	"brass_crescendo": "energy",
	"sustaining_note": "holy_light",
	"resonance_bell": "holy_light",
	"marching_anthem": "holy_light",
	"renewal_dart": "energy",
	"vital_siphon": "energy",
	"prism_tonic": "heal",
	"bloom_flask": "heal",
	"runic_repeater": "energy",
	"orbiting_sigil": "energy",
	"keystone_blow": "impact",
	"lattice_bolt": "energy",
}
const PALETTES := {
	"slash": [Color("#eed9ad"), Color("#fff8df")],
	"thrust": [Color("#e9dcaa"), Color("#fffbe8")],
	"heavy": [Color("#ec9b56"), Color("#ffe2a3")],
	"pull": [Color("#aa9aec"), Color("#e0d4ff")],
	"shot": [Color("#f4bf68"), Color("#fff6c9")],
	"burst": [Color("#f09654"), Color("#ffdf86")],
	"guard": [Color("#78dae3"), Color("#d9fbff")],
	"ward": [Color("#69cfc0"), Color("#c8fff1")],
	"blink": [Color("#b097f1"), Color("#e6d8ff")],
	"dash": [Color("#84dce9"), Color("#fff2c1")],
	"mine": [Color("#eaa765"), Color("#ffeaa8")],
	"heal": [Color("#99de9b"), Color("#e8ffb9")],
	"mark": [Color("#eab0ef"), Color("#ffe9a0")],
	"spin": [Color("#f2ac79"), Color("#fff2c4")],
	"bolt": [Color("#89c8f2"), Color("#e6f8ff")],
}

# Keep the familiar family readable while giving recognizable equipment its own accent.
const MOTIF_COLORS := {
	"fault_cleaver": Color("#e7b16f"),
	"fracture_driver": Color("#dcb785"),
	"thunder_roll": Color("#f0cb86"),
	"avalanche_maul": Color("#d3a16f"),
	"twin_hex": Color("#bd97ec"),
	"orbit_lance": Color("#88cde5"),
	"gravity_exchange": Color("#dfb0f3"),
	"tether_shear": Color("#99a8ec"),
	"ghost_return": Color("#9ae9d5"),
	"horizon_skip": Color("#c0b5fa"),
	"phase_needle": Color("#a0dcf2"),
	"mirror_procession": Color("#ceb8f5"),
	"brass_crescendo": Color("#f0cf77"),
	"sustaining_note": Color("#c7e6b9"),
	"resonance_bell": Color("#d8b3e7"),
	"marching_anthem": Color("#a8dbcf"),
	"renewal_dart": Color("#acdca2"),
	"vital_siphon": Color("#81dbc7"),
	"prism_tonic": Color("#c1eabd"),
	"bloom_flask": Color("#dedf93"),
	"runic_repeater": Color("#dfb877"),
	"orbiting_sigil": Color("#bbc7ed"),
	"keystone_blow": Color("#efb17a"),
	"lattice_bolt": Color("#b1dbef"),

	"ricochet_round": Color("#e4c17b"), "comet_fan": Color("#a8d8ff"),
	"slipstream_volley": Color("#a5eee2"), "killshot": Color("#f4d99a"),
	"cinder_dash": Color("#f28e4c"), "ember_chain": Color("#f5b74e"),
	"furnace_orb": Color("#ff8b45"), "pyreheart": Color("#ffdf8f"),
	"bash": Color("#e7c382"), "slam": Color("#e88e52"), "shockwave": Color("#f3c556"),
	"fault_line": Color("#f49a67"), "skybreaker": Color("#eebc8d"),
	"dawn_bastion": Color("#f5bf5c"), "sunwall": Color("#edcb7c"), "event_horizon": Color("#aa86e5"),
	"grapple": Color("#adc6ce"), "hook_bash": Color("#a1d6d7"), "gravity_hook": Color("#a28ff0"),
	"longshot": Color("#e2cf96"), "deadeye": Color("#ffe597"), "rail_shot": Color("#89daee"),
	"star_piercer": Color("#b2f1ff"), "meteor_volley": Color("#f8925e"), "meteor_seal": Color("#f7ab63"),
	"phase_cut": Color("#adceff"), "sanctuary_gate": Color("#95eed9"), "starfall_step": Color("#c7b2ff"),
	"rampart_counter": Color("#6fbddf"), "bastion_oath": Color("#81cfcf"),
	"collision_hammer": Color("#f0a063"), "gravity_spike": Color("#a98eea"),
	"ghost_volley": Color("#aabbff"), "comet_charge": Color("#f6cb70"),
	"chorus_bolt": Color("#c6a3e8"), "triage_kit": Color("#8be5a7"),
	"runic_anvil": Color("#eaa160"), "horizon_round": Color("#8bd8f1"),
	"cinder_wave": Color("#f18c66"), "needle_point": Color("#e6cafa"),
	"backdraft_bolt": Color("#f99860"), "parallax_shot": Color("#c6b8ff"),
	"reversal_plate": Color("#eaca82"), "rampart_rush": Color("#ef895a"),
	"convergence_pulse": Color("#b48cf2"), "severing_tether": Color("#64cdd4"),
	"tonic_dart": Color("#9de7a5"), "catalyst_flask": Color("#e2ca69"),
	"pinpoint_lunge": Color("#f4e9b8"), "vanishing_cut": Color("#dc92c5"),
	"aegis_intercept": Color("#79c3d2"), "shieldshock": Color("#71a6e5"),
	"domino_maul": Color("#ed9565"), "impact_driver": Color("#c9a087"),
	"phalanx_charge": Color("#f3c577"), "recoil_thrust": Color("#b4cba0"),
	"guard_refrain": Color("#98d7c1"), "echo_chime": Color("#d1a6dd"),
	"hammer_stamp": Color("#ffb478"), "quick_etch": Color("#c1bfdc"),
	"mirror_dart": Color("#a5caff"), "veil_step": Color("#ac91f2"),
	"cinder_brand": Color("#f7997f"), "wildfire_globe": Color("#e8af51"), "sear": Color("#ff693f"),
	"rivet_rebuke": Color("#e4bc72"), "shieldwheel": Color("#9de5e7"),
	"gatecrash": Color("#f2a365"), "oathstrike": Color("#d9e7a7"),
	"shelter_blow": Color("#85d7c7"), "bastion_pulse": Color("#a0d7f3"),
	"guardian_hook": Color("#a5ced0"), "citadel_step": Color("#87e2b8"),
	"running_lance": Color("#f1cf7f"), "vaulting_spear": Color("#e7d9ae"),
	"turning_spear": Color("#cdad81"), "banner_pierce": Color("#f0d28c"),
	"measured_cut": Color("#eee2c9"), "pursuit_point": Color("#dcb7f2"),
	"dueling_flourish": Color("#efb3c9"), "victors_feint": Color("#c6b2ed"),
	"reed_cut": Color("#f3ede3"), "crossed_steel": Color("#e6e9ec"), "crescent_cut": Color("#efc8ba"),
	"windstep_cut": Color("#c4dce3"), "counterdraw": Color("#e1bcbe"), "still_moon": Color("#f4e5d3"),
	"petal_storm": Color("#df8d9b"), "moonfall": Color("#c5c9e0"),
}

const MOTIF_VARIANTS := {
	"bash": 0, "shield_ram": 1, "rebound": 2, "dawn_bastion": 3,
	"shot": 0, "longshot": 1, "split_shot": 2, "deadeye": 3,
	"blink": 0, "phase_cut": 1, "ward_step": 2, "rift_lunge": 3,
	"guard": 0, "brace": 1, "ward_link": 2, "shield_chorus": 3,
	"slam": 0, "shockwave": 1, "sundering_slam": 2, "quake": 3,
	"pull": 0, "gravity_hook": 1, "grapple": 2, "tether_dart": 3,
	"backdraft_bolt": 2, "parallax_shot": 3,
}

const SIGNATURE_EFFECTS := {
	"bash": "hammer", "shield_ram": "hammer", "rebound": "hammer", "bulwark_charge": "hammer",
	"slam": "hammer", "meteor_seal": "meteor",
	"domino_maul": "hammer", "impact_driver": "hammer", "hammer_stamp": "hammer",
}

# Select reviewed native body clips independently of the contact effect family.
# A heavy protective rush still emits a dash wake, without borrowing a quick jab pose.
const AUTHORED_ACTION_FAMILIES := {
	"fault_cleaver": "attack_heavy",
	"fracture_driver": "attack_quick",
	"thunder_roll": "attack_heavy",
	"avalanche_maul": "attack_heavy",
	"twin_hex": "attack_cast",
	"orbit_lance": "attack_cast",
	"gravity_exchange": "attack_cast",
	"tether_shear": "attack_cast",
	"ghost_return": "attack_mobility",
	"horizon_skip": "attack_mobility",
	"phase_needle": "attack_cast",
	"mirror_procession": "attack_mobility",
	"brass_crescendo": "attack_cast",
	"sustaining_note": "attack_cast",
	"resonance_bell": "attack_cast",
	"marching_anthem": "attack_cast",
	"renewal_dart": "attack_cast",
	"vital_siphon": "attack_cast",
	"prism_tonic": "attack_cast",
	"bloom_flask": "attack_cast",
	"runic_repeater": "attack_cast",
	"orbiting_sigil": "attack_cast",
	"keystone_blow": "attack_heavy",
	"lattice_bolt": "attack_cast",

	"ricochet_round": "attack_ranged", "comet_fan": "attack_ranged", "slipstream_volley": "attack_mobility", "killshot": "attack_ranged",
	"cinder_dash": "attack_mobility", "ember_chain": "attack_cast", "furnace_orb": "attack_cast", "pyreheart": "attack_cast",
	"rivet_rebuke": "attack_quick", "shieldwheel": "attack_heavy", "gatecrash": "attack_heavy", "oathstrike": "attack_guard",
	"shelter_blow": "attack_guard", "bastion_pulse": "attack_guard", "guardian_hook": "attack_guard", "citadel_step": "attack_heavy",
	"running_lance": "attack_quick", "vaulting_spear": "attack_heavy", "turning_spear": "attack_quick", "banner_pierce": "attack_heavy",
	"measured_cut": "attack_quick", "pursuit_point": "attack_quick", "dueling_flourish": "attack_heavy", "victors_feint": "attack_guard",
	"reed_cut": "attack_quick", "crossed_steel": "attack_quick", "crescent_cut": "attack_heavy", "windstep_cut": "attack_heavy",
	"counterdraw": "attack_guard", "still_moon": "attack_heavy", "petal_storm": "attack_heavy", "moonfall": "attack_heavy",
}


static func profile(id: String, tile: Dictionary) -> Dictionary:
	var base_id: String = tile.get("base_tile", id)
	var style := _style(base_id, tile)
	var palette: Array = PALETTES[style]
	var color: Color = MOTIF_COLORS.get(base_id, palette[0])
	var accent: Color = palette[1]
	var rarity := maxi(0, RARITIES.find(tile.get("rarity", "common")))
	var width: int = tile.get("width", 2)
	var damage: float = tile.get("damage", 0)
	var pattern := id.hash()
	var base_variant: int = MOTIF_VARIANTS.get(base_id, base_id.hash() % 4)
	var technique := id.ends_with("_technique")
	var variant := (base_variant + (rarity if base_id != id else 0) + (2 if technique else 0)) % 4
	var variation := float((pattern >> 3) % 1009) / 1009.0
	var trail_count := 1 + int(width >= 3) + int(width >= 5) + int(variant >= 2)
	if tile.has("splash") or style in ["spin", "burst"]:
		trail_count += 1
	if technique:
		accent = accent.lerp(PALETTES.ward[0], 0.22)
	var signature_effect: String = SIGNATURE_EFFECTS.get(base_id, "")
	if base_id == "horizon_round" and id != base_id and not technique:
		signature_effect = "skyline"
	var result := {
		"style": style,
		"color": color.lerp(accent, variation * 0.20),
		"accent": accent.lerp(WHITE, variation * 0.22),
		"scale": clampf(0.72 + width * 0.075 + rarity * 0.055 + variation * 0.11, 0.65, 1.5),
		"variant": variant,
		"weight": clampf(0.66 + width * 0.10 + damage * 0.004 + rarity * 0.06 + variation * 0.10, 0.6, 1.8),
		"trail_count": mini(5, trail_count),
		"signature_effect": signature_effect,
		"sprite_fusion": _sprite_fusion(base_id, tile, style),
	}
	if AUTHORED_ACTION_FAMILIES.has(base_id):
		result["action_family"] = AUTHORED_ACTION_FAMILIES[base_id]
	result["tile_animation"] = TileAnimation.recipe(id, tile, result)
	if SIX_CLASS_STYLES.has(base_id):
		result["six_class_root"] = base_id
		result["action_clip"] = SIX_CLASS_CLIPS[base_id]
		result.tile_animation["six_class_root"] = base_id
	if STELLAR_CINDER_STYLES.has(base_id):
		result["stellar_cinder_root"] = base_id
		result["action_clip"] = STELLAR_CINDER_CLIPS[base_id]
		result.tile_animation["stellar_cinder_root"] = base_id
		result.tile_animation["stellar_hits"] = clampi(int(tile.get("volley_hits", 1)), 1, 6)
	if RONIN_STYLES.has(base_id):
		# This tag selects textured steel blade art instead of the shared blue slash
		# or blunt impact foundation. It never schedules a combat hit.
		result["ronin_root"] = base_id
		result["action_clip"] = RONIN_ACTION_CLIPS[base_id]
		result.tile_animation["ronin_root"] = base_id
		result.tile_animation["ronin_hits"] = clampi(int(tile.get("slash_hits", 1)), 1, 6)
	return result


static func _sprite_fusion(base_id: String, tile: Dictionary, style: String) -> String:
	if SIX_CLASS_VFX.has(base_id):
		return SIX_CLASS_VFX[base_id]
	if base_id in ["cinder_dash", "ember_chain", "furnace_orb", "pyreheart"]:
		return "fire"
	if RONIN_STYLES.has(base_id):
		# Retain the established short slash lifetime; the tagged renderer owns art.
		return "slash"
	if tile.has("ember_burn_damage") or tile.has("burning_bonus") or base_id in ["cinder_wave", "furnace_burst", "cinder_brand", "wildfire_globe"]:
		return "fire"
	if base_id == "meteor_seal":
		return "explosion"
	if base_id == "chorus_bolt":
		if tile.has("bastion_party_guard"):
			return "holy_light"
		if tile.has("chorus_guard"):
			return "shield"
		if tile.has("chorus_mark_bonus") and not tile.has("chorus_echo_damage"):
			return "holy_light"
		return "energy"
	if base_id in ["pull", "tether_dart"]:
		return "energy"
	if base_id in ["grapple", "hook_bash", "hook_sweep", "guardian_hook"]:
		return "impact"
	if tile.has("chorus_guard") or base_id in ["guard_refrain", "echo_chime"]:
		return "holy_light"
	if tile.has("convergence_damage_per_pull") or tile.has("isolation_damage") or style == "pull":
		return "black_hole"
	return {
		"slash": "slash", "spin": "slash", "thrust": "impact", "heavy": "impact",
		"burst": "explosion", "mine": "explosion", "shot": "muzzle", "bolt": "energy",
		"blink": "blink", "dash": "impact", "guard": "shield", "ward": "holy_light", "heal": "heal", "mark": "energy",
	}.get(style, "impact")


static func _style(base_id: String, tile: Dictionary) -> String:
	if SIX_CLASS_STYLES.has(base_id):
		return SIX_CLASS_STYLES[base_id]
	if STELLAR_CINDER_STYLES.has(base_id):
		return STELLAR_CINDER_STYLES[base_id]
	if RONIN_STYLES.has(base_id):
		return RONIN_STYLES[base_id]
	if int(tile.get("damage", 0)) <= 0:
		if int(tile.get("heal", 0)) > 0:
			return "heal"
		return "ward" if tile.get("support", "self") != "self" else "guard"
	if tile.has("blink_on_hit_retreat"):
		return "shot"
	if tile.get("family", "") == "blink" or tile.get("blink_strike", false):
		return "blink"
	if tile.get("charge", false) or base_id == "bulwark_charge":
		return "dash"
	if tile.has("pull") or tile.has("convergence_damage_per_pull") or tile.has("isolation_damage") \
			or base_id in ["pull", "gravity_hook", "hook_bash", "graviton", "event_horizon"]:
		return "pull"
	match base_id:
		"bash", "shield_ram", "rebound", "shove", "shield_tap", "bellows_strike", "rampart_counter", "riposte", "reversal_plate", "rivet_rebuke", "oathstrike":
			return "thrust"
		"jab", "pike_thrust", "needle_point", "aegis_intercept", "recoil_thrust", "turning_spear", "measured_cut":
			return "thrust"
		"sweep", "iron_arc", "crosscut", "shieldwheel", "dueling_flourish":
			return "spin"
		"shelter_blow":
			return "guard"
		"meteor_seal", "meteor_volley", "flare_mortar", "short_fuse", "furnace_burst", "cinder_wave", "wildfire_globe", "shieldshock":
			return "burst"
		"rail_shot", "star_piercer", "rivet_bolt", "tap_bolt", "sundering_bolt", "spark_shot", "backdraft_bolt", "tonic_dart", "sear":
			return "bolt"
		"chorus_bolt":
			return "ward" if tile.has("chorus_guard") else "mark"
		"guard_refrain":
			return "ward"
		"echo_chime", "cinder_brand":
			return "mark"
	if tile.get("family", "") == "shot" or tile.get("ranged", false):
		if tile.has("mark_bonus") or tile.has("chorus_mark_bonus"):
			return "mark"
		return "burst" if tile.has("splash") else "shot"
	if tile.get("family", "") == "slam" or int(tile.get("width", 2)) >= 4 \
			or tile.has("guard_break") or tile.has("sweep_push_radius"):
		return "heavy"
	return "slash"
