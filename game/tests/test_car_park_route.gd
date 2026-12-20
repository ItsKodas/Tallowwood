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


# The roomy car park with a second crossing at x 36..41, down to the lane's east end, which it widens to x 41.
func two_ways() -> void:
	roomy()
	pave(Vector2i(36, -2), Vector2i(41, 9))
	pave(Vector2i(40, 10), Vector2i(41, 15))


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
			t.ok(is_equal_approx(points[0].y, Plot.TURNS_FROM), "%s %s starts on the land side of the near lane: %s" % [name, cell, points[0]])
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
			t.ok(is_equal_approx(points[-1].y, Plot.TURNS_FROM), "%s %s ends on the land side of the near lane: %s" % [name, cell, points[-1]])
			t.ok(Vector2.from_angle(facings[-1]).is_equal_approx(Vector2.LEFT), "%s %s going -x" % [name, cell])
			t.near(points[-1].x, route.joins - CarParkRoute.RUN_OUT, "%s %s runs out past where it joins" % [name, cell])
			var joins := -1
			for i in points.size():
				if joins < 0 and points[i].distance_to(Vector2(route.joins, Plot.TURNS_FROM)) < 0.001:
					joins = i
			t.ok(joins > backs, "%s %s reaches the near lane where it says, at %.2f" % [name, cell, route.joins])
			var is_road := joins > 0
			for i in range(joins, points.size()):
				is_road = is_road and is_equal_approx(points[i].y, Plot.TURNS_FROM) and Vector2.from_angle(facings[i]).is_equal_approx(Vector2.LEFT)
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


# Whether the run of lane tiles along way through tile reaches the strip: a crossing, not a lane.
func is_crossing(lanes: LaneMap, tile: Vector2i, way: Vector2i) -> bool:
	for step in [way, -way]:
		var at := tile
		while lanes.lanes.has(at):
			if at.y <= -2:
				return true
			at += step
	return false


# The narrowest run of lane tiles across way, from tile on along the lane both ways: [from, to] across, both included.
func lane_across(lanes: LaneMap, tile: Vector2i, way: Vector2i) -> Vector2i:
	var side := Vector2i(absi(way.y), absi(way.x))
	var best := Vector2i(0, 1 << 20)
	for step in [way, -way]:
		var at := tile
		while lanes.lanes.has(at):
			var lo := at
			while lanes.lanes.has(lo - side):
				lo -= side
			var hi := at
			while lanes.lanes.has(hi + side):
				hi += side
			var from := lo.x * side.x + lo.y * side.y
			var to := hi.x * side.x + hi.y * side.y
			if to - from < best.y - best.x:
				best = Vector2i(from, to)
			at += step
	return best


# The way along the lane point i faces, within 0.1 rad, on a lane run (not a crossing), or (0, 0). Facing across a lane,
# as a car does turning into a space, isn't along one.
func lane_way(lanes: LaneMap, route: Dictionary, i: int) -> Vector2i:
	var p: Vector2 = route.points[i]
	var tile := Vector2i(floori(p.x), floori(p.y))
	if not lanes.lanes.has(tile):
		return Vector2i.ZERO
	for way: Vector2i in Plot.SIDES:
		if absf(angle_difference(route.facings[i], Vector2(way).angle())) < 0.1:
			var across := lane_across(lanes, tile, way)
			if is_crossing(lanes, tile, way) or across.y - across.x + 1 >= LaneMap.TOO_WIDE:
				return Vector2i.ZERO
			return way
	return Vector2i.ZERO


# How far point i is from the lane's middle towards the side its way keeps to.
func keep_offset(lanes: LaneMap, route: Dictionary, i: int, way: Vector2i) -> float:
	var p: Vector2 = route.points[i]
	var across := lane_across(lanes, Vector2i(floori(p.x), floori(p.y)), way)
	var middle := (across.x + across.y + 1) / 2.0
	var left := LaneMap.keep_left(way)
	return (p.x - middle) * left.x if way.y != 0 else (p.y - middle) * left.y


