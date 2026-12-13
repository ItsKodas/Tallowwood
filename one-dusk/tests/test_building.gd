const CREW := {"Sam": "cook", "Alex": "fire", "Jo": "grower", "Kit": "yard", "Robin": "builder"}
const BENCH_CELL := Vector2i(10, 10)
const PLANKS_ARE_SHORT := "A bench takes 4 planks and we've only got %d."


func everyone_ready(w: World) -> void:
	for player in w.state.players:
		w.request(player, "ready", {"phase": w.state.phase})

func prep() -> World:
	var w := World.start(1, CREW)
	everyone_ready(w)
	return w

func to_dusk(w: World) -> World:
	for press in 3:
		if w.state.phase != "dusk":
			everyone_ready(w)
	return w

func dusk() -> World:
	return to_dusk(World.start(1, CREW))

# Dusk ends early once nobody's left to come (R34), so this keeps it going to the last second.
func keep_dusk_going(w: World) -> void:
	w.state.yard.coming.append(Evenings.day(1, 1, 5).vehicles.back().merged({"arrives": 239.0, "number": 99, "col": false, "from_sign": false, "loose": false}, true))

func next_prep(w: World) -> void:
	to_dusk(w)
	w.tick(Tuning.DUSK_SECONDS - w.state.clock)
	everyone_ready(w)

func refused(t, w: World, player: String, action: String, args: Variant, why: String, note: String) -> void:
	var before := w.snapshot()
	t.eq(w.request(player, action, args), {"ok": false, "why": why}, note)
	t.eq(w.state, before, note + " changes nothing")

func accepted(t, w: World, player: String, action: String, args: Dictionary, note: String) -> void:
	t.eq(w.request(player, action, args), {"ok": true, "why": ""}, note)

func bench(w: World, cell := BENCH_CELL) -> Dictionary:
	return w.request("Robin", "build", {"what": "bench", "cell": cell})

func planned(w: World, kind: String, loose := false) -> Dictionary:
	return w.state.yard.coming.filter(func(v): return v.kind == kind and v.loose == loose)[0]

# Makes this the only vehicle still to come, parks it, and returns whoever got out.
func park_only(w: World, vehicle: Dictionary, square: int) -> Array:
	vehicle.arrives = w.state.clock
	w.state.yard.coming = [vehicle]
	w.tick(0.25)
	var id: int = w.state.yard.vehicles.back().id
	w.request("Kit", "park", {"vehicle": id, "square": square})
	return w.state.yard.diners.filter(func(d): return d.vehicle == id)

func park_new(w: World, kind: String, square: int, diners := 0) -> Array:
	var vehicle: Dictionary = dusk().state.yard.coming.filter(func(v): return v.kind == kind).front().merged({"loose": false}, true)
	if diners > 0:
		vehicle.wants = vehicle.wants.slice(0, diners)
	return park_only(w, vehicle, square)

func patience_of(diners: Array) -> Array:
	return diners.map(func(d): return ceilf(d.patience))

func finish(w: World, diners: Array) -> void:
	for diner in diners:
		w.state.yard.diners.filter(func(d): return d.id == diner.id)[0].served = true

func vehicle_ids(w: World) -> Array:
	return w.state.yard.vehicles.map(func(v): return v.id)

# Dusk with a loose-boarded vehicle parked at square 1.
func with_loose_parked() -> Dictionary:
	var w := dusk()
	var loose: Dictionary = w.state.yard.coming.filter(func(v): return v.loose)[0]
	var diners := park_only(w, loose, 1)
	return {"w": w, "id": w.state.yard.vehicles.back().id, "diners": diners}


# Parking.

func test_parking_adds_three_squares(t):
	var w := prep()
	t.eq(w.state.wood.planks, 8, "morning planks")
	accepted(t, w, "Robin", "build", {"what": "parking", "cell": Vector2i.ZERO}, "build parking")
	t.eq(w.state.yard.squares, 11, "three more squares"); t.eq(w.state.wood.planks, 0, "8 planks spent")
	t.eq(w.state.builds, [{"what": "parking", "cell": Layout.yard_cell(9), "by": "Robin"}], "recorded at the first new square")
	to_dusk(w)
	w.state.yard.coming = []
	var semi := park_new(w, "semi", 9)
	t.eq(semi.size(), 1, "a semi fits on the new end of the row")

