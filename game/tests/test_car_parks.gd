extends "res://tests/helper.gd"

# These keep to the clock, so they run on their own, after the rest (see tests/run.gd).
const RUN_ALONE := ["test_driveway_on_the_strip_says_the_cost"]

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
	t.eq(Things.builds_in("Parking"), ["driveway", "asphalt_road", "car_space", "long_bay"], "the Parking tab")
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


# The lane map.

# One car park: a crossing at x 20..25 down to a lane at y 10..15 running x 10..35, 13 spaces below the lane facing up and
# 10 above it facing down, either side of the way in. With a seed, everything's put in a shuffled order. leave is cells
# left without driveway, and no_crossing leaves the way in off the strip.
func sample(seed := -1, leave: Array = [], no_crossing := false) -> void:
	fresh()
	var puts: Array = []
	var cells: Array[Vector2i] = []
	for y in range(-2 if not no_crossing else 0, 10):
		for x in range(20, 26):
			cells.append(Vector2i(x, y))
	for y in range(10, 20):
		for x in range(10, 36):
			cells.append(Vector2i(x, y))
	for y in range(6, 10):
		for x in range(10, 36):
			if x < 20 or x > 25:
				cells.append(Vector2i(x, y))
	for cell in cells:
		if not cell in leave:
			puts.append(["driveway", cell, 0])
	for x in range(10, 36, 2):
		puts.append(["car_space", Vector2i(x, 16), 0])
	for x in [10, 12, 14, 16, 18, 26, 28, 30, 32, 34]:
		puts.append(["car_space", Vector2i(x, 6), 2])
	if seed >= 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		for i in range(puts.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var keep: Variant = puts[i]
			puts[i] = puts[j]
			puts[j] = keep
	for one: Array in puts:
		put(one[0], one[1], one[2])


# The sample with the lane carried on 4 tiles past each end of the rows of spaces, so every space can be used, as in
# test_car_park_route.
func roomy(seed := -1, leave: Array = []) -> void:
	sample(seed, leave)
	pave(Vector2i(6, 10), Vector2i(9, 15))
	pave(Vector2i(36, 10), Vector2i(39, 15))


func map() -> LaneMap:
	return LaneMap.of(land.state)


func space_at(cell: Vector2i) -> Dictionary:
	for build: Dictionary in land.state.builds.values():
		if build.what == "car_space" and build.cell == cell:
			return build
	return {}


func test_lanes_are_the_driveway_left_over(t):
	sample()
	var lanes := map().lanes
	t.ok(not lanes.has(Vector2i(10, 16)), "a space isn't lane")
	t.ok(not lanes.has(Vector2i(11, 8)), "nor above")
	t.eq(lanes.get(Vector2i(15, 12)), 6, "the lane is 6 wide")
	t.eq(lanes.get(Vector2i(22, -2)), 6, "and the way in")


func test_the_sample_is_all_used(t):
	sample()
	var lanes := map()
	t.ok(lanes.spaces.values().all(func(one: Dictionary) -> bool: return one.why == ""), "every space is used")
	t.eq(lanes.usable_spaces(), 23, "all 23")
	t.eq(lanes.openings, [{"from": 20, "to": 26, "wide": 6, "why": ""}], "one way in")
	t.ok(lanes.spaces.values().all(func(one: Dictionary) -> bool: return one.mouth.all(func(cell: Vector2i) -> bool: return lanes.usable.has(cell))), "cars reach every mouth")
	t.eq(lanes.unused_words(), [], "nothing to say")


func test_a_narrow_lane_says_how_wide(t):
	fresh()
	for y in range(-2, 10):
		for x in range(20, 26):
			put("driveway", Vector2i(x, y))
	for y in range(10, 18):
		for x in range(10, 36):
			put("driveway", Vector2i(x, y))
	for x in range(10, 36, 2):
		put("car_space", Vector2i(x, 14), 0)
	t.eq(map().why_unused(space_at(Vector2i(10, 14))), "Two-way needs 6 wide (this is 4)", "the space says")
	t.eq(map().why_at.get(Vector2i(12, 11)), "Two-way needs 6 wide (this is 4)", "and so does the lane")


func test_an_open_area_isnt_a_lane(t):
	fresh()
	for y in range(-2, 10):
		for x in range(20, 26):
			put("driveway", Vector2i(x, y))
	for y in range(10, 20):
		for x in range(15, 25):
			put("driveway", Vector2i(x, y))
	var lanes := map()
	t.eq(lanes.lanes.get(Vector2i(18, 14)), LaneMap.TOO_WIDE, "too wide")
	t.eq(lanes.why_at.get(Vector2i(18, 14)), LaneMap.OPEN_AREA, "says so")
	t.ok(range(10, 20).all(func(y: int) -> bool: return range(15, 25).all(func(x: int) -> bool: return not lanes.usable.has(Vector2i(x, y)))), "none of it's used")
	t.ok(lanes.usable.has(Vector2i(22, 3)), "the way in is")


func test_a_space_facing_grass(t):
	fresh()
	for y in range(30, 34):
		for x in [40, 41]:
			put("driveway", Vector2i(x, y))
	put("car_space", Vector2i(40, 30), 0)
	t.eq(map().why_unused(space_at(Vector2i(40, 30))), LaneMap.NOT_FACING, "its open end faces grass")
	for y in range(-2, 4):
		for x in [10, 11]:
			put("driveway", Vector2i(x, y))
	put("car_space", Vector2i(10, 0), 0)
	t.eq(map().why_unused(space_at(Vector2i(10, 0))), LaneMap.NOT_FACING, "or the roadside")


func test_a_broken_lane_greys_what_it_cut_off(t):
	var gap: Array = []
	for y in range(10, 16):
		gap.append_array([Vector2i(18, y), Vector2i(19, y)])
	sample(-1, gap)
	var lanes := map()
	for build: Dictionary in land.state.builds.values():
		if build.what == "car_space":
			var x: int = build.cell.x
			var want := LaneMap.NO_WAY_IN if x < 18 else LaneMap.NOT_FACING if x == 18 else ""
			t.eq(lanes.why_unused(build), want, "space at %s" % build.cell)
	t.eq(lanes.usable_spaces(), 13, "13 left")
	t.eq(lanes.unused_words(), ["8 spaces unused: no way in", "2 spaces unused: doesn't face a lane"], "the phone's list")
	sample(-1, [Vector2i(15, 12)])
	lanes = map()
	for build: Dictionary in land.state.builds.values():
		if build.what == "car_space":
			var want := LaneMap.two_way_words(5) if build.cell.x <= 14 else ""
			t.eq(lanes.why_unused(build), want, "one tile gone, space at %s" % build.cell)


func test_a_pinch_isnt_a_way(t):
	fresh()
	for y in range(-2, 16):
		for x in range(10, 16):
			put("driveway", Vector2i(x, y))
	for y in range(15, 21):
		for x in range(16, 22):
			put("driveway", Vector2i(x, y))
	var lanes := map()
	t.eq(lanes.lanes.get(Vector2i(15, 15)), 6, "both are lanes")
	t.eq(lanes.lanes.get(Vector2i(16, 15)), 6, "")
	t.ok(not Vector2i(16, 15) in lanes.ways.get(Vector2i(15, 15), []), "but they don't join")
	t.ok(not lanes.usable.has(Vector2i(18, 18)), "so the second isn't reached")
	t.eq(lanes.why_at.get(Vector2i(18, 18)), LaneMap.NO_WAY_IN, "and says so")


func test_no_opening_means_no_way_in(t):
	sample(-1, [], true)
	var lanes := map()
	t.ok(lanes.usable.is_empty(), "nothing's reached")
	t.ok(lanes.spaces.values().all(func(one: Dictionary) -> bool: return one.why == LaneMap.NO_WAY_IN), "no way in")


func test_a_narrow_crossing(t):
	fresh()
	for y in range(-2, 0):
		for x in [10, 11]:
			put("driveway", Vector2i(x, y))
	t.eq(map().openings[0].why, LaneMap.TOO_NARROW, "2 wide")
	for y in range(-2, 0):
		for x in [12, 13]:
			put("driveway", Vector2i(x, y))
	t.eq(map().openings[0].why, LaneMap.two_way_words(4), "4 wide")


func test_arrows_keep_left(t):
	sample()
	var lanes := map()
	var at_12 := lanes.arrows.filter(func(one: Dictionary) -> bool: return is_equal_approx(one.at.x, 12.5))
	t.eq(at_12.filter(func(one: Dictionary) -> bool: return one.way == Vector2.LEFT).map(func(one: Dictionary) -> float: return one.at.y), [14.5], "going left, below the middle")
	t.eq(at_12.filter(func(one: Dictionary) -> bool: return one.way == Vector2.RIGHT).map(func(one: Dictionary) -> float: return one.at.y), [11.5], "going right, above")
	var down := lanes.arrows.filter(func(one: Dictionary) -> bool: return one.way == Vector2.DOWN)
	var up := lanes.arrows.filter(func(one: Dictionary) -> bool: return one.way == Vector2.UP)
	t.ok(not down.is_empty() and not up.is_empty(), "arrows on the way in")
	t.ok(down.all(func(one: Dictionary) -> bool: return one.at.x > 23.0) and up.all(func(one: Dictionary) -> bool: return one.at.x < 23.0), "going in keeps to the bigger x")
	var on_lane := lanes.centre.filter(func(dash: Rect2) -> bool: return dash.position.x < 20.0)
	t.ok(not on_lane.is_empty() and on_lane.all(func(dash: Rect2) -> bool: return is_equal_approx(dash.get_center().y, 13.0)), "dashes down the middle")
	var meet := Rect2(20, 10, 6, 6)
	t.ok(lanes.centre.all(func(dash: Rect2) -> bool: return not meet.encloses(dash)), "no dashes where the lanes meet")
	t.ok(lanes.arrows.all(func(one: Dictionary) -> bool: return not meet.has_point(one.at)), "nor arrows")


func test_same_map_whatever_order_it_was_built(t):
	sample()
	var first := _map_text(map())
	for seed in [1, 2, 3]:
		sample(seed)
		t.eq(_map_text(map()), first, "built in order %d" % seed)


func _map_text(lanes: LaneMap) -> String:
	return var_to_str([lanes.lanes, lanes.ways, lanes.usable, lanes.openings, lanes.spaces, lanes.why_at, lanes.centre, lanes.arrows, lanes.runs])


func test_the_map_is_kept_until_the_layout_changes(t):
	sample()
	var first := map()
	t.ok(is_same(map(), first), "asked twice")
	put("crate", Vector2i(50, 40))
	t.ok(is_same(map(), first), "something else built")
	var tile := -1
	for id: int in land.state.builds:
		if land.state.builds[id].what == "driveway" and land.state.builds[id].cell == Vector2i(22, 3):
			tile = id
	land.change({"do": "build", "id": tile, "build": null})
	t.ok(not is_same(map(), first), "a tile taken up")
	var ghost := {"what": "driveway", "cell": Vector2i(22, 3), "turn": 0}
	var shown := LaneMap.preview(land.state, [ghost])
	t.ok(is_same(LaneMap.preview(land.state, [ghost]), shown), "a preview asked twice")
	t.ok(shown.lanes.has(Vector2i(22, 3)), "with the ghost in")


func test_the_biggest_car_park_is_quick(t):
	var drive: Array[Vector2i] = []
	var spaces: Array[Dictionary] = []
	# Driveway over all of it, and crossings 8 wide with 4 between. Lanes are left at y 0, 14, 28, 42 and 56, 6 deep, with
	# two rows of spaces back to back between, and lanes down both sides.
	for y in range(-2, 66):
		for x in Plot.SIZE.x:
			if y >= 0 or posmod(x, 12) < 8:
				drive.append(Vector2i(x, y))
	for top in range(6, 62, 14):
		for x in range(6, Plot.SIZE.x - 6, 2):
			spaces.append({"cell": Vector2i(x, top), "turn": 0})
			spaces.append({"cell": Vector2i(x, top + 4), "turn": 2})
	for x in range(6, Plot.SIZE.x - 6, 2):
		spaces.append({"cell": Vector2i(x, 62), "turn": 0})
	# The best of three, so a busy PC doesn't fail it: it's the code being timed.
	var lanes: LaneMap
	var took := 1 << 30
	for i in 3:
		var began := Time.get_ticks_usec()
		lanes = LaneMap.make(drive, spaces)
		took = mini(took, Time.get_ticks_usec() - began)
	print("  making the biggest car park's map took %d us (%d spaces usable)" % [took, lanes.usable_spaces()])
	t.ok(lanes.usable_spaces() > 300, "over 300 spaces used: %d" % lanes.usable_spaces())
	t.ok(took < 16000, "made in under 16 ms: %d us" % took)
	fresh()
	var id := 1000
	for cell in drive:
		land.state.builds[id] = {"what": "driveway", "cell": cell, "turn": 0, "left": 0}
		id += 1
	for one in spaces:
		land.state.builds[id] = {"what": "car_space", "cell": one.cell, "turn": one.turn, "left": 0}
		id += 1
	LaneMap.of(land.state)
	var asked := Time.get_ticks_usec()
	LaneMap.of(land.state)
	took = Time.get_ticks_usec() - asked
	print("  asking again took %d us" % took)
	t.ok(took < 1000, "a kept map in under 1 ms: %d us" % took)


# The roadside count while placing.

# A crate and a sign at (20, 1). Nobody drives past.
func open_up() -> void:
	fresh()
	land.stand(SAM, Vector2(22.0, 5.0))
	var crate := build(SAM, "crate", Vector2i(24, 3))
	give(SAM, {"wood": 10})
	land.request(SAM, "store_all", {"id": crate})
	build(SAM, "sign", Vector2i(20, 1))
	till_selling(["wood"], Vector2i(22, 3))


func test_spaces_dont_change_the_roadside_count(t):
	sample()
	var with := Parking.capacity(land.state)
	for id: int in land.state.builds.keys():
		if land.state.builds[id].what == "car_space":
			land.change({"do": "build", "id": id, "build": null})
	t.eq(with, Parking.capacity(land.state), "the roadside count is only the roadside")


func test_tonight_counts_usable_spaces(t):
	roomy()
	t.eq(Parking.tonight(land.state), Parking.capacity(land.state) + 23, "every space in the roomy car park")
	sample()
	var lanes := map()
	var refused := lanes.spaces.keys().filter(func(cell: Vector2i) -> bool: return CarParkRoute.why_not(lanes, cell) != "").size()
	t.eq(refused, 4, "the sample's end spaces")
	t.eq(Parking.tonight(land.state), Parking.capacity(land.state) + 23 - refused, "all but the ones cars can't use")
	for id: int in land.state.builds.keys():
		var build: Dictionary = land.state.builds[id]
		if build.what == "driveway" and build.cell.y < 0:
			land.change({"do": "build", "id": id, "build": null})
	t.eq(Parking.tonight(land.state), Parking.capacity(land.state), "none with the crossing taken up")


func test_the_phone_lists_spaces_cars_cant_use(t):
	sample()
	var lanes := map()
	var ends: Array[Vector2i] = [Vector2i(10, 6), Vector2i(34, 6), Vector2i(10, 16), Vector2i(34, 16)]
	var whys := ends.map(func(cell: Vector2i) -> String: return CarParkRoute.why_not(lanes, cell))
	t.ok(whys.all(func(why: String) -> bool: return why in [LaneMap.NO_WAY_IN, CarParkRoute.NO_WAY_OUT]), "the end spaces say why: %s" % [whys])
	t.eq(lanes.unused_words(), [], "step 1 had nothing against them")
	t.eq(CarParkRoute.unused_words(lanes), LaneMap.words_for(whys), "the phone names their reasons")
	roomy()
	t.eq(CarParkRoute.unused_words(map()), [], "and nothing when every space works")


func test_a_crossing_by_the_sign_costs_roadside(t):
	open_up()
	# Only the stretch right by the sign is left, so a crossing there costs a place. Elsewhere the cars just shift along.
	land.request(SAM, "no_parking", {"from": 0, "to": 17, "is_on": true})
	land.request(SAM, "no_parking", {"from": 24, "to": Plot.SIZE.x - 1, "is_on": true})
	var was := Parking.capacity(land.state)
	t.ok(was > 0, "room by the sign: %d" % was)
	var words := Parking.count_words(land.state, {"what": "driveway", "cell": Vector2i(20, -2), "turn": 0})
	t.ok(words.begins_with("Parks ") and words.ends_with("(was %d)" % was), words)
	t.ok(words.get_slice(" ", 1).to_int() < was, "fewer park")


func test_big_rigs_lose_their_last_stop(t):
	fresh()
	land.request(SAM, "no_parking", {"from": 0, "to": 39, "is_on": true})
	land.request(SAM, "no_parking", {"from": 49, "to": Plot.SIZE.x - 1, "is_on": true})
	t.ok(Parking.has_room_for(land.state, "semi"), "a semi fits to begin with")
	var with := Parking.with_builds(land.state, [{"what": "driveway", "cell": Vector2i(44, -2), "turn": 0}])
	t.eq(Parking.big_rig_words(land.state, with), Parking.BIG_RIGS_NOWHERE, "a crossing in the middle")
	land.request(SAM, "no_parking", {"from": 40, "to": 48, "is_on": true})
	with = Parking.with_builds(land.state, [{"what": "driveway", "cell": Vector2i(44, -2), "turn": 0}])
	t.eq(Parking.big_rig_words(land.state, with), "", "no room already, so nothing to say")
	t.eq(ParkingApp.NOWHERE % ParkingApp.ALSO.semi, Parking.BIG_RIGS_NOWHERE, "the phone says the same")


func test_moving_a_crossing_counts_once(t):
	open_up()
	var d := put("driveway", Vector2i(20, -2))
	var moved := {"what": "driveway", "cell": Vector2i(40, -2), "turn": 0}
	var other := land.state.duplicate()
	other.builds = land.state.builds.duplicate()
	other.builds[d] = moved.merged({"left": 0})
	t.eq(Parking.count_words(land.state, moved, d), Parking.count_change(land.state, other), "the columns it left are free again")


# Laying a line or a rectangle of driveway at once.

func test_laid_cells(t):
	t.eq(Parking.laid(Vector2i(1, 1), Vector2i(4, 2), false), [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)], "a line along the longer way")
	t.eq(Parking.laid(Vector2i(4, 2), Vector2i(1, 1), true), [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)], "a rectangle, in tile order")
	t.eq(Parking.laid(Vector2i(3, 5), Vector2i(3, 2), false), [Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4), Vector2i(3, 5)], "a line down")
	t.eq(Parking.laid(Vector2i(0, 0), Vector2i(19, 19), true), [], "too many")
	t.eq(Parking.laid(Vector2i(0, -4), Vector2i(0, -1), false), [Vector2i(0, -2), Vector2i(0, -1)], "none on the road")


