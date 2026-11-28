extends RefCounted

const TARGETS := ["nearest", "farthest", "lowest_hp", "highest_hp"]
const BY_CLASS := {
	"lancer": ["running_lance", "vaulting_spear", "turning_spear", "banner_pierce"],
	"duelist": ["measured_cut", "pursuit_point", "dueling_flourish", "victors_feint"],
}

const SPECS := {
	"running_lance": {
		"label": "Running Lance", "width": 1, "range": 270.0, "damage": 5, "rarity": "common",
		"charge": true, "lance_travel_bonus": 5, "targets": TARGETS, "icon": "battle",
		"description": "Rush and strike. Walking 80 units adds up to 5 damage to this hit, then resets your accumulated distance bonus.",
	},
	"vaulting_spear": {
		"label": "Vaulting Spear", "width": 3, "range": 390.0, "damage": 17, "rarity": "common",
		"charge": true, "flank_charge": true, "retreat": 75.0, "dash_followup_damage": 6, "dash_followup_beats": 3,
		"targets": TARGETS, "icon": "battle",
		"description": "Curve around the target when there is room, or rush directly, then backstep up to 75 units. If you dashed or backstepped in the previous 3 beats, land a second hit for 6 damage.",
	},
	"turning_spear": {
		"label": "Turning Spear", "width": 2, "range": 225.0, "damage": 13, "rarity": "common",
		"push": 440.0, "lance_return_bonus": 7, "lance_return_beats": 4, "targets": TARGETS, "icon": "push",
		"description": "Push the target away. If it moves, your next charging hit within 4 beats deals 7 extra damage.",
	},
	"banner_pierce": {
		"label": "Banner Pierce", "width": 4, "range": 455.0, "damage": 22, "rarity": "common",
		"charge": true, "charge_path_damage": 6, "charge_path_radius": 40.0, "guard": 4, "support": "party",
		"targets": TARGETS, "icon": "guard",
		"description": "Rush and strike. Deal 6 damage to other enemies within 40 units of your path. Give each living hero 4 Guard on hit.",
	},
	"measured_cut": {
		"label": "Measured Cut", "width": 1, "range": 145.0, "damage": 5, "rarity": "common",
		"repeat_target_damage": 5, "targets": TARGETS, "icon": "battle",
		"description": "Deal 5 extra damage if the last attack you landed hit the same enemy.",
	},
	"pursuit_point": {
		"label": "Pursuit Point", "width": 2, "range": 345.0, "damage": 12, "rarity": "common",
		"charge": true, "flank_charge": true, "guard_break": 3, "low_hp_bonus": 5,
		"targets": TARGETS, "icon": "battle",
		"description": "Curve around the target when there is room, or rush directly. Strip up to 3 Guard before the hit. Deal 5 extra damage below half HP.",
	},
	"dueling_flourish": {
		"label": "Dueling Flourish", "width": 3, "range": 175.0, "damage": 16, "rarity": "common",
		"repeat_target_damage": 6, "splash": 95.0, "splash_damage": 7, "targets": TARGETS, "icon": "area",
		"description": "Deal 6 extra damage if your last landed attack hit this enemy. The surrounding blade sweep deals 7 damage to other enemies within 95 units.",
	},
	"victors_feint": {
		"label": "Victor's Feint", "width": 2, "range": 170.0, "damage": 11, "rarity": "common",
		"low_hp_bonus": 6, "duel_kill_bonus": 8, "retreat": 65.0, "targets": TARGETS, "icon": "battle",
		"description": "Deal 6 extra damage below half HP, then backstep up to 65 units. On kill, your next hit on another enemy within 12 beats deals 8 extra damage.",
	},
}