func test_parking_once_a_day(t):
	var w := prep()
	accepted(t, w, "Robin", "build", {"what": "parking", "cell": Vector2i.ZERO}, "first")
	w.state.wood.planks = 20
	refused(t, w, "Kit", "build", {"what": "parking", "cell": Vector2i.ZERO}, "The yard's already stretched for today.", "second")
	next_prep(w)
	accepted(t, w, "Kit", "build", {"what": "parking", "cell": Vector2i.ZERO}, "the next day")
	t.eq(w.state.yard.squares, 14, "six more in all"); t.eq(w.state.builds.size(), 2, "both recorded")

func test_parking_ignores_the_cell(t):
	var w := prep()
	accepted(t, w, "Robin", "build", {"what": "parking", "cell": Vector2i(-50, 9999)}, "wherever")
	t.eq(w.state.yard.squares, 11, "built")

func test_parking_stops_where_the_yard_row_does(t):
	var w := prep()
	w.state.yard.squares = Layout.max_squares() - 2
	refused(t, w, "Robin", "build", {"what": "parking", "cell": Vector2i.ZERO}, "The yard can't stretch any further.", "no room")

func test_not_enough_planks_for_parking(t):
	var w := prep()
	w.state.wood.planks = 7
	refused(t, w, "Robin", "build", {"what": "parking", "cell": Vector2i.ZERO}, "Parking takes 8 planks and we've only got 7.", "short")


# Benches.

func test_bench_seats_three(t):
	var w := prep()
	accepted(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, "build")
	t.eq(w.state.wood.planks, 4, "4 planks spent")
	t.eq(w.state.builds, [{"what": "bench", "cell": BENCH_CELL, "by": "Robin"}], "recorded")
	to_dusk(w)
	var seated := park_new(w, "caravan", 1) + park_new(w, "caravan", 3)
	t.eq(patience_of(seated), [120.0, 120.0, 120.0, 90.0], "the first three wait longer, the fourth doesn't")
	t.eq(seated.map(func(d): return d.bench), [true, true, true, false], "who sits")

func test_no_bench_no_extra_wait(t):
	var w := dusk()
	t.eq(patience_of(park_new(w, "caravan", 1)), [90.0, 90.0], "plain wait")

func test_a_bench_seat_is_used_again(t):
	var w := prep()
	bench(w)
	to_dusk(w)
	var first := park_new(w, "caravan", 1) + park_new(w, "ute", 3, 1)
	t.eq(first.map(func(d): return d.bench), [true, true, true], "all three seats taken")
	var waiting := park_new(w, "ute", 4)
	t.eq(patience_of(waiting), [90.0, 90.0], "no seat free for the next ute")
	finish(w, [first[0]])
	t.eq(waiting.map(func(d): return d.bench), [false, false], "nobody already waiting moves to a seat")
	t.eq(patience_of(park_new(w, "ute", 5)), [120.0, 90.0], "the freed seat goes to the next to arrive")

func test_a_diner_who_gives_up_frees_a_seat(t):
	var w := prep()
	bench(w)
	to_dusk(w)
	var first := park_new(w, "caravan", 1) + park_new(w, "ute", 3, 1)
	w.state.yard.diners.filter(func(d): return d.id == first[0].id)[0].patience = 0.0
	t.eq(patience_of(park_new(w, "ute", 4))[0], 120.0, "the seat is free again")

func test_two_benches_seat_six(t):
	var w := prep()
	accepted(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, "first")
	accepted(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL + Vector2i.RIGHT}, "second")
	t.eq(w.state.wood.planks, 0, "all 8 planks gone")
	to_dusk(w)
	var seated := park_new(w, "caravan", 1) + park_new(w, "caravan", 3) + park_new(w, "caravan", 5) + park_new(w, "ute", 7)
	t.eq(patience_of(seated), [120.0, 120.0, 120.0, 120.0, 120.0, 120.0, 90.0, 90.0], "six seats for eight diners")

