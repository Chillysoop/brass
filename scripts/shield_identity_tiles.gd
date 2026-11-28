extends RefCounted

const ENEMY_TARGETS := ["nearest", "farthest", "lowest_hp", "highest_hp"]
const BY_CLASS := {
	"warden": ["rivet_rebuke", "shieldwheel", "gatecrash", "oathstrike"],
	"bulwark": ["shelter_blow", "bastion_pulse", "guardian_hook", "citadel_step"],
}

const SPECS := {
	"rivet_rebuke": {
		"label": "Rivet Rebuke", "short_label": "Rebuke", "width": 1, "range": 150.0, "damage": 5, "rarity": "common",
		"guard": 2, "recent_block_damage": 4, "recent_block_beats": 2, "shield_strike": true,
		"targets": ENEMY_TARGETS, "icon": "guard",
		"description": "Gain 2 Guard on hit. Deal 4 extra damage if your Guard absorbed an enemy hit in the last 2 beats.",
	},
	"shieldwheel": {
		"label": "Shieldwheel", "width": 3, "range": 185.0, "damage": 17, "rarity": "common",
		"recent_block_damage": 5, "recent_block_beats": 3, "block_wave_damage": 6, "block_wave_radius": 125.0,
		"shield_strike": true, "targets": ENEMY_TARGETS, "icon": "guard",
		"description": "If your Guard absorbed an enemy hit within 3 beats, deal 5 extra damage to the target and send a shield wave for 6 damage to other enemies within 125 units.",
	},
	"gatecrash": {
		"label": "Gatecrash", "width": 4, "range": 440.0, "damage": 24, "rarity": "common",
		"charge": true, "push": 640.0, "collision_bonus": 7, "shield_strike": true,
		"targets": ENEMY_TARGETS, "icon": "push",
		"description": "Rush and knock the target back. If it collides with another enemy, both take 7 extra collision damage.",
	},
	"oathstrike": {
		"label": "Oathstrike", "width": 2, "range": 165.0, "damage": 12, "rarity": "common",
		"guard_break": 5, "mark_bonus": 5, "mark_beats": 3, "shield_strike": true,
		"targets": ENEMY_TARGETS, "icon": "guard",
		"description": "Strip up to 5 Guard before striking. Mark the target: the next hit within 3 beats deals 5 extra damage.",
	},
	"shelter_blow": {
		"label": "Shelter Blow", "width": 2, "range": 175.0, "damage": 11, "rarity": "common",
		"ally_guard": 5, "targets": ENEMY_TARGETS, "icon": "guard",
		"description": "On hit, give 5 Guard to the living ally with the lowest HP. Gain it yourself when no ally is alive.",
	},
	"bastion_pulse": {
		"label": "Bastion Pulse", "width": 3, "range": 0.0, "damage": 0, "rarity": "common",
		"guard": 7, "support": "party", "bastion_block_threshold": 5, "bastion_party_guard": 4, "bastion_beats": 4,
		"targets": ["self"], "icon": "guard",
		"description": "Give every living hero 7 Guard. For 4 beats, the next time your Guard absorbs at least 5 damage from one attack, give every living hero 4 more Guard.",
	},
	"guardian_hook": {
		"label": "Guardian Hook", "width": 3, "range": 340.0, "damage": 15, "rarity": "common",
		"pull": 560.0, "ally_guard": 4, "targets": ENEMY_TARGETS, "icon": "pull",
		"description": "Strike and pull the target toward you. Give 4 Guard to the living ally with the lowest HP, or yourself when alone.",
	},
	"citadel_step": {
		"label": "Citadel Step", "width": 4, "range": 430.0, "damage": 19, "rarity": "common",
		"charge": true, "guard": 5, "support": "party", "intercept_guard": 5, "intercept_beats": 4,
		"targets": ENEMY_TARGETS, "icon": "guard",
		"description": "Rush and strike, giving every living hero 5 Guard. Gain 5 more Guard before your next intercept within 4 beats.",
	},
}

