extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const View = preload("res://scripts/arena_view.gd")
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var view := View.new()
	root.add_child(view)
	view.set_process(false)
	view.size = Vector2(856, 390)
	_check_boundaries(view)
	_check_real_battle(view)
	if DisplayServer.get_name() != "headless":
		await _gallery(view)
	view.free()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("Triple-speed support feedback conserves actual amounts, preserves individual damage and criticals, bounds merging, and keeps pause/reset behavior.")
	quit(0 if failures.is_empty() else 1)


func _check_boundaries(view: Control) -> void:
	for speed in [1, 2]:
		view.reset_view([])
		view.present([], [], 1, [], speed)
		for amount in [3, 4, 5]:
			view._add_combat_number(_event("guard", amount, 2))
		_check(view._combat_numbers.size() == 3, "%dx keeps ordinary support numbers separate." % speed)
	view.reset_view([])
	view.present([], [], 1, [], 3)
	for amount in [3, 4, 5]:
		view._add_combat_number(_event("guard", amount, 2))
	_check(view._combat_numbers.size() == 1 and view._combat_numbers[0].label == "+12"
		and view._combat_numbers[0].count == 3, "Triple-speed Guard sums real gains for one recipient.")
	view._add_combat_number(_event("heal", 7, 3))
	view._add_combat_number(_event("guard", 6, 3, "hero_2"))
	_check(view._combat_numbers.size() == 3, "Healing and different recipients never merge with Guard.")
	var absorbed := _event("guard", 8, 3)
	absorbed.tile = "relay_absorb"
	view._add_combat_number(absorbed)
	_check(view._combat_numbers[-1].label == "8" and view._combat_numbers.size() == 4,
		"Damage absorption is separate from positive Guard gains.")
	for index in range(3):
		var hit := _event("hit", 9 + index, 4)
		hit.critical = index == 2
		view._add_combat_number(hit)
	_check(view._combat_numbers.size() == 7 and view._combat_numbers[-1].label == "11!",
		"Every attack remains individual, including a distinct larger critical.")
	var initial: Dictionary = view._combat_numbers[0]
	initial.age = View.FAST_SUPPORT_MERGE_SECONDS + 0.001
	view._add_combat_number(_event("guard", 2, 5))
	_check(initial.amount == 12 and view._combat_numbers[-1].amount == 2,
		"An old floating grant cannot refresh forever through later support hits.")
	view._add_combat_number(_event("guard", 4, 100))
	_check(view._combat_numbers[-1].amount == 4 and view._combat_numbers[-2].amount == 2,
		"A later simulation window cannot join an earlier grant even without rendered time.")
	var empty_rects: Array[Rect2] = []
	view._layout_combat_numbers(Rect2(0, 0, 856, 390), .4, empty_rects, empty_rects)
	var placed := 0
	for number: Dictionary in view._combat_numbers:
		if number.get("bounds", Rect2()).has_area():
			placed += 1
	_check(placed == view._combat_numbers.size(), "The compact example keeps damage, criticals and merged support visible.")
	view.playback_paused = true
	view._process(2.0)
	_check(view._combat_numbers.size() == 9, "Pausing preserves all visible feedback lifetimes.")
	view.playback_paused = false
	view._process(View.FAST_NUMBER_LIFETIME + .01)
	_check(view._combat_numbers.size() == 1 and view._combat_numbers[0].critical,
		"Normal triple-speed feedback clears earlier while the critical remains readable.")
	view.reset_view([])
	_check(view._combat_numbers.is_empty() and view._attack_rate == 1.0,
		"A new battle resets both floating totals and its speed-dependent presentation.")


func _check_real_battle(view: Control) -> void:
	var sim := Sim.new()
	var lanes := [[{"id": "guard", "start": 0}, {"id": "guard", "start": 1}],
		[{"id": "line_guard", "start": 0}, {"id": "pilgrim_aid", "start": 2}],
		[{"id": "shot", "start": 0}, {"id": "shot", "start": 2}]]
	sim.start(lanes, "solo", {"hero": "cantor", "heroes": [{"hero": "cantor"}, {"hero": "apothecary"}, {"hero": "starshot"}], "seed": 2, "encounter": "opening"})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 999999
		unit.hp = 60 if unit.side == "hero" else 9999
		unit.max_hp = 100 if unit.side == "hero" else 9999
		unit.pos = Vector2(250, 250) if unit.side == "hero" else Vector2(500, 250)
	view.reset_view(sim.units)
	var totals := {}
	var damage_events := 0
	for tick in range(1, 6 * Sim.TICKS_PER_BEAT + 1):
		var events := sim.step()
		view.present(sim.units, [], sim.tick, [], 3)
		# Keep all observations alive to compare representation against the
		# actual event ledger, independently of the animation clock.
		for event: Dictionary in events:
			if event.kind not in ["hit", "guard", "heal"]:
				continue
			view._add_combat_number(event)
			if event.kind == "hit":
				damage_events += 1
			elif event.amount > 0:
				var key := "%s:%s" % [event.kind, event.target]
				totals[key] = int(totals.get(key, 0)) + int(event.amount)
	var displayed := {}
	var damage_numbers := 0
	for number: Dictionary in view._combat_numbers:
		if number.kind == "hit":
			damage_numbers += 1
		else:
			var key := "%s:%s" % [number.kind, number.recipient]
			displayed[key] = int(displayed.get(key, 0)) + int(number.amount)
	_check(damage_events > 0 and damage_numbers == damage_events,
		"A real three-hero battle preserves every direct damage event as a number.")
	_check(not totals.is_empty() and displayed == totals,
		"Merged real-battle healing and Guard equal the simulation ledger for every recipient.")


func _event(kind: String, amount: int, tick: int, target := "hero_1") -> Dictionary:
	return {"kind": kind, "amount": amount, "tick": tick, "actor": "hero_1", "target": target,
		"tile": "guard", "to": Vector2(500, 250), "critical": false, "blocked": 0}


func _gallery(view: Control) -> void:
	root.size = Vector2i(1280, 800)
	view.size = Vector2(1280, 800)
	var sim := Sim.new()
	sim.start([[{"id": "shot", "start": 0}], [{"id": "guard", "start": 0}], [{"id": "line_guard", "start": 0}]],
		"solo", {"hero": "starshot", "heroes": [{"hero": "starshot"}, {"hero": "cantor"}, {"hero": "apothecary"}],
		"seed": 4, "encounter": "opening"})
	for speed in [1, 3]:
		view.reset_view(sim.units)
		view.present(sim.units, [], 1, [], speed)
		for lane in range(3):
			var recipient: Dictionary = sim.units[lane]
			for amount in [3, 4, 5, 2]:
				var grant := _event("guard", amount, 2, recipient.id)
				grant.to = recipient.pos
				view._add_combat_number(grant)
			for amount in [4, 3]:
				var heal := _event("heal", amount, 2, recipient.id)
				heal.to = recipient.pos
				view._add_combat_number(heal)
		for index in range(4):
			var hit := _event("hit", 12 + index * 3, 2, sim.units[-1].id)
			hit.critical = index == 3
			hit.to = sim.units[-1].pos
			view._add_combat_number(hit)
		view.queue_redraw()
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var path := "user://combat-feedback-%dx.png" % speed
		_check(root.get_texture().get_image().save_png(path) == OK, "Save the %dx feedback proof." % speed)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
