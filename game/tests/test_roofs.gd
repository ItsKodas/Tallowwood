extends "res://tests/helper.gd"

# Windows, which buildings are closed in, and the roofs over them.

const INSIDE := Vector2i(23, 5)


func begin(planks := 0) -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 4.5))
	if planks > 0:
		give(SAM, {"planks": planks})


func lay(tiles: Rect2i) -> void:
	for cell in Plot.cells(tiles):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}


func wall(at: Vector2i, what := "timber_wall") -> void:
	land.state.walls[at] = {"what": what, "drew": SAM, "built": SAM}


# A room with its floor and walls.
func room(tiles: Rect2i) -> void:
	lay(tiles)
	for cell in Plot.cells(tiles):
		for side in Plot.SIDES:
			if not tiles.has_point(cell + side):
				wall(Edges.between(cell, cell + side))


func put_on(what := "gable", of := "planks", turn := 0, at := INSIDE) -> String:
	return land.request(SAM, "roof", {"at": at, "what": what, "of": of, "turn": turn})


func test_what_counts_as_closed_in(t):
	begin()
	room(Rect2i(22, 4, 3, 2))
	t.eq(Roofs.building(land.state, INSIDE).size(), 6, "")
	var gap := Edges.between(Vector2i(24, 4), Vector2i(25, 4))
	land.state.walls.erase(gap)
	t.eq(Roofs.building(land.state, INSIDE), {}, "a gap lets the weather in")
	for what in ["door", "timber_window", "stone_wall"]:
		wall(gap, what)
		t.eq(Roofs.building(land.state, INSIDE).size(), 6, what)
	lay(Rect2i(25, 4, 2, 2))
	t.eq([Roofs.building(land.state, INSIDE).size(), Roofs.building(land.state, Vector2i(25, 4))], [6, {}], "a verandah isn't part of it")
	room(Rect2i(25, 4, 2, 2))
	t.eq(Roofs.building(land.state, INSIDE).size(), 10, "but another room is")
	t.eq(Roofs.building(land.state, Vector2i(10, 10)), {}, "")


func test_putting_one_on(t):
	begin(10)
	lay(Rect2i(22, 4, 3, 2))
	t.eq(put_on(), Roofs.NOT_CLOSED, "")
	room(Rect2i(22, 4, 3, 2))
	for bad in [["dome", "planks", 0], ["gable", "wood", 0], ["gable", "planks", 2], ["hip", "planks", -1]]:
		t.eq(put_on(bad[0], bad[1], bad[2]), Homestead.NONSENSE, "")
	t.eq([put_on(), bar_count(SAM, "planks"), land.state.roofs.size()], ["", 4, 6], "one for each tile")
	t.eq([put_on("skillion", "planks", 3), bar_count(SAM, "planks"), land.state.roofs[INSIDE].what], ["", 4, "skillion"], "another shape costs nothing")
	t.eq(put_on("hip", "bricks"), "Needs 6 more bricks.", "")
	give(SAM, {"bricks": 6})
	t.eq([put_on("hip", "bricks"), bar_count(SAM, "planks"), bar_count(SAM, "bricks")], ["", 10, 0], "the old ones come back")
	t.ok(Carpentry.is_sound(land.state), "it's fine in a save")
	room(Rect2i(25, 4, 1, 2))
	t.eq([Roofs.cost(land.state, Roofs.building(land.state, INSIDE), "bricks").needs], [{"bricks": 2}], "only the new room has to be paid for")
	land.stand(SAM, Vector2(40, 25))
	t.eq([put_on(), land.request(SAM, "unroof", {"at": INSIDE})], [Homestead.TOO_FAR, Homestead.TOO_FAR], "")


