extends "res://tests/helper.gd"

# Car parks: the routes cars drive from the road into a space, and back out and away.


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


func fresh() -> void:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]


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


# The sample with the lane carried on 4 tiles past each end of the rows of spaces: a car park built with room at the ends.
func roomy(seed := -1, leave: Array = []) -> void:
	sample(seed, leave)
	pave(Vector2i(6, 10), Vector2i(9, 15))
	pave(Vector2i(36, 10), Vector2i(39, 15))


# Spaces side on: a crossing at x 20..25 down to a lane at y 10..15 running x 10..49, and from it a lane at x 40..45
# running down to y 45, with 11 spaces each side of it facing it, 4 tiles of lane past the last.
func sideways() -> void:
	fresh()
	pave(Vector2i(20, -2), Vector2i(25, 9))
	pave(Vector2i(10, 10), Vector2i(49, 15))
	pave(Vector2i(40, 16), Vector2i(45, 45))
	for y in range(18, 40, 2):
		put("car_space", Vector2i(36, y), 1)
		put("car_space", Vector2i(46, y), 3)


# The layouts every space of which should be used, by name.
func with_room() -> Dictionary:
	var out := {}
	roomy()
	out["roomy"] = map()
	sideways()
	out["sideways"] = map()
	return out


func map() -> LaneMap:
	return LaneMap.of(land.state)


# The sample with a gap cut across the lane at x 18..19.
func broken() -> void:
	var gap: Array = []
	for y in range(10, 16):
		gap.append_array([Vector2i(18, y), Vector2i(19, y)])
	sample(-1, gap)


# The whole land under car park: crossings 8 wide with 4 between, lanes at y 0, 14, 28, 42 and 56, two rows of spaces back
# to back between them, lanes down both sides, and a row of spaces along the bottom. As in test_car_parks.
func biggest() -> LaneMap:
	var drive: Array[Vector2i] = []
	var spaces: Array[Dictionary] = []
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
	return LaneMap.make(drive, spaces)


func cells_of(lanes: LaneMap) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	out.assign(lanes.spaces.keys())
	return out


# The tiles of the space at this cell.
func space_rect(lanes: LaneMap, cell: Vector2i) -> Rect2i:
	var faces: Vector2i = lanes.spaces[cell].faces
	return Rect2i(cell, Vector2i(2, 4) if faces.x == 0 else Vector2i(4, 2))


# Rule 6: at every point, the four corners of a ute centred on it and lined up with its facing are each on a lane tile, a
# tile of the space itself, or the road (y < -2). A corner exactly on a tile's edge counts as on the tile past it.
func body_fits(lanes: LaneMap, cell: Vector2i, route: Dictionary) -> bool:
	return first_misfit(lanes, cell, route) < 0


# The first point whose ute isn't all on lane, the space or the road, or -1.
func first_misfit(lanes: LaneMap, cell: Vector2i, route: Dictionary) -> int:
	var own := space_rect(lanes, cell)
	var long: float = Traffic.LENGTHS.ute / 2.0
	var wide: float = Traffic.HALF_WIDE
	var points: PackedVector2Array = route.points
	var facings: PackedFloat32Array = route.facings
	for i in points.size():
		var px: float = points[i].x
		var py: float = points[i].y
		var facing: float = facings[i]
		var fx := cos(facing)
		var fy := sin(facing)
		for a in [1.0, -1.0]:
			for b in [1.0, -1.0]:
				var qx: float = px + fx * long * a - fy * wide * b
				var qy: float = py + fy * long * a + fx * wide * b
				var at := Vector2i(floori(qx + CarParkRoute.NUDGE), floori(qy + CarParkRoute.NUDGE))
				if at.y > -3 and not lanes.lanes.has(at) and not own.has_point(at):
					return i
	return -1