# These are two shared choices at every rarity, not a recursively branching tree.
# Each stage adds a combat rule; stat gains accompany that change.
const PATHS := {
	"rivet_rebuke": {
		"power": {
			"label": "Rivet Answer", "gains": {"damage": 1, "recent_block_damage": 1},
			"stages": [
				{"name": "Rivet Verdict", "effects": {"guard_break": 2}},
				{"name": "Quick Verdict", "effects": {"windup_bonus": 4}},
				{"name": "Ringing Rebuke", "effects": {"block_wave_damage": 5, "block_wave_radius": 100.0}},
				{"name": "Rivet Storm", "effects": {"sweep_push_radius": 100.0, "sweep_push_force": 300.0}},
			],
		},
		"technique": {
			"label": "Shield Rhythm", "gains": {"damage": 1},
			"stages": [
				{"name": "Companion Rivet", "effects": {"ally_guard": 3}},
				{"name": "Rivet Signal", "effects": {"mark_bonus": 3, "mark_beats": 3}},
				{"name": "Shield Cadence", "effects": {"harmony_guard": 2}},
				{"name": "Unbroken Rhythm", "effects": {"bastion_block_threshold": 4, "bastion_party_guard": 3, "bastion_beats": 4}},
			],
		},
	},
	"shieldwheel": {
		"power": {
			"label": "Iron Orbit", "gains": {"damage": 3, "block_wave_damage": 1},
			"stages": [
				{"name": "Notched Rim", "effects": {"guard_break": 3}},
				{"name": "Flying Sparks", "effects": {"splash": 90.0, "splash_damage": 5}},
				{"name": "Turning Wall", "effects": {"sweep_push_radius": 130.0, "sweep_push_force": 360.0}},
				{"name": "Crowned Orbit", "effects": {"mark_bonus": 7, "mark_beats": 4}},
			],
		},
		"technique": {
			"label": "Sheltering Orbit", "gains": {"damage": 1},
			"stages": [
				{"name": "Closed Circle", "effects": {"guard": 5}},
				{"name": "Shield Procession", "effects": {"support": "party"}},
				{"name": "Escort Circle", "effects": {"ally_guard": 4}},
				{"name": "Unbroken Circle", "effects": {"bastion_block_threshold": 6, "bastion_party_guard": 5, "bastion_beats": 5}},
			],
		},
	},
	"gatecrash": {
		"power": {
			"label": "Breach Engine", "gains": {"damage": 3, "collision_bonus": 2},
			"stages": [
				{"name": "Gatebreaker", "effects": {"guard_break": 5}},
				{"name": "Rushing Wedge", "effects": {"charge_path_damage": 6, "charge_path_radius": 35.0}},
				{"name": "Through the Gate", "effects": {"charge_carry": true}},
				{"name": "Falling Portcullis", "effects": {"collision_chain_push": 550.0, "collision_chain_hops": 2}},
			],
		},
		"technique": {
			"label": "Shield Advance", "gains": {"damage": 1},
			"stages": [
				{"name": "Armored Arrival", "effects": {"guard": 5}},
				{"name": "Escort Vanguard", "effects": {"ally_guard": 4}},
				{"name": "Opening the Way", "effects": {"sweep_push_radius": 110.0, "sweep_push_force": 400.0}},
				{"name": "Keepgate Oath", "effects": {"bastion_block_threshold": 6, "bastion_party_guard": 5, "bastion_beats": 4}},
			],
		},
	},
	"oathstrike": {
		"power": {
			"label": "Sworn Verdict", "gains": {"damage": 2, "guard_break": 1},
			"stages": [
				{"name": "Iron Promise", "effects": {"guard_bonus": 5}},
				{"name": "Broken Intent", "effects": {"windup_bonus": 5}},
				{"name": "Oathbound Reprisal", "effects": {"recent_block_damage": 7, "recent_block_beats": 3}},
				{"name": "Resounding Oath", "effects": {"block_wave_damage": 7, "block_wave_radius": 120.0}},
			],
		},
		"technique": {
			"label": "Company Oath", "gains": {"damage": 1, "mark_bonus": 1},
			"stages": [
				{"name": "Trusted Shield", "effects": {"ally_guard": 4}},
				{"name": "Oathkeeper", "effects": {"guard": 4, "support": "weakest"}},
				{"name": "Shield Concord", "effects": {"harmony_guard": 3}},
				{"name": "Oath of the Company", "effects": {"chorus_mark_bonus": 8, "chorus_mark_beats": 4}},
			],
		},
	},
	"shelter_blow": {
		"power": {
			"label": "Watchful Hammer", "gains": {"damage": 2},
			"stages": [
				{"name": "Covered Strike", "effects": {"guard_bonus": 6}},
				{"name": "Open the Threat", "effects": {"guard_break": 4}},
				{"name": "Make Safe", "effects": {"push": 380.0}},
				{"name": "Shelterfall", "effects": {"splash": 105.0, "splash_damage": 8}},
			],
		},
		"technique": {
			"label": "Bodyguard's Detail", "gains": {"damage": 1, "ally_guard": 1},
			"stages": [
				{"name": "Reassuring Blow", "effects": {"guard": 4, "support": "weakest"}},
				{"name": "Stand Between", "effects": {"intercept_guard": 5, "intercept_beats": 4}},
				{"name": "Shelter Chorus", "effects": {"harmony_guard": 3}},
				{"name": "Everyone Comes Home", "effects": {"bastion_block_threshold": 6, "bastion_party_guard": 5, "bastion_beats": 4}},
			],
		},
	},
	"bastion_pulse": {
		"power": {
			"label": "Citadel Heart", "gains": {"guard": 2},
			"stages": [
				{"name": "Heart of Brass", "effects": {"harmony_guard": 3}},
				{"name": "Sheltering Heart", "effects": {"ally_guard": 4}},
				{"name": "Mending Heart", "effects": {"heal": 4}},
				{"name": "Heart of the Host", "effects": {"heal_party_guard": 3}},
			],
		},
		"technique": {
			"label": "Mercy Beacon", "gains": {"guard": 1},
			"stages": [
				{"name": "Mercy Pulse", "effects": {"heal": 6, "party_heal": true}},
				{"name": "Overflow Beacon", "effects": {"heal_overflow_guard": 4}},
				{"name": "Beacon Chorus", "effects": {"harmony_guard": 3}},
				{"name": "Last Light Beacon", "effects": {"ally_guard": 5}},
			],
		},
	},
	"guardian_hook": {
		"power": {
			"label": "Threat Gatherer", "gains": {"damage": 2},
			"stages": [
				{"name": "Barbed Guardian", "effects": {"guard_break": 4}},
				{"name": "Bring Them Close", "effects": {"displaced_bonus": 5}},
				{"name": "Gather the Threat", "effects": {"cluster_pull_radius": 125.0, "cluster_pull_force": 350.0}},
				{"name": "Guardian's Reprisal", "effects": {"recent_block_damage": 6, "recent_block_beats": 3, "block_wave_damage": 6, "block_wave_radius": 110.0}},
			],
		},
		"technique": {
			"label": "Lifeline", "gains": {"damage": 1, "ally_guard": 1},
			"stages": [
				{"name": "Safety Hook", "effects": {"guard": 4, "support": "party"}},
				{"name": "Lifeline Anchor", "effects": {"intercept_guard": 6, "intercept_beats": 4}},
				{"name": "Rallying Line", "effects": {"chorus_guard": 4, "chorus_guard_beats": 4}},
				{"name": "Unbroken Lifeline", "effects": {"harmony_guard": 4}},
			],
		},
	},
	"citadel_step": {
		"power": {
			"label": "Moving Fortress", "gains": {"damage": 3},
			"stages": [
				{"name": "Clearing Advance", "effects": {"charge_path_damage": 6, "charge_path_radius": 35.0}},
				{"name": "Fortress Point", "effects": {"guard_bonus": 6}},
				{"name": "Part the Siege", "effects": {"push": 500.0}},
				{"name": "The Fortress Marches", "effects": {"charge_carry": true}},
			],
		},
		"technique": {
			"label": "Royal Escort", "gains": {"damage": 1, "guard": 1},
			"stages": [
				{"name": "Close Escort", "effects": {"ally_guard": 5}},
				{"name": "Marching Concord", "effects": {"harmony_guard": 3}},
				{"name": "Citadel Convoy", "effects": {"bastion_block_threshold": 6, "bastion_party_guard": 6, "bastion_beats": 5}},
				{"name": "Crownward March", "effects": {"chorus_guard": 6, "chorus_guard_beats": 4}},
			],
		},
	},
}