func test_known_gives_the_same_answers(t):
	fresh()
	put("driveway", Vector2i(12, -2))
	put("driveway", Vector2i(12, -1))
	put("long_bay", Vector2i(18, -2), 1)
	put("crate", Vector2i(14, 2))
	put("lantern", Vector2i(0, 0), 0, {"at": Vector2(16.9, 4.1), "angle": 0.3})
	for x in [20, 21]:
		for y in [3, 4, 5, 6]:
			put("driveway", Vector2i(x, y))
	put("car_space", Vector2i(20, 3))
	grow(Vector2i(10, 5), "tree")
	land.change({"do": "plans", "list": [Edges.of_cell(Vector2i(9, 6))], "what": "timber_floor", "by": SAM})
	var known := {"on": Parking.by_cell(land.state), "strip": Parking.strip_of(land.state)}
	for y in range(-2, 7):
		for x in range(8, 25):
			var build := {"what": "driveway", "cell": Vector2i(x, y), "turn": 0}
			var plain := Homestead.why_not_there(land.state, build, [])
			t.eq(Homestead.why_not_there(land.state, build, [], 0, known), plain, "at %s" % build.cell)


func test_laying_a_rectangle(t):
	fresh()
	land.stand(SAM, Vector2(12.0, 12.0))
	give(SAM, {"gravel": 12})
	land.take_changes()
	var cells := Parking.laid(Vector2i(10, 10), Vector2i(13, 13), true)
	t.eq(land.request(SAM, "place_these", {"what": "driveway", "cells": cells}), "", "laid")
	var built: Array = land.state.builds.values().filter(func(one: Dictionary) -> bool: return one.what == "driveway").map(func(one: Dictionary) -> Vector2i: return one.cell)
	built.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return [a.y, a.x] < [b.y, b.x])
	t.eq(built, cells.slice(0, 12), "the first 12 are built")
	var planned: Array = land.state.wanted.values().filter(func(one: Dictionary) -> bool: return one.what == "driveway").map(func(one: Dictionary) -> Vector2i: return one.cell)
	planned.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return [a.y, a.x] < [b.y, b.x])
	t.eq(planned, cells.slice(12), "and the rest planned")
	t.eq(land.take_changes().filter(func(one: Dictionary) -> bool: return one.do == "placed").size(), 1, "one sound")


