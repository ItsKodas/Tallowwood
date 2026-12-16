extends "res://tests/helper.gd"

# Which sides of things they're used from.


func _cells(build: Dictionary) -> Array:
	var out := Plot.access(build).keys()
	out.sort()
	return out


func test_shelves_only_from_the_front(t):
	var shelves := {"what": "shelves", "cell": Vector2i(10, 10), "turn": 0}
	t.eq(_cells(shelves), [Vector2i(10, 9), Vector2i(11, 9)], "towards the highway")
	t.eq(_cells(shelves.merged({"turn": 1}, true)), [Vector2i(11, 10), Vector2i(11, 11)], "")
	t.eq(_cells(shelves.merged({"turn": 2}, true)), [Vector2i(10, 11), Vector2i(11, 11)], "")
	t.eq(_cells(shelves.merged({"turn": 3}, true)), [Vector2i(9, 10), Vector2i(9, 11)], "")


func test_the_front_is_the_side_without_the_boards(t):
	# However it's turned, the tiles are on the side its shelves open to.
	for turn in 4:
		var front := BuildLook.standing("shelves", Vector2i(10, 10), turn).basis * Vector3.FORWARD
		t.eq(Plot.side_way("front", turn), Vector2i(roundi(front.x), roundi(front.z)), "turned %d" % turn)


func test_a_crate_from_all_round(t):
	var crate := {"what": "crate", "cell": Vector2i(10, 10), "turn": 0}
	t.eq(Plot.access(crate).size(), 4, "")
	t.ok(Plot.access(crate).values().all(func(who): return who == Things.ANYONE), "")
	crate.is_private = true
	t.ok(Plot.access(crate).values().all(func(who): return who == Things.US), "customers leave it alone")
	t.eq(Plot.access({"what": "workbench", "cell": Vector2i(10, 10), "turn": 0}).size(), 6, "")
	for what in ["pile", "fence", "gravel_path", "bench", "lantern"]:
		t.eq(Plot.access({"what": what, "cell": Vector2i(10, 10), "turn": 0}), {}, what)


func test_nobody_reaches_in_through_the_back(t):
	start([SAM])
	clear_land()
	var id := build(SAM, "shelves", Vector2i(20, 10))
	land.state.builds[id].left = 0
	var bar := Bag.empty(9)
	bar[0] = {"item": "wood", "count": 5}
	land.set_person(SAM, {"bar": bar})
	for at in [[Vector2(21, 12.2), Homestead.FROM_FRONT], [Vector2(21, 9.2), ""], [Vector2(22.4, 10.0), ""]]:
		land.stand(SAM, at[0])
		t.eq(land.request(SAM, "store", {"id": id, "slot": 0, "many": 1}), at[1], str(at[0]))


func test_building_it_from_any_side(t):
	start([SAM])
	clear_land()
	var id := build(SAM, "shelves", Vector2i(20, 10))
	land.state.builds[id].left = 2
	land.stand(SAM, Vector2(21, 12.2))
	t.eq(land.request(SAM, "hammer", {"id": id}), "", "from behind")
	t.eq(land.state.builds[id].left, 1, "")


func test_customers_come_to_the_front(t):
	var around := Obstacles.new()
	var shelves := {"what": "shelves", "cell": Vector2i(10, 10), "turn": 0}
	t.eq(Plot.beside(shelves, around).size(), 2, "")
	for x in [10, 11]:
		around.cells[Vector2i(x, 9)] = true
	t.eq(Plot.beside(shelves, around), {}, "there's no other way to it")


func test_something_in_the_way_never_stops_it_going_there(t):
	start([SAM])
	clear_land()
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 60}, {"item": "sticks", "count": 20}] + Bag.empty(7)})
	land.change({"do": "wild", "cell": Vector2i(20, 9), "what": "gum"})
	land.stand(SAM, Vector2(22.5, 8.5))
	t.eq(land.request(SAM, "place", {"what": "shelves", "cell": Vector2i(20, 10), "turn": 0}), "", "a tree in front of half of it")
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": Vector2i(21, 9), "turn": 0}), "", "and a crate in front of the rest")
	t.ok(land.request(SAM, "place", {"what": "crate", "cell": Vector2i(20, 10), "turn": 0}) != "", "but never on top of it")
	t.eq(Plot.beside(land.state.builds.values()[0], land.in_the_way()), {}, "nobody can get to it")
