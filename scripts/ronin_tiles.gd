extends RefCounted

const TARGETS := ["nearest", "farthest", "lowest_hp", "highest_hp"]
const ROOTS := ["reed_cut", "crossed_steel", "crescent_cut", "windstep_cut", "counterdraw", "still_moon", "petal_storm", "moonfall"]
const BY_CLASS := {"duelist": ROOTS}

const SPECS := {
	"reed_cut": {
		"label": "Reed Cut", "width": 1, "range": 155.0, "damage": 6, "rarity": "common",
		"guard_break": 2, "targets": TARGETS, "icon": "ronin-reed",
		"description": "Make a quick sword cut for 6 damage. Strip up to 2 Guard before the hit.",
	},
	"crossed_steel": {
		"label": "Crossed Steel", "short_label": "Crossed Steel", "width": 2, "range": 165.0, "damage": 8, "rarity": "common",
		"slash_hits": 2, "slash_damage": 8, "targets": TARGETS, "icon": "ronin-crossed",
		"description": "Slash twice for 8 damage each (16 total). Bonuses apply to the first cut. Stop if the target falls.",
	},
	"crescent_cut": {
		"label": "Crescent Cut", "width": 3, "range": 205.0, "damage": 18, "rarity": "common",
		"splash": 110.0, "splash_damage": 10, "targets": TARGETS, "icon": "ronin-crescent",
		"description": "Sweep your sword into the target for 18 damage. The crescent catches other enemies within 110 units for 10 damage.",
	},
	"windstep_cut": {
		"label": "Windstep Cut", "width": 3, "range": 420.0, "damage": 17, "rarity": "common",
		"charge": true, "charge_carry": true, "charge_path_damage": 7, "charge_path_radius": 45.0,
		"targets": TARGETS, "icon": "ronin-windstep",
		"description": "Rush and cut the target for 17 damage, then pass its shoulder if there is room. Deal 7 damage to other enemies within 45 units of your path.",
	},
	"counterdraw": {
		"label": "Counterdraw", "width": 2, "range": 175.0, "damage": 11, "rarity": "common",
		"guard": 4, "recent_block_damage": 6, "recent_block_beats": 3, "targets": TARGETS, "icon": "ronin-counter",
		"description": "Answer with an 11-damage sword cut and gain 4 Guard on hit. Deal 6 extra damage if your Guard absorbed an enemy hit within 3 beats.",
	},
	"still_moon": {
		"label": "Still Moon", "width": 4, "range": 230.0, "damage": 28, "rarity": "common",
		"guard_break": 8, "windup_bonus": 8, "targets": TARGETS, "icon": "ronin-moon",
		"description": "Prepare a decisive draw cut for 28 damage. Strip up to 8 Guard before striking. Deal 8 extra damage if the target is winding up an attack.",
	},
	"petal_storm": {
		"label": "Petal Storm", "width": 5, "range": 205.0, "damage": 9, "rarity": "common",
		"slash_hits": 4, "slash_damage": 9, "targets": TARGETS, "icon": "ronin-petals",
		"description": "Unleash four sword cuts for 9 damage each (36 total). Bonuses apply to the first cut. Stop if the target falls.",
	},
	"moonfall": {
		"label": "Moonfall", "width": 5, "range": 240.0, "damage": 34, "rarity": "common",
		"low_hp_bonus": 14, "splash": 120.0, "splash_damage": 12, "targets": TARGETS, "icon": "ronin-moonfall",
		"description": "Bring your blade down for 34 damage, plus 14 if the target is below half HP. Catch other enemies within 120 units for 12 damage.",
	},
}