# Point i is on a lane run, facing along it, and more than a quarter tile over the middle on the side the other way keeps to.
func wrong_side(lanes: LaneMap, route: Dictionary, i: int) -> bool:
	var way := lane_way(lanes, route, i)
	return way != Vector2i.ZERO and keep_offset(lanes, route, i, way) < -0.25


# The stretches of a route on the wrong side: [first point, last point, how far] each.
func wrong_stretches(lanes: LaneMap, route: Dictionary) -> Array:
	var out := []
	var along: PackedFloat32Array = route.along
	for i in along.size():
		if not wrong_side(lanes, route, i):
			continue
		var gone := along[i] - along[i - 1] if i > 0 else 0.0
		if not out.is_empty() and out[-1][1] == i - 1:
			out[-1][1] = i
			out[-1][2] += gone
		else:
			out.append([i, i, gone])
	return out


# Whether a way in comes onto the lane already on the wrong side: no point on its side of the lane, facing the same way,
# before it first crosses over. That's the far-line leg of step 2.
func comes_on_wrong(lanes: LaneMap, route: Dictionary) -> bool:
	var stretches := wrong_stretches(lanes, route)
	if stretches.is_empty():
		return false
	var first: int = stretches[0][0]
	var way := lane_way(lanes, route, first)
	for i in first:
		if lane_way(lanes, route, i) == way and keep_offset(lanes, route, i, way) > -0.25:
			return false
	return true


# The move point i is in, as [from, to], or [].
func move_of(route: Dictionary, i: int) -> Array:
	var moves: PackedInt32Array = route.moves
	for m in range(0, moves.size(), 2):
		if moves[m] <= i and i <= moves[m + 1]:
			return [moves[m], moves[m + 1]]
	return []


# Whether any of a route's cells at point i is on the half of the lane across [from, to] that the other way keeps to.
func on_far_half(lanes: LaneMap, cells: Array, way: Vector2i, across: Vector2i) -> bool:
	var middle := (across.x + across.y + 1) / 2.0
	var left := LaneMap.keep_left(way)
	for tile: Vector2i in cells:
		var at := tile.x if way.y != 0 else tile.y
		var side := float(left.x if way.y != 0 else left.y)
		if lanes.lanes.has(tile) and at >= across.x and at <= across.y and (at + 0.5 - middle) * side < 0.0:
			return true
	return false


func test_every_wrong_side_stretch_is_booked_whole(t):
	var longest := 0.0
	for name in ["roomy", "two_ways"]:
		if name == "roomy":
			roomy()
		else:
			two_ways()
		var lanes := map()
		var used := 0
		for cell in cells_of(lanes):
			if not CarParkRoute.is_routable(lanes, cell):
				continue
			used += 1
			var route := CarParkRoute.way_in(lanes, cell)
			var stretches := wrong_stretches(lanes, route)
			for stretch: Array in stretches:
				longest = maxf(longest, stretch[2])
			t.ok(route.has("moves") and route.has("cells"), "%s %s says what's booked" % [name, cell])
			if not route.has("moves"):
				continue
			for stretch: Array in stretches:
				var way := lane_way(lanes, route, stretch[0])
				var p: Vector2 = route.points[stretch[0]]
				var across := lane_across(lanes, Vector2i(floori(p.x), floori(p.y)), way)
				for i in range(stretch[0], stretch[1] + 1):
					var move := move_of(route, i)
					t.ok(not move.is_empty(), "%s %s: wrong side at point %d, inside a move" % [name, cell, i])
					if not move.is_empty():
						t.ok(not on_far_half(lanes, route.cells[move[0]], way, across), "%s %s: the move with point %d starts on its own half" % [name, cell, i])
		print("  %s: %d of %d spaces routable" % [name, used, lanes.spaces.size()])
		if name == "two_ways":
			roomy()
			var before := map()
			for cell in cells_of(before):
				t.ok(CarParkRoute.is_routable(lanes, cell), "two_ways %s is still used: %s" % [cell, CarParkRoute.why_not(lanes, cell)])
	print("  the longest wrong-side stretch is %.2f tiles" % longest)


