extends SceneTree

const Sim = preload("res://scripts/arena_sim.gd")
const Six = preload("res://scripts/six_class_effects.gd")
const Tiles = preload("res://scripts/six_class_tiles.gd")
const Masteries = preload("res://scripts/class_masteries.gd")
const BEAT := Sim.TICKS_PER_BEAT
var failures: Array[String] = []


func _initialize() -> void:
	_check_all_edges()
	_check_breaker()
	_check_hexwright()
	_check_wayfarer()
	_check_cantor()
	_check_apothecary()
	_check_rune_smith()
	_check_masteries()
	_check_reset()
	for failure: String in failures:
		printerr(failure)
	if failures.is_empty():
		print("All24six-class roots/216forms passed endpoint, clipped geometry, damage links, actual healing, finite positive buffs, attribution,12masteries and reset checks.")
	quit(0 if failures.is_empty() else 1)


func _check_all_edges() -> void:
	var forms := 0
	for base: String in Tiles.ROOTS:
		_check(Sim.FORGE_FAMILIES.has(base), "%s registers its forge." % base)
		if not Sim.FORGE_FAMILIES.has(base):
			continue
		var tiers: Array = Sim.FORGE_FAMILIES[base]
		_check(tiers.map(func(tier: Array): return tier.size()) == [1, 2, 2, 2, 2], "%s keeps1-2-2-2-2 forge choices." % base)
		for tier: Array in tiers:
			for id: String in tier:
				forms += 1
				var spec: Dictionary = Sim.TILES[id]
				for start in [0, Sim.BEATS - int(spec.width)]:
					var end: int = (start + int(spec.width)) * BEAT
					var traces: Array = []
					for batch in [1, 3]:
						var sim := _sim([[_tile(id, start)]], [_owner(base)])
						sim.units[0].hp = 60
						var origin: Vector2 = sim.units[0].pos
						_step_to(sim, end - 1, batch)
						_check(sim.trace.is_empty() and sim.units[0].pos == origin and sim.units[0].hp == 60,
							"%s batch%d has no early hits, support or movement before%d." % [id, batch, end])
						sim.step()
						var hits := _hits(sim, id)
						_check(hits.size() > 0 if int(spec.damage) > 0 else _heals(sim, id).size() > 0,
							"%s actually performs its attack or support on its right edge." % id)
						_check(sim.trace.all(func(event: Dictionary): return int(event.tick) == end), "%s resolves all direct effects exactly at%d." % [id, end])
						_check(sim.activations.size() == 1 and sim.activations[0].tick == end,
							"%s activates once at its right edge, including beat12." % id)
						for hit: Dictionary in hits:
							if hit.get("six_secondary", false):
								_check(not hit.critical, "%s fixed contacts never roll criticals." % id)
						for cue: Dictionary in sim.visual_cues:
							_check(cue.tick == end and cue.get("six_contact_count", -1) == hits.size(), "%s visual contact count follows real hit packets." % id)
							for hit: Dictionary in hits:
								if hit.target == sim.activations[0].target and not hit.get("six_secondary", false):
									_check(cue.strike_from.is_equal_approx(hit.from), "%s release starts at its actual primary contact origin." % id)
									if not hit.from.is_equal_approx(sim.units[0].pos):
										_check(cue.get("six_historical_sockets", false), "%s preserves a historical weapon socket after post-hit movement." % id)
							for route: PackedVector2Array in cue.get("six_paths", []):
								_check(route.size() >= 2 and route[0] != route[-1], "%s reports real world-space motion paths." % id)
						traces.append(sim.trace)
					_check(traces[0] == traces[1], "%s produces identical real events when stepping at1x or3x." % id)
					if spec.targets != ["self"]:
						var miss := _sim([[_tile(id, start)]], [_owner(base)])
						miss.units[0].hp = 60
						miss.units[0].pos = Vector2(50, 50)
						miss.units[1].pos = Vector2(940, 460)
						_step_to(miss, end)
						_check(_hits(miss, id).is_empty() and _heals(miss, id).is_empty() and miss.activations[0].status == "miss",
							"%s misses produce no phantom secondary damage or healing." % id)
	_check(forms == 216, "All24roots have216reachable Common-through-Legendary forms.")


