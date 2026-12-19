extends "res://tests/helper.gd"

# These keep to the clock, so they run on their own, after the rest (see tests/run.gd).
const RUN_ALONE := ["test_giving_up_for_the_day"]

# Where the delivery truck puts a pallet down, and what happens when there's nowhere.


func open_up() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.money = 500
	land.state.hour = 10.0


func put(what: String, cell: Vector2i, turn := 0) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": turn, "left": 0}.merged({"slots": Bag.empty(Things.BUILDS[what].slots)} if Things.BUILDS[what].has("slots") else {})})
	return id


func piece(at: Vector2i, what: String) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# Walls all the way round, and a door at the front.
func house(rect: Rect2i, has_roof: bool) -> void:
	for cell in Plot.cells(rect):
		if has_roof:
			land.state.roofs[cell] = {"what": "flat", "of": "planks", "turn": 0, "by": SAM}
		for side in Plot.SIDES:
			if not rect.has_point(cell + side):
				piece(Edges.between(cell, cell + side), "door" if cell == rect.position and side == Vector2i.UP else "timber_wall")


func test_not_under_a_roof(t):
	open_up()
	house(Rect2i(16, 0, 14, 5), true)
	var place := land.orders.place_by(22.0)
	t.ok(place.is_empty() or Plot.cells_of(place).all(func(cell): return not land.state.roofs.has(cell)), "%s" % place)


func test_not_where_nobody_can_get_to(t):
	open_up()
	var yard := Rect2i(16, 0, 14, 5)
	house(yard, false)
	piece(Edges.between(yard.position, yard.position + Vector2i.UP), "timber_wall")
	var place := land.orders.place_by(22.0)
	t.ok(place.is_empty() or Plot.cells_of(place).all(func(cell): return not yard.has_point(cell)), "%s" % place)


func test_not_across_the_front_of_the_shop(t):
	open_up()
	for x in range(12, 32):
		var id := put("shelves", Vector2i(x, 1))
		var front := Plot.access(land.state.builds[id])
		for stop in [x - 2.0, x + 0.0, x + 2.0]:
			var place := land.orders.place_by(stop)
			t.ok(not place.is_empty() and not Plot.cells_of(place).any(func(cell): return front.has(cell)), "shelves at %d, pallet at %s" % [x, place])
		land.change({"do": "build", "id": id, "build": null})


func test_giving_up_for_the_day(t):
	open_up()
	for cell in Plot.cells(Rect2i(0, 0, Plot.SIZE.x, Orders.BACK + 1)):
		put("timber_fence" if Things.BUILDS.has("timber_fence") else "crate", cell)
	land.request(SAM, "order", {"from": "seeds", "goods": {"radish_seeds": 5}, "way": Pages.EXPRESS})
	var id: int = land.state.orders.keys()[0]
	land.state.hour = 13.5
	var longest := 0
	for i in 1200:
		var began := Time.get_ticks_usec()
		land.orders.step(0.05)
		land.traffic.step(0.05)
		longest = maxi(longest, Time.get_ticks_usec() - began)
	print("    longest with %d builds: %.1f ms" % [land.state.builds.size(), longest / 1000.0])
	t.ok(longest < 60000, "never long enough to notice")
	var order: Dictionary = land.state.orders[id]
	t.eq([order.tries, order.is_out], [1, false], "")
	t.ok(order.due > 39.0, "a couple of hours later")
	land.orders.put_off(id, Orders.NO_ROOM_FOR_IT)
	t.eq(land.state.orders[id].due, 24.0 * 2 + Pages.OPENS, "then not until the morning")


func test_coming_back_while_out_cold(t):
	open_up()
	land.stand(SAM, Vector2(22.5, -3.95))
	var car := land.traffic.add(true, "car")
	car.merge({"x": 23.0, "speed": 8.0}, true)
	land.request(SAM, "knocked", {"id": car.id})
	land.arrive(SAM, Looks.clean({"name": SAM}))
	for i in 1600:
		land.traffic.step(0.05)
		land.rescue.step(0.05)
	t.eq([land.state.money, land.rescue.calls.size()], [500, 0], "nobody pays")


func test_the_second_time_is_free(t):
	open_up()
	for i in 2:
		land.stand(SAM, Vector2(22.5, -3.95))
		var car := land.traffic.add(true, "car")
		car.merge({"x": 23.0, "speed": 8.0}, true)
		t.eq(land.request(SAM, "knocked", {"id": car.id}), "", "")
		for k in 1600:
			land.traffic.step(0.05)
			land.rescue.step(0.05)
	t.eq(land.state.money, 500 - Rescue.cost(500), "once a day")


