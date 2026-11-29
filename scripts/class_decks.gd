extends RefCounted

const SPECIALTY_COMMONS := {
	"warden": ["iron_vow", "bellows_strike", "reversal_plate", "rampart_rush", "rivet_rebuke", "shieldwheel", "gatecrash", "oathstrike"],
	"bulwark": ["iron_vow", "line_guard", "aegis_intercept", "shieldshock", "shelter_blow", "bastion_pulse", "guardian_hook", "citadel_step"],
	"breaker": ["bellows_strike", "rake", "domino_maul", "impact_driver", "fault_cleaver", "fracture_driver", "thunder_roll", "avalanche_maul"],
	"hexwright": ["shrapnel", "tether_dart", "convergence_pulse", "severing_tether", "twin_hex", "orbit_lance", "gravity_exchange", "tether_shear"],
	"wayfarer": ["retreat_shot", "slip_cut", "mirror_dart", "veil_step", "ghost_return", "horizon_skip", "phase_needle", "mirror_procession"],
	"lancer": ["spur", "phalanx_charge", "recoil_thrust", "running_lance", "vaulting_spear", "turning_spear", "banner_pierce"],
	"cantor": ["line_guard", "lantern_shot", "guard_refrain", "echo_chime", "brass_crescendo", "sustaining_note", "resonance_bell", "marching_anthem"],
	"apothecary": ["pilgrim_aid", "lantern_shot", "tonic_dart", "catalyst_flask", "renewal_dart", "vital_siphon", "prism_tonic", "bloom_flask"],
	"rune_smith": ["stave_crush", "tap_bolt", "hammer_stamp", "quick_etch", "runic_repeater", "orbiting_sigil", "keystone_blow", "lattice_bolt"],
	"starshot": ["retreat_shot", "spark_shot", "backdraft_bolt", "parallax_shot", "ricochet_round", "comet_fan", "slipstream_volley", "killshot"],
	"cinder_mage": ["furnace_burst", "bellows_strike", "cinder_brand", "wildfire_globe", "sear", "cinder_dash", "ember_chain", "furnace_orb", "pyreheart"],
	"duelist": ["finishing_cut", "slip_cut", "pinpoint_lunge", "vanishing_cut", "measured_cut", "pursuit_point", "dueling_flourish", "victors_feint",
		"reed_cut", "crossed_steel", "crescent_cut", "windstep_cut", "counterdraw", "still_moon", "petal_storm", "moonfall"],
}

const ALTERNATE_STARTERS := {
	"warden": ["reversal_plate", "rampart_rush"],
	"bulwark": ["aegis_intercept", "shieldshock"],
	"breaker": ["domino_maul", "impact_driver", "fault_cleaver", "thunder_roll", "iron_vow"],
	"hexwright": ["severing_tether", "convergence_pulse", "twin_hex", "gravity_exchange"],
	"wayfarer": ["slip_cut", "veil_step", "ghost_return", "horizon_skip"],
	"lancer": ["phalanx_charge", "recoil_thrust"],
	"cantor": ["guard_refrain", "lantern_shot", "brass_crescendo", "resonance_bell"],
	"apothecary": ["tonic_dart", "catalyst_flask", "renewal_dart", "bloom_flask"],
	"rune_smith": ["hammer_stamp", "quick_etch", "runic_repeater", "keystone_blow"],
	"starshot": ["backdraft_bolt", "parallax_shot", "ricochet_round", "slipstream_volley"],
	"cinder_mage": ["cinder_brand", "wildfire_globe", "ember_chain", "cinder_dash"],
	"duelist": ["pinpoint_lunge", "vanishing_cut", "reed_cut", "windstep_cut"],
}