func _check_breaker() -> void:
	var line := _sim([[_tile("fault_cleaver", 0)]], ["breaker"])
	var lined := _enemy(line, Vector2(540, 260))
	var off := _enemy(line, Vector2(490, 390))
	_step_to(line, 3 * BEAT)
	var cleaves := _secondary(line, "fault_cleaver", "cleave")
	_check(cleaves.size() == 1 and cleaves[0].target == lined.id and cleaves[0].amount == 8 and off.hp == 100000,
		"Fault Cleaver projects a real forward line, excluding off-path enemies.")
	var diagonal := _sim([[_tile("fault_cleaver", 0)]], ["breaker"])
	diagonal.units[0].pos = Vector2(300, 100)
	diagonal.units[0].prev_pos = diagonal.units[0].pos
	diagonal.units[1].pos = Vector2(400, 50)
	diagonal.units[1].prev_pos = diagonal.units[1].pos
	var false_ray := _enemy(diagonal, Vector2(550, 70))
	_step_to(diagonal, 3 * BEAT)
	_check(false_ray.hp == 100000 and _secondary(diagonal, "fault_cleaver", "cleave").is_empty(),
		"A diagonal cleave stops on its original ray at the wall rather than rotating toward an axis-clamped endpoint.")
	var blocked := _sim([[_tile("fault_cleaver", 0)]], ["breaker"])
	blocked.units[0].pos = Vector2(800, 260)
	blocked.units[1].pos = Sim.ARENA_SIZE - Vector2(Sim.WALL_MARGIN + blocked.units[1].radius, 260)
	blocked._displace("push", blocked.units[0], blocked.units[1], "bash", Vector2.RIGHT, 600.0)
	_check(is_zero_approx(Six.recent_displacement(blocked, blocked.units[1], 3)), "A projected wall-blocked launch does not invent actual displacement.")
	_step_to(blocked, 3 * BEAT)
	_check(is_zero_approx(Six.recent_displacement(blocked, blocked.units[1], 3)), "Pushing against a wall never banks phantom travel.")
	var moved := _sim([[_tile("fault_cleaver", 0)]], ["breaker"])
	moved._displace("push", moved.units[0], moved.units[1], "bash", Vector2.RIGHT, 500.0)
	_step_to(moved, 3 * BEAT)
	_check(Six.recent_displacement(moved, moved.units[1], 3) > 40.0 and Six.recent_displacement(moved, moved.units[1], 3) < 80.0,
		"Only actual impulse travel, rather than walking or the launch estimate, powers the cleaver.")
	var roll := _sim([[_tile("thunder_roll", 0)]], ["breaker"])
	var body := _enemy(roll, Vector2(530, 260))
	_step_to(roll, 3 * BEAT)
	var motions := roll.trace.filter(func(event: Dictionary): return event.get("six_motion", "") == "shunt")
	_check(motions.size() == 1 and motions[0].to == roll.units[1].pos and motions[0].from.distance_to(motions[0].to) <= 90.1,
		"Thunder Roll ends at its measured collision-tested slide, without lingering impulse.")
	_check(roll.units[1].impulse.is_zero_approx() and roll.units[1].pos.distance_to(body.pos) >= roll.units[1].radius + body.radius + 2.9,
		"The shunt respects body clearance and does not double-launch the moved enemy.")
	_check(_secondary(roll, "thunder_roll", "swept_path").size() == 1,
		"The real swept path can clip the body stopping the roll exactly once.")
	var resistant := _sim([[_tile("thunder_roll", 0)]], ["breaker"])
	resistant.units[1].attack["displacement"] = 0.0
	_step_to(resistant, 3 * BEAT)
	_check(resistant.units[1].pos == Vector2(420, 260) and _secondary(resistant, "thunder_roll").is_empty(),
		"Zero displacement resistance prevents both the slide and invented path damage.")
	var fracture := _sim([[_tile("fracture_driver", 0), _tile("shot", 3)]], ["breaker"])
	fracture.units[0].guard = 7
	fracture.units[1].guard = 18
	_step_to(fracture, 3 * BEAT)
	_check(fracture.units[0].guard == 7 and fracture.units[0].six_fracture.amount == 12 and fracture.units[1].guard == 0,
		"Fracture banks actual enemy Guard removed, capped at12, while preserving friendly Guard.")
	_step_to(fracture, 5 * BEAT)
	var shot: Dictionary = _hits(fracture, "shot")[0]
	_check(shot.amount == _scaled(shot, Sim.TILES.shot.damage + 12) and not fracture.units[0].has("six_fracture"),
		"The bank powers one later primary contact, never its own opening or repeated packets.")
	var plain := _sim([[_tile("avalanche_maul", 0)]], ["breaker"])
	var edge := _sim([[_tile("avalanche_maul", 0)]], ["breaker"])
	edge.units[0].pos.y = 65
	edge.units[1].pos.y = 65
	_step_to(plain, 5 * BEAT)
	_step_to(edge, 5 * BEAT)
	_check(_hits(edge, "avalanche_maul")[0].amount == _scaled(_hits(edge, "avalanche_maul")[0], 46)
		and _hits(plain, "avalanche_maul")[0].amount == _scaled(_hits(plain, "avalanche_maul")[0], 32),
		"Avalanche distinguishes enemies actually near an arena edge from central targets.")