func test_a_rectangle_keeps_the_strip_rules(t):
	fresh()
	land.stand(SAM, Vector2(15.0, 2.0))
	give(SAM, {"gravel": 99})
	var cells := Parking.laid(Vector2i(10, -2), Vector2i(19, 1), true)
	var shown := Homestead.lay_out(land.state, "driveway", cells, [])
	t.eq(land.request(SAM, "place_these", {"what": "driveway", "cells": cells}), "", "laid")
	var built: Array = land.state.builds.values().filter(func(one: Dictionary) -> bool: return one.what == "driveway").map(func(one: Dictionary) -> Vector2i: return one.cell)
	t.eq(built.filter(func(cell: Vector2i) -> bool: return cell.y < 0).map(func(cell: Vector2i) -> int: return cell.x).reduce(func(a: int, b: int) -> int: return maxi(a, b)), 17, "8 across the strip")
	t.eq(built.filter(func(cell: Vector2i) -> bool: return cell.y < 0).size(), 16, "both rows")
	t.eq(built.filter(func(cell: Vector2i) -> bool: return cell.y >= 0).size(), 20, "and all the land")
	t.eq(land.state.wanted.size(), 0, "nothing planned")
	built.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return [a.y, a.x] < [b.y, b.x])
	t.eq(shown.fits, built, "what showed while dragging")
	t.eq(shown.why, Parking.CROSS_ONLY, "and why the rest didn't")


