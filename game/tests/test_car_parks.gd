extends "res://tests/helper.gd"

# Car parks: driveway you lay, car spaces on it, and the lane map the game works out from them.


# Puts something straight into the world, finished, without anyone building it. Gives its id.
func put(what: String, cell: Vector2i, turn := 0, extra := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": turn, "left": 0}.merged(extra, true)})
	return id


# Driveway over every cell from one corner to the other, both included.
func pave(from: Vector2i, to: Vector2i) -> void:
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			put("driveway", Vector2i(x, y))


func here(what: String, cell: Vector2i, turn := 0) -> String:
	return Homestead.why_not_here(land.state, what, cell, turn, [])


func fresh() -> void:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]


# Driveway and car spaces as builds, and the rules for the strip.

func test_driveway_goes_on_land_and_across_the_strip(t):
	fresh()
	land.stand(SAM, Vector2(10.5, 0.5))
	for y in [0, -1, -2]:
		t.ok(build(SAM, "driveway", Vector2i(10, y)) > 0, "driveway at y %d" % y)
	t.eq(here("crate", Vector2i(10, 0)), Homestead.NOT_CLEAR, "nothing else goes on it")
	t.eq(here("gravel_path", Vector2i(10, 0)), Homestead.NOT_CLEAR, "not even a path")
	t.eq(here("driveway", Vector2i(10, 0)), Homestead.NOT_CLEAR, "or more driveway")
	t.eq(here("driveway", Vector2i(10, -3)), Homestead.NOT_CLEAR, "and never on the road")


func test_a_crossing_is_at_most_8_wide(t):
	fresh()
	pave(Vector2i(10, -2), Vector2i(17, -2))
	t.eq(here("driveway", Vector2i(18, -2)), Parking.CROSS_ONLY, "a ninth column")
	t.eq(here("driveway", Vector2i(18, -1)), Parking.CROSS_ONLY, "in the other row too")
	t.eq(here("driveway", Vector2i(9, -1)), Parking.CROSS_ONLY, "or the other end")
	t.eq(here("driveway", Vector2i(12, -1)), "", "inside it is fine")


func test_planned_crossings_count(t):
	fresh()
	for x in range(10, 18):
		land.change({"do": "wanted", "id": land.state.next_id, "want": {"what": "driveway", "cell": Vector2i(x, -2), "turn": 0, "by": SAM}})
	t.eq(here("driveway", Vector2i(18, -2)), Parking.CROSS_ONLY, "plans add up to a crossing too")


func test_crossings_keep_apart(t):
	fresh()
	pave(Vector2i(10, -2), Vector2i(13, -2))
	t.eq(here("driveway", Vector2i(16, -2)), Parking.KEEP_APART, "two columns between")
	t.eq(here("driveway", Vector2i(18, -2)), "", "four is enough")


func test_bays_leave_room_to_turn(t):
	fresh()
	put("driveway", Vector2i(20, -2))
	t.eq(here("long_bay", Vector2i(22, -2), 1), Parking.ROOM_TO_TURN, "a bay right beside it")
	t.eq(here("long_bay", Vector2i(23, -2), 1), "", "two columns away")
	put("long_bay", Vector2i(23, -2), 1)
	t.eq(here("driveway", Vector2i(21, -2)), Parking.ROOM_TO_TURN, "and driveway can't come up to a bay")


func test_a_car_space_goes_on_driveway(t):
	fresh()
	t.eq(here("car_space", Vector2i(10, 4)), Parking.ON_DRIVEWAY, "on grass")
	pave(Vector2i(10, 4), Vector2i(11, 7))
	t.eq(here("car_space", Vector2i(10, 4)), "", "on driveway")
	t.eq(here("car_space", Vector2i(10, 5)), Parking.ON_DRIVEWAY, "hanging off the end")
	t.eq(here("car_space", Vector2i(10, -2)), Parking.ON_LAND, "on the roadside")
	put("car_space", Vector2i(10, 4))
	t.eq(here("car_space", Vector2i(10, 4)), Homestead.NOT_CLEAR, "not on another")