# The first core Common is also a starter option.
const DECKS := {
	"warden": {
		"summary": "Shield strikes and knockback",
		"common": ["shield_tap", "bash", "brace", "guard", "pike_thrust", "shove", "sweep", "shot", "cover", "first_aid"],
		"uncommon": ["shoulder_check", "bulwark_bell", "field_dressing", "hook_sweep"],
		"extra_common": ["rivet_rebuke", "iron_vow", "shieldwheel", "gatecrash", "rake", "bellows_strike", "spur", "oathstrike",
			"reversal_plate", "rampart_rush"],
		"signature": "rampart_counter",
		"extra_uncommon": ["ward_lantern", "piercing_burst", "reverse_cut"],
		"forge": ["bash", "guard"],
	},
	"bulwark": {
		"summary": "Party protection and heavy hits",
		"common": ["pike_thrust", "cover", "breaker_maul", "guard", "shelter_blow", "slam", "shield_tap", "bastion_pulse", "guardian_hook", "citadel_step"],
		"uncommon": ["bulwark_bell", "field_dressing", "shoulder_check", "sundering_bolt"],
		"extra_common": ["iron_arc", "iron_vow", "line_guard", "pilgrim_aid", "short_fuse", "bellows_strike", "lantern_shot", "stave_crush",
			"aegis_intercept", "shieldshock"],
		"signature": "bastion_oath",
		"extra_uncommon": ["ward_lantern", "piercing_burst", "flare_mortar"],
		"forge": ["bash", "guard", "slam"],
	},
	"breaker": {
		"summary": "Traveling cleaves, displacement, and fractured Guard",
		"common": ["breaker_maul", "shove", "slam", "bash", "sweep", "grapple", "fault_cleaver", "fracture_driver", "thunder_roll", "avalanche_maul"],
		"uncommon": ["hook_sweep", "shoulder_check", "scattershot", "sundering_bolt"],
		"extra_common": ["iron_arc", "short_fuse", "rake", "furnace_burst", "tether_dart", "bellows_strike", "spur", "stave_crush",
			"domino_maul", "impact_driver", "iron_vow"],
		"signature": "collision_hammer",
		"extra_uncommon": ["piercing_burst", "reverse_cut", "flare_mortar"],
		"forge": ["bash", "slam"],
	},
	"hexwright": {
		"summary": "Damage links, orbiting strikes, and enemy transposition",
		"common": ["grapple", "pull", "sweep", "shrapnel", "signal_flare", "blink", "twin_hex", "orbit_lance", "gravity_exchange", "tether_shear"],
		"uncommon": ["hook_sweep", "watchfire", "scattershot", "shoulder_check"],
		"extra_common": ["line_guard", "short_fuse", "rake", "furnace_burst", "tether_dart", "bellows_strike", "lantern_shot", "spark_shot",
			"convergence_pulse", "severing_tether"],
		"signature": "gravity_spike",
		"extra_uncommon": ["ward_lantern", "piercing_burst", "flare_mortar"],
		"forge": ["bash", "blink", "slam"],
	},
	"wayfarer": {
		"summary": "Return strikes, evasive crossings, and phantom attacks",
		"common": ["blink", "retreat_shot", "finishing_cut", "snap_shot", "ghost_return", "horizon_skip", "cover", "phase_needle", "mirror_procession", "signal_flare"],
		"uncommon": ["crossfire", "shoulder_check", "scattershot", "field_dressing"],
		"extra_common": ["pilgrim_aid", "short_fuse", "tether_dart", "lantern_shot", "slip_cut", "spur", "spark_shot", "crosscut",
			"mirror_dart", "veil_step"],
		"mobility_specialty": "veil_step",
		"signature": "ghost_volley",
		"extra_uncommon": ["ward_lantern", "piercing_burst", "reverse_cut"],
		"forge": ["bash", "blink", "shot"],
	},
	"lancer": {
		"summary": "Build momentum by closing and retreating",
		"common": ["retreat_shot", "pike_thrust", "shove", "jab", "blink", "grapple", "finishing_cut", "brace", "shot", "bash"],
		"uncommon": ["shoulder_check", "crossfire", "hook_sweep", "sundering_bolt"],
		"extra_common": ["running_lance", "vaulting_spear", "tether_dart", "bellows_strike", "turning_spear", "spur", "crosscut", "banner_pierce",
			"phalanx_charge", "recoil_thrust"],
		"mobility_specialty": "phalanx_charge",
		"signature": "comet_charge",
		"extra_uncommon": ["reverse_cut", "piercing_burst", "flare_mortar"],
		"forge": ["bash", "blink"],
	},
	"cantor": {
		"summary": "Crescendos, protective notes, and resonating party attacks",
		"common": ["signal_flare", "cover", "guard", "brace", "first_aid", "brass_crescendo", "sustaining_note", "resonance_bell", "marching_anthem", "sweep"],
		"uncommon": ["bulwark_bell", "watchfire", "field_dressing", "crossfire"],
		"extra_common": ["iron_vow", "line_guard", "pilgrim_aid", "short_fuse", "lantern_shot", "spark_shot", "tap_bolt", "stave_crush",
			"guard_refrain", "echo_chime"],
		"signature": "chorus_bolt",
		"extra_uncommon": ["ward_lantern", "piercing_burst", "flare_mortar"],
		"forge": ["bash", "guard", "shot"],
	},
	"apothecary": {
		"summary": "Restorative darts, shared vitality, and blooming flasks",
		"common": ["snap_shot", "first_aid", "finishing_cut", "jab", "cover", "renewal_dart", "vital_siphon", "prism_tonic", "shot", "bloom_flask"],
		"uncommon": ["field_dressing", "bulwark_bell", "sundering_bolt", "hook_sweep"],
		"extra_common": ["iron_arc", "iron_vow", "line_guard", "pilgrim_aid", "lantern_shot", "slip_cut", "crosscut", "tap_bolt",
			"tonic_dart", "catalyst_flask"],
		"signature": "triage_kit",
		"extra_uncommon": ["ward_lantern", "reverse_cut", "flare_mortar"],
		"forge": ["bash", "guard"],
	},
	"rune_smith": {
		"summary": "Charged volleys, orbiting sigils, and runic lattices",
		"common": ["slam", "breaker_maul", "runic_repeater", "orbiting_sigil", "keystone_blow", "brace", "guard", "signal_flare", "shot", "lattice_bolt"],
		"uncommon": ["watchfire", "sundering_bolt", "scattershot", "bulwark_bell"],
		"extra_common": ["iron_arc", "iron_vow", "short_fuse", "furnace_burst", "bellows_strike", "lantern_shot", "tap_bolt", "stave_crush",
			"hammer_stamp", "quick_etch"],
		"signature": "runic_anvil",
		"extra_uncommon": ["ward_lantern", "piercing_burst", "flare_mortar"],
		"forge": ["bash", "slam", "guard"],
	},
	"starshot": {
		"summary": "Long-range criticals, ricochets, and evasive volleys",
		"common": ["rivet_bolt", "retreat_shot", "signal_flare", "snap_shot", "shrapnel", "ricochet_round", "blink", "shot", "comet_fan", "cover"],
		"uncommon": ["sundering_bolt", "crossfire", "scattershot", "watchfire"],
		"extra_common": ["short_fuse", "furnace_burst", "tether_dart", "lantern_shot", "slipstream_volley", "spark_shot", "killshot", "line_guard",
			"backdraft_bolt", "parallax_shot"],
		"signature": "horizon_round",
		"extra_uncommon": ["piercing_burst", "reverse_cut", "flare_mortar"],
		"forge": ["bash", "shot"],
	},
	"cinder_mage": {
		"summary": "Rushing fire, chained ignitions, and burning detonations",
		"common": ["shrapnel", "grapple", "shove", "pull", "slam", "signal_flare", "ember_chain", "blink", "shot", "cinder_dash"],
		"uncommon": ["watchfire", "hook_sweep", "shoulder_check", "crossfire"],
		"extra_common": ["short_fuse", "pyreheart", "furnace_burst", "tether_dart", "bellows_strike", "lantern_shot", "spark_shot", "furnace_orb",
			"cinder_brand", "wildfire_globe", "sear"],
		"signature": "cinder_wave",
		"extra_uncommon": ["piercing_burst", "reverse_cut", "flare_mortar"],
		"forge": ["bash", "slam", "blink"],
	},
	"duelist": {
		"summary": "Precise duels, sweeping sword cuts, and relentless slash flurries",
		"common": ["jab", "finishing_cut", "shield_tap", "measured_cut", "reed_cut", "blink", "crossed_steel", "pursuit_point", "dueling_flourish", "victors_feint"],
		"uncommon": ["shoulder_check", "sundering_bolt", "hook_sweep", "crossfire"],
		"extra_common": ["crescent_cut", "windstep_cut", "counterdraw", "slip_cut", "still_moon", "crosscut", "petal_storm", "moonfall",
			"pinpoint_lunge", "vanishing_cut"],
		"signature": "needle_point",
		"extra_uncommon": ["ward_lantern", "reverse_cut", "flare_mortar"],
		"forge": ["bash", "blink", "shot"],
	},
}