func test_two_people_on_the_same_crop(t):
	open_up()
	var cell := Vector2i(20, 8)
	land.stand(SAM, Vector2(20.5, 9.5))
	land.stand(JO, Vector2(21.5, 9.5))
	land.state.soil[cell] = Garden.plant("radishes", 0, SAM).merged({"ready": 1}, true)
	t.eq(land.request(SAM, "tend", {"cell": cell, "slot": 0, "does": "pick"}), "", "")
	t.eq(land.request(JO, "tend", {"cell": cell, "slot": 0, "does": "pick"}), Farming.TOO_LATE, "")
	land.state.soil[cell] = Garden.plant("radishes", 0, SAM)
	t.eq(land.request(SAM, "clear_soil", {"cell": cell, "what": "radishes"}), "", "")
	t.eq(land.request(JO, "clear_soil", {"cell": cell, "what": "radishes"}), Farming.TOO_LATE, "it's still soil")
	t.ok(land.state.soil.has(cell), "")


func test_not_in_the_only_gap_in_the_fence(t):
	for wide in [1, 2]:
		for row in [0, 1]:
			open_up()
			for x in Plot.SIZE.x:
				if x < 20 or x >= 20 + wide:
					put("fence", Vector2i(x, row))
			for stop in range(16, 26):
				var place := land.orders.place_by(stop)
				if not place.is_empty():
					var id: int = land.state.next_id
					land.change({"do": "build", "id": id, "build": place.merged({"left": 0, "slots": Bag.empty(8)})})
					t.ok(Orders._walked_to(land.in_the_way()).has(Vector2i(20, 10)), "a gap %d wide at %d, stopping at %d: %s" % [wide, row, stop, place])
					land.change({"do": "build", "id": id, "build": null})


func test_keeping_to_a_path(t):
	open_up()
	for x in range(5, 16):
		put("gravel_path", Vector2i(x, 6))
		put("gravel_path", Vector2i(x, 20))
	var way: Array = Plot.way(Vector2i(5, 5), {Vector2i(15, 5): true}, land.in_the_way())
	t.ok(way.filter(func(cell): return cell.y == 6).size() >= 8, "along the path just beside: %s" % [way])
	t.eq(way.filter(func(cell): return cell.y == 20).size(), 0, "but not one that's miles out of the way")
	var straight: Array = Plot.way(Vector2i(5, 30), {Vector2i(15, 30): true}, land.in_the_way())
	t.eq(straight.size(), 10, "and straight there where there aren't any")
	t.eq(Plot.way(Vector2i(5, 24), {Vector2i(9, 28): true}, land.in_the_way()).size(), 4, "across the corners, not in steps")



func test_round_a_lamp_post_close(t):
	open_up()
	put("lantern", Vector2i(20, 10))
	var blocked := land.in_the_way()
	t.ok(not blocked.cells.has(Vector2i(20, 10)), "not the whole tile")
	t.ok(Walking.is_free(Vector2(20.5, 10.3), blocked) == false, "the post is in the way")
	t.ok(Walking.is_free(Vector2(20.5, 10.85), blocked), "but right beside it isn't")


func test_not_between_two_things_at_a_corner(t):
	open_up()
	put("crate", Vector2i(20, 10))
	put("crate", Vector2i(21, 11))
	t.ok(not land.in_the_way().is_open_any(Vector2i(20, 11), Vector2i(21, 10)), "nobody squeezes through")


# The walls between the camera and a room come down. At turn 0 the camera looks from high x and low y.
const NEAR_SIDES := [[Vector2i.RIGHT, Vector2i.UP], [Vector2i.DOWN, Vector2i.RIGHT], [Vector2i.LEFT, Vector2i.DOWN], [Vector2i.UP, Vector2i.LEFT]]


func test_the_near_walls_fade_at_every_turn(t):
	var room := Rect2i(10, 10, 3, 3)
	var building := {}
	for cell in Plot.cells(room):
		building[cell] = true
	for turn in Iso.TURNS:
		Iso.turn = turn
		# From a corner the two near sides go; from straight on only the one facing the camera, and the sides stay up.
		var near: Array = NEAR_SIDES[turn / 2] if turn % 2 == 0 else [Iso.nearer()]
		for cell in Plot.cells(room):
			for side in Plot.SIDES:
				if not room.has_point(cell + side):
					t.eq(Houses.hides(Edges.between(cell, cell + side), building), side in near, "turn %d, %s side of %s" % [turn, side, cell])
	Iso.turn = 0
