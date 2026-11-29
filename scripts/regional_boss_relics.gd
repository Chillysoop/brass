extends RefCounted

const BY_REGION := {
	"brass": ["overrun_flywheel", "wreckseed_dynamo", "counterweight_gantry"],
	"glass": ["prism_orrery", "refraction_fork", "mercury_casket"],
	"crown": ["processional_standard", "threefold_sceptre", "crown_of_safe_passage"],
	"moonwreck": ["keelstone_anchor", "parting_conch", "ferrymans_oar"],
}
const IDS := BY_REGION.brass + BY_REGION.glass + BY_REGION.crown + BY_REGION.moonwreck
const RELICS := {
	"overrun_flywheel": {"region": "brass", "label": "Overrun Flywheel", "icon": "overrun-flywheel",
		"description": "Once per hero each loop, if a flurry or volley kills its main foe before its final cut or round, send up to 2 unused fixed hits into the nearest other foe within the attack's reach. They cannot critically hit or spill again."},
	"wreckseed_dynamo": {"region": "brass", "label": "Wreckseed Dynamo", "icon": "wreckseed-dynamo",
		"description": "Once per loop, a main-hit kill leaves a wreckseed for 6 beats. The next hero to land a main hit while within 150 of it detonates 5 fixed damage into up to 3 foes within 90 of the wreckseed."},
	"counterweight_gantry": {"region": "brass", "label": "Counterweight Gantry", "icon": "counterweight-gantry",
		"description": "Each hero's first enemy push or pull that actually moves them 35 units each loop readies a return for 4 beats. After their next main attack, dash up to 70 toward their lost footing, dealing 4 fixed damage to up to 2 foes beside the clear return path."},
	"prism_orrery": {"region": "glass", "label": "Prism Orrery", "icon": "prism-orrery",
		"description": "Each hero's first ranged main hit each loop sends two rays sideways from impact. The first other foe on each 160-unit ray, within 35 to either side, takes 5 fixed damage. A foe can be hit only once."},
	"refraction_fork": {"region": "glass", "label": "Refraction Fork", "icon": "refraction-fork",
		"description": "After each hero's first melee main attack each loop, shift its surviving main foe sideways by up to 55 units, choosing the clearer side. Walls, bodies and resistance limit travel; its existing knockback continues."},
	"mercury_casket": {"region": "glass", "label": "Mercury Casket", "icon": "mercury-casket",
		"description": "Once per loop, an enemy hit that breaks a hero's Guard leaves a recovery point for 4 beats. The next successful non-damaging tile heals the most injured living hero within 120 for up to 5 HP and pushes up to 3 foes within 90 outward by up to 35."},
	"processional_standard": {"region": "crown", "label": "Processional Standard", "icon": "processional-standard",
		"description": "Once per loop, a tile that gives an ally Guard ties its giver to its furthest actual recipient for 4 beats. The first foe to cross that route takes 6 fixed damage, and its two ends each gain up to 3 Guard."},
	"threefold_sceptre": {"region": "crown", "label": "Threefold Sceptre", "icon": "threefold-sceptre",
		"description": "Once per loop, two different heroes landing main hits on one foe within 4 beats crown it. A later main hit on a different foe detonates 6 fixed damage at the crowned foe, hitting it and up to 2 others within 75. When alone, two distinct tile positions can crown it."},
	"crown_of_safe_passage": {"region": "crown", "label": "Crown of Safe Passage", "icon": "crown-of-safe-passage",
		"description": "Once per loop, an ally receiving Guard from a tile gains an escort for 4 beats. After their next main attack, step up to 70 toward the protected side behind their living Guard giver, only if the clear step moves them farther from that foe."},
	"keelstone_anchor": {"region": "moonwreck", "label": "Keelstone Anchor", "icon": "keelstone-anchor",
		"description": "Once per loop, a foe actually pushed or pulled to the arena wall leaves a mooring point for 5 beats. A later main hit within 130 of it draws up to 2 other foes within 170 toward that point by up to 40 units. Resistance and bodies still apply."},
	"parting_conch": {"region": "moonwreck", "label": "Parting Conch", "icon": "parting-conch",
		"description": "Once per loop, a ranged main hit with two other foes within 140 of impact parts that pair. Move them up to 45 units away from one another along their connecting line. Walls, bodies and resistance limit travel; existing knockback continues."},
	"ferrymans_oar": {"region": "moonwreck", "label": "Ferryman's Oar", "icon": "ferrymans-oar",
		"description": "Once each fight, when a hero falls while another lives, the next successful non-damaging ally tile returns one fallen hero at 20% maximum HP beside its caster. It preserves spent cooldowns and cannot rescue a party that has already fallen."},
}


static func definition(id: String) -> Dictionary:
	return RELICS.get(id, {})
