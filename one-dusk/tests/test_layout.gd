const STATIONS := ["hill", "creek", "chopping_board", "sauce_pot", "sauce_fire", "meat_pot", "meat_fire", "rack", "shelves", "pass", "wood", "radio", "sign", "drop"]


func all_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in Tuning.GRID_HEIGHT:
		for x in Tuning.GRID_WIDTH:
			cells.append(Vector2i(x, y))
	return cells

func test_every_station_is_on_the_map(t):
	t.eq(Layout.STATIONS.keys(), STATIONS, "the stations")
	var grid := Rect2i(0, 0, Tuning.GRID_WIDTH, Tuning.GRID_HEIGHT)
	for name in Layout.STATIONS:
		t.ok(grid.encloses(Layout.STATIONS[name]), name + " is on the grid")
	t.ok(grid.encloses(Layout.ROAD), "road"); t.ok(grid.encloses(Layout.BENCH_AREA), "bench area")
	t.ok(grid.has_point(Layout.yard_cell(Layout.max_squares())), "the last yard square")

func test_nothing_overlaps(t):
	var claimed := {}
	for name in Layout.STATIONS:
		var rect: Rect2i = Layout.STATIONS[name]
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				claimed[Vector2i(x, y)] = claimed.get(Vector2i(x, y), []) + [name]
	for y in range(Layout.ROAD.position.y, Layout.ROAD.end.y):
		for x in range(Layout.ROAD.position.x, Layout.ROAD.end.x):
			claimed[Vector2i(x, y)] = claimed.get(Vector2i(x, y), []) + ["road"]
	for square in range(1, Layout.max_squares() + 1):
		claimed[Layout.yard_cell(square)] = claimed.get(Layout.yard_cell(square), []) + ["yard"]
	for cell in claimed:
		t.eq(claimed[cell].size(), 1, "%s holds %s" % [cell, claimed[cell]])

func test_what_is_at(t):
	t.eq(Layout.what_is_at(Layout.STATIONS.sauce_pot.position), "sauce_pot", "pot")
	t.eq(Layout.what_is_at(Layout.STATIONS.sauce_pot.end - Vector2i.ONE), "sauce_pot", "pot's far corner")
	t.eq(Layout.what_is_at(Layout.STATIONS.sauce_pot.end), "", "just past the pot")
	t.eq(Layout.what_is_at(Layout.ROAD.position), "road", "road")
	t.eq(Layout.what_is_at(Layout.yard_cell(1)), "yard", "first square")
	t.eq(Layout.what_is_at(Layout.yard_cell(Layout.max_squares())), "yard", "a square not built yet")
	t.eq(Layout.what_is_at(Layout.BENCH_AREA.position), "", "bench area")
	for cell in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(Tuning.GRID_WIDTH, 0), Vector2i(0, Tuning.GRID_HEIGHT)]:
		t.eq(Layout.what_is_at(cell), "outside", "outside %s" % cell)

func test_the_yard_row_has_room_to_grow(t):
	t.eq(Layout.max_squares(), Tuning.YARD_SQUARES + Tuning.PARKING_SQUARES * Tuning.PARKING_DAYS, "8 plus 3 for each of four days")
	for square in range(1, Layout.max_squares()):
		t.eq(Layout.yard_cell(square + 1) - Layout.yard_cell(square), Vector2i.RIGHT, "square %d is next to the next" % square)

func test_the_pots_are_close_enough_to_talk(t):
	var sauce: Rect2i = Layout.STATIONS.sauce_pot
	var meat: Rect2i = Layout.STATIONS.meat_pot
	t.ok(Vector2(sauce.get_center() - meat.get_center()).length() <= 4.0, "a few steps apart")
	t.ok(all_cells().any(func(c): return Layout.what_is_at(c) == "" and sauce.grow(1).has_point(c) and meat.grow(1).has_point(c)), "one spot reaches both")

func test_the_chopping_board_is_between_the_beds_and_the_pots(t):
	var board: Rect2i = Layout.STATIONS.get("chopping_board", Rect2i())
	t.ok(board.position.x > Layout.STATIONS.hill.end.x, "past the hill")
	t.ok(board.end.x <= Layout.STATIONS.sauce_fire.position.x, "before the pots")

func test_the_bench_area_is_open(t):
	for y in range(Layout.BENCH_AREA.position.y, Layout.BENCH_AREA.end.y):
		for x in range(Layout.BENCH_AREA.position.x, Layout.BENCH_AREA.end.x):
			t.eq(Layout.what_is_at(Vector2i(x, y)), "", "bench area %d,%d" % [x, y])

func test_everything_can_be_reached_on_foot(t):
	var open := all_cells().filter(func(cell): return Layout.what_is_at(cell) == "")
	var reached := {open[0]: true}
	var queue := [open[0]]
	for look in open.size():
		if queue.is_empty():
			break
		var cell: Vector2i = queue.pop_back()
		for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if open.has(cell + step) and not reached.has(cell + step):
				reached[cell + step] = true
				queue.append(cell + step)
	t.eq(reached.size(), open.size(), "one open space")
	for name in Layout.STATIONS:
		var rect: Rect2i = Layout.STATIONS[name]
		var edge := rect.grow(1)
		t.ok(open.any(func(c): return reached.has(c) and edge.has_point(c) and not rect.has_point(c)), name + " has somewhere to stand")

func test_a_full_bench_area_leaves_everything_reachable(t):
	var open := all_cells().filter(func(cell): return Layout.what_is_at(cell) == "" and not Layout.BENCH_AREA.has_point(cell))
	var reached := {open[0]: true}
	var queue := [open[0]]
	for look in open.size():
		if queue.is_empty():
			break
		var cell: Vector2i = queue.pop_back()
		for step in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			if open.has(cell + step) and not reached.has(cell + step):
				reached[cell + step] = true
				queue.append(cell + step)
	t.eq(reached.size(), open.size(), "one open space with every bench cell filled")
	for name in Layout.STATIONS:
		var rect: Rect2i = Layout.STATIONS[name]
		var edge := rect.grow(1)
		t.ok(open.any(func(c): return reached.has(c) and edge.has_point(c) and not rect.has_point(c)), name + " still has somewhere to stand")