func test_cars_keep_left_where_there_is_room(t):
	roomy()
	var lanes := map()
	var falls_back: Array[Vector2i] = []
	var cells := cells_of(lanes)
	cells.sort()
	for cell in cells:
		var route := CarParkRoute.way_in(lanes, cell)
		if comes_on_wrong(lanes, route):
			falls_back.append(cell)
	print("  these spaces fall back to the far-line leg: %s" % [falls_back])
	for cell: Vector2i in [Vector2i(10, 16), Vector2i(12, 16), Vector2i(34, 6)]:
		var route := CarParkRoute.way_in(lanes, cell)
		t.ok(not comes_on_wrong(lanes, route), "%s keeps left, then S-bends" % cell)
		var most := 0.0
		for stretch: Array in wrong_stretches(lanes, route):
			most = maxf(most, stretch[2])
		t.ok(most > 0.0 and most <= 7.0, "%s: on the wrong side for at most 7 tiles: %.2f" % [cell, most])


func test_moves_cover_every_join(t):
	roomy()
	var lanes := map()
	var half: float = Traffic.LENGTHS.ute / 2.0
	for cell in cells_of(lanes):
		var way_in := CarParkRoute.way_in(lanes, cell)
		var way_out := CarParkRoute.way_out(lanes, cell, "car")
		for route: Dictionary in [way_in, way_out]:
			var is_in := is_same(route, way_in)
			var name := "%s %s" % [cell, "in" if is_in else "out"]
			if not route.has("moves"):
				t.ok(false, "%s has moves" % name)
				continue
			var moves: PackedInt32Array = route.moves
			var facings: PackedFloat32Array = route.facings
			var points: PackedVector2Array = route.points
			var n := points.size()
			var is_sorted := moves.size() >= 2 and moves.size() % 2 == 0
			for m in range(0, moves.size(), 2):
				is_sorted = is_sorted and moves[m] <= moves[m + 1] and moves[m + 1] < n and (m == 0 or moves[m] > moves[m - 1] + 1)
			t.ok(is_sorted, "%s: moves sorted and apart: %s" % [name, moves])
			for i in range(1, n):
				if absf(angle_difference(facings[i - 1], facings[i])) > 0.001:
					var move := move_of(route, i)
					t.ok(not move.is_empty() and move[0] <= i - 1, "%s: the turn at point %d is inside a move" % [name, i])
			if is_in:
				var k := 0
				while k < n - 1:
					var lowest := INF
					for a in [1.0, -1.0]:
						for b in [1.0, -1.0]:
							lowest = minf(lowest, points[k].y + sin(facings[k]) * half * a + cos(facings[k]) * Traffic.HALF_WIDE * b)
					if lowest >= 0.0:
						break
					k += 1
				t.ok(moves[0] == 0 and moves[1] >= k, "%s: off the road and the strip in one move, to point %d: %s" % [name, k, moves])
				t.eq(moves[-1], n - 1, "%s: the last move runs to the end" % name)
			else:
				t.ok(moves[0] == 0 and moves[1] >= route.backs, "%s: backing out is one move, to %d: %s" % [name, route.backs, moves])
			t.eq(route.cells.size(), n, "%s: cells for every point" % name)
		var again_in := CarParkRoute.way_in(lanes, cell)
		var again_out := CarParkRoute.way_out(lanes, cell, "ute")
		t.ok(is_same(again_in.cells, way_in.cells) and is_same(again_in.moves, way_in.moves), "%s: the way in's cells and moves are shared" % cell)
		t.ok(is_same(again_out.cells, way_out.cells) and is_same(again_out.moves, way_out.moves), "%s: the way out's are too" % cell)