func test_taking_it_off(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	put_on()
	t.eq(land.request(SAM, "take_piece", {"at": Edges.of_cell(INSIDE)}), Roofs.ROOF_FIRST, "")
	land.request(SAM, "take_piece", {"at": Edges.between(Vector2i(24, 4), Vector2i(25, 4))})
	t.eq(land.state.roofs.size(), 6, "it stays up without a wall")
	t.eq([land.request(JO, "unroof", {"at": INSIDE}), land.state.roofs, bar_count(JO, "planks")], ["", {}, 6], "")
	t.eq(land.request(JO, "unroof", {"at": INSIDE}), Homestead.GONE, "")


func test_bad_ones_in_a_save(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	put_on()
	for bad in [{"what": "dome"}, {"of": 3}, {"turn": 9}, {"by": null}]:
		var state: Dictionary = land.state.duplicate(true)
		state.roofs[INSIDE].merge(bad, true)
		t.ok(not Carpentry.is_sound(state), str(bad))
	var floating: Dictionary = land.state.duplicate(true)
	floating.roofs[Vector2i(40, 20)] = floating.roofs[INSIDE]
	t.ok(not Carpentry.is_sound(floating), "nothing under it")


func test_every_shape_of_floor(t):
	var of := func(rows: Array) -> Dictionary:
		var out := {}
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "#":
					out[Vector2i(x, y)] = true
		return out
	t.eq(Roofs.rects(of.call(["#"])), [Rect2i(0, 0, 1, 1)], "")
	t.eq(Roofs.rects(of.call(["####", "####"])), [Rect2i(0, 0, 4, 2)], "")
	t.eq(Roofs.rects(of.call(["#..", "#..", "###"])).size(), 2, "one for each arm of an L")
	t.eq(Roofs.rects(of.call([".#.", "###", ".#."])).size(), 2, "")
	for rows in [["#"], ["######"], ["##..", "##..", "####"], ["###", "#.#", "###"], ["##.", ".##"]]:
		var cells: Dictionary = of.call(rows)
		var covered := {}
		for rect in Roofs.rects(cells):
			for cell in Plot.cells(rect):
				covered[cell] = true
		t.eq(covered.size(), cells.size(), "all of %s and nothing else" % [rows])


func test_windows_stop_people(t):
	begin()
	lay(Rect2i(22, 4, 3, 2))
	var at := Edges.between(INSIDE, INSIDE + Vector2i.DOWN)
	wall(at, "timber_window")
	t.ok(not land.in_the_way().is_open(INSIDE, INSIDE + Vector2i.DOWN) or Plot.blocked(land.state).edges.has(at), "nobody climbs through")


func test_going_in_and_out(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	wall(Edges.between(Vector2i(23, 3), Vector2i(23, 4)), "door")
	t.eq(put_on(), "", "")
	var houses := Houses.new()
	houses.show_all(land.state)
	var stand := func(spot: Vector2) -> Array:
		for i in 20:
			houses.step(0.05, spot, [spot])
		return [houses.inside.size(), houses.shut]
	t.eq(stand.call(Vector2(23.5, 2.5)), [0, 0.0], "outside")
	t.eq(stand.call(Vector2(23.5, 4.5)), [6, 1.0], "in through the door")
	t.eq([houses.shows(Vector2(23.5, 1.5)), houses.shows(Vector2(28.5, 5.0))], [true, false], "out through the open door, and not through a wall")
	t.eq(stand.call(Vector2(24.5, 5.5)), [6, 1.0], "")
	t.eq([houses.shows(Vector2(23.5, 2.5)), houses.can_point_at(Vector2i(23, 2)), houses.can_point_at(INSIDE)], [false, false, true], "with the door shut, only the inside is there")
	houses.step(0.05, Vector2(24.5, 5.5), [])
	houses.change()
	houses.step(0.05, Vector2(24.5, 5.5), [])
	t.eq(houses.shut, 1.0, "it doesn't go dark because someone built something")
	t.eq(stand.call(Vector2(23.5, 2.5)), [0, 0.0], "and out again")
	# A window, seen from straight across the room.
	wall(Edges.between(Vector2i(24, 4), Vector2i(25, 4)), "timber_window")
	houses.change()
	t.eq(stand.call(Vector2(22.5, 4.5)), [6, 1.0], "")
	t.eq([Vector2(29.0, 4.5), Vector2(29.0, 5.4), Vector2(29.0, 7.5), Vector2(29.0, 1.5), Vector2(45.0, 4.5)].map(houses.shows), [true, true, false, false, false], "a cone, and only so far")
	stand.call(Vector2(23.5, 2.5))
	var roof: Node3D = houses._roofs[0].node
	wall(Vector2i(60, 41))
	houses.change()
	stand.call(Vector2(23.5, 2.5))
	t.ok(houses._roofs[0].node == roof, "a wall somewhere else doesn't make the roof again")
	houses.free()


func test_everyone_gets_the_same_roof(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	var friend: Dictionary = land.state.duplicate(true)
	t.eq(put_on(), "", "")
	var change: Dictionary = land.take_changes().filter(func(one): return one.do == "roof")[0]
	# Someone who's just joined already has the room that was built onto it after.
	for cell in [Vector2i(25, 4), Vector2i(25, 5)]:
		friend.floors[cell] = land.state.floors[INSIDE]
	Homestead.apply(friend, change)
	t.eq(friend.roofs, land.state.roofs, "")
