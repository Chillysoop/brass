extends SceneTree

const Run = preload("res://scripts/frontier_run.gd")
const Sim = preload("res://scripts/arena_sim.gd")
const Decks = preload("res://scripts/class_decks.gd")
const Six = preload("res://scripts/six_class_tiles.gd")
const OLD_COMMONS := ["breaker_maul", "shove", "slam", "bash", "sweep", "grapple", "fault_cleaver",
	"fracture_driver", "thunder_roll", "avalanche_maul", "iron_arc", "short_fuse", "rake",
	"furnace_burst", "tether_dart", "bellows_strike", "spur", "stave_crush", "domino_maul", "impact_driver"]
var failures: Array[String] = []


func _initialize() -> void:
	var common := Decks.common("breaker")
	check(common.slice(0, 20) == OLD_COMMONS and common == OLD_COMMONS + ["iron_vow"],
		"The defensive Common is additive: all twenty older roots retain their order and IDs.")
	check(Six.BY_CLASS.breaker.all(func(id: String): return id in common and id in Decks.specialties("breaker")),
		"All four exclusive Breaker families remain available and keep their identity.")
	check(Decks.starter("breaker") == "breaker_maul" and Decks.alternate_starters("breaker").back() == "iron_vow",
		"The original starter remains and Iron Vow is a rotating alternate, not a forced opening.")
	_check_natural_offers()
	_check_actual_guard()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Breaker defensive access passed: legacy roots preserved, ungated Common reward/shop eligibility, natural rotating starters, and actual on-hit Guard/payoff.")
	quit(0 if failures.is_empty() else 1)


func _check_natural_offers() -> void:
	var run := Run.new()
	run.save_path = "user://breaker-viability-%d.json" % OS.get_process_id()
	run.profile.medium_unlocked = true
	run.profile.marks = run.class_unlock_cost("breaker")
	check(run.buy_class("breaker"), "Only the ordinary Breaker roster unlock is needed.")
	var seen := 0
	for seed_value in range(1, 65):
		check(run.start_run(seed_value, "medium") and run.choose_preferred_hero("breaker") and run.choose_relic("pocket_bell"),
			"A real seeded run can reach the ordinary starter draft.")
		var offers: Array = run.data.offers
		check(offers.size() == 3 and "breaker_maul" in offers and "shot" in offers,
			"Defensive access preserves the familiar starter and generic ranged alternative.")
		if "iron_vow" in offers:
			seen += 1
			check(run.choose_starter("iron_vow"), "The natural Iron Vow choice is claimable through the real starter API.")
			check("iron_vow" in run._class_reward_pool("breaker", 0, []) and "iron_vow" in run._class_shop_deck("breaker"),
				"Iron Vow is eligible in Common rewards and shops without a forge/meta tile unlock.")
		check(run.abandon_run(), "The scratch run can close without changing its profile unlocks.")
	check(seen > 0 and seen < 64, "The new alternate appears across seeds without replacing every opening.")
	check(run.profile.meta == ["class_unlock_breaker"], "No stat or other meta upgrade is needed for the new option.")
	for suffix: String in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(run.save_path + suffix))


func _check_actual_guard() -> void:
	var lane := [{"id": "iron_vow", "start": 0, "target": "nearest"},
		{"id": "iron_vow", "start": 3, "target": "nearest"}]
	var sim := Sim.new()
	sim.start([lane], "solo", {"encounter": "opening", "hero": "breaker", "hp": 100, "max_hp": 100, "seed": 4})
	for unit: Dictionary in sim.units:
		unit.speed = 0
		unit.next_attack = 999999
		unit.pos = Vector2(400 if unit.side == "hero" else 470, 250)
		if unit.side == "enemy":
			unit.hp = 1000
			unit.max_hp = 1000
	var end := 3 * Sim.TICKS_PER_BEAT
	while sim.tick < end:
		sim.step()
	check(sim.units[0].guard == 6 and sim.trace.any(func(event: Dictionary):
		return event.kind == "guard" and event.actor == "hero_1" and event.amount == 6),
		"The new Common actually grants six Guard on its successful hit.")
	while sim.tick < 2 * end:
		sim.step()
	var last: Dictionary = sim.activations.back()
	check(last.tile == "iron_vow" and last.damage >= 19 and sim.units[0].guard == 12,
		"An existing Guard payoff becomes live on the following strike; defense is not just draft text.")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