static func common(hero_id: String) -> Array:
	var deck := _deck(hero_id)
	return deck.common + deck.extra_common


static func specialties(hero_id: String) -> Array:
	return SPECIALTY_COMMONS.get(hero_id, [])


static func mobility_specialty(hero_id: String) -> String:
	return _deck(hero_id).get("mobility_specialty", "")


static func uncommon(hero_id: String) -> Array:
	var deck := _deck(hero_id)
	return deck.uncommon + [deck.signature] + deck.extra_uncommon


static func core_uncommon(hero_id: String) -> Array:
	return _deck(hero_id).uncommon.duplicate()


static func signature(hero_id: String) -> String:
	return _deck(hero_id).signature


static func is_signature(tile_id: String) -> bool:
	for deck: Dictionary in DECKS.values():
		if deck.signature == tile_id:
			return true
	return false


static func forge_families(hero_id: String) -> Array:
	return _deck(hero_id).forge.duplicate()


static func summary(hero_id: String) -> String:
	return _deck(hero_id).summary


static func starter(hero_id: String) -> String:
	return _deck(hero_id).common[0]


static func alternate_starters(hero_id: String) -> Array:
	return ALTERNATE_STARTERS.get(hero_id, [])


static func _deck(hero_id: String) -> Dictionary:
	return DECKS.get(hero_id, DECKS.warden)