# Each rarity adds a combat rule. The shared forge keeps both branches open
# at every step; a player's chosen form never creates another subtree.
const PATHS := {
	"reed_cut": {
		"power": {"label": "Severing Reed", "gains": {"damage": 1, "guard_break": 1}, "stages": [
			{"name": "Reed's Invitation", "effects": {"mark_bonus": 3, "mark_beats": 3}},
			{"name": "Catching the Reed", "effects": {"windup_bonus": 4}},
			{"name": "Autumn Reed", "effects": {"low_hp_bonus": 6}},
			{"name": "Reed Beyond Winter", "effects": {"duel_kill_bonus": 8}},
		]},
		"technique": {"label": "Swaying Reed", "gains": {"damage": 1, "range": 10.0}, "stages": [
			{"name": "Sheltered Reed", "effects": {"guard": 2}},
			{"name": "Reed in Retreat", "effects": {"retreat": 45.0}},
			{"name": "Reed Reprise", "effects": {"dash_followup_damage": 5, "dash_followup_beats": 3}},
			{"name": "Windborne Reed", "effects": {"charge": true, "flank_charge": true, "range": 335.0}},
		]},
	},
	"crossed_steel": {
		"power": {"label": "Crossing Blades", "gains": {"damage": 2, "slash_damage": 2}, "stages": [
			{"name": "Crossed Rivets", "effects": {"guard_break": 3}},
			{"name": "Crossed Intentions", "effects": {"windup_bonus": 5}},
			{"name": "Crossed at Dusk", "effects": {"low_hp_bonus": 7}},
			{"name": "Threefold Steel", "effects": {"slash_hits": 3}},
		]},
		"technique": {"label": "Crossing Footwork", "gains": {"damage": 1, "slash_damage": 1}, "stages": [
			{"name": "Sheltering Cross", "effects": {"guard": 3}},
			{"name": "Crossed Challenge", "effects": {"repeat_target_damage": 4}},
			{"name": "Crossed Promise", "effects": {"mark_bonus": 5, "mark_beats": 4}},
			{"name": "Crossing the Wind", "effects": {"charge": true, "flank_charge": true, "range": 350.0}},
		]},
	},
	"crescent_cut": {
		"power": {"label": "Rising Crescent", "gains": {"damage": 2, "splash_damage": 1}, "stages": [
			{"name": "Crescent Through Iron", "effects": {"guard_break": 4, "splash_guard_break": 2}},
			{"name": "Crescent Before Dawn", "effects": {"windup_bonus": 6, "splash_windup_bonus": 3}},
			{"name": "Crescent's Reckoning", "effects": {"low_hp_bonus": 9}},
			{"name": "Crescent Sundering", "effects": {"sweep_push_radius": 130.0, "sweep_push_force": 380.0}},
		]},
		"technique": {"label": "Sheltering Crescent", "gains": {"damage": 1, "splash": 8.0}, "stages": [
			{"name": "Crescent Ward", "effects": {"guard": 4}},
			{"name": "Crescent's Invitation", "effects": {"mark_bonus": 5, "mark_beats": 4}},
			{"name": "Crescent Withdrawal", "effects": {"retreat": 70.0}},
			{"name": "Crescent Beyond the Veil", "effects": {"blink_on_hit_retreat": 85.0, "blink_echo_damage": 6}},
		]},
	},
	"windstep_cut": {
		"power": {"label": "Severing Windstep", "gains": {"damage": 2, "charge_path_damage": 1}, "stages": [
			{"name": "Windstep Through Plate", "effects": {"guard_break": 4}},
			{"name": "Windstep at Sunrise", "effects": {"windup_bonus": 6}},
			{"name": "Windstep at Sunset", "effects": {"low_hp_bonus": 8}},
			{"name": "Windstep to Tomorrow", "effects": {"duel_kill_bonus": 10}},
		]},
		"technique": {"label": "Flowing Windstep", "gains": {"damage": 1, "range": 12.0}, "stages": [
			{"name": "Windstep Shelter", "effects": {"guard": 4}},
			{"name": "Windstep Accord", "effects": {"ally_guard": 4}},
			{"name": "Windstep Ribbon", "effects": {"mark_bonus": 5, "mark_beats": 4}},
			{"name": "Windstep Return", "effects": {"retreat": 80.0, "lance_return_bonus": 7, "lance_return_beats": 4}},
		]},
	},
	"counterdraw": {
		"power": {"label": "Decisive Counterdraw", "gains": {"damage": 1, "recent_block_damage": 1}, "stages": [
			{"name": "Counterdraw Through Iron", "effects": {"guard_break": 4}},
			{"name": "Counterdraw's Challenge", "effects": {"mark_bonus": 4, "mark_beats": 3}},
			{"name": "Counterdraw at Dusk", "effects": {"low_hp_bonus": 8}},
			{"name": "Counterdraw Refracted", "effects": {"slash_hits": 2, "slash_damage": 10}},
		]},
		"technique": {"label": "Sheltering Counterdraw", "gains": {"damage": 1, "guard": 1}, "stages": [
			{"name": "Counterdraw Escort", "effects": {"ally_guard": 3}},
			{"name": "Counterdraw Ring", "effects": {"block_wave_damage": 6, "block_wave_radius": 115.0}},
			{"name": "Counterdraw's Shelter", "effects": {"bastion_block_threshold": 5, "bastion_party_guard": 4, "bastion_beats": 4}},
			{"name": "Counterdraw in Motion", "effects": {"retreat": 65.0, "dash_followup_damage": 6, "dash_followup_beats": 3}},
		]},
	},
	"still_moon": {
		"power": {"label": "Severing Stillness", "gains": {"damage": 3, "guard_break": 1}, "stages": [
			{"name": "Still Moon's Measure", "effects": {"repeat_target_damage": 5}},
			{"name": "Still Moon at Dusk", "effects": {"low_hp_bonus": 10}},
			{"name": "Still Moon's Wake", "effects": {"splash": 110.0, "splash_damage": 9}},
			{"name": "Still Moon Unbroken", "effects": {"slash_hits": 2, "slash_damage": 12}},
		]},
		"technique": {"label": "Patient Moon", "gains": {"damage": 1, "range": 12.0}, "stages": [
			{"name": "Still Moon's Shelter", "effects": {"guard": 6}},
			{"name": "Still Moon's Promise", "effects": {"mark_bonus": 7, "mark_beats": 4}},
			{"name": "Still Moon Passing", "effects": {"charge": true, "flank_charge": true, "range": 410.0}},
			{"name": "Still Moon Returning", "effects": {"retreat": 80.0, "dash_followup_damage": 8, "dash_followup_beats": 4}},
		]},
	},
	"petal_storm": {
		"power": {"label": "Severing Petals", "gains": {"damage": 1, "slash_damage": 1}, "stages": [
			{"name": "Petals Through Plate", "effects": {"guard_break": 5}},
			{"name": "Petals at Dusk", "effects": {"low_hp_bonus": 9}},
			{"name": "Petals Beyond the Duel", "effects": {"duel_kill_bonus": 10}},
			{"name": "Fivefold Petal Storm", "effects": {"slash_hits": 5}},
		]},
		"technique": {"label": "Flowing Petals", "gains": {"damage": 1, "slash_damage": 1}, "stages": [
			{"name": "Petal Shelter", "effects": {"guard": 5}},
			{"name": "Petal Measure", "effects": {"repeat_target_damage": 5}},
			{"name": "Petal Wake", "effects": {"splash": 110.0, "splash_damage": 7}},
			{"name": "Petals Riding the Wind", "effects": {"charge": true, "charge_carry": true, "charge_path_damage": 6, "charge_path_radius": 40.0, "range": 435.0}},
		]},
	},
	"moonfall": {
		"power": {"label": "Severing Moonfall", "gains": {"damage": 3, "splash_damage": 1}, "stages": [
			{"name": "Moonfall Through Iron", "effects": {"guard_break": 6}},
			{"name": "Moonfall Before Dawn", "effects": {"windup_bonus": 8, "splash_windup_bonus": 4}},
			{"name": "Moonfall Carries On", "effects": {"duel_kill_bonus": 12}},
			{"name": "Moonfall's Last Crescent", "effects": {"sweep_push_radius": 145.0, "sweep_push_force": 430.0}},
		]},
		"technique": {"label": "Guided Moonfall", "gains": {"damage": 1, "splash": 8.0}, "stages": [
			{"name": "Moonfall Shelter", "effects": {"guard": 6}},
			{"name": "Moonfall's Promise", "effects": {"mark_bonus": 8, "mark_beats": 4}},
			{"name": "Moonfall Descending", "effects": {"charge": true, "range": 425.0}},
			{"name": "Moonfall's Crossing", "effects": {"charge_carry": true, "charge_path_damage": 9, "charge_path_radius": 50.0}},
		]},
	},
}