func test_driveway_under_a_space_stays(t):
	fresh()
	land.stand(SAM, Vector2(11.0, 6.0))
	pave(Vector2i(10, 4), Vector2i(11, 7))
	var under: int = land.state.next_id - 1
	var space := put("car_space", Vector2i(10, 4))
	t.eq(land.request(SAM, "take_down", {"id": under}), Parking.SPACE_ON_IT, "can't take it up")
	t.eq(land.request(SAM, "move", {"id": under, "cell": Vector2i(12, 7), "turn": 0}), Parking.SPACE_ON_IT, "or move it")
	t.eq(land.request(SAM, "take_down", {"id": space}), "", "the space comes up")
	t.eq(land.request(SAM, "move", {"id": under, "cell": Vector2i(12, 7), "turn": 0}), "", "then it moves")
	t.eq(land.request(SAM, "take_down", {"id": under}), "", "and comes up")


func test_no_floor_over_driveway(t):
	fresh()
	put("driveway", Vector2i(10, 4))
	t.eq(Carpentry.why_not(land.state, "timber_floor", Edges.of_cell(Vector2i(10, 4)), []), Parking.TAKE_UP_FIRST, "floor on driveway")
	t.eq(Carpentry.why_not(land.state, "timber_floor", Edges.of_cell(Vector2i(11, 4)), []), "", "beside it")


func test_no_driveway_on_a_planned_floor(t):
	fresh()
	land.change({"do": "plans", "list": [Edges.of_cell(Vector2i(12, 12))], "what": "timber_floor", "by": SAM})
	t.eq(here("driveway", Vector2i(12, 12)), Parking.FLOOR_PLANNED, "a floor's planned")
	t.eq(here("driveway", Vector2i(13, 12)), "", "beside it")
	pave(Vector2i(14, 10), Vector2i(15, 13))
	land.change({"do": "plans", "list": [Edges.of_cell(Vector2i(15, 13))], "what": "timber_floor", "by": SAM})
	t.eq(here("car_space", Vector2i(14, 10)), Parking.FLOOR_PLANNED, "nor a car space")


func test_the_parking_bay_leaves_the_menu(t):
	fresh()
	t.eq(Things.builds_in("Parking"), ["driveway", "car_space", "long_bay"], "the Parking tab")
	t.ok(Things.is_retired("parking_bay"), "retired")
	land.stand(SAM, Vector2(14.0, 0.5))
	var bay := build(SAM, "parking_bay", Vector2i(12, -2), 1)
	t.ok(bay > 0, "an old bay still builds")
	t.eq(land.request(SAM, "move", {"id": bay, "cell": Vector2i(13, -2), "turn": 1}), "", "and moves")
	t.ok(bay in Parking.usable(land.state, "car"), "and cars use it")


func test_the_roadside_keeps_clear_of_crossings(t):
	fresh()
	pave(Vector2i(30, -2), Vector2i(31, -1))
	var ends: Array = Parking.driveway_ends(land.state).keys()
	ends.sort()
	t.eq(ends, [28, 29, 30, 31, 32, 33], "the crossing and room to turn")
	var clear := Parking.kept_clear(land.state)
	t.ok(ends.all(func(x: int) -> bool: return clear.has(x)), "all kept clear")
	var marks_only := Parking.kept_clear(land.state, true, false)
	t.ok(ends.all(func(x: int) -> bool: return not marks_only.has(x)), "it goes with the paths")


func test_the_truck_blames_a_crossing(t):
	fresh()
	t.ok(Parking.has_room_for(land.state, "truck"), "room by the sign to begin with")
	# Crossings as wide and as close as they may be, all along where it looks, leave nowhere between them.
	for x in range(16, 72, 12):
		pave(Vector2i(x, -2), Vector2i(x + 7, -2))
	t.ok(not Parking.has_room_for(land.state, "truck"), "none once they're in")
	var truck := land.traffic.add(true, "truck")
	t.eq(land.traffic._why_no_room(truck, Plot.START.x, true), Orders.NO_PARKING_PATHS, "the crossing gets the blame")


func test_driveway_isnt_built_behind(t):
	fresh()
	put("driveway", Vector2i(20, 1))
	t.ok(Parking.is_clear_behind(land.state, 20.5, "car"), "driveway is ground, like a path")