const PATHS := {
	"running_lance": {
		"power": {"label": "Driving Point", "gains": {"damage": 2, "lance_travel_bonus": 1}, "stages": [
			{"name": "Rivet Point", "effects": {"guard_break": 3}},
			{"name": "First Impact", "effects": {"windup_bonus": 5}},
			{"name": "Driving Lance", "effects": {"push": 370.0}},
			{"name": "Thunder Stitch", "effects": {"charge_path_damage": 7, "charge_path_radius": 40.0}},
		]},
		"technique": {"label": "Moving Point", "gains": {"damage": 1, "range": 12.0}, "stages": [
			{"name": "Skipping Point", "effects": {"retreat": 45.0}},
			{"name": "Armored Stride", "effects": {"guard": 4}},
			{"name": "Pennant Point", "effects": {"mark_bonus": 5, "mark_beats": 3}},
			{"name": "Dancing Lance", "effects": {"flank_charge": true}},
		]},
	},
	"vaulting_spear": {
		"power": {"label": "Overhead Point", "gains": {"damage": 2, "dash_followup_damage": 1}, "stages": [
			{"name": "Split the Plate", "effects": {"guard_break": 4}},
			{"name": "Falling Spear", "effects": {"low_hp_bonus": 7}},
			{"name": "Vaulting Arc", "effects": {"splash": 95.0, "splash_damage": 6}},
			{"name": "Victorious Vault", "effects": {"duel_kill_bonus": 9}},
		]},
		"technique": {"label": "Returning Vault", "gains": {"damage": 1, "range": 14.0}, "stages": [
			{"name": "Ready the Return", "effects": {"lance_return_bonus": 6, "lance_return_beats": 4}},
			{"name": "Escorting Vault", "effects": {"ally_guard": 4}},
			{"name": "Banner Vault", "effects": {"mark_bonus": 5, "mark_beats": 4}},
			{"name": "Crossing Comet", "effects": {"charge_carry": true}},
		]},
	},
	"turning_spear": {
		"power": {"label": "Force the Opening", "gains": {"damage": 2, "push": 30.0}, "stages": [
			{"name": "Sundered Turn", "effects": {"guard_break": 4}},
			{"name": "Interrupting Point", "effects": {"windup_bonus": 6}},
			{"name": "Broken Formation", "effects": {"displaced_bonus": 7}},
			{"name": "Ricochet Spear", "effects": {"collision_bonus": 7}},
		]},
		"technique": {"label": "Rally the Turn", "gains": {"damage": 1, "lance_return_bonus": 2}, "stages": [
			{"name": "Braced Turn", "effects": {"guard": 4}},
			{"name": "Escorting Point", "effects": {"ally_guard": 4}},
			{"name": "Open Standard", "effects": {"mark_bonus": 5, "mark_beats": 4}},
			{"name": "Turning Standard", "effects": {"sweep_push_radius": 110.0, "sweep_push_force": 360.0}},
		]},
	},
	"banner_pierce": {
		"power": {"label": "Breach the Line", "gains": {"damage": 3, "charge_path_damage": 1}, "stages": [
			{"name": "Piercing Banner", "effects": {"guard_break": 4}},
			{"name": "First Standard", "effects": {"windup_bonus": 5}},
			{"name": "Fallen Standard", "effects": {"low_hp_bonus": 7}},
			{"name": "Dawn Vanguard", "effects": {"push": 430.0}},
		]},
		"technique": {"label": "Carry the Banner", "gains": {"damage": 1, "guard": 1}, "stages": [
			{"name": "Escort Standard", "effects": {"ally_guard": 4}},
			{"name": "Marching Standard", "effects": {"harmony_guard": 3}},
			{"name": "Sheltering Standard", "effects": {"bastion_block_threshold": 5, "bastion_party_guard": 4, "bastion_beats": 4}},
			{"name": "Unfurl the Dawn", "effects": {"mark_bonus": 5, "mark_beats": 4}},
		]},
	},
	"measured_cut": {
		"power": {"label": "Patient Blade", "gains": {"damage": 1, "repeat_target_damage": 1}, "stages": [
			{"name": "Seam Finder", "effects": {"guard_break": 2}},
			{"name": "Opening Cut", "effects": {"windup_bonus": 4}},
			{"name": "Measured Finish", "effects": {"low_hp_bonus": 6}},
			{"name": "Master's Measure", "effects": {"duel_kill_bonus": 8}},
		]},
		"technique": {"label": "Footwork", "gains": {"damage": 1}, "stages": [
			{"name": "Guarded Measure", "effects": {"guard": 2}},
			{"name": "Withdrawn Edge", "effects": {"retreat": 40.0}},
			{"name": "Returning Edge", "effects": {"dash_followup_damage": 5, "dash_followup_beats": 3}},
			{"name": "Waltzing Edge", "effects": {"charge": true, "flank_charge": true, "range": 335.0}},
		]},
	},
	"pursuit_point": {
		"power": {"label": "Press the Duel", "gains": {"damage": 2, "guard_break": 1}, "stages": [
			{"name": "Relentless Point", "effects": {"repeat_target_damage": 5}},
			{"name": "Swift Reprisal", "effects": {"windup_bonus": 6}},
			{"name": "Driving Reprisal", "effects": {"push": 340.0}},
			{"name": "Broken Challenge", "effects": {"collision_bonus": 6}},
		]},
		"technique": {"label": "Pursuer's Steps", "gains": {"damage": 1, "range": 12.0}, "stages": [
			{"name": "Covered Pursuit", "effects": {"guard": 3}},
			{"name": "Turning Pursuit", "effects": {"retreat": 65.0}},
			{"name": "Pursuer's Return", "effects": {"lance_return_bonus": 6, "lance_return_beats": 4}},
			{"name": "Cross the Challenge", "effects": {"charge_carry": true}},
		]},
	},
	"dueling_flourish": {
		"power": {"label": "Blade Crescendo", "gains": {"damage": 2, "splash_damage": 1}, "stages": [
			{"name": "Severing Flourish", "effects": {"guard_break": 4}},
			{"name": "Answering Flourish", "effects": {"windup_bonus": 6}},
			{"name": "Final Flourish", "effects": {"low_hp_bonus": 7}},
			{"name": "Victor's Crescendo", "effects": {"duel_kill_bonus": 10}},
		]},
		"technique": {"label": "Courtly Footwork", "gains": {"damage": 1, "repeat_target_damage": 1}, "stages": [
			{"name": "Courtly Cover", "effects": {"ally_guard": 3}},
			{"name": "Pointed Invitation", "effects": {"mark_bonus": 5, "mark_beats": 4}},
			{"name": "Receding Flourish", "effects": {"retreat": 72.0}},
			{"name": "Mirror Flourish", "effects": {"blink_on_hit_retreat": 85.0, "blink_echo_damage": 6}},
		]},
	},
	"victors_feint": {
		"power": {"label": "Carried Victory", "gains": {"damage": 2, "duel_kill_bonus": 2}, "stages": [
			{"name": "Piercing Feint", "effects": {"guard_break": 3}},
			{"name": "Insistent Feint", "effects": {"repeat_target_damage": 5}},
			{"name": "Sudden Finish", "effects": {"windup_bonus": 5}},
			{"name": "Victor's Circle", "effects": {"splash": 100.0, "splash_damage": 7}},
		]},
		"technique": {"label": "Victor's Dance", "gains": {"damage": 1, "retreat": 8.0}, "stages": [
			{"name": "Guarded Feint", "effects": {"guard": 3}},
			{"name": "Returning Feint", "effects": {"dash_followup_damage": 6, "dash_followup_beats": 3}},
			{"name": "Chasing Feint", "effects": {"charge": true, "flank_charge": true, "range": 350.0}},
			{"name": "Mirrored Victory", "effects": {"blink_on_hit_retreat": 80.0, "blink_echo_damage": 5}},
		]},
	},
}