func test_a_bench_built_at_dusk_seats_only_those_who_come_after(t):
	var w := prep()
	bench(w, Vector2i(11, 10))
	w.state.wood.planks = 4
	to_dusk(w)
	var early := park_new(w, "caravan", 1) + park_new(w, "ute", 3, 1)
	w.state.wood.planks = 4
	accepted(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, "a second bench in dusk")
	t.eq(patience_of(early), [120.0, 120.0, 120.0], "the first bench's seats")
	t.eq(patience_of(park_new(w, "caravan", 4)), [120.0, 120.0], "the new bench's seats")

func test_the_bell_hold_pauses_a_benched_diners_patience(t):
	var w := prep()
	bench(w)
	to_dusk(w)
	var diner: Dictionary = park_new(w, "ute", 1)[0]
	w.request("Jo", "bell")
	accepted(t, w, "Jo", "take_order", {"diner": diner.id}, "order during the hold")
	w.tick(60.0)
	t.eq(w.state.yard.diners.filter(func(d): return d.id == diner.id)[0].patience, 120.0, "untouched through the hold")
	w.tick(10.0)
	t.near(w.state.yard.diners.filter(func(d): return d.id == diner.id)[0].patience, 110.0, "running again")

func test_not_enough_planks(t):
	var w := prep()
	w.state.wood.planks = 3
	refused(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, PLANKS_ARE_SHORT % 3, "three planks")
	w.state.wood.planks = 0
	refused(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, PLANKS_ARE_SHORT % 0, "none")

func test_cannot_build_on_something(t):
	var w := prep()
	var blocked := {
		"the pot": Layout.STATIONS.sauce_pot.position, "the pass": Layout.STATIONS.pass.position,
		"the Sign": Layout.STATIONS.sign.position, "the roadside drop": Layout.STATIONS.drop.position,
		"the road": Layout.ROAD.position, "a yard square": Layout.yard_cell(1),
		"a yard square not built yet": Layout.yard_cell(Layout.max_squares()),
	}
	for name in blocked:
		refused(t, w, "Robin", "build", {"what": "bench", "cell": blocked[name]}, "Benches go out the front.", name)
	for cell in [Vector2i(-1, 5), Vector2i(Tuning.GRID_WIDTH, 5), Vector2i(5, Tuning.GRID_HEIGHT), Vector2i(5, -1), Vector2i(2147483647, 0)]:
		refused(t, w, "Robin", "build", {"what": "bench", "cell": cell}, "That's off the map.", "off the map %s" % cell)
	accepted(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, "free ground")
	refused(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, "There's something there already.", "on another bench")

func test_nothing_is_built_without_a_good_reason(t):
	var w := prep()
	var bad := [
		{"what": "tower", "cell": BENCH_CELL}, {"what": "", "cell": BENCH_CELL}, {"what": "bench", "cell": Vector2.ZERO},
		{"what": "bench", "cell": [10, 10]}, {"what": "bench", "cell": null}, {"what": "bench"}, {"what": 4, "cell": BENCH_CELL},
		{"cell": BENCH_CELL}, {}, "bench", null, [], 7,
	]
	for args in bad:
		var before := w.snapshot()
		var answer := w.request("Robin", "build", args)
		t.eq(answer.ok, false, "refused %s" % str(args))
		t.eq(w.state, before, "unchanged %s" % str(args))

func test_building_is_for_prep_dusk_and_practice(t):
	var w := World.start(1, CREW)
	w.state.wood.planks = 20
	refused(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, "Nothing moves until everyone's ready.", "pause")
	w.state.phase = "practice"
	accepted(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL}, "practice")
	w.state.phase = "pause"
	to_dusk(w)
	accepted(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL + Vector2i.DOWN}, "dusk")
	end_dusk_and_stop(w)
	refused(t, w, "Robin", "build", {"what": "bench", "cell": BENCH_CELL + Vector2i(2, 0)}, "That's the evening done.", "over")