func test_bad_rectangles_are_nonsense(t):
	fresh()
	t.eq(land.request(SAM, "place_these", {"what": "crate", "cells": [Vector2i(10, 10)]}), Homestead.NONSENSE, "not driveway")
	var many: Array = []
	for x in 61:
		many.append(Vector2i(x, 10))
	t.eq(land.request(SAM, "place_these", {"what": "driveway", "cells": many}), Homestead.NONSENSE, "too many")
	t.eq(land.request(SAM, "place_these", {"what": "driveway", "cells": ["(1, 1)"]}), Homestead.NONSENSE, "not a cell")
	t.eq(land.request(SAM, "place_these", {"what": "driveway", "cells": []}), Homestead.NONSENSE, "none")


func test_a_big_drag_is_quick(t):
	fresh()
	var id := 1000
	for y in range(0, 66):
		for x in Plot.SIZE.x:
			land.state.builds[id] = {"what": "driveway" if y < 40 else "crate", "cell": Vector2i(x, y), "turn": 0, "left": 0}
			id += 1
	var cells := Parking.laid(Vector2i(10, 40), Vector2i(39, 49), true)
	t.eq(cells.size(), 300, "300 tiles")
	# The best of three, so a busy PC doesn't fail it: it's the code being timed.
	var shown: Dictionary
	var took := 1 << 30
	for i in 3:
		var began := Time.get_ticks_usec()
		shown = Homestead.lay_out(land.state, "driveway", cells, [])
		took = mini(took, Time.get_ticks_usec() - began)
	print("  laying out 300 tiles beside %d builds took %d us" % [land.state.builds.size(), took])
	t.eq(shown.why, Homestead.NOT_CLEAR, "all on crates")
	t.ok(took < 16000, "under 16 ms: %d us" % took)


