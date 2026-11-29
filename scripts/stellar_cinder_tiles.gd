extends RefCounted

const TARGETS := ["nearest", "farthest", "lowest_hp", "highest_hp"]
const ROOTS := ["ricochet_round", "comet_fan", "slipstream_volley", "killshot", "cinder_dash", "ember_chain", "furnace_orb", "pyreheart"]
const BY_CLASS := {
	"starshot": ["ricochet_round", "comet_fan", "slipstream_volley", "killshot"],
	"cinder_mage": ["cinder_dash", "ember_chain", "furnace_orb", "pyreheart"],
}
const SPECS := {
	"ricochet_round": {"label": "Ricochet Round", "width": 2, "range": 550.0, "damage": 12, "rarity": "common", "ranged": true,
		"ricochet_targets": 1, "ricochet_damage": 8, "ricochet_radius": 210.0, "targets": TARGETS, "icon": "ricochet-round",
		"description": "Shoot for 12 damage, then bounce to the nearest other enemy within 210 units for 8 damage. Bounce hits cannot critically hit or repeat primary bonuses."},
	"comet_fan": {"label": "Comet Fan", "width": 3, "range": 540.0, "damage": 19, "rarity": "common", "ranged": true,
		"stellar_fan_targets": 2, "stellar_fan_damage": 9, "stellar_fan_radius": 190.0, "stellar_fan_dot": 0.25, "critical_echo_damage": 6,
		"targets": TARGETS, "icon": "comet-fan",
		"description": "Shoot for 19 damage and fan out to up to 2 other enemies ahead of you within 190 units of the target for 9 damage each. A critical opening hit fires a fixed 6-damage follow-up into the surviving target."},
	"slipstream_volley": {"label": "Slipstream Volley", "width": 3, "range": 520.0, "damage": 8, "rarity": "common", "ranged": true,
		"volley_hits": 3, "volley_damage": 6, "retreat": 95.0, "targets": TARGETS, "icon": "slipstream-volley",
		"description": "Fire 3 rounds: 8 damage first, then 6 per extra round (20 total), then dash away by up to 95 units. Only the opening round receives bonuses and can critically hit. Stop shooting if the target falls."},
	"killshot": {"label": "Killshot", "width": 5, "range": 680.0, "damage": 30, "rarity": "common", "ranged": true,
		"low_hp_bonus": 16, "critical_echo_damage": 10, "long_critical_bonus": 0.1, "targets": TARGETS, "icon": "killshot",
		"description": "Aim a 30-damage shot, plus 16 damage below half HP. Beyond 210 units, gain 10 percentage points of critical chance. A critical opening hit fires a fixed 10-damage follow-up into the surviving target."},
	"cinder_dash": {"label": "Cinder Dash", "width": 3, "range": 420.0, "damage": 16, "rarity": "common",
		"charge": true, "charge_carry": true, "charge_path_damage": 6, "charge_path_radius": 45.0,
		"ember_burn_damage": 2, "ember_burn_ticks": 3, "ember_burn_on_hit": true, "targets": TARGETS, "icon": "cinder-dash",
		"description": "Rush through the target for 16 damage and 6 damage to other enemies within 45 units of your path. Ignite the surviving target for 2 Burn damage per beat for 3 beats."},
	"ember_chain": {"label": "Ember Chain", "width": 2, "range": 470.0, "damage": 10, "rarity": "common", "ranged": true,
		"ember_chain_targets": 2, "ember_chain_damage": 6, "ember_chain_radius": 150.0, "ember_chain_burning_bonus_targets": 1,
		"ember_burn_damage": 2, "ember_burn_ticks": 2, "ember_burn_on_hit": true, "targets": TARGETS, "icon": "ember-chain",
		"description": "Hit for 10 damage, then jump a spark to up to 2 other enemies, each within 150 units of the last, for 6 damage each. Ignite survivors for 2 Burn damage per beat for 2 beats. Jump to one more enemy if the opening target was already burning. Burn is preserved."},
	"furnace_orb": {"label": "Furnace Orb", "width": 4, "range": 600.0, "damage": 24, "rarity": "common", "ranged": true,
		"splash": 130.0, "splash_damage": 10, "burning_bonus": 8, "ember_burn_damage": 2, "ember_burn_ticks": 3,
		"ember_burn_on_hit": true, "ember_burn_radius": 130.0, "targets": TARGETS, "icon": "furnace-orb",
		"description": "Launch an orb for 24 damage, plus 8 if the target is already burning. Explode for 10 damage to other enemies within 130 units, igniting survivors for 2 Burn damage per beat for 3 beats. Burn is preserved."},
	"pyreheart": {"label": "Pyreheart", "width": 5, "range": 500.0, "damage": 32, "rarity": "common", "ranged": true,
		"splash": 160.0, "splash_damage": 14, "pyre_bonus_per_burning": 4, "pyre_bonus_radius": 180.0, "pyre_bonus_cap": 3,
		"ember_burn_damage": 3, "ember_burn_ticks": 3, "ember_burn_on_hit": true, "ember_burn_radius": 160.0,
		"targets": TARGETS, "icon": "pyreheart",
		"description": "Condense a 32-damage blast. Each already burning enemy within 180 units of the target adds 4 damage to the opening hit, up to 12 extra. Deal 14 damage to other enemies within 160 units and ignite survivors for 3 Burn damage per beat for 3 beats. Burn is preserved."},
}