func end_dusk_and_stop(w: World) -> void:
	w.state.day = w.state.last_day
	w.tick(Tuning.DUSK_SECONDS - w.state.clock)

func test_builds_stay_for_the_next_day(t):
	var w := prep()
	bench(w)
	next_prep(w)
	t.eq(w.state.builds.size(), 1, "still there"); t.eq(w.state.builds[0].by, "Robin", "still credited")
	refused(t, w, "Kit", "build", {"what": "bench", "cell": BENCH_CELL}, "There's something there already.", "still occupied")


# Planks.

func test_extra_planks_once_a_day(t):
	var w := prep()
	accepted(t, w, "Sam", "buy", {"item": "planks"}, "first")
	t.eq(w.state.wood.planks, 12, "4 more"); t.eq(w.state.money, 28, "$12 paid")
	refused(t, w, "Sam", "buy", {"item": "planks"}, "No more planks on offer today.", "second")
	next_prep(w)
	accepted(t, w, "Sam", "buy", {"item": "planks"}, "the next day")
	t.eq(w.state.money, 16 + w.state.tonight.takings, "$12 paid again")

func test_planks_cost_money(t):
	var w := prep()
	w.state.money = 11
	refused(t, w, "Sam", "buy", {"item": "planks"}, "Planks are $12 and we've only got $11.", "short")
	w.state.money = 12
	accepted(t, w, "Sam", "buy", {"item": "planks"}, "exactly enough")
	t.eq(w.state.money, 0, "spent")

func test_planks_are_kept_overnight(t):
	var w := prep()
	t.eq(w.request("Sam", "buy", {"item": "planks"}).ok, true, "bought")
	next_prep(w)
	t.eq(w.state.wood.planks, 20, "12 and then 8 more")
	next_prep(w)
	t.eq(w.state.wood.planks, 28, "and kept again")

func test_buying_planks_works_in_dusk_too(t):
	var w := dusk()
	accepted(t, w, "Sam", "buy", {"item": "planks"}, "dusk")
	t.eq(w.state.wood.planks, 12, "added")


# Loose tray boards.

func test_loose_boards_each_dusk_same_every_run(t):
	# The first evening's small day 1 hasn't always enough vehicles between Col's and the last.
	var how_many := {1: {2: 1, 3: 2, 4: 2, 5: 3, 6: 4}, 2: {2: 2, 3: 2, 4: 4, 5: 4, 6: 4}}
	for day in how_many:
		for players in how_many[day]:
			var crew := {}
			for i in players:
				crew["P%d" % i] = ""
			var w := World.start(1, crew)
			w.state.day = day
			Yard.morning(w)
			var coming: Array = w.state.yard.coming
			var loose: Array = coming.filter(func(v): return v.loose)
			var note := "%d players, day %d" % [players, day]
			t.eq(loose.size(), how_many[day][players], note + " how many")
			t.eq(loose.any(func(v): return v.col), false, note + " never Col's")
			t.eq(loose.has(coming.back()), false, note + " never the last to arrive")
			var kinds := {}
			for vehicle in loose:
				kinds[vehicle.kind] = true
			t.eq(kinds.size(), mini(loose.size(), 3), note + " mixed kinds")
			var again := World.start(1, crew)
			again.state.day = day
			Yard.morning(again)
			t.eq(again.state.yard.coming.map(func(v): return v.loose), coming.map(func(v): return v.loose), note + " same every run")

func test_everyone_can_see_who_is_loose_once_they_arrive(t):
	var w := dusk()
	t.eq(w.view_for_players().yard.has("coming"), false, "not before")
	var seen := {}
	var every_one_says := true
	for i in 34:
		w.tick(5.0)
		for vehicle in w.view_for_players().yard.vehicles:
			seen[vehicle.id] = vehicle.loose
			every_one_says = every_one_says and vehicle.has("loose")
	t.eq(seen.values().filter(func(loose): return loose).size(), 3, "three show as loose")
	t.eq(every_one_says, true, "every vehicle says")

func test_the_signs_ute_is_never_loose(t):
	var w := World.start(1, CREW)
	w.request("Robin", "set_sign", {"line": "HEARTY FEEDS"})
	to_dusk(w)
	t.eq(w.state.yard.coming.filter(func(v): return v.from_sign).map(func(v): return v.loose), [false], "plain")