func test_body_cells_are_exact(t):
	var car := CarParkRoute.body_cells(Vector2(10.5, 10.5), 0.0, "car", 0.0)
	var want: Array[Vector2i] = []
	for y in range(9, 12):
		for x in range(9, 12):
			want.append(Vector2i(x, y))
	t.eq(car, want, "a car facing along x")
	var ute := CarParkRoute.body_cells(Vector2(10.5, 10.5), 0.3, "ute", 0.0)
	var tilted: Array[Vector2i] = [Vector2i(8, 9), Vector2i(9, 9), Vector2i(10, 9), Vector2i(11, 9), Vector2i(8, 10),
			Vector2i(9, 10), Vector2i(10, 10), Vector2i(11, 10), Vector2i(12, 10), Vector2i(9, 11), Vector2i(10, 11),
			Vector2i(11, 11), Vector2i(12, 11)]
	t.eq(ute, tilted, "a ute turned 0.3")
	var padded := CarParkRoute.body_cells(Vector2(10.5, 10.5), 0.0, "car", CarParkRoute.PAD)
	t.eq(padded.size(), 15, "padded, the car's ends reach into the next tiles: %s" % [padded])


func test_route_cells_cover_the_body_between_points(t):
	roomy()
	var lanes := map()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var half: float = Traffic.LENGTHS.ute / 2.0
	var wide: float = Traffic.HALF_WIDE
	var misses := 0
	var checked := 0
	for cell in cells_of(lanes):
		for route: Dictionary in [CarParkRoute.way_in(lanes, cell), CarParkRoute.way_out(lanes, cell, "car")]:
			if not route.has("cells"):
				t.ok(false, "%s has cells" % cell)
				continue
			var points: PackedVector2Array = route.points
			var facings: PackedFloat32Array = route.facings
			var n := points.size()
			var sets: Array[Dictionary] = []
			for i in n:
				var seen := {}
				for tile: Vector2i in route.cells[i]:
					seen[tile] = true
				sets.append(seen)
			for i in n:
				var j := mini(i + 1, n - 1)
				for s in ([0.0] if i == n - 1 else [0.0, 0.25, 0.5, 0.75, 1.0]):
					var at := points[i].lerp(points[j], s)
					var facing := lerp_angle(facings[i], facings[j], s)
					var f := Vector2.from_angle(facing)
					var side := Vector2(-f.y, f.x)
					for k in 50:
						var p := at + f * rng.randf_range(-half, half) + side * rng.randf_range(-wide, wide)
						var tile := Vector2i(floori(p.x), floori(p.y))
						if tile.y < -2:
							continue
						checked += 1
						if not sets[i].has(tile) and not sets[j].has(tile):
							misses += 1
							if misses <= 5:
								t.ok(false, "%s: %s at point %d + %.2f isn't in its cells" % [cell, tile, i, s])
	t.ok(checked > 10000, "checked %d" % checked)
	t.eq(misses, 0, "every bit of the body is in its cells")
	var out := CarParkRoute.way_out(lanes, Vector2i(12, 16), "ute")
	t.eq(CarParkRoute.way_out(lanes, Vector2i(12, 16), "car").cells, out.cells, "the same cells for every kind")
	var any_road := false
	for cells: Array in out.cells:
		for tile: Vector2i in cells:
			any_road = any_road or tile.y < -2
	t.ok(not any_road, "no road tiles")


# Two lanes in the same rows, y 10..15: A1 at x 10..30 under the crossing at x 20..25, and A2 at x 36..60, reached only
# by going down from A1's west end at x 10..15 to a lane at y 20..25 and up again at x 50..55. Four spaces below A2,
# west of the way up, so a car turns into them heading west along A2.
func split_lanes() -> LaneMap:
	var drive: Array[Vector2i] = []
	for r: Rect2i in [Rect2i(20, -2, 6, 12), Rect2i(10, 10, 21, 6), Rect2i(10, 16, 6, 4), Rect2i(10, 20, 51, 6),
			Rect2i(50, 16, 6, 4), Rect2i(36, 10, 25, 6)]:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				drive.append(Vector2i(x, y))
	var spaces: Array[Dictionary] = []
	for x in [40, 42, 44, 46]:
		spaces.append({"cell": Vector2i(x, 16), "turn": 0})
	return LaneMap.make(drive, spaces)