func _check_hexwright() -> void:
	var link := _sim([[_tile("twin_hex", 0), _tile("shot", 2), _tile("shot", 4), _tile("shot", 6), _tile("shot", 8)]], ["hexwright"])
	var partner := _enemy(link, Vector2(600, 260))
	_step_to(link, 2 * BEAT)
	_check(_secondary(link, "twin_hex").is_empty() and link.units[0].six_link.charges == 3,
		"Twin Hex arms a finite pair after its opening rather than recursively sharing itself.")
	_step_to(link, 10 * BEAT)
	var shared := _secondary(link, "twin_hex", "link")
	_check(shared.size() == 3 and shared.all(func(hit: Dictionary): return hit.target == partner.id and hit.amount <= 8 and not hit.critical),
		"The pair shares only three bounded real primary hits and never recurses.")
	_check(link.activations[0].damage == _hits(link, "twin_hex").reduce(func(total: int, hit: Dictionary): return total + int(hit.amount), 0),
		"Later linked damage stays credited to the originating tile activation.")
	var killed := _sim([[_tile("twin_hex", 0), _tile("shot", 2)]], ["hexwright"])
	_enemy(killed, Vector2(600, 260))
	_step_to(killed, 2 * BEAT)
	killed.units[1].hp = 1
	_step_to(killed, 4 * BEAT)
	_check(_secondary(killed, "twin_hex", "link").size() == 1 and _secondary(killed, "twin_hex", "link")[0].amount == 1,
		"A link shares actual one-HP damage from a killing blow, excluding overkill.")
	var orbit := _sim([[_tile("orbit_lance", 0)]], ["hexwright"])
	var stopper := _enemy(orbit, Vector2(420, 350))
	_step_to(orbit, 3 * BEAT)
	_check(orbit.units[1].pos.x == 420 and orbit.units[1].pos.y > 260 and orbit.units[1].pos.distance_to(stopper.pos) >= orbit.units[1].radius + stopper.radius + 2.9,
		"Orbit Lance moves sideways along a legal body-clipped path.")
	_check(_secondary(orbit, "orbit_lance", "swept_path").size() == 1,
		"Orbit path damage follows the measured sideways route.")
	var exchange := _sim([[_tile("gravity_exchange", 0)]], ["hexwright"])
	var second := _enemy(exchange, Vector2(610, 260))
	_step_to(exchange, 4 * BEAT)
	_check(exchange.units[1].pos == Vector2(610, 260) and second.pos == Vector2(420, 260),
		"Gravity Exchange transposes two free enemy positions at the tile endpoint.")
	_check(_secondary(exchange, "gravity_exchange", "exchange_tether").size() == 1,
		"The transposition tether hits the other body once, never once per reversed path.")
	var pinned := _sim([[_tile("gravity_exchange", 0)]], ["hexwright"])
	_enemy(pinned, Vector2(610, 260))
	pinned.units[1].attack["displacement"] = 0.0
	_step_to(pinned, 4 * BEAT)
	_check(pinned.units[1].pos == Vector2(420, 260) and _secondary(pinned, "gravity_exchange").is_empty(),
		"An immovable enemy cannot be teleported or generate a phantom exchange tether.")
	var tether := _sim([[_tile("tether_shear", 0)]], ["hexwright"])
	var near := _enemy(tether, Vector2(570, 260))
	var outside := _enemy(tether, Vector2(570, 390))
	_step_to(tether, 3 * BEAT)
	_check(_secondary(tether, "tether_shear", "tether").size() == 1 and near.hp == 99991 and outside.hp == 100000,
		"Tether Shear uses actual segment distance and excludes an off-path neighbor.")