# How a car park looks.

func test_space_lines(t):
	var space := {"what": "car_space", "cell": Vector2i(10, 4), "turn": 0}
	var area := Rect2(Plot.area(space))
	var used := CarParkLook.space_lines(space, true)
	t.eq(used.size(), 3, "two sides and the back")
	t.ok(used.all(func(line: Rect2) -> bool: return area.encloses(line)), "all inside it")
	t.ok(used.all(func(line: Rect2) -> bool: return not (line.size.y < 0.5 and is_equal_approx(line.position.y, 4.0))), "nothing across the open end")
	var unused := CarParkLook.space_lines(space, false)
	t.ok(unused.size() > 3, "dashed when unused: %d" % unused.size())
	t.ok(unused.all(func(line: Rect2) -> bool: return area.grow(0.001).encloses(line)), "and still inside")
	var turned := {"what": "car_space", "cell": Vector2i(10, 4), "turn": 1}
	var lines := CarParkLook.space_lines(turned, true)
	var right := Rect2(Plot.area(turned))
	t.ok(lines.all(func(line: Rect2) -> bool: return right.encloses(line)), "turned, still inside")
	t.ok(lines.all(func(line: Rect2) -> bool: return not (line.size.x < 0.5 and is_equal_approx(line.end.x, right.end.x))), "open to the right")