func test_every_space_with_room_has_a_way_in_and_out(t):
	var layouts := with_room()
	t.eq(layouts.roomy.spaces.size(), 23, "23 spaces")
	t.eq(layouts.sideways.spaces.size(), 22, "22 spaces side on")
	var faces := {}
	for cell in cells_of(layouts.sideways):
		faces[layouts.sideways.spaces[cell].faces] = true
	t.eq(faces.size(), 2, "facing both ways along x: %s" % [faces.keys()])
	t.ok(faces.has(Vector2i(1, 0)) and faces.has(Vector2i(-1, 0)), "side on")
	for name: String in layouts:
		var lanes: LaneMap = layouts[name]
		for cell in cells_of(lanes):
			t.ok(CarParkRoute.is_routable(lanes, cell), "%s %s is used: %s" % [name, cell, CarParkRoute.why_not(lanes, cell)])
			t.ok(not CarParkRoute.way_in(lanes, cell).is_empty(), "%s %s has a way in" % [name, cell])
			t.ok(not CarParkRoute.way_out(lanes, cell, "ute").is_empty(), "%s %s has a way out" % [name, cell])
		t.eq(CarParkRoute.unused_words(lanes), [], "%s: nothing to say" % name)


func test_a_space_hard_against_a_lane_end_says_why(t):
	sample()
	var lanes := map()
	var ends: Array[Vector2i] = [Vector2i(10, 6), Vector2i(34, 6), Vector2i(10, 16), Vector2i(34, 16)]
	for cell in cells_of(lanes):
		var why := CarParkRoute.why_not(lanes, cell)
		if cell in ends:
			t.ok(why in [LaneMap.NO_WAY_IN, CarParkRoute.NO_WAY_OUT], "%s can't be used: %s" % [cell, why])
			t.eq(CarParkRoute.way_in(lanes, cell), {}, "%s has no way in" % cell)
		else:
			t.eq(why, "", "%s is used" % cell)
	t.eq(lanes.spaces.values().filter(func(one: Dictionary) -> bool: return one.why != "").size(), 0, "step 1 had nothing against them")
	var words := CarParkRoute.unused_words(lanes)
	var counted := 0
	for line in words:
		t.ok(line.contains("no way in") or line.contains("no way out"), "says why: %s" % line)
		counted += int(line.get_slice(" ", 0))
	t.eq(counted, 4, "the phone lists all 4: %s" % [words])


func test_why_not_agrees_with_the_routes(t):
	var layouts := {}
	sample()
	layouts["sample"] = map()
	roomy()
	layouts["roomy"] = map()
	broken()
	layouts["broken"] = map()
	sideways()
	layouts["sideways"] = map()
	layouts["biggest"] = biggest()
	# The Python model of these rules uses the same number of spaces in each.
	var expected := {"sample": 19, "roomy": 23, "broken": 10, "sideways": 22, "biggest": 342}
	for name: String in layouts:
		var lanes: LaneMap = layouts[name]
		var used := 0
		for cell in cells_of(lanes):
			var tries := CarParkRoute.tries(lanes, cell)
			var fit_in := -1
			for i in tries.in.size():
				if fit_in < 0 and not tries.in[i].is_empty() and body_fits(lanes, cell, tries.in[i]):
					fit_in = i
			var fit_out := -1
			for i in tries.out.size():
				if fit_out < 0 and not tries.out[i].is_empty() and body_fits(lanes, cell, tries.out[i]):
					fit_out = i
			var want: String = lanes.spaces[cell].why
			if want == "":
				want = LaneMap.NO_WAY_IN if fit_in < 0 else CarParkRoute.NO_WAY_OUT if fit_out < 0 else ""
			var why := CarParkRoute.why_not(lanes, cell)
			t.eq(why, want, "%s %s" % [name, cell])
			var way_in := CarParkRoute.way_in(lanes, cell)
			var way_out := CarParkRoute.way_out(lanes, cell, "ute")
			t.eq(not way_in.is_empty(), why == "", "%s %s: a way in exactly when it's used" % [name, cell])
			if why == "":
				used += 1
				t.ok(body_fits(lanes, cell, way_in), "%s %s: the way in fits" % [name, cell])
				t.eq(way_in.points, tries.in[fit_in].points, "%s %s: the first way in that fits" % [name, cell])
			t.eq(not way_out.is_empty(), fit_out >= 0, "%s %s: a way out exactly when one fits" % [name, cell])
			if not way_out.is_empty():
				t.ok(body_fits(lanes, cell, way_out), "%s %s: the way out fits" % [name, cell])
				t.eq(way_out.points, tries.out[fit_out].points, "%s %s: the first way out that fits" % [name, cell])
		print("  %s: %d of %d spaces used" % [name, used, lanes.spaces.size()])
		t.eq(used, expected[name], "%s: spaces used" % name)


