extends RefCounted

const SPLASH_REACH := 110.0
const CLOSE_REACH := 125.0
const LONG_REACH := 200.0

const OPTIONS := {
	"warden": [
		{"id": "brace_and_strike", "label": "Brace and Strike", "trigger": "guarded_hit", "effect": "damage", "amount": 5, "icon": "battle",
			"description": "Your first tile hit while you have Guard each loop deals 5 extra damage."},
		{"id": "shield_escort", "label": "Shield Escort", "trigger": "guard_tile", "effect": "ally_guard", "amount": 4, "icon": "guard",
			"description": "The first tile that grants Guard each loop gives 4 extra Guard to your lowest-HP living ally, or to you when alone."},
		{"id": "counterweight", "label": "Counterweight", "trigger": "vanguard_counterweight", "effect": "fixed", "amount": 10, "icon": "counterweight",
			"description": "Bank enemy damage absorbed by your Guard this loop, up to 10. Your next primary hit from a tile at least 3 units wide releases that much fixed damage against a surviving target, once per loop."},
		{"id": "shieldcast", "label": "Shieldcast", "trigger": "vanguard_shieldcast", "effect": "stored", "amount": 6, "icon": "shieldcast",
			"description": "Your first non-damaging tile that actually grants Guard each loop readies your next non-ranged attack for 4 beats: 120 extra reach and 6 fixed damage to one other foe along a 150-unit line behind the target, 45 units to either side."},
	],
	"bulwark": [
		{"id": "hold_the_line", "label": "Hold the Line", "trigger": "guard_tile", "effect": "party_guard", "amount": 3, "icon": "guard",
			"description": "The first tile that grants Guard each loop gives 3 extra Guard to every living hero."},
		{"id": "spearhead", "label": "Spearhead", "trigger": "close_hit", "effect": "damage", "amount": 5, "icon": "battle",
			"description": "Your first tile hit within 125 range each loop deals 5 extra damage."},
		{"id": "shelter_reprisal", "label": "Shelter Reprisal", "trigger": "vanguard_shelter_reprisal", "effect": "stored", "amount": 8, "icon": "shelter-reprisal",
			"description": "Your first tile that actually grants Guard each loop protects its recipients for 4 beats. Their first enemy hit blocked with Guard readies your next primary hit within 4 beats to deal 8 fixed extra damage. One reprisal per loop."},
		{"id": "wardline", "label": "Wardline", "trigger": "vanguard_wardline", "effect": "stored", "amount": 4, "icon": "wardline",
			"description": "Your first tile that actually grants Guard each loop readies each recipient's next primary hit for 4 beats. That hit gives 4 Guard to their nearest other living hero within 160 units, or themselves when alone. Each recipient relays once."},
	],
	"breaker": [
		{"id": "second_impact", "label": "Second Impact", "trigger": "push", "effect": "splash", "amount": 6, "icon": "area",
			"description": "Your first push each loop hits the nearest other enemy within 110 of the pushed target for 6 damage, if one is there."},
		{"id": "steel_toed", "label": "Steel-Toed", "trigger": "displaced_hit", "effect": "damage", "amount": 6, "icon": "battle",
			"description": "Your first tile hit on an enemy recently pushed or pulled each loop deals 6 extra damage."},
		{"id": "fault_runner", "label": "Fault Runner", "trigger": "six_far_displaced", "effect": "damage", "amount": 8, "icon": "fault-cleaver", "description": "Your first primary tile hit on an enemy that actually moved at least 60 units from pushes or pulls in the last 3 beats deals 8 extra damage each loop."},
		{"id": "fracture_feast", "label": "Fracture Feast", "trigger": "six_fracture_guard", "effect": "guard", "amount": 5, "icon": "fracture-driver", "description": "Gain 5 Guard the first time you actually remove enemy Guard with a tile each loop. Guard stripped before a hit and Guard absorbed by a hit both count."},
	],
	"hexwright": [
		{"id": "anchor_ward", "label": "Anchor Ward", "trigger": "pull", "effect": "guard", "amount": 5, "icon": "guard",
			"description": "Gain 5 Guard on your first successful pull each loop."},
		{"id": "shrapnel_tether", "label": "Shrapnel Tether", "trigger": "pull", "effect": "splash", "amount": 6, "icon": "area",
			"description": "Your first pull each loop hits the nearest other enemy within 110 of the pulled target for 6 damage, if one is there."},
		{"id": "paired_fates", "label": "Paired Fates", "trigger": "six_pair_hit", "effect": "splash", "amount": 6, "icon": "twin-hex", "description": "Your first primary tile hit each loop strikes the nearest other enemy within 170 units of the target for 6 fixed damage, if one is there."},
		{"id": "quiet_constellation", "label": "Quiet Constellation", "trigger": "six_lonely_hit", "effect": "damage", "amount": 7, "icon": "tether-shear", "description": "Your first primary tile hit against an enemy with no other enemy within 140 units deals 7 extra damage each loop."},
	],
	"wayfarer": [
		{"id": "ghost_step", "label": "Ghost Step", "trigger": "teleport", "effect": "guard", "amount": 6, "icon": "guard",
			"description": "Gain 6 Guard on your first successful teleport each loop."},
		{"id": "blink_strike", "label": "Blink Strike", "trigger": "teleport_hit", "effect": "damage", "amount": 6, "icon": "teleport",
			"description": "Your first hit from a tile that just teleported you each loop deals 6 extra damage."},
		{"id": "crossing_paths", "label": "Crossing Paths", "trigger": "six_crossing_hit", "effect": "damage", "amount": 8, "icon": "phase-needle", "description": "Your first primary tile hit approaching an enemy from the opposite side of your previous primary hit on it deals 8 extra damage each loop."},
		{"id": "long_detour", "label": "Long Detour", "trigger": "six_distance_step", "effect": "guard", "amount": 6, "icon": "horizon-skip", "description": "Gain 6 Guard on your first primary tile hit within 3 beats of an earlier teleport that actually moved you at least 90 units each loop. The current tile's own teleport does not count."},
	],
	"lancer": [
		{"id": "running_start", "label": "Running Start", "trigger": "momentum_hit", "effect": "damage", "amount": 5, "icon": "battle",
			"description": "The first hit that spends your movement charge each loop deals 5 extra damage."},
		{"id": "point_guard", "label": "Point Guard", "trigger": "close_hit", "effect": "guard", "amount": 5, "icon": "guard",
			"description": "Your first tile hit within 125 range each loop gives you 5 Guard."},
		{"id": "farpoint", "label": "Farpoint", "trigger": "vanguard_farpoint", "effect": "fixed", "amount": 7, "icon": "farpoint",
			"description": "Once per loop, a successful charge that actually travels at least 90 units pierces one other foe behind its primary target for 7 fixed damage. The piercing line extends 150 units beyond the target and 45 units to either side."},
		{"id": "escort_pennant", "label": "Escort Pennant", "trigger": "vanguard_escort_pennant", "effect": "guard", "amount": 6, "icon": "escort-pennant",
			"description": "Your first successful charge each loop that actually travels at least 90 units gives you 6 Guard and gives 6 Guard to living allies whose bodies pass within 60 units of its actual route. Each hero gains it once."},
	],
	"cantor": [
		{"id": "refrain", "label": "Refrain", "trigger": "guard_tile", "effect": "ally_heal", "amount": 3, "icon": "rest",
			"description": "Once per loop, after a tile grants Guard, restore 3 HP to the living hero missing the most health."},
		{"id": "battle_hymn", "label": "Battle Hymn", "trigger": "marked_hit", "effect": "damage", "amount": 6, "icon": "battle",
			"description": "Your first tile hit on a marked enemy each loop deals 6 extra damage."},
		{"id": "ensemble", "label": "Ensemble", "trigger": "six_ensemble_guard", "effect": "party_guard", "amount": 3, "icon": "brass-crescendo", "description": "Your first primary tile hit after at least two distinct heroes landed earlier primary hits in the last 3 beats gives every living hero 3 Guard each loop. Your own earlier hits count."},
		{"id": "varied_refrain", "label": "Varied Refrain", "trigger": "six_varied_refrain", "effect": "ally_heal", "amount": 4, "icon": "sustaining-note", "description": "Your first primary tile hit after completing at least two distinct tile widths this loop restores 4 HP to the living hero missing the most health. The current tile does not count itself."},
	],
	"apothecary": [
		{"id": "refill", "label": "Refill", "trigger": "hit", "effect": "heal", "amount": 3, "icon": "rest",
			"description": "Your first tile hit each loop restores 3 extra HP to you. Excess healing becomes Guard."},
		{"id": "protective_dose", "label": "Protective Dose", "trigger": "hit", "effect": "ally_guard", "amount": 5, "icon": "guard",
			"description": "Your first tile hit each loop gives 5 Guard to your lowest-HP living ally, or to you when alone."},
		{"id": "restorative_shield", "label": "Restorative Shield", "trigger": "six_restorative_guard", "effect": "guard", "amount": 4, "icon": "renewal-dart", "description": "The first time one of your tile heals actually restores at least 4 HP in one heal each loop, give that recipient 4 Guard."},
		{"id": "gentle_aim", "label": "Gentle Aim", "trigger": "six_healthy_party", "effect": "damage", "amount": 7, "icon": "vital-siphon", "description": "Your first primary tile hit while every living hero has at least 80% HP deals 7 extra damage each loop."},
	],
	"rune_smith": [
		{"id": "inscribed_plate", "label": "Inscribed Plate", "trigger": "wide_tile", "effect": "guard", "amount": 5, "icon": "guard",
			"description": "Gain 5 Guard when your first tile at least 3 beats wide finishes each loop."},
		{"id": "quick_stamp", "label": "Quick Stamp", "trigger": "quick_rune_hit", "effect": "damage", "amount": 6, "icon": "forge",
			"description": "Once per loop, a hit from a tile up to 2 beats wide deals 6 extra damage when it spends your rune charge."},
		{"id": "threefold_script", "label": "Threefold Script", "trigger": "six_width_triad", "effect": "damage", "amount": 8, "icon": "keystone-blow", "description": "Your first primary tile hit after completing at least three distinct tile widths this loop deals 8 extra damage. The current tile does not count itself."},
		{"id": "quick_ward", "label": "Quick Ward", "trigger": "six_quick_guard", "effect": "guard", "amount": 5, "icon": "lattice-bolt", "description": "Gain 5 Guard on your first primary tile hit from a one-unit-wide tile each loop."},
	],
	"starshot": [
		{"id": "surveyor", "label": "Surveyor", "trigger": "ranged_reach", "effect": "reach", "amount": 80, "icon": "shot",
			"description": "All your ranged attack tiles gain 80 reach."},
		{"id": "cover_fire", "label": "Cover Fire", "trigger": "distant_hit", "effect": "ally_guard", "amount": 5, "icon": "guard",
			"description": "Your first tile hit at more than 200 range each loop gives 5 Guard to your lowest-HP living ally, or to you when alone."},
		{"id": "starfall_cadence", "label": "Starfall Cadence", "trigger": "stellar_cadence", "effect": "damage", "amount": 8, "icon": "comet-fan",
			"description": "After your first ranged critical hit each loop, your next ranged tile attack in that same loop deals 8 extra damage. Extra rounds cannot prime or spend this bonus."},
		{"id": "crosswind_discipline", "label": "Crosswind Discipline", "trigger": "crosswind_hit", "effect": "damage", "amount": 7, "icon": "slipstream-volley",
			"description": "Your first ranged tile hit within 3 beats of an earlier dash or teleport deals 7 extra damage each loop. The current tile's own movement does not count as an earlier move."},
	],
	"cinder_mage": [
		{"id": "kiln_blast", "label": "Kiln Blast", "trigger": "wide_hit", "effect": "splash", "amount": 5, "icon": "area",
			"description": "Your first hit from a tile at least 3 beats wide each loop hits the nearest other enemy within 110 of the target for 5 damage, if one is there."},
		{"id": "furnace_coat", "label": "Furnace Coat", "trigger": "displaced_hit", "effect": "guard", "amount": 5, "icon": "guard",
			"description": "Your first tile hit on an enemy recently pushed or pulled each loop gives you 5 Guard."},
		{"id": "ember_conduit", "label": "Ember Conduit", "trigger": "ember_conduit", "effect": "ignite", "amount": 3, "icon": "ember-chain",
			"description": "Your first tile hit on an already burning enemy each loop ignites its nearest other unburning enemy within 160 units for 3 Burn damage per beat for 2 beats, if one is there. Existing Burn is preserved."},
		{"id": "living_furnace", "label": "Living Furnace", "trigger": "living_furnace", "effect": "guard", "amount": 2, "icon": "pyreheart",
			"description": "After a hit from a tile at least 3 beats wide, gain 2 Guard per burning enemy within 180 units of the target, up to 6 Guard. Once per loop; the tile's new ignitions count."},
	],
	"duelist": [
		{"id": "opening_feint", "label": "Opening Feint", "trigger": "new_target_hit", "effect": "guard", "amount": 5, "icon": "guard",
			"description": "Gain 5 Guard on your first tile hit against a new target each loop."},
		{"id": "final_flourish", "label": "Final Flourish", "trigger": "low_hp_hit", "effect": "damage", "amount": 6, "icon": "battle",
			"description": "Your first tile hit on an enemy at half health or less each loop deals 6 extra damage."},
		{"id": "flowing_steel", "label": "Flowing Steel", "trigger": "same_target_third", "effect": "damage", "amount": 8, "icon": "ronin-petals",
			"description": "Your third landed tile attack on the same enemy in one loop deals 8 extra damage, once per loop. Other targets keep separate counts. A flurry counts as one attack."},
		{"id": "measured_draw", "label": "Measured Draw", "trigger": "prepared_windup", "effect": "damage", "amount": 10, "icon": "ronin-moon",
			"description": "Your first hit from a tile at least 4 beats wide against an enemy winding up an attack deals 10 extra damage each loop."},
	],
}


static func options(hero_id: String) -> Array:
	return OPTIONS.get(hero_id, [])


static func for_class(hero_id: String, id: String) -> Dictionary:
	for option: Dictionary in options(hero_id):
		if option.id == id:
			return option
	return {}


static func belongs_to(hero_id: String, id: String) -> bool:
	return not for_class(hero_id, id).is_empty()


static func info(id: String) -> Dictionary:
	for hero_id: String in OPTIONS:
		var option := for_class(hero_id, id)
		if not option.is_empty():
			return option
	return {}