func test_look_follows_the_map(t):
	sample()
	var material := ShaderMaterial.new()
	material.shader = preload("res://view/ground.gdshader")
	var look := CarParkLook.new(material)
	look.show_map(LaneMap.of(land.state))
	t.eq(material.get_shader_parameter("has_roads"), true, "drawn")
	var under := Vector2i(22, 3) - LaneMap.GRID.position
	t.eq(roundi(look.ground.get_image().get_pixelv(under).r * 255.0), CarParkLook.GRAVEL, "gravel")
	var first := look.lines.get_image().get_size()
	t.eq(first, CarParkLook.around_of(LaneMap.of(land.state)).size * CarParkLook.LINE_DOTS, "the lines' picture is as big as the roads")
	for id: int in land.state.builds.keys():
		if land.state.builds[id].what == "driveway" and land.state.builds[id].cell == Vector2i(22, 3):
			land.change({"do": "build", "id": id, "build": null})
	look.show_map(LaneMap.of(land.state))
	t.eq(CarParkLook._ground_of(LaneMap.of(land.state)).get_pixelv(under).r, 0.0, "a tile taken up goes from the map")
	# With no window, Godot doesn't change a picture it's already got.
	if DisplayServer.get_name() != "headless":
		t.eq(look.ground.get_image().get_pixelv(under).r, 0.0, "a tile taken up goes")