func test_a_route_in_ends_nose_first_in_the_space(t):
	var layouts := with_room()
	for name: String in layouts:
		var lanes: LaneMap = layouts[name]
		for cell in cells_of(lanes):
			var route := CarParkRoute.way_in(lanes, cell)
			var parked := CarParkRoute.parked_at(lanes, cell)
			var points: PackedVector2Array = route.points
			var facings: PackedFloat32Array = route.facings
			t.ok(points[-1].distance_to(parked.position) < 0.01, "%s %s ends in the middle: %s" % [name, cell, points[-1]])
			for i in range(facings.size() - 4, facings.size()):
				t.ok(absf(angle_difference(facings[i], parked.facing)) < 0.05, "%s %s faces in at the end" % [name, cell])
			t.ok(Vector2.from_angle(parked.facing).is_equal_approx(-Vector2(lanes.spaces[cell].faces)), "%s %s nose into the space" % [name, cell])
			t.ok(is_equal_approx(points[0].y, Plot.NEAR_LANE), "%s %s starts on the near lane: %s" % [name, cell, points[0]])
			t.near(points[0].x, route.starts, "%s %s starts where it says" % [name, cell])
			t.ok(Vector2.from_angle(facings[0]).is_equal_approx(Vector2.LEFT), "%s %s going -x" % [name, cell])
			var along: PackedFloat32Array = route.along
			t.eq(along.size(), points.size(), "%s %s a distance for every point" % [name, cell])
			t.near(along[0], 0.0, "%s %s from the first point" % [name, cell])
			var is_right := true
			for i in range(1, points.size()):
				is_right = is_right and along[i] > along[i - 1] and along[i] - along[i - 1] >= points[i].distance_to(points[i - 1]) - 0.001
			t.ok(is_right, "%s %s the distances go up, at least as far as the points are apart" % [name, cell])


func test_a_car_body_stays_on_driveway_or_road_and_out_of_other_spaces(t):
	var layouts := with_room()
	for name: String in layouts:
		var lanes: LaneMap = layouts[name]
		for cell in cells_of(lanes):
			var way_in := CarParkRoute.way_in(lanes, cell)
			var way_out := CarParkRoute.way_out(lanes, cell, "ute")
			t.eq(first_misfit(lanes, cell, way_in), -1, "%s %s in" % [name, cell])
			t.eq(first_misfit(lanes, cell, way_out), -1, "%s %s out" % [name, cell])


func test_a_route_turns_smoothly(t):
	var layouts := with_room()
	for name: String in layouts:
		var lanes: LaneMap = layouts[name]
		var most := CarParkRoute.STEP / CarParkRoute.TIGHTEST + 0.01
		for cell in cells_of(lanes):
			for route: Dictionary in [CarParkRoute.way_in(lanes, cell), CarParkRoute.way_out(lanes, cell, "ute")]:
				var facings: PackedFloat32Array = route.facings
				var points: PackedVector2Array = route.points
				var worst := 0.0
				var shortest := INF
				for i in range(1, facings.size()):
					worst = maxf(worst, absf(angle_difference(facings[i - 1], facings[i])))
					shortest = minf(shortest, points[i].distance_to(points[i - 1]))
				t.ok(worst <= most, "%s %s turns at most %.3f between points: %.3f" % [name, cell, most, worst])
				t.ok(shortest > 0.001, "%s %s no two points on top of each other" % [name, cell])
				t.ok(points.size() > 20 and facings.size() == points.size(), "%s %s a facing for every point" % [name, cell])


func test_cars_keep_left_on_the_crossing(t):
	roomy()
	var lanes := map()
	for cell in cells_of(lanes):
		var way_in := CarParkRoute.way_in(lanes, cell)
		var on := 0
		for point in way_in.points:
			if point.y >= -2.0 and point.y <= 0.0:
				on += 1
				t.ok(point.x > 23.0, "%s going in at %s" % [cell, point])
		var way_out := CarParkRoute.way_out(lanes, cell, "ute")
		for i in range(way_out.backs, way_out.points.size()):
			var point: Vector2 = way_out.points[i]
			if point.y >= -2.0 and point.y <= 0.0:
				on += 1
				t.ok(point.x < 23.0, "%s going out at %s" % [cell, point])
		t.ok(on >= 8, "%s crosses the strip both ways" % cell)