func _check_wayfarer() -> void:
	var ghost := _sim([[_tile("ghost_return", 0)]], ["wayfarer"])
	_step_to(ghost, 3 * BEAT)
	var teleports := ghost.trace.filter(func(event: Dictionary): return event.kind == "teleport")
	_check(teleports.size() == 2 and ghost.units[0].pos == Vector2(300, 260) and teleports.all(func(event: Dictionary): return event.tick == 3 * BEAT),
		"Ghost Return physically blinks to the target and back to the free saved origin on the same exact endpoint.")
	var skip := _sim([[_tile("horizon_skip", 0), _tile("shot", 2)]], ["wayfarer"])
	_step_to(skip, 2 * BEAT)
	var blink: Dictionary = skip.trace.filter(func(event: Dictionary): return event.kind == "teleport")[0]
	var distance: float = blink.from.distance_to(blink.to)
	_check(distance <= 150.1 and skip.units[0].six_skip_bonus.amount == mini(10, floori(distance / 30.0) * 2),
		"Horizon Skip banks only its actual successful blink distance.")
	_step_to(skip, 4 * BEAT)
	var hit: Dictionary = _hits(skip, "shot")[0]
	_check(hit.amount == _scaled(hit, Sim.TILES.shot.damage + 10) and not skip.units[0].has("six_skip_bonus"),
		"The measured blink powers exactly one later primary shot.")
	var needle := _sim([[_tile("phase_needle", 0), _tile("phase_needle", 1)]], ["wayfarer"])
	_step_to(needle, BEAT)
	needle.units[0].pos = Vector2(540, 260)
	_step_to(needle, 2 * BEAT)
	var needles := _hits(needle, "phase_needle")
	_check(needles.size() == 2 and needles[0].amount == _scaled(needles[0], 7) and needles[1].amount == _scaled(needles[1], 15),
		"Phase Needle adds its bonus only after a genuine opposite-side approach to that target.")
	var march := _sim([[_tile("mirror_procession", 0)]], ["wayfarer"])
	var second := _enemy(march, Vector2(610, 260))
	var third := _enemy(march, Vector2(800, 260))
	_step_to(march, 4 * BEAT)
	var procession := _secondary(march, "mirror_procession", "procession")
	_check(procession.size() == 2 and procession[0].target == second.id and procession[1].target == third.id
		and procession.all(func(event: Dictionary): return event.amount == 8 and not event.critical),
		"Mirror Procession visits two other living targets once each using actual legal blink landings.")
	_check(march.units[0].six_directions.size() == 1,
		"Fixed procession contacts do not become extra primary-history entries or recursive mastery triggers.")


func _check_cantor() -> void:
	var solo := _sim([[_tile("phase_needle", 0), _tile("brass_crescendo", 1)]], ["cantor"])
	_step_to(solo, 5 * BEAT)
	var crescendo: Dictionary = _hits(solo, "brass_crescendo")[0]
	_check(crescendo.amount == _scaled(crescendo, 27), "A solo Cantor can count their own earlier primary within the six-beat ensemble window.")
	var note := _sim([[_tile("sustaining_note", 0), _tile("phase_needle", 2), _tile("phase_needle", 3), _tile("phase_needle", 4), _tile("phase_needle", 5)]], ["cantor"])
	note.units[0].hp = 50
	_step_to(note, 6 * BEAT)
	_check(_heals(note, "sustaining_note").size() == 3 and note.units[0].hp == 56,
		"Sustaining Note has three real two-HP heals, then exhausts its finite charges.")
	var carrier := _sim([[_tile("sustaining_note", 0), _tile("phase_needle", 2), _tile("phase_needle", 3)],
		[_tile("phase_needle", 2), _tile("phase_needle", 4), _tile("phase_needle", 5)]], ["cantor", "warden"])
	carrier.units[1].hp = 40
	_step_to(carrier, 4 * BEAT)
	_check(not carrier.units[0].has("six_note") and carrier.units[1].six_note.hits == 2 and carrier.units[1].hp == 42,
		"Notes belong to the lowest-HP living carrier; another hero's primary does not consume their charges.")
	_step_to(carrier, 6 * BEAT)
	_check(_heals(carrier, "sustaining_note").size() == 3 and carrier.units[1].hp == 46
		and _heals(carrier, "sustaining_note").all(func(event: Dictionary): return event.actor == carrier.units[0].id),
		"The carrier's three hits heal actual missing HP while crediting the original Cantor tile.")
	var high_note := "sustaining_note_upgrade_legendary_technique"
	var refresh_note := _sim([[_tile(high_note, 0)], [_tile("sustaining_note", 0)], [_tile("phase_needle", 2)]], ["cantor", "cantor", "warden"])
	refresh_note.units[2].hp = 40
	_step_to(refresh_note, 2 * BEAT)
	_check(refresh_note.units[2].six_note.owner == refresh_note.units[0].id and refresh_note.units[2].six_note.tile == high_note,
		"A weaker note refresh preserves the stronger original caster and tile rather than claiming their healing.")
	_step_to(refresh_note, 3 * BEAT)
	_check(_heals(refresh_note, high_note).size() == 1 and _heals(refresh_note, "sustaining_note").is_empty(),
		"A carried stronger note emits exactly one heal credited to its retained source.")
	var resonance := _sim([[_tile("resonance_bell", 0), _tile("phase_needle", 3)]], ["cantor"])
	_step_to(resonance, 3 * BEAT)
	resonance._damage(resonance.units[1], resonance.units[0], 8, "enemy_attack")
	var banked := int(resonance.units[0].six_resonance.amount)
	_check(banked > 0 and banked <= 8, "Resonance banks only Guard actually absorbed from a real enemy strike.")
	_step_to(resonance, 4 * BEAT)
	var next: Dictionary = _hits(resonance, "phase_needle")[0]
	_check(next.amount == _scaled(next, 7 + banked) and not resonance.units[0].has("six_resonance"),
		"Resonance converts its bounded new bank once without spending friendly Guard itself.")
	var anthem := _sim([[_tile("marching_anthem", 0), _tile("jab", 3), _tile("jab", 4), _tile("jab", 5)]], ["cantor"])
	anthem.units[1].pos = Vector2(300 + Sim.TILES.jab.range + 40.0, 260)
	_step_to(anthem, 6 * BEAT)
	_check(_hits(anthem, "jab").size() == 2 and anthem.activations.back().status == "miss",
		"Marching Anthem extends real selection reach for two primary contacts; the third short attack cannot reach.")