# Placing: the words, worked out once per tile the ghost visits.

func test_driveway_on_the_strip_says_the_cost(t):
	open_up()
	land.request(SAM, "no_parking", {"from": 0, "to": 17, "is_on": true})
	land.request(SAM, "no_parking", {"from": 24, "to": Plot.SIZE.x - 1, "is_on": true})
	Hands.heard({"do": "no_parking"})
	var ghost := {"what": "driveway", "cell": Vector2i(20, -2), "turn": 0}
	var words := SideMarks.words(ghost, land.state)
	t.ok(words.contains("(was "), "says what it costs: %s" % words)
	var began := Time.get_ticks_usec()
	var again := SideMarks.words(ghost, land.state)
	var took := Time.get_ticks_usec() - began
	t.eq(again, words, "the same words")
	t.ok(took < 1000, "not counted again: %d us" % took)
	# A friend marks the stretch by the sign No parking too: the words change at once, with the ghost still.
	land.request(SAM, "no_parking", {"from": 18, "to": 23, "is_on": true})
	Hands.heard({"do": "no_parking"})
	t.ok(SideMarks.words(ghost, land.state) != words, "a No parking mark changes them")


func test_a_strip_driveway_says_why_its_way_in_is_no_good(t):
	open_up()
	var ghost := {"what": "driveway", "cell": Vector2i(40, -2), "turn": 0}
	var words := SideMarks.words(ghost, land.state)
	t.ok(words.begins_with(LaneMap.TOO_NARROW + "\n"), "warning first, then the count: %s" % words)


func test_the_preview_is_the_map_with_the_ghost(t):
	sample(-1, [], false)
	for id: int in land.state.builds.keys():
		var build: Dictionary = land.state.builds[id]
		if build.what == "car_space" and build.cell == Vector2i(34, 16):
			land.change({"do": "build", "id": id, "build": null})
	var ghost := {"what": "car_space", "cell": Vector2i(34, 16), "turn": 0}
	var now := LaneMap.of(land.state)
	var with := LaneMap.preview(land.state, [ghost])
	t.eq(with.usable_spaces(), now.usable_spaces() + 1, "one more space used")
	t.eq(LaneMap.of(land.state).usable_spaces(), now.usable_spaces(), "the land's own map is as it was")


func test_pointing_at_or_moving_an_end_space_says_why(t):
	sample()
	var why := CarParkRoute.why_not(map(), Vector2i(10, 16))
	t.ok(why != "", "cars can't use the space hard against the lane's end")
	var id := 0
	for one: int in land.state.builds:
		if land.state.builds[one].what == "car_space" and land.state.builds[one].cell == Vector2i(10, 16):
			id = one
	var was: Dictionary = Session.state
	Session.state = land.state
	t.eq(Hands.car_park_why(land.state.builds[id]), why, "pointing at it")
	t.eq(Hands.car_park_why(space_at(Vector2i(12, 16))), "", "but not at one cars use")
	Session.state = was
	t.eq(SideMarks.words(land.state.builds[id], land.state, id), why, "moving it, as it stands")
	t.eq(SideMarks.words(space_at(Vector2i(12, 16)), land.state, 0), "", "a ghost on a space cars use")


# A lane arrow is painted as its outline, not a blob: the head and the stem, no more.
func test_lane_arrows_are_arrow_shaped(t):
	var picture := CarParkLook._arrow(Vector2i.UP)
	var dots := 0
	for y in picture.get_height():
		for x in picture.get_width():
			dots += 1 if picture.get_pixel(x, y).r > 0.5 else 0
	var area := float(dots) / CarParkLook.LINE_DOTS / CarParkLook.LINE_DOTS
	var outline := CarParkLook.ARROW_WIDE * CarParkLook.ARROW_HEAD / 2.0 + CarParkLook.ARROW_STEM * (LaneMap.ARROW_LONG - CarParkLook.ARROW_HEAD)
	t.ok(absf(area - outline) < 0.05, "painted %.3f, the outline is %.3f" % [area, outline])