func test_reversing_out_then_driving_forward(t):
	var layouts := with_room()
	for name: String in layouts:
		var lanes: LaneMap = layouts[name]
		for cell in cells_of(lanes):
			var route := CarParkRoute.way_out(lanes, cell, "ute")
			var points: PackedVector2Array = route.points
			var facings: PackedFloat32Array = route.facings
			var backs: int = route.backs
			t.ok(backs > 4, "%s %s backs out first: %d" % [name, cell, backs])
			var is_back := true
			for i in backs:
				is_back = is_back and (points[i + 1] - points[i]).normalized().dot(Vector2.from_angle(facings[i])) < -0.9
			t.ok(is_back, "%s %s reverses until point %d" % [name, cell, backs])
			var is_on := true
			for i in range(backs, points.size() - 1):
				is_on = is_on and (points[i + 1] - points[i]).normalized().dot(Vector2.from_angle(facings[i])) > 0.9
			t.ok(is_on, "%s %s then drives forward" % [name, cell])
			t.near(points[0].distance_to(CarParkRoute.parked_at(lanes, cell).position), 0.0, "%s %s from where it's parked" % [name, cell])
			t.ok(is_equal_approx(points[-1].y, Plot.NEAR_LANE), "%s %s ends on the near lane: %s" % [name, cell, points[-1]])
			t.ok(Vector2.from_angle(facings[-1]).is_equal_approx(Vector2.LEFT), "%s %s going -x" % [name, cell])
			t.near(points[-1].x, route.joins - CarParkRoute.RUN_OUT, "%s %s runs out past where it joins" % [name, cell])
			var joins := -1
			for i in points.size():
				if joins < 0 and points[i].distance_to(Vector2(route.joins, Plot.NEAR_LANE)) < 0.001:
					joins = i
			t.ok(joins > backs, "%s %s reaches the near lane where it says, at %.2f" % [name, cell, route.joins])
			var is_road := joins > 0
			for i in range(joins, points.size()):
				is_road = is_road and is_equal_approx(points[i].y, Plot.NEAR_LANE) and Vector2.from_angle(facings[i]).is_equal_approx(Vector2.LEFT)
			t.ok(is_road and absf(angle_difference(facings[joins - 1], PI)) > 0.01, "%s %s turning until then, along it after" % [name, cell])
			t.eq(route.along.size(), points.size(), "%s %s a distance for every point" % [name, cell])
			for kind in ["car", "ute"]:
				var holds: int = CarParkRoute.way_out(lanes, cell, kind).holds
				var short: float = Traffic.LENGTHS[kind] / 2.0
				var line := Plot.ROAD_EDGE + CarParkRoute.HOLDS_BACK
				t.ok(holds > backs and holds < points.size() - 1, "%s %s a %s holds between backing out and the road" % [name, cell, kind])
				t.ok((points[holds] + Vector2.from_angle(facings[holds]) * short).y >= line, "%s %s a %s's nose is short of the road" % [name, cell, kind])
				t.ok((points[holds + 1] + Vector2.from_angle(facings[holds + 1]) * short).y < line, "%s %s and the next point isn't" % [name, cell])
			t.ok(CarParkRoute.way_out(lanes, cell, "car").holds >= CarParkRoute.way_out(lanes, cell, "ute").holds, "%s %s a car gets as near" % [name, cell])


func test_no_route_without_a_crossing(t):
	sample(-1, [], true)
	var lanes := map()
	for cell in cells_of(lanes):
		t.ok(CarParkRoute.why_not(lanes, cell) != "", "%s says why" % cell)
		t.eq(CarParkRoute.way_in(lanes, cell), {}, "%s no way in" % cell)
		t.eq(CarParkRoute.way_out(lanes, cell, "car"), {}, "%s no way out" % cell)
	t.eq(CarParkRoute.unused_words(lanes), ["23 spaces unused: no way in"], "the phone says")


func test_routes_are_the_same_whatever_the_build_order(t):
	var seen: Array[String] = []
	for seed in [3, 8]:
		roomy(seed)
		var lanes := map()
		var text := ""
		var cells := cells_of(lanes)
		cells.sort()
		for cell in cells:
			text += var_to_str([cell, CarParkRoute.why_not(lanes, cell), CarParkRoute.way_in(lanes, cell), CarParkRoute.way_out(lanes, cell, "car")])
		seen.append(text)
	t.ok(seen[0].length() > 1000, "there are routes")
	t.eq(seen[0] == seen[1], true, "built in two orders, the same routes")