const PATHS := {
	"ricochet_round": {
		"power": {"label": "Rivet Bounces", "gains": {"damage": 2, "ricochet_damage": 1}, "stages": [
			{"name": "Plate-Skipping Round", "effects": {"guard_break": 3}},
			{"name": "Lucky Bank Shot", "effects": {"critical_ricochet_bonus_targets": 1}},
			{"name": "Last-Light Ricochet", "effects": {"low_hp_bonus": 7}},
			{"name": "Three-Corner Salute", "effects": {"ricochet_targets": 3}},
		]},
		"technique": {"label": "Crosswind Bounces", "gains": {"damage": 1, "range": 15.0}, "stages": [
			{"name": "Sheltered Bank", "effects": {"guard": 3}},
			{"name": "Skipping Retreat", "effects": {"retreat": 65.0}},
			{"name": "Painted Ricochet", "effects": {"mark_bonus": 4, "mark_beats": 4}},
			{"name": "Echoing Bank Shot", "effects": {"critical_echo_damage": 8}},
		]},
	},
	"comet_fan": {
		"power": {"label": "Shattering Comets", "gains": {"damage": 2, "stellar_fan_damage": 1}, "stages": [
			{"name": "Iron Comet Fan", "effects": {"guard_break": 4}},
			{"name": "Dusk Comet Fan", "effects": {"low_hp_bonus": 8}},
			{"name": "Three-Tailed Comet", "effects": {"stellar_fan_targets": 3}},
			{"name": "Comet's Next Horizon", "effects": {"critical_kill_retarget_damage": 12}},
		]},
		"technique": {"label": "Guided Comets", "gains": {"damage": 1, "stellar_fan_radius": 10.0}, "stages": [
			{"name": "Comet Shelter", "effects": {"guard": 4}},
			{"name": "Comet Withdrawal", "effects": {"retreat": 60.0}},
			{"name": "Comet's Wake", "effects": {"ranged_followup_bonus": 7, "ranged_followup_beats": 3}},
			{"name": "Ember-Tailed Comets", "effects": {"stellar_fan_burn_damage": 2, "stellar_fan_burn_ticks": 2}},
		]},
	},
	"slipstream_volley": {
		"power": {"label": "Piercing Slipstream", "gains": {"damage": 1, "volley_damage": 1}, "stages": [
			{"name": "Plate-Piercing Volley", "effects": {"guard_break": 3}},
			{"name": "Dusk Slipstream", "effects": {"low_hp_bonus": 6}},
			{"name": "Slipstream Refrain", "effects": {"critical_echo_damage": 8}},
			{"name": "Four-Round Slipstream", "effects": {"volley_hits": 4}},
		]},
		"technique": {"label": "Dancing Slipstream", "gains": {"damage": 1, "range": 12.0}, "stages": [
			{"name": "Slipstream Shelter", "effects": {"guard": 3}},
			{"name": "Slipstream Signal", "effects": {"mark_bonus": 4, "mark_beats": 3}},
			{"name": "Far Slipstream", "effects": {"distance_bonus": 7}},
			{"name": "Slipstream Beyond Glass", "effects": {"blink_on_hit_retreat": 65.0, "blink_echo_damage": 6}},
		]},
	},
	"killshot": {
		"power": {"label": "Decisive Aim", "gains": {"damage": 3, "low_hp_bonus": 2}, "stages": [
			{"name": "Platebreaker Aim", "effects": {"guard_break": 8}},
			{"name": "Hold Your Breath", "effects": {"windup_bonus": 9}},
			{"name": "A Second Farewell", "effects": {"critical_kill_retarget_damage": 14}},
			{"name": "Thunderous Farewell", "effects": {"killshot_blast_damage": 10, "killshot_blast_radius": 120.0}},
		]},
		"technique": {"label": "Unbroken Aim", "gains": {"damage": 1, "range": 18.0}, "stages": [
			{"name": "Sheltered Aim", "effects": {"guard": 5}},
			{"name": "Receding Horizon", "effects": {"retreat": 100.0}},
			{"name": "Written in Starlight", "effects": {"mark_bonus": 8, "mark_beats": 4}},
			{"name": "Horizon-to-Horizon", "effects": {"ricochet_targets": 2, "ricochet_damage": 10, "ricochet_radius": 220.0}},
		]},
	},
	"cinder_dash": {
		"power": {"label": "Advancing Flame", "gains": {"damage": 2, "charge_path_damage": 1}, "stages": [
			{"name": "Cinder Through Iron", "effects": {"guard_break": 4}},
			{"name": "Cinder Upon Cinder", "effects": {"burning_bonus": 6}},
			{"name": "Cinder Breaker", "effects": {"sweep_push_radius": 110.0, "sweep_push_force": 300.0}},
			{"name": "The Burning Road", "effects": {"dash_ignite_radius": 90.0, "dash_ignite_damage": 2, "dash_ignite_ticks": 2}},
		]},
		"technique": {"label": "Sheltering Flame", "gains": {"damage": 1, "range": 12.0}, "stages": [
			{"name": "Cinder Shelter", "effects": {"guard": 4}},
			{"name": "Cinder Invitation", "effects": {"mark_bonus": 4, "mark_beats": 3}},
			{"name": "Cinder's Return", "effects": {"retreat": 65.0}},
			{"name": "Cinder Escort", "effects": {"ally_guard": 5}},
		]},
	},
	"ember_chain": {
		"power": {"label": "Spreading Embers", "gains": {"damage": 1, "ember_chain_damage": 1}, "stages": [
			{"name": "Ember Through Plate", "effects": {"guard_break": 3}},
			{"name": "Ember's Familiar Spark", "effects": {"burning_bonus": 6}},
			{"name": "Third Ember Link", "effects": {"ember_chain_targets": 3}},
			{"name": "Ember Funeral", "effects": {"ember_chain_death_blast_damage": 8, "ember_chain_death_blast_radius": 100.0}},
		]},
		"technique": {"label": "Guided Embers", "gains": {"damage": 1, "ember_chain_radius": 12.0}, "stages": [
			{"name": "Ember Shelter", "effects": {"guard": 3}},
			{"name": "Ember Invitation", "effects": {"mark_bonus": 4, "mark_beats": 3}},
			{"name": "Linked Ember Ward", "effects": {"ember_chain_guard": 2}},
			{"name": "Gathering Ember Chain", "effects": {"cluster_pull_radius": 130.0, "cluster_pull_force": 350.0}},
		]},
	},
	"furnace_orb": {
		"power": {"label": "Shattering Furnace", "gains": {"damage": 3, "splash_damage": 1}, "stages": [
			{"name": "Plate-Melting Orb", "effects": {"guard_break": 5}},
			{"name": "Furnace Interception", "effects": {"windup_bonus": 8}},
			{"name": "Furnace Farewell", "effects": {"killshot_blast_damage": 8, "killshot_blast_radius": 110.0}},
			{"name": "Furnace Sparks Anew", "effects": {"ember_chain_targets": 2, "ember_chain_damage": 8, "ember_chain_radius": 170.0}},
		]},
		"technique": {"label": "Gathering Furnace", "gains": {"damage": 1, "splash": 10.0}, "stages": [
			{"name": "Furnace Shelter", "effects": {"guard": 5}},
			{"name": "Furnace Invitation", "effects": {"mark_bonus": 6, "mark_beats": 4}},
			{"name": "Furnace Convergence", "effects": {"cluster_pull_radius": 145.0, "cluster_pull_force": 320.0}},
			{"name": "Furnace Haven", "effects": {"ally_guard": 6}},
		]},
	},
	"pyreheart": {
		"power": {"label": "Roaring Heart", "gains": {"damage": 3, "splash_damage": 1}, "stages": [
			{"name": "Iron-Heart Pyre", "effects": {"guard_break": 6}},
			{"name": "Pyreheart Interruptor", "effects": {"windup_bonus": 10}},
			{"name": "Pyreheart Farewell", "effects": {"killshot_blast_damage": 12, "killshot_blast_radius": 140.0}},
			{"name": "Pyreheart Reborn", "effects": {"ember_chain_targets": 3, "ember_chain_damage": 9, "ember_chain_radius": 175.0}},
		]},
		"technique": {"label": "Living Heart", "gains": {"damage": 1, "splash": 10.0}, "stages": [
			{"name": "Pyreheart Shelter", "effects": {"guard": 6}},
			{"name": "Pyreheart Gathering", "effects": {"cluster_pull_radius": 140.0, "cluster_pull_force": 320.0}},
			{"name": "Pyreheart's Company", "effects": {"pyre_party_guard": 2}},
			{"name": "Pyreheart Renewal", "effects": {"pyre_heal_per_burning": 2}},
		]},
	},
}