# The whole land under car park, with a sign and crossings: what placing asks every frame, and the count, stay quick.
func biggest_land() -> void:
	fresh()
	var id := 1000
	for y in range(-2, 66):
		for x in Plot.SIZE.x:
			if y >= 0 or posmod(x, 12) < 8:
				land.state.builds[id] = {"what": "driveway", "cell": Vector2i(x, y), "turn": 0, "left": 0}
				id += 1
	for top in range(6, 62, 14):
		for x in range(6, Plot.SIZE.x - 6, 2):
			land.state.builds[id] = {"what": "car_space", "cell": Vector2i(x, top), "turn": 0, "left": 0}
			land.state.builds[id + 1] = {"what": "car_space", "cell": Vector2i(x, top + 4), "turn": 2, "left": 0}
			id += 2
	land.state.builds[id] = {"what": "sign", "cell": Vector2i(40, 0), "turn": 0, "left": 0}
	land.state.builds = land.state.builds.duplicate()
	LaneMap.changed()
	Parking.builds_changed()


func test_placing_beside_the_biggest_car_park_is_quick(t):
	biggest_land()
	var crate := {"what": "crate", "cell": Vector2i(20, 3), "turn": 0}
	var space := {"what": "car_space", "cell": Vector2i(20, 20), "turn": 0}
	Homestead.why_not_kept(land.state, crate, [])
	var took := 1 << 30
	for i in 3:
		var began := Time.get_ticks_usec()
		Homestead.why_not_kept(land.state, crate, [])
		Homestead.why_not_kept(land.state, space, [])
		took = mini(took, Time.get_ticks_usec() - began)
	print("  checking a crate and a space beside %d builds took %d us" % [land.state.builds.size(), took])
	t.ok(took < 2000, "a frame's checks in under 2 ms: %d us" % took)
	t.eq(Homestead.why_not_kept(land.state, crate, []), Homestead.why_not_there(land.state, crate, []), "the same answer as without the index")
	t.eq(Homestead.why_not_kept(land.state, space, []), Homestead.why_not_there(land.state, space, []), "for a space too")
	# Something built since is in the index straight away.
	land.change({"do": "build", "id": 99999, "build": {"what": "crate", "cell": Vector2i(20, 3), "turn": 0, "left": 0}})
	t.eq(Homestead.why_not_kept(land.state, crate, []), Homestead.NOT_CLEAR, "the new crate's in the way")


func test_counting_beside_the_biggest_car_park_is_quick(t):
	biggest_land()
	var ghost := {"what": "driveway", "cell": Vector2i(9, -2), "turn": 0}
	var took := 1 << 30
	var words := ""
	for i in 3:
		var began := Time.get_ticks_usec()
		words = Parking.count_words(land.state, ghost)
		took = mini(took, Time.get_ticks_usec() - began)
	print("  counting the roadside beside %d builds took %d us: %s" % [land.state.builds.size(), took, words])
	t.ok(took < 8000, "under 8 ms: %d us" % took)


# Counting only what's by the road gives the same count as counting everything.
func test_the_count_only_needs_the_roadside(t):
	var lands := []
	sample()
	lands.append(land.state)
	open_up()
	land.request(SAM, "no_parking", {"from": 0, "to": 17, "is_on": true})
	lands.append(land.state)
	open_up()
	put("long_bay", Vector2i(4, -2), 1)
	put("parking_bay", Vector2i(60, -2), 1)
	put("gravel_path", Vector2i(30, 0))
	put("gravel_path", Vector2i(30, 1))
	put("crate", Vector2i(50, 1))
	lands.append(land.state)
	biggest_land()
	lands.append(land.state)
	for state: Dictionary in lands:
		t.eq(Parking.capacity(state), Parking._count(state), "the same count")
		for kind in ["car", "truck", "semi"]:
			t.eq(Parking.has_room_for(state, kind), Parking._has_room(state, kind), "the same room for a %s" % kind)


# From build mode a drag of driveway is only ever planned, even beside me with the gravel for it.
func test_laying_only_plans_from_build_mode(t):
	fresh()
	land.stand(SAM, Vector2(12.0, 12.0))
	give(SAM, {"gravel": 12})
	land.take_changes()
	var cells := Parking.laid(Vector2i(10, 10), Vector2i(13, 10), false)
	t.eq(land.request(SAM, "place_these", {"what": "driveway", "cells": cells, "plan": true}), "", "laid")
	t.eq(land.state.builds.values().filter(func(one: Dictionary) -> bool: return one.what == "driveway").size(), 0, "nothing built")
	t.eq(land.state.wanted.size(), cells.size(), "all of it planned")
	t.eq(Homestead.has_of(land.state, SAM, Vector2(12.0, 12.0), "gravel"), 12, "nothing paid")
	t.eq(land.request(SAM, "place_these", {"what": "driveway", "cells": cells, "plan": "yes"}), Homestead.NONSENSE, "plan is true or false")