func test_an_unpatched_vehicle_stays_40_seconds_longer(t):
	var parked := with_loose_parked()
	var w: World = parked.w
	var id: int = parked.id
	keep_dusk_going(w)
	finish(w, parked.diners)
	w.tick(Tuning.LEAVE_AFTER_SECONDS + Tuning.LOOSE_BOARD_EXTRA_SECONDS - 1.0)
	t.eq(vehicle_ids(w).has(id), true, "still there at 84 s")
	w.tick(2.0)
	t.eq(vehicle_ids(w).has(id), false, "gone after 85 s")

func test_patch_pays_10_and_frees_the_spot(t):
	var parked := with_loose_parked()
	var w: World = parked.w
	var id: int = parked.id
	keep_dusk_going(w)
	finish(w, parked.diners)
	var money: int = w.state.money
	w.take_events()
	accepted(t, w, "Jo", "patch", {"vehicle": id}, "patch")
	t.eq(w.state.money, money + 10, "$10 into money"); t.eq(w.state.tonight.takings, 10, "and takings")
	var event: Dictionary = w.take_events().filter(func(e): return e.type == "patched")[0]
	t.eq([event.vehicle, event.by, event.pay], [id, "Jo", 10], "the event")
	w.tick(Tuning.LEAVE_AFTER_SECONDS - 1.0)
	t.eq(vehicle_ids(w).has(id), true, "there at 44 s")
	w.tick(2.0)
	t.eq(vehicle_ids(w).has(id), false, "gone at 45 s, 40 s sooner")
	t.eq(w.state.yard.vehicles.filter(func(v): return v.square == 1), [], "square 1 is free")

func test_a_vehicle_can_be_patched_once(t):
	var parked := with_loose_parked()
	var w: World = parked.w
	accepted(t, w, "Jo", "patch", {"vehicle": parked.id}, "first")
	refused(t, w, "Kit", "patch", {"vehicle": parked.id}, "That tray board's fine.", "second")
	t.eq(w.state.money, Tuning.START_MONEY + 10, "paid once")

func test_patch_is_credited_in_last_night(t):
	var parked := with_loose_parked()
	var w: World = parked.w
	w.request("Jo", "patch", {"vehicle": parked.id})
	var kind: String = w.state.yard.vehicles.back().kind
	w.tick(Tuning.DUSK_SECONDS - w.state.clock)
	t.eq(w.state.last_night.patches, [{"vehicle": kind, "col": false, "by": "Jo"}], "who did it")
	t.eq(w.state.last_night.takings, 10, "in takings")
	t.eq(w.state.tonight.patches, [], "a clean page")

func test_patching_in_the_last_45_seconds(t):
	var w := dusk()
	var loose: Dictionary = w.state.yard.coming.filter(func(v): return v.loose).front()
	w.tick(Tuning.DUSK_SECONDS - 44.0 - w.state.clock)
	loose.arrives = w.state.clock
	var id: int = park_only(w, loose, 1)[0].vehicle
	var money: int = w.state.money
	accepted(t, w, "Jo", "patch", {"vehicle": id}, "late patch")
	t.eq(w.state.money, money + 10, "still pays")
	w.tick(Tuning.DUSK_SECONDS - w.state.clock)
	t.eq(w.state.phase, "pause", "dusk ended cleanly"); t.eq(w.state.last_night.patches.size(), 1, "and counted")

func test_cannot_patch_what_cannot_be_patched(t):
	var w := dusk()
	w.tick(1.0)
	var semi: Dictionary = w.state.yard.vehicles[0]
	accepted(t, w, "Kit", "park", {"vehicle": semi.id, "square": 1}, "park Col")
	refused(t, w, "Jo", "patch", {"vehicle": semi.id}, "That tray board's fine.", "Col's, parked or not")
	var on_road := dusk()
	var loose: Dictionary = on_road.state.yard.coming.filter(func(v): return v.loose)[0]
	loose.arrives = on_road.state.clock
	on_road.tick(0.25)
	var road_id: int = on_road.state.yard.vehicles.filter(func(v): return v.loose)[0].id
	refused(t, on_road, "Jo", "patch", {"vehicle": road_id}, "They're still on the road.", "not parked yet")
	refused(t, on_road, "Jo", "patch", {"vehicle": 9999}, "They've gone.", "unknown")

