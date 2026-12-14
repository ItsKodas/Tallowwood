const FRAME := 1.0 / 60.0


func view_with(builds := [], vehicles := []) -> Dictionary:
	return {"builds": builds, "yard": {"vehicles": vehicles}}

func bench(x: int, y: int) -> Dictionary:
	return {"what": "bench", "cell": Vector2i(x, y)}

func walk(from: Vector2, direction: Vector2, seconds: float, blocked: Dictionary) -> Vector2:
	var spot := from
	for i in roundi(seconds / FRAME):
		spot = Walking.step(spot, direction, FRAME, blocked)
	return spot


func test_crossing_the_map_takes_about_eight_seconds(t):
	var spot := Vector2(Walking.ELBOW, 8.5)
	var frames := 0
	for i in 1000:
		if spot.x >= Tuning.GRID_WIDTH - Walking.ELBOW:
			break
		spot = Walking.step(spot, Vector2.RIGHT, FRAME, {})
		frames += 1
	t.ok(absf(frames * FRAME - 8.0) < 0.5, "%.1f s" % (frames * FRAME))

func test_stays_on_the_map(t):
	for direction in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT, Vector2(1, 1).normalized()]:
		var spot := walk(Vector2(12.5, 12.5), direction, 10.0, {})
		t.ok(Rect2(0, 0, 24, 16).grow(-Walking.ELBOW + 0.01).has_point(spot), "%s ends at %s" % [direction, spot])

func test_nobody_walks_through_a_station(t):
	var blocked := Walking.blocked_cells(view_with())
	for name in Layout.STATIONS:
		var rect := Rect2(Layout.STATIONS[name])
		t.ok(not Walking.is_free(rect.get_center(), blocked), name + " is solid")
	var spot := walk(Vector2(9.5, 3.0), Vector2.DOWN, 2.0, blocked)
	t.ok(absf(spot.y - (4.0 - Walking.ELBOW)) < 0.01, "stops right at the pot: %s" % spot)

func test_slides_along_things(t):
	var blocked := Walking.blocked_cells(view_with())
	var spot := walk(Vector2(9.0, 3.5), Vector2(1, 1).normalized(), 1.0, blocked)
	t.ok(spot.x > 10.5, "keeps going sideways: %s" % spot)

func test_a_big_step_cannot_jump_over_anything(t):
	var blocked := Walking.blocked_cells(view_with())
	var spot := Walking.step(Vector2(9.5, 3.5), Vector2.DOWN, 5.0, blocked)
	t.ok(Walking.is_free(spot, blocked) and spot.y < 4.0, "after a freeze: %s" % spot)

func test_what_is_in_the_way(t):
	var waiting := {"square": 0, "squares": 3}
	var parked := {"square": 2, "squares": 3}
	var blocked := Walking.blocked_cells(view_with([bench(9, 9), {"what": "parking", "cell": Vector2i(10, 14)}], [waiting, parked]))
	t.ok(blocked.has(Vector2i(9, 9)), "a bench")
	t.ok(not blocked.has(Vector2i(10, 14)), "not empty parking")
	for square in [2, 3, 4]:
		t.ok(blocked.has(Layout.yard_cell(square)), "parked on square %d" % square)
	t.ok(not blocked.has(Layout.yard_cell(1)) and not blocked.has(Layout.yard_cell(5)), "free squares either side")

# Every place on the map, with whatever just appeared there.
func test_there_is_always_a_way_out(t):
	var full_yard := []
	for square in range(1, 18, 3):
		full_yard.append({"square": square, "squares": 3})
	var benches := []
	for y in range(9, 12):
		for x in range(8, 20):
			benches.append(bench(x, y))
	for setting in [view_with(), view_with(benches, full_yard)]:
		var blocked := Walking.blocked_cells(setting)
		var open := Walking.open_ground(blocked)
		for x in range(0, 49):
			for y in range(0, 33):
				var out := Walking.way_out(Vector2(x, y) / 2.0, blocked, open)
				if not Walking.is_free(out, blocked) or not open.has(Vector2i(out)):
					t.ok(false, "%s leads to %s" % [Vector2(x, y) / 2.0, out])
		t.ok(true, "all checked")

func test_the_way_out_is_the_nearest_one(t):
	var blocked := Walking.blocked_cells(view_with([bench(12, 10)]))
	var out := Walking.way_out(Vector2(12.9, 10.5), blocked, Walking.open_ground(blocked))
	t.ok(out.distance_to(Vector2(13.0 + Walking.ELBOW, 10.5)) < 0.02, "just past the near side: %s" % out)

# Eight benches around one cell.
func test_walled_in_counts_as_stuck(t):
	var ring := []
	for x in [11, 12, 13]:
		for y in [9, 10, 11]:
			if Vector2i(x, y) != Vector2i(12, 10):
				ring.append(bench(x, y))
	var blocked := Walking.blocked_cells(view_with(ring))
	var open := Walking.open_ground(blocked)
	var middle := Vector2(12.5, 10.5)
	t.ok(Walking.is_free(middle, blocked), "nothing on top of them")
	t.ok(Walking.is_stuck(middle, blocked, open), "but nowhere to go")
	t.ok(not Walking.is_stuck(Walking.way_out(middle, blocked, open), blocked, open), "and there's a way out")
	t.ok(not Walking.is_stuck(Vector2(12.5, 8.5), blocked, open), "outside the ring is fine")

func test_everyone_starts_apart_and_on_open_ground(t):
	var blocked := Walking.blocked_cells(view_with())
	var open := Walking.open_ground(blocked)
	var taken := []
	t.ok(Walking.START_SPOTS.size() >= 10, "room for ten")
	for i in Walking.START_SPOTS.size():
		var spot := Walking.free_start(taken)
		t.ok(not Walking.is_stuck(spot, blocked, open), "person %d can move" % (i + 1))
		t.ok(taken.all(func(other): return other.distance_to(spot) >= 1.0), "person %d has room" % (i + 1))
		taken.append(spot)
	t.ok(Walking.free_start(taken) in taken, "still somewhere if all are taken")