func _check_apothecary() -> void:
	var renewal := _sim([[_tile("renewal_dart", 0)], []], ["apothecary", "warden"])
	renewal.units[0].hp = 90
	renewal.units[1].hp = 40
	_step_to(renewal, 2 * BEAT)
	_check(_heals(renewal, "renewal_dart").size() == 1 and _heals(renewal, "renewal_dart")[0].target == renewal.units[1].id
		and renewal.units[1].hp == 46, "Renewal Dart heals the living hero missing the most HP, rather than always its caster.")
	var full := _sim([[_tile("renewal_dart", 0)]], ["apothecary"])
	_step_to(full, 2 * BEAT)
	var dart: Dictionary = _hits(full, "renewal_dart")[0]
	_check(_heals(full, "renewal_dart").is_empty() and dart.amount == _scaled(dart, 17),
		"Renewal converts its actually unused healing budget to bounded opening damage at full party health.")
	var siphon := _sim([[_tile("vital_siphon", 0)]], ["apothecary"])
	siphon.units[0].hp = 50
	_step_to(siphon, 3 * BEAT)
	var dealt: int = _hits(siphon, "vital_siphon")[0].amount
	_check(_heals(siphon, "vital_siphon")[0].amount == mini(8, floori(dealt * 0.35)), "Vital Siphon heals from actual HP damage with its own cap.")
	var denied := _sim([[_tile("vital_siphon", 0)]], ["apothecary"])
	denied.units[0].hp = 50
	denied.units[1].guard = 100
	_step_to(denied, 3 * BEAT)
	_check(_hits(denied, "vital_siphon")[0].amount == 0 and _heals(denied, "vital_siphon").is_empty(),
		"Fully blocked damage cannot invent Siphon healing (the separate original passive remains separate).")
	var tonic := _sim([[_tile("prism_tonic", 0)], []], ["apothecary", "warden"])
	tonic.units[0].hp = 94
	tonic.units[1].hp = 94
	_step_to(tonic, 2 * BEAT)
	var total: int = _heals(tonic, "prism_tonic").reduce(func(value: int, event: Dictionary): return value + int(event.amount), 0)
	_check(total == 10 and tonic.units[0].hp + tonic.units[1].hp == 198 and tonic.units[0].guard == 0,
		"Prism Tonic distributes one finite ten-HP budget across recipients rather than duplicating it.")
	var surplus := _sim([[_tile("prism_tonic", 0)]], ["apothecary"])
	_step_to(surplus, 2 * BEAT)
	_check(surplus.units[0].guard == 6 and _heals(surplus, "prism_tonic").is_empty(),
		"Only actual leftover Prism budget becomes its capped six Guard.")
	var bloom := _sim([[_tile("bloom_flask", 0)], []], ["apothecary", "warden"])
	bloom.units[0].hp = 50
	bloom.units[1].hp = 50
	bloom.units[1].pos = Vector2(200, 400)
	_enemy(bloom, Vector2(470, 280))
	_step_to(bloom, 4 * BEAT)
	_check(_heals(bloom, "bloom_flask").size() == 1 and _heals(bloom, "bloom_flask")[0].amount == 5 and bloom.units[1].hp == 50,
		"Bloom counts two actually damaged foes, heals near impact for five, and excludes a distant ally.")


