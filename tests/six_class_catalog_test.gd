extends SceneTree

const Tiles = preload("res://scripts/six_class_tiles.gd")
const Upgrades = preload("res://scripts/universal_tile_upgrades.gd")
const Masteries = preload("res://scripts/class_masteries.gd")
const OLD_MASTERY_IDS := {
	"breaker": ["second_impact", "steel_toed"], "hexwright": ["anchor_ward", "shrapnel_tether"],
	"wayfarer": ["ghost_step", "blink_strike"], "cantor": ["refrain", "battle_hymn"],
	"apothecary": ["refill", "protective_dose"], "rune_smith": ["inscribed_plate", "quick_stamp"],
}
const FORBIDDEN_FIELDS := ["guard_spend", "self_damage", "hp_cost", "burn_consume", "consume_burn", "sacrifice"]
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var built := Upgrades.build(Tiles.SPECS)
	var seen_roots := {}
	var seen_names := {}
	var meaningful_choices := 0
	for hero: String in Tiles.BY_CLASS:
		var roots: Array = Tiles.BY_CLASS[hero]
		_check(roots.size() == 4, hero + " receives four distinct family mechanics.")
		for id: String in roots:
			_check(not seen_roots.has(id), id + " is exclusive to a single class.")
			seen_roots[id] = hero
			var base: Dictionary = Tiles.SPECS[id]
			_check(base.six_kind == id and base.icon == id.replace("_", "-"), id + " keeps its own mechanic and artwork identity.")
			var tiers: Array = built.families[id]
			_check(tiers.map(func(tier: Array): return tier.size()) == [1, 2, 2, 2, 2], id + " keeps exactly two shared choices at every next rarity.")
			for branch: String in ["power", "technique"]:
				var previous := base.duplicate(true)
				var path: Dictionary = Tiles.PATHS[id][branch]
				for index in range(4):
					var stage: Dictionary = path.stages[index]
					# A larger damage/range number alone is not a new upgrade rule.
					var new_rules: Array = stage.effects.keys().filter(func(key: String):
						return key not in ["damage", "range", "width", "label"] and not previous.has(key))
					_check(not new_rules.is_empty(), "%s/%s tier%d adds an action, condition or recipient beyond stat growth." % [id, branch, index + 1])
					meaningful_choices += int(not new_rules.is_empty())
					previous.merge(stage.effects, true)
			for tier_index in range(tiers.size()):
				for form: String in tiers[tier_index]:
					var spec: Dictionary = built.specs[form]
					_check(not seen_names.has(spec.label), form + " has a unique tier name rather than repeating earlier names.")
					seen_names[spec.label] = form
					_check(spec.width == base.width and spec.targets == base.targets, form + " preserves spatial size and existing target rules.")
					_check(spec.damage >= base.damage, form + " does not reduce its opening damage.")
					_check(spec.six_kind == id and spec.icon == base.icon, form + " preserves family identity through upgrades.")
					_check(not str(spec.description).is_empty() and not str(spec.description).contains("fires on beat"), form + " supplies full ability text without clock narration.")
					for field: String in FORBIDDEN_FIELDS:
						_check(not spec.has(field), form + " does not add " + field + ".")
					for field: String in spec:
						if typeof(spec[field]) in [TYPE_INT, TYPE_FLOAT]:
							_check(float(spec[field]) >= 0.0, form + "/" + field + " remains nonnegative.")
					for sentence: String in Tiles.description_lines(spec):
						if tier_index > 0:
							_check(str(spec.description).contains(sentence), form + " exposes every active family mechanic in the real upgrade description.")
	_check(seen_roots.size() == 24 and built.specs.size() == 216, "All24 exclusive roots produce216 actual forms.")
	_check(meaningful_choices == 192, "Every one of192 next-tier choices adds a functional rule.")
	_check_special_cases(built.specs)
	_check_masteries()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Six-class catalog:216forms,192functional choices, full rule descriptions, positive support/attack paths and twelve new masteries passed.")
	quit(0 if failures.is_empty() else 1)


func _check_special_cases(specs: Dictionary) -> void:
	_check(Tiles.SPECS.brass_crescendo.six_crescendo_beats >= Tiles.SPECS.brass_crescendo.width
		and specs.brass_crescendo_upgrade_rare_technique.six_crescendo_beats >= Tiles.SPECS.brass_crescendo.six_crescendo_beats,
		"Crescendo can count an earlier solo hit despite its own width, and upgrades preserve that window.")
	for id: String in specs:
		if specs[id].six_kind == "prism_tonic":
			_check(specs[id].damage == 0 and specs[id].targets == ["self"] and specs[id].six_triage_budget > 0,
				id + " remains a real support tile rather than acquiring fake attack damage.")
	var tonic: Dictionary = specs.prism_tonic_upgrade_legendary_power
	for phrase: String in ["sigils", "notes", "extra reach", "Guard"]:
		_check(tonic.description.contains(phrase), "Legendary Prism Tonic explains its actual " + phrase + " infusion.")
	var twin: Dictionary = specs.twin_hex_upgrade_legendary_power
	_check(twin.description.contains("45%") and twin.description.contains("5 primary") and twin.description.contains("up to 12"),
		"Twin Hex descriptions follow upgraded damage sharing, charges and cap, not stale Common text.")
	var lattice: Dictionary = specs.lattice_bolt_upgrade_legendary_technique
	_check(lattice.description.contains("at least 2 units wide") and lattice.description.contains("12 fixed damage"),
		"Lattice's widened trigger and changed blast are described accurately.")
	var sigil: Dictionary = specs.orbiting_sigil_upgrade_legendary_technique
	_check(sigil.description.contains("4 sigils") and sigil.description.contains("Charges wait for a target"),
		"Orbiting sigils explain finite charges and preserve them when no extra target is available.")
	_check(Tiles.description_lines({"damage": 20, "width": 3}).is_empty(), "The new descriptor leaves unrelated saved tiles untouched.")


func _check_masteries() -> void:
	var new_ids := {}
	for hero: String in OLD_MASTERY_IDS:
		var choices := Masteries.options(hero)
		_check(choices.size() == 4, hero + " has two old and two additional choices.")
		_check(choices.slice(0, 2).map(func(choice: Dictionary): return choice.id) == OLD_MASTERY_IDS[hero], hero + " preserves old mastery IDs/order.")
		for option: Dictionary in choices.slice(2):
			_check(not new_ids.has(option.id), option.id + " is globally unambiguous.")
			new_ids[option.id] = hero
			_check(str(option.trigger).begins_with("six_") and option.amount > 0, option.id + " has a real positive mechanics trigger.")
			_check(Masteries.for_class(hero, option.id) == option and Masteries.info(option.id) == option,
				option.id + " is reachable through the actual mastery lookup APIs.")
			for other: String in OLD_MASTERY_IDS:
				_check(other == hero or not Masteries.belongs_to(other, option.id), option.id + " cannot be equipped on another class.")
	_check(new_ids.size() == 12, "All twelve added mastery choices have separate IDs and triggers.")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