func test_another_lane_in_the_same_rows_isnt_the_far_half(t):
	var lanes := split_lanes()
	var used := 0
	for cell in cells_of(lanes):
		if not CarParkRoute.is_routable(lanes, cell):
			continue
		used += 1
		var route := CarParkRoute.way_in(lanes, cell)
		var points: PackedVector2Array = route.points
		var through_a1 := false
		for p in points:
			through_a1 = through_a1 or p.x < 31.0 and p.y >= 10.0 and p.y < 13.0
		t.ok(through_a1, "%s: the way in goes through A1's north half" % cell)
		var moves: PackedInt32Array = route.moves
		var from: int = moves[-2]
		t.ok(points[from].x > 35.0, "%s: its last move starts past A1, at %s: %s" % [cell, points[from], moves])
	t.eq(used, 4, "every space used: %s" % [CarParkRoute.unused_words(lanes)])


# A way in's moves without the far-half rule: every turn, carried on SETTLES past its end, and [0, k], with any that touch
# or overlap made one. As [from, to] pairs.
func turn_moves(route: Dictionary, k: int) -> Array:
	var facings: PackedFloat32Array = route.facings
	var along: PackedFloat32Array = route.along
	var n := facings.size()
	var pairs := [[0, k]]
	var i := 1
	while i < n:
		if absf(angle_difference(facings[i - 1], facings[i])) <= 0.001:
			i += 1
			continue
		var from := i - 1
		while i < n and absf(angle_difference(facings[i - 1], facings[i])) > 0.001:
			i += 1
		var to := i - 1
		var turned := to
		while to + 1 < n and along[to + 1] - along[turned] <= CarParkRoute.SETTLES + 0.000001:
			to += 1
		pairs.append([from, to])
	pairs.sort()
	var out := []
	for one: Array in pairs:
		if not out.is_empty() and one[0] <= out[-1][1] + 1:
			out[-1][1] = maxi(out[-1][1], one[1])
		else:
			out.append(one.duplicate())
	return out


# On the biggest land, a way in is one move from the road only where its turns run into each other all the way, or where
# its first move, off the road and the strip, already takes its body onto the far half of the lane it turns from.
func test_the_biggest_car_parks_last_moves(t):
	var lanes := biggest()
	var half: float = Traffic.LENGTHS.ute / 2.0
	var whole := 0
	var chained := 0
	var longest := 0.0
	for cell in cells_of(lanes):
		var route := CarParkRoute.way_in(lanes, cell)
		var moves: PackedInt32Array = route.moves
		var points: PackedVector2Array = route.points
		var facings: PackedFloat32Array = route.facings
		longest = maxf(longest, route.along[moves[-1]] - route.along[moves[-2]])
		if moves[-2] != 0:
			continue
		whole += 1
		var k := 0
		while k < points.size() - 1:
			var lowest := INF
			for a in [1.0, -1.0]:
				for b in [1.0, -1.0]:
					lowest = minf(lowest, points[k].y + sin(facings[k]) * half * a + cos(facings[k]) * Traffic.HALF_WIDE * b)
			if lowest >= 0.0:
				break
			k += 1
		var turns := turn_moves(route, k)
		if turns.size() == 1:
			chained += 1
			continue
		var last := points.size() - 1
		while last > 0 and lane_way(lanes, route, last) == Vector2i.ZERO:
			last -= 1
		var way := lane_way(lanes, route, last)
		var across := lane_across(lanes, Vector2i(floori(points[last].x), floori(points[last].y)), way)
		var reaches := false
		for j in mini(turns[0][1] + 3, points.size()):
			reaches = reaches or on_far_half(lanes, route.cells[j], way, across)
		t.ok(way != Vector2i.ZERO and reaches, "%s: one move, but its first move %s doesn't reach the far half: %s" % [cell, turns[0], moves])
	print("  biggest: %d ways in are one move (%d of them turn all the way); the longest last move is %.1f tiles" % [whole, chained, longest])
	t.ok(whole < lanes.spaces.size() / 4, "most ways in are more than one move: %d are one" % whole)