func _check_rune_smith() -> void:
	var repeat := _sim([[_tile("keystone_blow", 0), _tile("runic_repeater", 5), _tile("runic_repeater", 7)]], ["rune_smith"])
	_step_to(repeat, 9 * BEAT)
	var opening: Dictionary = _hits(repeat, "keystone_blow")[0]
	var copied := _secondary(repeat, "runic_repeater", "repeater")
	_check(copied.size() == 2 and copied.all(func(hit: Dictionary): return hit.amount == mini(10, floori(int(opening.amount) * 0.4))),
		"Runic Repeater copies the prior non-repeater's actual HP damage, and cannot amplify a previous copy.")
	var empty := _sim([[_tile("runic_repeater", 0)]], ["rune_smith"])
	_step_to(empty, 2 * BEAT)
	_check(_secondary(empty, "runic_repeater").is_empty(), "A repeater with no earlier primary hit cannot invent an echo.")
	var sigil := _sim([[_tile("orbiting_sigil", 0, "highest_hp"), _tile("phase_needle", 3, "highest_hp"),
		_tile("phase_needle", 4, "highest_hp"), _tile("phase_needle", 5, "highest_hp"), _tile("phase_needle", 6, "highest_hp")]], ["rune_smith"])
	var nearby := _enemy(sigil, Vector2(350, 330))
	nearby.hp = 90000
	_step_to(sigil, 7 * BEAT)
	_check(_secondary(sigil, "orbiting_sigil", "sigil").size() == 3 and nearby.hp == 89988,
		"Three sigils hit a real other enemy near the caster; they do not re-prime or fire on the original target.")
	var alone := _sim([[_tile("orbiting_sigil", 0), _tile("phase_needle", 3)]], ["rune_smith"])
	_step_to(alone, 4 * BEAT)
	_check(_secondary(alone, "orbiting_sigil").is_empty() and alone.units[0].six_sigil.hits == 3,
		"Sigil charges remain available when no other enemy can actually receive one.")
	for id: String in ["orbiting_sigil", "twin_hex"]:
		var width: int = Sim.TILES[id].width
		var recast := _sim([[_tile(id, 0, "highest_hp"), _tile(id, width, "highest_hp")]], ["rune_smith" if id == "orbiting_sigil" else "hexwright"])
		var extra := _enemy(recast, Vector2(350, 330) if id == "orbiting_sigil" else Vector2(600, 260))
		extra.hp = 90000
		_step_to(recast, 2 * width * BEAT)
		var actual: int = _hits(recast, id).reduce(func(total: int, event: Dictionary): return total + int(event.amount), 0)
		var reviewed: int = recast.activations.reduce(func(total: int, activation: Dictionary): return total + int(activation.damage), 0)
		_check(actual == reviewed and _secondary(recast, id).size() == 1,
			"Recasting %s credits its earlier stored effect to the source activation exactly once." % id)
	# A full Sigil supplies4damage; Prism's weaker infusion supplies3.
	# Rarity alone does not make the power-path Sigil's fixed payload stronger.
	var infusion := "prism_tonic_upgrade_legendary_power"
	var refresh_sigil := _sim([[_tile("orbiting_sigil", 0, "highest_hp"), _tile(infusion, 3), _tile("phase_needle", 5, "highest_hp")]], ["rune_smith"])
	var sigil_target := _enemy(refresh_sigil, Vector2(350, 330))
	sigil_target.hp = 90000
	_step_to(refresh_sigil, 6 * BEAT)
	_check(_secondary(refresh_sigil, "orbiting_sigil", "sigil").size() == 1 and _secondary(refresh_sigil, infusion, "sigil").is_empty(),
		"Weaker Sigil refreshes keep the stronger payload's originating activation and tile through later hits.")
	var widths := _sim([[_tile("phase_needle", 0), _tile("shot", 1), _tile("fault_cleaver", 3), _tile("keystone_blow", 6)]], ["warden"])
	_step_to(widths, 11 * BEAT)
	var keystone: Dictionary = _hits(widths, "keystone_blow")[0]
	_check(keystone.amount == _scaled(keystone, 44), "Keystone counts three distinct earlier completed widths, excluding its own current width.")
	var lattice := _sim([[_tile("lattice_bolt", 0, "highest_hp"), _tile("shot", 1, "highest_hp"), _tile("fault_cleaver", 3, "highest_hp")]], ["rune_smith"])
	var neighbor := _enemy(lattice, Vector2(470, 310))
	neighbor.hp = 90000
	_step_to(lattice, 3 * BEAT)
	_check(_secondary(lattice, "lattice_bolt").is_empty(), "A narrow primary cannot release the wide-hit lattice.")
	_step_to(lattice, 6 * BEAT)
	var bursts := _secondary(lattice, "lattice_bolt", "lattice")
	_check(bursts.size() == 1 and bursts[0].amount == 8 and bursts[0].target == neighbor.id and bursts[0].tick == 6 * BEAT,
		"One later wide contact releases a fixed lattice splash at that contact's exact endpoint.")
	_check(lattice.units[1].six_lattices.is_empty(), "Released lattice inscriptions have one charge and do not linger.")