func test_patch_refuses_bad_input(t):
	var parked := with_loose_parked()
	var w: World = parked.w
	for args in [{}, {"vehicle": "1"}, {"vehicle": 1.0}, {"vehicle": null}, {"vehicle": Vector2i.ZERO}, "x", null, 3]:
		var before := w.snapshot()
		t.eq(w.request("Jo", "patch", args).ok, false, "refused %s" % str(args))
		t.eq(w.state, before, "unchanged %s" % str(args))
	var bad_phase := prep()
	t.eq(bad_phase.request("Jo", "patch", {"vehicle": 1}).ok, false, "not in prep")

func test_patching_while_waiting_does_not_cut_a_stay_short(t):
	var parked := with_loose_parked()
	var w: World = parked.w
	keep_dusk_going(w)
	finish(w, parked.diners)
	w.tick(60.0)
	accepted(t, w, "Jo", "patch", {"vehicle": parked.id}, "patched with 25 s to go")
	t.eq(vehicle_ids(w).has(parked.id), true, "still here this instant")
	w.tick(0.25)
	t.eq(vehicle_ids(w).has(parked.id), false, "gone, as it would have been")


# What players may see, and what saves.

func test_credit_stays_out_of_the_view(t):
	var parked := with_loose_parked()
	var w: World = parked.w
	bench(w)
	w.request("Jo", "patch", {"vehicle": parked.id})
	var view := w.view_for_players()
	t.eq(view.builds, [{"what": "bench", "cell": BENCH_CELL}], "the build, unsigned")
	t.eq(view.tonight.patches, [{"vehicle": "caravan", "col": false}], "the patch, unsigned")
	var event: Dictionary = w.take_events().filter(func(e): return e.type == "patched")[0]
	t.eq(w.event_for_players(event).has("by"), false, "the event, unsigned")
	t.eq(w.state.builds[0].by, "Robin", "the host still knows")

func test_the_state_survives_being_saved(t):
	var w := prep()
	bench(w)
	w.state.wood.planks = 20
	accepted(t, w, "Robin", "build", {"what": "parking", "cell": Vector2i.ZERO}, "parking")
	w.request("Sam", "buy", {"item": "planks"})
	to_dusk(w)
	w.tick(30.0)
	var loaded := World.from_snapshot(bytes_to_var(var_to_bytes(w.snapshot())))
	t.eq(loaded.state, w.state, "same state")
	t.eq(loaded.state.builds[0].cell, BENCH_CELL, "a Vector2i, still")
	refused(t, loaded, "Kit", "build", {"what": "bench", "cell": BENCH_CELL}, "There's something there already.", "still knows the bench")
	refused(t, loaded, "Kit", "build", {"what": "parking", "cell": Vector2i.ZERO}, "The yard's already stretched for today.", "still knows today")
	loaded.tick(60.0); w.tick(60.0)
	t.eq(loaded.state, w.state, "carries on the same")

func test_benches_only_go_in_the_bench_area(t):
	var area := Layout.BENCH_AREA
	var w := prep()
	w.state.wood.planks = 100
	for cell in [area.position + Vector2i.LEFT, area.position + Vector2i.UP, area.end, Vector2i(area.end.x, area.position.y), Vector2i(area.position.x, area.end.y), Vector2i(5, 5)]:
		refused(t, w, "Robin", "build", {"what": "bench", "cell": cell}, "Benches go out the front.", "outside the area %s" % cell)
	for cell in [area.position, area.end - Vector2i.ONE, Vector2i(area.end.x - 1, area.position.y), Vector2i(area.position.x, area.end.y - 1)]:
		accepted(t, w, "Robin", "build", {"what": "bench", "cell": cell}, "inside the area %s" % cell)
