extends RefCounted

# These are shared rule-changing rewards. FrontierRun decides which folios have
# been unlocked; the simulator only sees relics actually equipped for a run.
const IDS := ["wakehook_spool", "overflow_lantern", "mercy_distiller", "echo_prism",
	"palimpsest_seal", "cadence_wheel", "breakwater_seed", "sanctuary_censer"]
const GROUPS := {
	"motion_folio": ["wakehook_spool", "breakwater_seed"],
	"restoration_folio": ["overflow_lantern", "mercy_distiller"],
	"resonance_folio": ["echo_prism", "palimpsest_seal"],
	"cadence_folio": ["cadence_wheel", "sanctuary_censer"],
}
const RELICS := {
	"wakehook_spool": {"label": "Wakehook Spool", "icon": "wakehook-spool",
		"description": "Each hero's first primary hit per loop against a foe actually moved 50 units in the last 3 beats pulls its nearest other foe within 180 toward it, up to 60 units. Walls, bodies and resistance limit travel."},
	"overflow_lantern": {"label": "Overflow Lantern", "icon": "overflow-lantern",
		"description": "Each hero's first surplus tile heal per loop gives its recipient 80 extra reach for their next 2 primary hits within 8 beats. Shared healing budgets count only what remains after distribution."},
	"mercy_distiller": {"label": "Mercy Distiller", "icon": "mercy-distiller",
		"description": "Each hero's first tile heal that restores HP per loop also heals a different injured hero for half the HP actually restored, rounded up, up to 4. This extra heal cannot relay again."},
	"echo_prism": {"label": "Echo Prism", "icon": "echo-prism",
		"description": "Each hero's first hit per loop using a mark, charge, echo, link, sigil or lattice forks half its actual HP damage, rounded up, to a different foe within 140 (max 6). Relic strikes, flurry cuts and Burn cannot trigger it; the fork cannot crit or chain."},
	"palimpsest_seal": {"label": "Palimpsest Seal", "icon": "palimpsest-seal",
		"description": "Each hero's first primary kill per loop of a marked or linked foe passes a phantom mark to its nearest foe within 220. A later primary hit within 4 beats releases 8 fixed damage. Existing marks remain; this release cannot crit or chain."},
	"cadence_wheel": {"label": "Cadence Wheel", "icon": "cadence-wheel",
		"description": "Complete 3 different tile widths in one loop to ready a second strike, once per hero per loop. A later primary hit within 8 beats against a surviving foe repeats half its actual HP damage, rounded up (max 8). The repeat cannot crit or chain."},
	"breakwater_seed": {"label": "Breakwater Seed", "icon": "breakwater-seed",
		"description": "Each hero's first tile that actually strips enemy Guard per loop heals the living hero missing most HP within 180 of that enemy by up to 4. Damage absorbed by Guard does not count. The relic heal cannot trigger other healing relics."},
	"sanctuary_censer": {"label": "Sanctuary Censer", "icon": "sanctuary-censer",
		"description": "Each hero's first successful non-damaging tile per loop readies one splash for 8 beats. A later primary hit with another foe within 110 deals 4 fixed damage to the nearest one. It waits for a target and cannot crit or chain."},
}


static func definition(id: String) -> Dictionary:
	return RELICS.get(id, {})


static func folio_for(id: String) -> String:
	for group: String in GROUPS:
		if id in GROUPS[group]:
			return group
	return ""