func _check_masteries() -> void:
	for hero: String in Tiles.BY_CLASS:
		_check(Masteries.options(hero).size() == 4, "%s retains both old masteries and adds two earned alternatives." % hero)
	var far := _sim([[_tile("phase_needle", 0), _tile("phase_needle", 1)]], ["breaker"], ["six_far_displaced"])
	far.units[1]["six_displacements"] = [{"tick": 0, "distance": 60.0}]
	_step_to(far, 2 * BEAT)
	var far_hits := _hits(far, "phase_needle")
	_check(far_hits[0].amount == _scaled(far_hits[0], 15) and far_hits[1].amount == _scaled(far_hits[1], 7),
		"Distance mastery adds eight only to the first truly displaced primary each loop.")
	var fracture := _sim([[_tile("fracture_driver", 0)]], ["breaker"], ["six_fracture_guard"])
	fracture.units[1].guard = 18
	_step_to(fracture, 3 * BEAT)
	_check(fracture.units[0].guard == 5, "Breaking real enemy Guard grants the fracture mastery once.")
	var pair := _sim([[_tile("phase_needle", 0), _tile("phase_needle", 1)]], ["hexwright"], ["six_pair_hit"])
	_enemy(pair, Vector2(510, 260))
	_step_to(pair, 2 * BEAT)
	_check(_secondary(pair, "phase_needle", "mastery_pair").size() == 1,
		"Pair mastery creates one fixed neighbor contact, without becoming another primary.")
	var lonely := _sim([[_tile("phase_needle", 0)]], ["hexwright"], ["six_lonely_hit"])
	_step_to(lonely, BEAT)
	_check(_hits(lonely, "phase_needle")[0].amount == _scaled(_hits(lonely, "phase_needle")[0], 14),
		"Isolation mastery checks actual neighboring enemies before adding its opening bonus.")
	var crossing := _sim([[_tile("phase_needle", 0), _tile("phase_needle", 1)]], ["wayfarer"], ["six_crossing_hit"])
	_step_to(crossing, BEAT)
	crossing.units[0].pos = Vector2(540, 260)
	_step_to(crossing, 2 * BEAT)
	_check(_hits(crossing, "phase_needle")[1].amount == _scaled(_hits(crossing, "phase_needle")[1], 23),
		"Crossing mastery recognizes a real opposite-angle attack, adding alongside the tile's own rule.")
	var distance := _sim([[_tile("horizon_skip", 0), _tile("phase_needle", 2)]], ["wayfarer"], ["six_distance_step"])
	_step_to(distance, 2 * BEAT)
	_check(distance.units[0].guard == 0 and not distance.units[0].has("mastery_loop"),
		"A tile's current teleport cannot qualify as the mastery's earlier long blink.")
	_step_to(distance, 3 * BEAT)
	_check(distance.units[0].guard == 6, "The next primary after an earlier ninety-unit blink earns long-step Guard.")
	var ensemble := _sim([[_tile("phase_needle", 0), _tile("phase_needle", 1)], [_tile("phase_needle", 0)]], ["cantor", "warden"], ["six_ensemble_guard", ""])
	_step_to(ensemble, 2 * BEAT)
	_check(ensemble.units[0].guard >= 3 and ensemble.units[1].guard >= 3,
		"Ensemble mastery requires two distinct earlier hero identities and grants real party Guard.")
	var old_ensemble := _sim([[_tile("phase_needle", 0), _tile("brass_crescendo", 2)], [_tile("phase_needle", 0)]], ["cantor", "warden"], ["six_ensemble_guard", ""])
	_step_to(old_ensemble, 6 * BEAT)
	_check(old_ensemble.units[0].guard == 0 and old_ensemble.units[1].guard == 0,
		"Ensemble mastery keeps its own three-beat limit even when Crescendo counts earlier hits over six beats.")
	var varied := _sim([[_tile("phase_needle", 0), _tile("shot", 1), _tile("phase_needle", 3)], []], ["cantor", "warden"], ["six_varied_refrain", ""])
	varied.units[1].hp = 50
	_step_to(varied, 4 * BEAT)
	_check(varied.units[1].hp == 54, "Varied Refrain uses two earlier own completed widths and heals the genuinely injured ally.")
	var restorative := _sim([[_tile("renewal_dart", 0)], []], ["apothecary", "warden"], ["six_restorative_guard", ""])
	restorative.units[1].hp = 50
	_step_to(restorative, 2 * BEAT)
	_check(restorative.units[1].hp == 56 and restorative.units[1].guard == 4,
		"Restorative mastery uses one actual six-HP tile heal and grants Guard to its recipient.")
	var healthy := _sim([[_tile("phase_needle", 0)], []], ["apothecary", "warden"], ["six_healthy_party", ""])
	healthy.units[1].hp = 80
	_step_to(healthy, BEAT)
	_check(_hits(healthy, "phase_needle")[0].amount == _scaled(_hits(healthy, "phase_needle")[0], 14),
		"Healthy-party mastery tests every living hero against the real eighty-percent threshold.")
	var triad := _sim([[_tile("phase_needle", 0), _tile("shot", 1), _tile("fault_cleaver", 3), _tile("keystone_blow", 6)]], ["rune_smith"], ["six_width_triad"])
	_step_to(triad, 11 * BEAT)
	var triad_hit: Dictionary = _hits(triad, "keystone_blow")[0]
	_check(triad_hit.amount == _scaled(triad_hit, 57), "Width-triad mastery adds eight after three earlier widths, preserving the original five-damage rune passive.")
	var quick := _sim([[_tile("phase_needle", 0), _tile("phase_needle", 1)]], ["rune_smith"], ["six_quick_guard"])
	_step_to(quick, 2 * BEAT)
	_check(quick.units[0].guard == 5, "Quick Guard rewards only the first actual one-width primary contact per loop.")
	var area := _sim([[_tile("meteor_seal", 0)]], ["hexwright"], ["six_lonely_hit"])
	_enemy(area, Vector2(420, 120))
	var isolated := _enemy(area, Vector2(590, 260))
	_step_to(area, 5 * BEAT)
	var area_hits := _hits(area, "meteor_seal").filter(func(event: Dictionary): return event.target == isolated.id)
	_check(area_hits.size() == 1 and area_hits[0].amount == 42 and not area.units[0].has("mastery_loop"),
		"A legacy core AoE neighbor cannot spend a primary-only mastery when the selected primary does not qualify.")