func test_changing_a_route_given_out_changes_nothing_kept(t):
	roomy()
	var lanes := map()
	var cell := Vector2i(12, 16)
	for i in 2:
		var route := CarParkRoute.way_in(lanes, cell) if i == 0 else CarParkRoute.way_out(lanes, cell, "car")
		var size: int = route.points.size()
		route.points.append(Vector2(99, 99))
		route.erase("along")
		var again := CarParkRoute.way_in(lanes, cell) if i == 0 else CarParkRoute.way_out(lanes, cell, "car")
		t.eq(again.points.size(), size, "the points are as they were")
		t.ok(again.has("along"), "and nothing's gone")


func test_parked_at_a_cell_with_no_space(t):
	roomy()
	t.eq(CarParkRoute.parked_at(map(), Vector2i(60, 60)), {}, "nothing")


func test_a_placing_preview_keeps_the_built_reasons(t):
	sample()
	var built := map()
	var whys := {}
	for cell in cells_of(built):
		whys[cell] = CarParkRoute.why_not(built, cell)
	var kept: Variant = built.get_meta("car_park_routes")
	var ghost := {"what": "driveway", "cell": Vector2i(9, 12), "turn": 0}
	var placing := LaneMap.preview(land.state, [ghost])
	t.ok(not is_same(placing, built) and is_same(placing.base, built), "a preview, over the built map")
	for cell in cells_of(built):
		t.eq(CarParkRoute.why_not(placing, cell), whys[cell], "%s says the same while placing" % cell)
	t.ok(whys[Vector2i(10, 16)] != "" and whys[Vector2i(34, 6)] != "", "the end spaces stay refused")
	# A space being placed gets step 1's reason only: no routes are worked out for it.
	for spot: Dictionary in [{"cell": Vector2i(36, 10), "turn": 3}, {"cell": Vector2i(40, 30), "turn": 0}]:
		var space := {"what": "car_space", "cell": spot.cell, "turn": spot.turn}
		var shown := LaneMap.preview(land.state, [space])
		t.eq(CarParkRoute.why_not(shown, spot.cell), shown.spaces[spot.cell].why, "a ghost at %s" % spot.cell)
		t.ok(not shown.has_meta("car_park_routes"), "no routes on the preview")
	for i in LaneMap.KEEPS + 2:
		LaneMap.preview(land.state, [{"what": "driveway", "cell": Vector2i(50 + i, 40), "turn": 0}])
	t.ok(is_same(map(), built), "placing never pushes the built map out")
	t.ok(is_same(built.get_meta("car_park_routes"), kept), "nor its routes")
	t.ok(not placing.has_meta("car_park_routes"), "and the preview ran none")


func test_routing_the_biggest_car_park_is_quick(t):
	var took := 1 << 30
	var lanes: LaneMap
	var cells: Array[Vector2i] = []
	var used := 0
	# The arc shapes are kept for the whole game, so they're warmed first: the times are for a map built later.
	CarParkRoute.why_not(biggest(), Vector2i(6, 6))
	for i in 3:
		lanes = biggest()
		cells = cells_of(lanes)
		var began := Time.get_ticks_usec()
		used = 0
		for cell in cells:
			if CarParkRoute.why_not(lanes, cell) == "":
				used += 1
		took = mini(took, Time.get_ticks_usec() - began)
	print("  routing the biggest car park took %d us, best of 3, arc shapes warm (%d of %d spaces used)" % [took, used, cells.size()])
	t.eq(used, 342, "every space used")
	t.ok(took < 70000, "under 70 ms: %d us" % took)
	# The furthest space: the bottom row, at the far end.
	var furthest := Vector2i(80, 62)
	var began := Time.get_ticks_usec()
	var way_in := CarParkRoute.way_in(lanes, furthest)
	var way_out := CarParkRoute.way_out(lanes, furthest, "ute")
	var then := Time.get_ticks_usec() - began
	print("  its furthest space's way in (%d points) and out (%d) took %d us" % [way_in.points.size(), way_out.points.size(), then])
	t.ok(not way_in.is_empty() and not way_out.is_empty(), "it has both")
	t.ok(then < 30000, "under 30 ms more: %d us" % then)