static func description_lines(tile: Dictionary) -> PackedStringArray:
	var lines := PackedStringArray()
	if int(tile.get("volley_hits", 1)) > 1:
		var hits := int(tile.volley_hits)
		var extra := int(tile.volley_damage)
		lines.append("Fire %d rounds: %d damage first, then %d per extra round (%d total). Only the opening round receives bonuses and can critically hit. Stop shooting if the target falls." % [hits, tile.damage, extra, int(tile.damage) + (hits - 1) * extra])
	if int(tile.get("ricochet_targets", 0)) > 0:
		lines.append("Bounce to up to %d other enemies, each within %d units of the last, for %d fixed damage each. An enemy can be visited once." % [tile.ricochet_targets, int(tile.ricochet_radius), tile.ricochet_damage])
	if int(tile.get("critical_ricochet_bonus_targets", 0)) > 0:
		lines.append("A critical opening hit can bounce to %d additional enemy." % tile.critical_ricochet_bonus_targets)
	if int(tile.get("stellar_fan_targets", 0)) > 0:
		lines.append("Fan out to up to %d other enemies ahead of you within %d units of the target for %d fixed damage each." % [tile.stellar_fan_targets, int(tile.stellar_fan_radius), tile.stellar_fan_damage])
	if int(tile.get("stellar_fan_burn_damage", 0)) > 0:
		lines.append("Fan hits ignite survivors for %d Burn damage per beat for %d beats." % [tile.stellar_fan_burn_damage, tile.stellar_fan_burn_ticks])
	if int(tile.get("critical_echo_damage", 0)) > 0:
		lines.append("A critical opening hit fires a fixed %d-damage follow-up into the surviving target." % tile.critical_echo_damage)
	if int(tile.get("critical_kill_retarget_damage", 0)) > 0:
		lines.append("If the critical opening attack kills its target, fire one fixed %d-damage shot at the nearest other enemy within the tile's reach." % tile.critical_kill_retarget_damage)
	if int(tile.get("ember_chain_targets", 0)) > 0:
		lines.append("Jump a spark to up to %d other enemies, each within %d units of the last, for %d fixed damage and the tile's Burn. Visit each enemy once." % [tile.ember_chain_targets, int(tile.ember_chain_radius), tile.ember_chain_damage])
	if int(tile.get("ember_chain_burning_bonus_targets", 0)) > 0:
		lines.append("Jump to %d additional enemy if the opening target was already burning." % tile.ember_chain_burning_bonus_targets)
	if int(tile.get("ember_chain_guard", 0)) > 0:
		lines.append("Each spark that reaches another enemy grants you %d Guard." % tile.ember_chain_guard)
	if int(tile.get("ember_chain_death_blast_damage", 0)) > 0:
		lines.append("An enemy killed by a chain spark blasts other enemies within %d units for %d fixed damage. These blasts do not chain." % [int(tile.ember_chain_death_blast_radius), tile.ember_chain_death_blast_damage])
	if int(tile.get("killshot_blast_damage", 0)) > 0:
		lines.append("If the opening attack kills its target, blast other enemies within %d units for %d fixed damage." % [int(tile.killshot_blast_radius), tile.killshot_blast_damage])
	if int(tile.get("dash_ignite_radius", 0)) > 0:
		lines.append("Ignite surviving enemies within %d units of your dash path for %d Burn damage per beat for %d beats." % [int(tile.dash_ignite_radius), tile.dash_ignite_damage, tile.dash_ignite_ticks])
	if int(tile.get("pyre_bonus_per_burning", 0)) > 0:
		lines.append("Each already burning enemy within %d units of the target adds %d damage to the opening hit, up to %d extra. Burn is preserved." % [int(tile.pyre_bonus_radius), tile.pyre_bonus_per_burning, int(tile.pyre_bonus_per_burning) * int(tile.pyre_bonus_cap)])
	if int(tile.get("pyre_party_guard", 0)) > 0:
		lines.append("Give each living hero %d Guard per already burning enemy counted, up to %d Guard." % [tile.pyre_party_guard, int(tile.pyre_party_guard) * int(tile.pyre_bonus_cap)])
	if int(tile.get("pyre_heal_per_burning", 0)) > 0:
		lines.append("Restore %d HP to yourself per already burning enemy counted, up to %d HP." % [tile.pyre_heal_per_burning, int(tile.pyre_heal_per_burning) * int(tile.pyre_bonus_cap)])
	return lines