func _check_reset() -> void:
	var sim := _sim([[_tile("twin_hex", 0)], [_tile("prism_tonic_upgrade_legendary_power", 0)]], ["hexwright", "apothecary"])
	_enemy(sim, Vector2(600, 260))
	_step_to(sim, 2 * BEAT)
	_check(sim.units[0].has("six_link") and sim.units[1].has("six_note"), "A party can hold separate finite linked and medicine states.")
	sim.start([[_tile("phase_needle", 0)]], "solo", {"heroes": [{"hero": "rune_smith"}]})
	_check(sim.tick == 0 and sim.units.all(func(unit: Dictionary):
		return not unit.has("six_link") and not unit.has("six_note") and not unit.has("six_lattices") and not unit.has("six_widths")),
		"Starting or retrying a battle clears all six-school banks, histories and charges.")


func _sim(lanes: Array, classes: Array, mastery_triggers: Array = []) -> Sim:
	var heroes: Array = []
	for index in range(classes.size()):
		var hero_id: String = classes[index]
		var trigger: String = mastery_triggers[index] if index < mastery_triggers.size() else ""
		var mastery_id := ""
		for option: Dictionary in Masteries.options(hero_id):
			if option.trigger == trigger:
				mastery_id = option.id
		heroes.append({"hero": hero_id, "mastery": mastery_id})
	var sim := Sim.new()
	sim.start(lanes, "solo", {"seed": 42, "encounter": "opening", "heroes": heroes})
	for unit: Dictionary in sim.units:
		unit.speed = 0.0
		unit.next_attack = 99999
		unit.impulse = Vector2.ZERO
		unit.velocity = Vector2.ZERO
		unit.pos = Vector2(300, 260 + 45 * int(unit.get("lane", 0))) if unit.side == "hero" else Vector2(420, 260)
		unit.prev_pos = unit.pos
		if unit.side == "enemy":
			unit.hp = 100000
			unit.max_hp = 100000
	return sim


func _owner(base: String) -> String:
	for hero: String in Tiles.BY_CLASS:
		if base in Tiles.BY_CLASS[hero]:
			return hero
	return "warden"


func _enemy(sim: Sim, point: Vector2) -> Dictionary:
	sim._add_campaign_enemy("scout", point)
	var enemy: Dictionary = sim.units.back()
	enemy.hp = 100000
	enemy.max_hp = 100000
	enemy.speed = 0.0
	enemy.next_attack = 99999
	return enemy


func _tile(id: String, start: int, target := "nearest") -> Dictionary:
	return {"id": id, "start": start, "target": target}


func _step_to(sim: Sim, until: int, batch := 1) -> void:
	while sim.tick < until and sim.outcome.is_empty():
		for index in range(mini(batch, until - sim.tick)):
			sim.step()


func _hits(sim: Sim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "hit" and event.tile == id)


func _secondary(sim: Sim, id: String, contact := "") -> Array:
	return _hits(sim, id).filter(func(event: Dictionary): return event.get("six_secondary", false) \
		and (contact.is_empty() or event.get("six_contact", "") == contact))


func _heals(sim: Sim, id: String) -> Array:
	return sim.trace.filter(func(event: Dictionary): return event.kind == "heal" and event.tile == id)


func _scaled(hit: Dictionary, base: int) -> int:
	return roundi(base * Sim.CRITICAL_DAMAGE_MULTIPLIER) if hit.get("critical", false) else base


func _check(passed: bool, message: String) -> void:
	if not passed:
		failures.append(message)
