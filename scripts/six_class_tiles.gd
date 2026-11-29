extends RefCounted

# Exclusive family mechanics stay additive; stored Guard, Burn and earlier tiles remain intact.
const ROOTS := [
	"fault_cleaver",
	"fracture_driver",
	"thunder_roll",
	"avalanche_maul",
	"twin_hex",
	"orbit_lance",
	"gravity_exchange",
	"tether_shear",
	"ghost_return",
	"horizon_skip",
	"phase_needle",
	"mirror_procession",
	"brass_crescendo",
	"sustaining_note",
	"resonance_bell",
	"marching_anthem",
	"renewal_dart",
	"vital_siphon",
	"prism_tonic",
	"bloom_flask",
	"runic_repeater",
	"orbiting_sigil",
	"keystone_blow",
	"lattice_bolt"
]
const BY_CLASS := {
	"breaker": [
		"fault_cleaver",
		"fracture_driver",
		"thunder_roll",
		"avalanche_maul"
	],
	"hexwright": [
		"twin_hex",
		"orbit_lance",
		"gravity_exchange",
		"tether_shear"
	],
	"wayfarer": [
		"ghost_return",
		"horizon_skip",
		"phase_needle",
		"mirror_procession"
	],
	"cantor": [
		"brass_crescendo",
		"sustaining_note",
		"resonance_bell",
		"marching_anthem"
	],
	"apothecary": [
		"renewal_dart",
		"vital_siphon",
		"prism_tonic",
		"bloom_flask"
	],
	"rune_smith": [
		"runic_repeater",
		"orbiting_sigil",
		"keystone_blow",
		"lattice_bolt"
	]
}
const SPECS := {
	"fault_cleaver": {
		"label": "Fault Cleaver",
		"width": 3,
		"range": 225.0,
		"damage": 19,
		"rarity": "common",
		"ranged": false,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "fault-cleaver",
		"six_kind": "fault_cleaver",
		"six_line_damage": 8,
		"six_line_reach": 300.0,
		"six_line_radius": 42.0,
		"six_displaced_bonus_per_step": 3,
		"six_displaced_step": 40.0,
		"six_displaced_cap": 9,
		"six_displaced_beats": 3,
		"description": "Cleave along a 300-unit line, hitting other enemies within 42 units of it for 8 damage. Add 3 opening damage per 40 units the target actually moved from pushes or pulls in the last 3 beats, up to 9 extra."
	},
	"fracture_driver": {
		"label": "Fracture Driver",
		"width": 3,
		"range": 195.0,
		"damage": 20,
		"rarity": "common",
		"ranged": false,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "fracture-driver",
		"six_kind": "fracture_driver",
		"guard_break": 6,
		"six_fracture_bank_cap": 12,
		"description": "Strip up to 6 Guard before the hit. Bank the enemy Guard you actually break, up to 12 damage, for your next primary tile hit within 12 beats. Your own Guard is preserved."
	},
	"thunder_roll": {
		"label": "Thunder Roll",
		"width": 3,
		"range": 205.0,
		"damage": 18,
		"rarity": "common",
		"ranged": false,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "thunder-roll",
		"six_kind": "thunder_roll",
		"six_shunt_distance": 90.0,
		"six_path_damage": 7,
		"six_path_radius": 42.0,
		"description": "Slide the target away by up to 90 units if the route is clear. Hit other enemies within 42 units of its actual path for 7 damage. Walls, bodies and displacement resistance limit travel."
	},
	"avalanche_maul": {
		"label": "Avalanche Maul",
		"width": 5,
		"range": 235.0,
		"damage": 32,
		"rarity": "common",
		"ranged": false,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "avalanche-maul",
		"six_kind": "avalanche_maul",
		"six_edge_distance": 90.0,
		"six_edge_bonus": 14,
		"splash": 110.0,
		"splash_damage": 10,
		"description": "Deal 14 extra damage when the target is within 90 units of an arena edge. Deal 10 damage to other enemies within 110 units of the impact."
	},
	"twin_hex": {
		"label": "Twin Hex",
		"width": 2,
		"range": 470.0,
		"damage": 11,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "twin-hex",
		"six_kind": "twin_hex",
		"six_link_ratio": 0.35,
		"six_link_cap": 8,
		"six_link_charges": 3,
		"six_link_beats": 6,
		"six_link_radius": 220.0,
		"description": "Link the target and its nearest other enemy within 220 units for 6 beats. Their next 3 primary tile hits share 35% of actual HP damage with the partner, up to 8 per hit. Shared damage cannot chain or critically hit."
	},
	"orbit_lance": {
		"label": "Orbit Lance",
		"width": 3,
		"range": 465.0,
		"damage": 18,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "orbit-lance",
		"six_kind": "orbit_lance",
		"six_orbit_distance": 95.0,
		"six_path_damage": 7,
		"six_path_radius": 40.0,
		"description": "Move the target sideways by up to 95 units when clear. Hit other enemies within 40 units of its actual path for 7 damage. Walls, bodies and displacement resistance limit travel."
	},
	"gravity_exchange": {
		"label": "Gravity Exchange",
		"width": 4,
		"range": 520.0,
		"damage": 24,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "gravity-exchange",
		"six_kind": "gravity_exchange",
		"six_exchange_radius": 260.0,
		"six_tether_damage": 9,
		"six_tether_radius": 40.0,
		"description": "Exchange the target with another enemy within 260 units if both landings are clear. Hit other enemies within 40 units of the connecting path for 9 damage. Resistant enemies move less."
	},
	"tether_shear": {
		"label": "Tether Shear",
		"width": 3,
		"range": 480.0,
		"damage": 18,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "tether-shear",
		"six_kind": "tether_shear",
		"six_tether_damage": 9,
		"six_tether_radius": 36.0,
		"six_tether_reach": 260.0,
		"description": "Stretch a tether from the target to its nearest other enemy within 260 units. Hit that enemy and other foes within 36 units of the segment for 9 damage each."
	},
	"ghost_return": {
		"label": "Ghost Return",
		"width": 3,
		"range": 440.0,
		"damage": 20,
		"rarity": "common",
		"ranged": false,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "ghost-return",
		"six_kind": "ghost_return",
		"blink_strike": true,
		"six_return": true,
		"description": "Blink beside the target and strike if there is a clear landing. Return to your original position after the hit if the way is clear."
	},
	"horizon_skip": {
		"label": "Horizon Skip",
		"width": 2,
		"range": 500.0,
		"damage": 12,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "horizon-skip",
		"six_kind": "horizon_skip",
		"six_skip_distance": 150.0,
		"six_skip_bonus_per_step": 2,
		"six_skip_step": 30.0,
		"six_skip_cap": 10,
		"six_skip_beats": 4,
		"description": "After firing, blink away by up to 150 units if clear. Each 30 units actually traveled adds 2 damage to your next primary tile hit within 4 beats, up to 10 extra."
	},
	"phase_needle": {
		"label": "Phase Needle",
		"width": 1,
		"range": 405.0,
		"damage": 7,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "phase-needle",
		"six_kind": "phase_needle",
		"six_crossing_bonus": 8,
		"description": "Deal 8 extra damage when your approach crosses to the opposite side of this enemy from your previous primary hit on it."
	},
	"mirror_procession": {
		"label": "Mirror Procession",
		"width": 4,
		"range": 480.0,
		"damage": 17,
		"rarity": "common",
		"ranged": false,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "mirror-procession",
		"six_kind": "mirror_procession",
		"blink_strike": true,
		"six_procession_targets": 2,
		"six_procession_damage": 8,
		"six_procession_range": 260.0,
		"description": "Blink beside the target and strike if clear, then blink to up to 2 other enemies within 260 units for 8 fixed damage each. Visit each enemy once; stop if no clear landing remains."
	},
	"brass_crescendo": {
		"label": "Brass Crescendo",
		"width": 4,
		"range": 455.0,
		"damage": 23,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "brass-crescendo",
		"six_kind": "brass_crescendo",
		"six_crescendo_per_hero": 4,
		"six_crescendo_cap": 3,
		"six_crescendo_beats": 6,
		"description": "Add 4 opening damage for each distinct hero who landed an earlier primary tile hit in the last 6 beats, up to 12 extra. Your own earlier hits count."
	},
	"sustaining_note": {
		"label": "Sustaining Note",
		"width": 2,
		"range": 430.0,
		"damage": 10,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "sustaining-note",
		"six_kind": "sustaining_note",
		"six_note_heal": 2,
		"six_note_hits": 3,
		"six_note_beats": 8,
		"description": "Give the lowest-HP living hero 3 notes for 8 beats. Each of its next 3 primary tile hits restores 2 HP to the living hero missing the most health."
	},
	"resonance_bell": {
		"label": "Resonance Bell",
		"width": 3,
		"range": 430.0,
		"damage": 17,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "resonance-bell",
		"six_kind": "resonance_bell",
		"guard": 3,
		"support": "party",
		"six_resonance_cap": 8,
		"six_resonance_beats": 8,
		"description": "On hit, give every living hero 3 Guard. For 8 beats, each hero banks actual damage absorbed by their Guard, up to 8, as bonus damage for their next primary tile hit. Guard is preserved."
	},
	"marching_anthem": {
		"label": "Marching Anthem",
		"width": 3,
		"range": 450.0,
		"damage": 17,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "marching-anthem",
		"six_kind": "marching_anthem",
		"six_anthem_reach": 65.0,
		"six_anthem_hits": 2,
		"six_anthem_beats": 8,
		"description": "Give every living hero 65 extra reach for their next 2 primary tile hits within 8 beats. Repeating the blessing preserves stronger active reach and remaining charges."
	},
	"renewal_dart": {
		"label": "Renewal Dart",
		"width": 2,
		"range": 445.0,
		"damage": 11,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "renewal-dart",
		"six_kind": "renewal_dart",
		"six_renewal_heal": 6,
		"six_renewal_overheal_cap": 6,
		"description": "Restore up to 6 HP to the living hero missing the most health before the shot. Add this heal's unused amount to opening damage, up to 6 extra. Applies on each successful activation."
	},
	"vital_siphon": {
		"label": "Vital Siphon",
		"width": 3,
		"range": 420.0,
		"damage": 18,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "vital-siphon",
		"six_kind": "vital_siphon",
		"six_siphon_ratio": 0.35,
		"six_siphon_cap": 8,
		"description": "Restore 35% of actual HP damage from the opening hit to the living hero missing the most health, up to 8 HP. Damage absorbed by Guard does not heal."
	},
	"prism_tonic": {
		"label": "Prism Tonic",
		"width": 2,
		"range": 0.0,
		"damage": 0,
		"rarity": "common",
		"ranged": false,
		"targets": [
			"self"
		],
		"icon": "prism-tonic",
		"six_kind": "prism_tonic",
		"support": "self",
		"six_triage_budget": 10,
		"six_triage_overflow_guard": 6,
		"description": "Distribute a 10-HP healing budget among injured living heroes, most missing health first. Convert unused healing to your own Guard, up to 6. Applies each activation."
	},
	"bloom_flask": {
		"label": "Bloom Flask",
		"width": 4,
		"range": 460.0,
		"damage": 21,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "bloom-flask",
		"six_kind": "bloom_flask",
		"splash": 125.0,
		"splash_damage": 9,
		"six_bloom_heal": 3,
		"six_bloom_per_foe": 1,
		"six_bloom_cap": 3,
		"six_bloom_radius": 150.0,
		"description": "Deal 9 damage to other enemies within 125 units of impact. Heroes within 150 units of impact restore 3 HP, plus 1 per enemy actually damaged by this cast, up to 6 HP each."
	},
	"runic_repeater": {
		"label": "Runic Repeater",
		"width": 2,
		"range": 465.0,
		"damage": 9,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "runic-repeater",
		"six_kind": "runic_repeater",
		"six_repeat_ratio": 0.4,
		"six_repeat_cap": 10,
		"six_repeat_beats": 12,
		"description": "Echo 40% of your most recent earlier primary hit's actual HP damage from another family within 12 beats, up to 10 fixed damage. Repeater hits and secondary damage cannot feed this memory."
	},
	"orbiting_sigil": {
		"label": "Orbiting Sigil",
		"width": 3,
		"range": 430.0,
		"damage": 16,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "orbiting-sigil",
		"six_kind": "orbiting_sigil",
		"six_sigil_damage": 4,
		"six_sigil_hits": 3,
		"six_sigil_radius": 160.0,
		"six_sigil_beats": 12,
		"description": "Prime 3 sigils for 12 beats. Each primary tile hit can send one into the nearest other enemy within 160 units of you for 4 fixed damage. A charge is used only when a target is available."
	},
	"keystone_blow": {
		"label": "Keystone Blow",
		"width": 5,
		"range": 205.0,
		"damage": 32,
		"rarity": "common",
		"ranged": false,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "keystone-blow",
		"six_kind": "keystone_blow",
		"six_width_bonus": 4,
		"six_width_cap": 3,
		"description": "Add 4 opening damage per distinct tile width you already completed this loop, up to 12 extra. The current tile does not count itself."
	},
	"lattice_bolt": {
		"label": "Lattice Bolt",
		"width": 1,
		"range": 420.0,
		"damage": 6,
		"rarity": "common",
		"ranged": true,
		"targets": [
			"nearest",
			"farthest",
			"lowest_hp",
			"highest_hp"
		],
		"icon": "lattice-bolt",
		"six_kind": "lattice_bolt",
		"six_lattice_damage": 8,
		"six_lattice_radius": 110.0,
		"six_lattice_beats": 8,
		"six_lattice_min_width": 3,
		"description": "Inscribe the enemy for 8 beats. The next primary hit from a tile at least 3 units wide blasts its other nearby enemies within 110 units for 8 fixed damage. One charge; the inscribing hit cannot trigger it."
	}
}
const PATHS := {
	"fault_cleaver": {
		"power": {
			"label": "Fault Cleaver · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Rivet Fault",
					"effects": {
						"guard_break": 4
					}
				},
				{
					"name": "Fault Interceptor",
					"effects": {
						"windup_bonus": 7
					}
				},
				{
					"name": "Fault Beacon",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 3,
						"six_line_damage": 12
					}
				},
				{
					"name": "Continental Cleaver",
					"effects": {
						"splash": 115.0,
						"splash_damage": 8,
						"six_line_reach": 410.0
					}
				}
			]
		},
		"technique": {
			"label": "Fault Cleaver · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Fault Mantle",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Drifting Fault",
					"effects": {
						"push": 300.0
					}
				},
				{
					"name": "Fault Escort",
					"effects": {
						"ally_guard": 4
					}
				},
				{
					"name": "Fault Inscription",
					"effects": {
						"rune_quick_bonus": 4,
						"rune_quick_hits": 2
					}
				}
			]
		}
	},
	"fracture_driver": {
		"power": {
			"label": "Fracture Driver · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Fracture Shards",
					"effects": {
						"splash": 75.0,
						"splash_damage": 5
					}
				},
				{
					"name": "Dusk Fracture",
					"effects": {
						"low_hp_bonus": 6,
						"six_fracture_bank_cap": 16
					}
				},
				{
					"name": "Fracture Invitation",
					"effects": {
						"mark_bonus": 6,
						"mark_beats": 4
					}
				},
				{
					"name": "Shatterfront Driver",
					"effects": {
						"sweep_push_radius": 130.0,
						"sweep_push_force": 330.0,
						"guard_break": 10
					}
				}
			]
		},
		"technique": {
			"label": "Fracture Driver · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Fracture",
					"effects": {
						"guard": 4
					}
				},
				{
					"name": "Fracture Withdrawal",
					"effects": {
						"retreat": 55.0
					}
				},
				{
					"name": "Fracture Primer",
					"effects": {
						"rune_heavy_bonus": 5
					}
				},
				{
					"name": "Fracture Fellowship",
					"effects": {
						"ally_guard": 6,
						"six_fracture_bank_cap": 18
					}
				}
			]
		}
	},
	"thunder_roll": {
		"power": {
			"label": "Thunder Roll · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Thunder",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Thunder Detonation",
					"effects": {
						"splash": 100.0,
						"splash_damage": 6
					}
				},
				{
					"name": "Thunder Interception",
					"effects": {
						"windup_bonus": 7,
						"six_path_damage": 10
					}
				},
				{
					"name": "Thunderhead Roll",
					"effects": {
						"mark_bonus": 6,
						"mark_beats": 4,
						"six_shunt_distance": 155.0
					}
				}
			]
		},
		"technique": {
			"label": "Thunder Roll · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Thunder Shelter",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Thunder Escort",
					"effects": {
						"ally_guard": 3,
						"six_shunt_distance": 115.0
					}
				},
				{
					"name": "Thunder Cadence",
					"effects": {
						"rune_quick_bonus": 3,
						"rune_quick_hits": 2
					}
				},
				{
					"name": "Rolling Horizon",
					"effects": {
						"sweep_push_radius": 135.0,
						"sweep_push_force": 300.0
					}
				}
			]
		}
	},
	"avalanche_maul": {
		"power": {
			"label": "Avalanche Maul · Force",
			"gains": {
				"damage": 3
			},
			"stages": [
				{
					"name": "Iron Avalanche",
					"effects": {
						"guard_break": 6
					}
				},
				{
					"name": "Avalanche Interceptor",
					"effects": {
						"windup_bonus": 8,
						"six_edge_bonus": 20
					}
				},
				{
					"name": "Avalanche Splinters",
					"effects": {
						"splash_guard_break": 4
					}
				},
				{
					"name": "Mountainfall Maul",
					"effects": {
						"low_hp_bonus": 12,
						"splash": 160.0,
						"splash_damage": 15
					}
				}
			]
		},
		"technique": {
			"label": "Avalanche Maul · Art",
			"gains": {
				"damage": 1,
				"range": 12.0
			},
			"stages": [
				{
					"name": "Avalanche Shelter",
					"effects": {
						"guard": 5
					}
				},
				{
					"name": "Avalanche Signal",
					"effects": {
						"mark_bonus": 7,
						"mark_beats": 4
					}
				},
				{
					"name": "Avalanche Rebuttal",
					"effects": {
						"splash_windup_bonus": 7
					}
				},
				{
					"name": "Mountainward Maul",
					"effects": {
						"ally_guard": 7,
						"six_edge_distance": 125.0
					}
				}
			]
		}
	},
	"twin_hex": {
		"power": {
			"label": "Twin Hex · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Rivet Twins",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Twinned Interruption",
					"effects": {
						"windup_bonus": 6,
						"six_link_ratio": 0.45
					}
				},
				{
					"name": "Twilight Twins",
					"effects": {
						"low_hp_bonus": 6,
						"six_link_cap": 12
					}
				},
				{
					"name": "Constellation Hex",
					"effects": {
						"splash": 105.0,
						"splash_damage": 6,
						"six_link_charges": 5
					}
				}
			]
		},
		"technique": {
			"label": "Twin Hex · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Twinned Shelter",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Twinned Invitation",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 4
					}
				},
				{
					"name": "Twinned Escort",
					"effects": {
						"ally_guard": 4,
						"six_link_beats": 10
					}
				},
				{
					"name": "Gathering Twins",
					"effects": {
						"cluster_pull_radius": 125.0,
						"cluster_pull_force": 300.0
					}
				}
			]
		}
	},
	"orbit_lance": {
		"power": {
			"label": "Orbit Lance · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Plate Orbit",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Orbiting Signal",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 3
					}
				},
				{
					"name": "Orbit Interceptor",
					"effects": {
						"windup_bonus": 7
					}
				},
				{
					"name": "Grand Orbit Lance",
					"effects": {
						"splash": 110.0,
						"splash_damage": 8,
						"six_orbit_distance": 150.0
					}
				}
			]
		},
		"technique": {
			"label": "Orbit Lance · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Orbital Shelter",
					"effects": {
						"guard": 4
					}
				},
				{
					"name": "Drawing Orbit",
					"effects": {
						"pull": 360.0,
						"pull_before_hit": true
					}
				},
				{
					"name": "Orbital Escort",
					"effects": {
						"ally_guard": 4
					}
				},
				{
					"name": "Orbit Inscription",
					"effects": {
						"rune_quick_bonus": 4,
						"rune_quick_hits": 2,
						"six_path_radius": 60.0
					}
				}
			]
		}
	},
	"gravity_exchange": {
		"power": {
			"label": "Gravity Exchange · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Exchange",
					"effects": {
						"guard_break": 5
					}
				},
				{
					"name": "Interrupted Exchange",
					"effects": {
						"windup_bonus": 8
					}
				},
				{
					"name": "Dusk Exchange",
					"effects": {
						"low_hp_bonus": 8,
						"six_tether_damage": 13
					}
				},
				{
					"name": "Royal Transposition",
					"effects": {
						"splash": 135.0,
						"splash_damage": 9
					}
				}
			]
		},
		"technique": {
			"label": "Gravity Exchange · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Exchange",
					"effects": {
						"guard": 5
					}
				},
				{
					"name": "Marked Exchange",
					"effects": {
						"mark_bonus": 5,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorted Exchange",
					"effects": {
						"ally_guard": 5
					}
				},
				{
					"name": "Farther Exchange",
					"effects": {
						"rune_heavy_bonus": 6,
						"six_exchange_radius": 350.0
					}
				}
			]
		}
	},
	"tether_shear": {
		"power": {
			"label": "Tether Shear · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Thread",
					"effects": {
						"guard_break": 4
					}
				},
				{
					"name": "Splintered Thread",
					"effects": {
						"splash": 90.0,
						"splash_damage": 6
					}
				},
				{
					"name": "Interrupting Thread",
					"effects": {
						"windup_bonus": 7
					}
				},
				{
					"name": "Worldseam Shear",
					"effects": {
						"low_hp_bonus": 9,
						"six_tether_radius": 60.0
					}
				}
			]
		},
		"technique": {
			"label": "Tether Shear · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltering Thread",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Inviting Thread",
					"effects": {
						"mark_bonus": 5,
						"mark_beats": 4
					}
				},
				{
					"name": "Gathering Thread",
					"effects": {
						"cluster_pull_radius": 110.0,
						"cluster_pull_force": 260.0
					}
				},
				{
					"name": "Worldseam Escort",
					"effects": {
						"ally_guard": 6,
						"six_tether_reach": 340.0
					}
				}
			]
		}
	},
	"ghost_return": {
		"power": {
			"label": "Ghost Return · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Ghost",
					"effects": {
						"guard_break": 4
					}
				},
				{
					"name": "Dusk Return",
					"effects": {
						"low_hp_bonus": 7
					}
				},
				{
					"name": "Shattering Return",
					"effects": {
						"splash": 100.0,
						"splash_damage": 6
					}
				},
				{
					"name": "Last Door Home",
					"effects": {
						"windup_bonus": 9
					}
				}
			]
		},
		"technique": {
			"label": "Ghost Return · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Return",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Signaled Return",
					"effects": {
						"mark_bonus": 5,
						"mark_beats": 4
					}
				},
				{
					"name": "Inscribed Return",
					"effects": {
						"rune_quick_bonus": 4,
						"rune_quick_hits": 2
					}
				},
				{
					"name": "Open Door Home",
					"effects": {
						"ally_guard": 5
					}
				}
			]
		}
	},
	"horizon_skip": {
		"power": {
			"label": "Horizon Skip · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Plate Skip",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Dusk Skip",
					"effects": {
						"low_hp_bonus": 6
					}
				},
				{
					"name": "Interrupting Skip",
					"effects": {
						"windup_bonus": 5,
						"six_skip_bonus_per_step": 3
					}
				},
				{
					"name": "Beyond the Horizon",
					"effects": {
						"splash": 100.0,
						"splash_damage": 7,
						"six_skip_cap": 15
					}
				}
			]
		},
		"technique": {
			"label": "Horizon Skip · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Skip",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Marked Skip",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorting Skip",
					"effects": {
						"ally_guard": 4,
						"six_skip_distance": 200.0
					}
				},
				{
					"name": "Horizon Primer",
					"effects": {
						"rune_heavy_bonus": 7,
						"six_skip_beats": 6
					}
				}
			]
		}
	},
	"phase_needle": {
		"power": {
			"label": "Phase Needle · Force",
			"gains": {
				"damage": 1
			},
			"stages": [
				{
					"name": "Iron Phase",
					"effects": {
						"guard_break": 2
					}
				},
				{
					"name": "Twilight Needle",
					"effects": {
						"low_hp_bonus": 5,
						"six_crossing_bonus": 12
					}
				},
				{
					"name": "Splintering Needle",
					"effects": {
						"splash": 80.0,
						"splash_damage": 4
					}
				},
				{
					"name": "Stillpoint Needle",
					"effects": {
						"windup_bonus": 6
					}
				}
			]
		},
		"technique": {
			"label": "Phase Needle · Art",
			"gains": {
				"damage": 1,
				"range": 8.0
			},
			"stages": [
				{
					"name": "Sheltered Needle",
					"effects": {
						"guard": 2
					}
				},
				{
					"name": "Dancing Needle",
					"effects": {
						"blink_on_hit_retreat": 65.0
					}
				},
				{
					"name": "Marked Needle",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 3
					}
				},
				{
					"name": "Needle Escort",
					"effects": {
						"ally_guard": 4,
						"six_crossing_bonus": 14
					}
				}
			]
		}
	},
	"mirror_procession": {
		"power": {
			"label": "Mirror Procession · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Procession",
					"effects": {
						"guard_break": 4
					}
				},
				{
					"name": "Dusk Procession",
					"effects": {
						"low_hp_bonus": 6
					}
				},
				{
					"name": "Threefold Procession",
					"effects": {
						"six_procession_targets": 3,
						"mark_bonus": 4,
						"mark_beats": 3
					}
				},
				{
					"name": "Endless Mirror Court",
					"effects": {
						"six_procession_targets": 4,
						"splash": 95.0,
						"splash_damage": 5
					}
				}
			]
		},
		"technique": {
			"label": "Mirror Procession · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Procession",
					"effects": {
						"guard": 4
					}
				},
				{
					"name": "Inscribed Procession",
					"effects": {
						"rune_heavy_bonus": 5,
						"six_procession_range": 330.0
					}
				},
				{
					"name": "Escorting Procession",
					"effects": {
						"ally_guard": 5
					}
				},
				{
					"name": "Gathering Mirror Court",
					"effects": {
						"cluster_pull_radius": 115.0,
						"cluster_pull_force": 260.0
					}
				}
			]
		}
	},
	"brass_crescendo": {
		"power": {
			"label": "Brass Crescendo · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Crescendo",
					"effects": {
						"guard_break": 4
					}
				},
				{
					"name": "Dusk Crescendo",
					"effects": {
						"low_hp_bonus": 7
					}
				},
				{
					"name": "Signaled Crescendo",
					"effects": {
						"mark_bonus": 5,
						"mark_beats": 4,
						"six_crescendo_per_hero": 6
					}
				},
				{
					"name": "Grand Brass Finale",
					"effects": {
						"splash": 135.0,
						"splash_damage": 9
					}
				}
			]
		},
		"technique": {
			"label": "Brass Crescendo · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltering Crescendo",
					"effects": {
						"guard": 3,
						"support": "party"
					}
				},
				{
					"name": "Harmonic Crescendo",
					"effects": {
						"harmony_guard": 3,
						"six_crescendo_beats": 8
					}
				},
				{
					"name": "Escorting Crescendo",
					"effects": {
						"ally_guard": 5
					}
				},
				{
					"name": "Inscribed Brass Finale",
					"effects": {
						"rune_quick_bonus": 4,
						"rune_quick_hits": 2
					}
				}
			]
		}
	},
	"sustaining_note": {
		"power": {
			"label": "Sustaining Note · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Note",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Interrupting Note",
					"effects": {
						"windup_bonus": 6
					}
				},
				{
					"name": "Twilight Note",
					"effects": {
						"low_hp_bonus": 5
					}
				},
				{
					"name": "Resounding Last Note",
					"effects": {
						"splash": 105.0,
						"splash_damage": 7
					}
				}
			]
		},
		"technique": {
			"label": "Sustaining Note · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltering Note",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Nurturing Note",
					"effects": {
						"ally_guard": 3,
						"six_note_heal": 3
					}
				},
				{
					"name": "Inviting Note",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 4,
						"six_note_hits": 4
					}
				},
				{
					"name": "Unending Kindness",
					"effects": {
						"harmony_guard": 3,
						"six_note_hits": 5
					}
				}
			]
		}
	},
	"resonance_bell": {
		"power": {
			"label": "Resonance Bell · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Resonance",
					"effects": {
						"guard_break": 4
					}
				},
				{
					"name": "Interrupting Resonance",
					"effects": {
						"windup_bonus": 7
					}
				},
				{
					"name": "Marked Resonance",
					"effects": {
						"mark_bonus": 5,
						"mark_beats": 4
					}
				},
				{
					"name": "Resonant Cathedral",
					"effects": {
						"splash": 125.0,
						"splash_damage": 9
					}
				}
			]
		},
		"technique": {
			"label": "Resonance Bell · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Harmonic Resonance",
					"effects": {
						"harmony_guard": 2,
						"six_resonance_cap": 11
					}
				},
				{
					"name": "Escorting Resonance",
					"effects": {
						"ally_guard": 4
					}
				},
				{
					"name": "Inscribed Resonance",
					"effects": {
						"rune_heavy_bonus": 5,
						"six_resonance_beats": 10
					}
				},
				{
					"name": "Sheltering Cathedral",
					"effects": {
						"sweep_push_radius": 125.0,
						"sweep_push_force": 280.0,
						"guard": 5
					}
				}
			]
		}
	},
	"marching_anthem": {
		"power": {
			"label": "Marching Anthem · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Anthem",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Interrupting Anthem",
					"effects": {
						"windup_bonus": 7
					}
				},
				{
					"name": "Twilight Anthem",
					"effects": {
						"low_hp_bonus": 6
					}
				},
				{
					"name": "Anthem of the Horizon",
					"effects": {
						"splash": 115.0,
						"splash_damage": 8
					}
				}
			]
		},
		"technique": {
			"label": "Marching Anthem · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltering Anthem",
					"effects": {
						"guard": 3,
						"support": "party"
					}
				},
				{
					"name": "Inviting Anthem",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorting Anthem",
					"effects": {
						"ally_guard": 4,
						"six_anthem_hits": 3
					}
				},
				{
					"name": "Anthem Without Walls",
					"effects": {
						"harmony_guard": 3,
						"six_anthem_reach": 105.0
					}
				}
			]
		}
	},
	"renewal_dart": {
		"power": {
			"label": "Renewal Dart · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Renewal",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Twilight Renewal",
					"effects": {
						"low_hp_bonus": 6
					}
				},
				{
					"name": "Interrupting Renewal",
					"effects": {
						"windup_bonus": 7
					}
				},
				{
					"name": "Renewal in Full Bloom",
					"effects": {
						"splash": 110.0,
						"splash_damage": 7,
						"six_renewal_overheal_cap": 10
					}
				}
			]
		},
		"technique": {
			"label": "Renewal Dart · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Renewal",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Marked Renewal",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorted Renewal",
					"effects": {
						"ally_guard": 4
					}
				},
				{
					"name": "Renewal Inscription",
					"effects": {
						"rune_quick_bonus": 3,
						"rune_quick_hits": 2,
						"six_renewal_heal": 10
					}
				}
			]
		}
	},
	"vital_siphon": {
		"power": {
			"label": "Vital Siphon · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Siphon",
					"effects": {
						"guard_break": 4
					}
				},
				{
					"name": "Twilight Siphon",
					"effects": {
						"low_hp_bonus": 6
					}
				},
				{
					"name": "Interrupting Siphon",
					"effects": {
						"windup_bonus": 7
					}
				},
				{
					"name": "Heart of the Harvest",
					"effects": {
						"splash": 115.0,
						"splash_damage": 8
					}
				}
			]
		},
		"technique": {
			"label": "Vital Siphon · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Siphon",
					"effects": {
						"guard": 4
					}
				},
				{
					"name": "Marked Siphon",
					"effects": {
						"mark_bonus": 5,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorted Siphon",
					"effects": {
						"ally_guard": 4,
						"six_siphon_ratio": 0.45,
						"six_siphon_cap": 10
					}
				},
				{
					"name": "Harvest Inscription",
					"effects": {
						"rune_heavy_bonus": 6,
						"six_siphon_cap": 12
					}
				}
			]
		}
	},
	"prism_tonic": {
		"power": {
			"label": "Prism Tonic · Force",
			"gains": {
				"six_triage_budget": 1
			},
			"stages": [
				{
					"name": "Resonant Tonic",
					"effects": {
						"six_resonance_cap": 4,
						"six_resonance_beats": 6
					}
				},
				{
					"name": "Sparking Tonic",
					"effects": {
						"six_sigil_damage": 3,
						"six_sigil_hits": 2,
						"six_sigil_radius": 140.0,
						"six_sigil_beats": 8
					}
				},
				{
					"name": "Far-Reaching Tonic",
					"effects": {
						"six_anthem_reach": 40.0,
						"six_anthem_hits": 2,
						"six_anthem_beats": 6
					}
				},
				{
					"name": "Tonic of Many Lights",
					"effects": {
						"six_note_heal": 2,
						"six_note_hits": 2,
						"six_note_beats": 8
					}
				}
			]
		},
		"technique": {
			"label": "Prism Tonic · Art",
			"gains": {
				"six_triage_budget": 2
			},
			"stages": [
				{
					"name": "Sheltering Tonic",
					"effects": {
						"guard": 3,
						"support": "party"
					}
				},
				{
					"name": "Escorting Tonic",
					"effects": {
						"ally_guard": 3,
						"six_triage_budget": 14
					}
				},
				{
					"name": "Harmonic Tonic",
					"effects": {
						"six_resonance_cap": 6,
						"six_resonance_beats": 8
					}
				},
				{
					"name": "Tonic of Open Horizons",
					"effects": {
						"six_anthem_reach": 60.0,
						"six_anthem_hits": 2,
						"six_anthem_beats": 8
					}
				}
			]
		}
	},
	"bloom_flask": {
		"power": {
			"label": "Bloom Flask · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Bloom",
					"effects": {
						"guard_break": 4
					}
				},
				{
					"name": "Twilight Bloom",
					"effects": {
						"low_hp_bonus": 7
					}
				},
				{
					"name": "Splintering Bloom",
					"effects": {
						"splash_guard_break": 3
					}
				},
				{
					"name": "Bloom of the First Light",
					"effects": {
						"windup_bonus": 8,
						"splash_damage": 14
					}
				}
			]
		},
		"technique": {
			"label": "Bloom Flask · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Bloom",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Marked Bloom",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorted Bloom",
					"effects": {
						"ally_guard": 4,
						"six_bloom_radius": 195.0
					}
				},
				{
					"name": "Bloom of Fellowship",
					"effects": {
						"harmony_guard": 3,
						"six_bloom_heal": 4
					}
				}
			]
		}
	},
	"runic_repeater": {
		"power": {
			"label": "Runic Repeater · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Repeater",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Twilight Repeater",
					"effects": {
						"low_hp_bonus": 6
					}
				},
				{
					"name": "Interrupting Repeater",
					"effects": {
						"windup_bonus": 7,
						"six_repeat_ratio": 0.55,
						"six_repeat_cap": 13
					}
				},
				{
					"name": "Repeater of the Ancients",
					"effects": {
						"splash": 110.0,
						"splash_damage": 8
					}
				}
			]
		},
		"technique": {
			"label": "Runic Repeater · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Repeater",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Marked Repeater",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorted Repeater",
					"effects": {
						"ally_guard": 4
					}
				},
				{
					"name": "Repeater Inscription",
					"effects": {
						"rune_heavy_bonus": 6,
						"six_repeat_beats": 16
					}
				}
			]
		}
	},
	"orbiting_sigil": {
		"power": {
			"label": "Orbiting Sigil · Force",
			"gains": {
				"damage": 2
			},
			"stages": [
				{
					"name": "Iron Sigil",
					"effects": {
						"guard_break": 3
					}
				},
				{
					"name": "Interrupting Sigil",
					"effects": {
						"windup_bonus": 6
					}
				},
				{
					"name": "Twilight Sigil",
					"effects": {
						"low_hp_bonus": 6
					}
				},
				{
					"name": "Sigil Constellation",
					"effects": {
						"splash": 115.0,
						"splash_damage": 8
					}
				}
			]
		},
		"technique": {
			"label": "Orbiting Sigil · Art",
			"gains": {
				"damage": 1,
				"range": 10.0
			},
			"stages": [
				{
					"name": "Sheltered Sigil",
					"effects": {
						"guard": 3
					}
				},
				{
					"name": "Marked Sigil",
					"effects": {
						"mark_bonus": 4,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorted Sigil",
					"effects": {
						"ally_guard": 4,
						"six_sigil_hits": 4
					}
				},
				{
					"name": "Harmonic Constellation",
					"effects": {
						"harmony_guard": 3,
						"six_sigil_radius": 210.0
					}
				}
			]
		}
	},
	"keystone_blow": {
		"power": {
			"label": "Keystone Blow · Force",
			"gains": {
				"damage": 3
			},
			"stages": [
				{
					"name": "Iron Keystone",
					"effects": {
						"guard_break": 6
					}
				},
				{
					"name": "Interrupting Keystone",
					"effects": {
						"windup_bonus": 9
					}
				},
				{
					"name": "Twilight Keystone",
					"effects": {
						"low_hp_bonus": 10
					}
				},
				{
					"name": "Keystone of the World",
					"effects": {
						"splash": 140.0,
						"splash_damage": 11
					}
				}
			]
		},
		"technique": {
			"label": "Keystone Blow · Art",
			"gains": {
				"damage": 1,
				"range": 12.0
			},
			"stages": [
				{
					"name": "Sheltered Keystone",
					"effects": {
						"guard": 5
					}
				},
				{
					"name": "Marked Keystone",
					"effects": {
						"mark_bonus": 6,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorted Keystone",
					"effects": {
						"ally_guard": 6
					}
				},
				{
					"name": "Keystone Inscription",
					"effects": {
						"rune_quick_bonus": 5,
						"rune_quick_hits": 3
					}
				}
			]
		}
	},
	"lattice_bolt": {
		"power": {
			"label": "Lattice Bolt · Force",
			"gains": {
				"damage": 1
			},
			"stages": [
				{
					"name": "Iron Lattice",
					"effects": {
						"guard_break": 2
					}
				},
				{
					"name": "Twilight Lattice",
					"effects": {
						"low_hp_bonus": 4
					}
				},
				{
					"name": "Interrupting Lattice",
					"effects": {
						"windup_bonus": 5
					}
				},
				{
					"name": "Lattice of Falling Stars",
					"effects": {
						"splash": 85.0,
						"splash_damage": 4
					}
				}
			]
		},
		"technique": {
			"label": "Lattice Bolt · Art",
			"gains": {
				"damage": 1,
				"range": 8.0
			},
			"stages": [
				{
					"name": "Sheltered Lattice",
					"effects": {
						"guard": 2
					}
				},
				{
					"name": "Marked Lattice",
					"effects": {
						"mark_bonus": 3,
						"mark_beats": 4
					}
				},
				{
					"name": "Escorted Lattice",
					"effects": {
						"ally_guard": 3,
						"six_lattice_min_width": 2
					}
				},
				{
					"name": "Lattice Inscription",
					"effects": {
						"rune_heavy_bonus": 5,
						"six_lattice_radius": 150.0,
						"six_lattice_damage": 12
					}
				}
			]
		}
	}
}


static func description_lines(tile: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	if tile.has("six_line_damage"):
		lines.append("Cleave a %d-unit line: other foes within %d units take %d fixed damage." % [int(tile.six_line_reach), int(tile.six_line_radius), tile.six_line_damage])
	if tile.has("six_displaced_bonus_per_step"):
		lines.append("Add %d damage per %d units the target was actually pushed or pulled in the last %d beats (max %d extra)." % [tile.six_displaced_bonus_per_step, int(tile.six_displaced_step), tile.six_displaced_beats, tile.six_displaced_cap])
	if tile.has("six_fracture_bank_cap"):
		lines.append("Bank enemy Guard broken by this cast, up to %d, as damage on your next primary hit within 12 beats." % tile.six_fracture_bank_cap)
	if tile.has("six_shunt_distance"):
		lines.append("Slide the target up to %d units away; walls, bodies and resistance limit travel." % int(tile.six_shunt_distance))
	if tile.has("six_orbit_distance"):
		lines.append("Slide the target up to %d units sideways; walls, bodies and resistance limit travel." % int(tile.six_orbit_distance))
	if tile.has("six_path_damage"):
		lines.append("Other foes within %d units of the target's actual travel path take %d fixed damage." % [int(tile.six_path_radius), tile.six_path_damage])
	if tile.has("six_edge_bonus"):
		lines.append("Add %d damage against foes within %d units of an arena edge." % [tile.six_edge_bonus, int(tile.six_edge_distance)])
	if tile.has("six_link_ratio"):
		lines.append("Link the target to its nearest other foe within %d units for %d beats. Their next %d primary hits share %d%% of actual HP damage, up to %d/hit. Shared hits cannot chain or crit." % [int(tile.six_link_radius), tile.six_link_beats, tile.six_link_charges, roundi(float(tile.six_link_ratio) * 100.0), tile.six_link_cap])
	if tile.has("six_exchange_radius"):
		lines.append("Swap the target with another foe within %d units if both landings are clear. Resistance reduces movement." % int(tile.six_exchange_radius))
	elif tile.has("six_tether_reach"):
		lines.append("Tether the target to its nearest other foe within %d units." % int(tile.six_tether_reach))
	if tile.has("six_tether_damage"):
		lines.append("Other foes within %d units of the tether take %d fixed damage." % [int(tile.six_tether_radius), tile.six_tether_damage])
	if tile.get("six_return", false):
		lines.append("After striking, return to your starting position if clear.")
	if tile.has("six_skip_distance"):
		lines.append("After firing, blink up to %d units away if clear. Each %d units traveled adds %d to your next primary hit within %d beats (max %d extra damage)." % [int(tile.six_skip_distance), int(tile.six_skip_step), tile.six_skip_bonus_per_step, tile.six_skip_beats, tile.six_skip_cap])
	if tile.has("six_crossing_bonus"):
		lines.append("Add %d damage if you strike from the opposite side of this enemy to your previous primary hit." % tile.six_crossing_bonus)
	if tile.has("six_procession_targets"):
		lines.append("After striking, blink to up to %d other foes within %d units for %d fixed damage each. No repeat targets; stop without a clear landing." % [tile.six_procession_targets, int(tile.six_procession_range), tile.six_procession_damage])
	if tile.has("six_crescendo_per_hero"):
		lines.append("Add %d damage per different hero with an earlier primary hit in the last %d beats, including you (max %d extra)." % [tile.six_crescendo_per_hero, tile.six_crescendo_beats, int(tile.six_crescendo_cap) * int(tile.six_crescendo_per_hero)])
	if tile.has("six_note_heal"):
		lines.append("The lowest-HP living hero gains %d notes for %d beats. Their primary hits spend one to heal the hero missing most HP by %d." % [tile.six_note_hits, tile.six_note_beats, tile.six_note_heal])
	if tile.has("six_resonance_cap"):
		lines.append("For %d beats, each hero banks Guard damage absorbed (max %d) for their next primary hit. Guard remains." % [tile.six_resonance_beats, tile.six_resonance_cap])
	if tile.has("six_anthem_reach"):
		lines.append("Heroes gain %d extra reach for %d primary hits within %d beats. Refreshes keep stronger reach and remaining charges." % [int(tile.six_anthem_reach), tile.six_anthem_hits, tile.six_anthem_beats])
	if tile.has("six_renewal_heal"):
		lines.append("Before each successful shot, heal the hero missing most HP by up to %d. Unused healing adds up to %d opening damage." % [tile.six_renewal_heal, tile.six_renewal_overheal_cap])
	if tile.has("six_siphon_ratio"):
		lines.append("Heal the hero missing most HP for %d%% of the opening hit's actual HP damage (max %d HP). Blocked damage cannot heal." % [roundi(float(tile.six_siphon_ratio) * 100.0), tile.six_siphon_cap])
	if tile.has("six_triage_budget"):
		lines.append("Each activation, share a %d HP budget among injured heroes, most missing HP first. Gain unused healing as Guard, up to %d." % [tile.six_triage_budget, tile.six_triage_overflow_guard])
	if tile.has("six_bloom_heal"):
		lines.append("Heroes within %d units of impact heal %d HP + %d per foe actually damaged by this cast (max %d HP each)." % [int(tile.six_bloom_radius), tile.six_bloom_heal, tile.six_bloom_per_foe, int(tile.six_bloom_heal) + int(tile.six_bloom_per_foe) * int(tile.six_bloom_cap)])
	if tile.has("six_repeat_ratio"):
		lines.append("Echo %d%% of your latest earlier non-Repeater primary hit's actual HP damage within %d beats (max %d fixed damage). Secondary hits cannot feed the echo." % [roundi(float(tile.six_repeat_ratio) * 100.0), tile.six_repeat_beats, tile.six_repeat_cap])
	if tile.has("six_sigil_damage"):
		lines.append("Prime %d sigils for %d beats. Primary hits fire one at the nearest other foe within %d units of you for %d fixed damage. Charges wait for a target." % [tile.six_sigil_hits, tile.six_sigil_beats, int(tile.six_sigil_radius), tile.six_sigil_damage])
	if tile.has("six_width_bonus"):
		lines.append("Add %d damage per different tile width already completed this loop (max %d extra). Excludes this tile." % [tile.six_width_bonus, int(tile.six_width_bonus) * int(tile.six_width_cap)])
	if tile.has("six_lattice_damage"):
		lines.append("Inscribe for %d beats. The next primary hit from a tile at least %d units wide blasts other foes within %d units for %d fixed damage. One charge; excludes the inscribing hit." % [tile.six_lattice_beats, tile.six_lattice_min_width, int(tile.six_lattice_radius), tile.six_lattice_damage])
	return lines
