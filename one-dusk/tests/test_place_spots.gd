extends "res://tests/pages_kit.gd"

# Where the mouse can put a vehicle, a bench and more parking. The host has the last word, so this must agree with it.


func in_the_row(square: int) -> Vector2:
	return Vector2(Layout.yard_cell(square)) + Vector2(0.5, 0.5)


func test_parking_centers_on_the_square_you_point_at(t):
	var view := busy_yard()
	view.yard.vehicles = [vehicle(9, "semi", 0)]
	var spot := PlaceSpots.park(view, "Sam", in_the_row(5), 9)
	t.eq([spot.rect, spot.why, spot.do.args], [Rect2(Layout.yard_cell(4), Vector2(3, 1)), "", {"vehicle": 9, "square": 4}], "a semi takes the squares either side")
	t.eq(PlaceSpots.park(view, "Sam", in_the_row(1), 9).do.args.square, 1, "pulled in at one end")
	t.eq(PlaceSpots.park(view, "Sam", in_the_row(8), 9).do.args.square, 6, "and the other")
	t.eq(PlaceSpots.park(view, "Sam", Vector2(12.0, 5.0), 9).rect, Rect2(), "nowhere near the row")
	t.eq(PlaceSpots.park(view, "Sam", Vector2(21.5, 14.5), 9).rect, Rect2(), "past the end of it")

func test_parking_stops_once_the_vehicle_is_parked_or_gone(t):
	var view := busy_yard()
	t.eq(PlaceSpots.park(view, "Sam", in_the_row(6), 8), {}, "already parked")
	t.eq(PlaceSpots.park(view, "Sam", in_the_row(6), 99), {}, "gone")

func test_the_host_agrees_about_every_square(t):
	for parked in [[], [[7, "semi", 1]], [[7, "semi", 3], [8, "ute", 7]], [[7, "caravan", 1], [8, "caravan", 4]]]:
		for kind in ["semi", "caravan", "ute"]:
			var world := World.start(1, {"Sam": "cook"})
			world.state.phase = "dusk"
			world.state.yard.vehicles = (parked.map(func(one): return vehicle(one[0], one[1], one[2])) + [vehicle(9, kind, 0)]).map(func(one): return one.merged({"wants": ["mild"], "from_sign": false, "number": 0}))
			for square in range(1, world.state.yard.squares + 1):
				var spot := PlaceSpots.park(world.view_for_players(), "Sam", in_the_row(square), 9)
				var copy := World.new()
				copy.state = world.snapshot()
				var asked: Dictionary = spot.do.get("args", {"vehicle": 9, "square": PlaceSpots.lowest(square, 3 if kind == "semi" else 2 if kind == "caravan" else 1, 8)})
				t.eq(copy.request("Sam", "park", asked).why, spot.why, "%s at %d beside %s" % [kind, square, parked])

func test_the_host_agrees_about_every_bench(t):
	var world := World.start(1, {"Sam": "cook"})
	world.state.phase = "prep"
	world.state.wood.planks = 8
	t.ok(world.request("Sam", "build", {"what": "bench", "cell": Vector2i(10, 10)}).ok, "one's there")
	for planks in [4, 3]:
		world.state.wood.planks = planks
		for cell in [Vector2i(8, 9), Vector2i(10, 10), Vector2i(19, 11)]:
			var spot := PlaceSpots.bench(world.view_for_players(), "Sam", Vector2(cell) + Vector2(0.5, 0.5))
			var copy := World.new()
			copy.state = world.snapshot()
			t.eq(copy.request("Sam", "build", {"what": "bench", "cell": cell}).why, spot.why, "%s with %d planks" % [cell, planks])
	world.state.wood.planks = 4
	var outside := PlaceSpots.bench(world.view_for_players(), "Sam", Vector2(3.5, 8.5))
	t.eq(outside.rect, Rect2(3, 8, 1, 1), "a red square, to show it's followed the mouse")
	t.eq([outside.why, outside.do], ["Benches go out the front.", {}], "and why not")

func test_parking_goes_at_the_end_of_the_row(t):
	var view := view_in()
	var at_the_end := in_the_row(10)
	var spot := PlaceSpots.parking(view, "Sam", at_the_end)
	t.eq([spot.rect, spot.why], [Rect2(Layout.yard_cell(9), Vector2(3, 1)), ""], "three more squares")
	t.eq([spot.do.ask, spot.do.args.what], ["build", "parking"], "click them")
	var elsewhere := PlaceSpots.parking(view, "Sam", Vector2(12.0, 5.0))
	t.eq([elsewhere.rect, elsewhere.do], [spot.rect, {}], "still shown, but a click somewhere else does nothing")
	view.today.parking_built = true
	t.eq(PlaceSpots.parking(view, "Sam", at_the_end), {}, "already done today")

# Building takes a while, so it has to notice if it can't be finished.
func test_building_stops_if_it_cannot_go_on(t):
	var view := view_in()
	var bench: Dictionary = PlaceSpots.bench(view, "Sam", Vector2(10.5, 10.5)).do
	var parking: Dictionary = PlaceSpots.parking(view, "Sam", in_the_row(10)).do
	t.ok(bench.still.call(view, "Sam") and parking.still.call(view, "Sam"), "both can start")
	t.eq(bench.facing, Vector2(10.5, 10.5), "looking at it")
	view.wood.planks = 3
	t.ok(not bench.still.call(view, "Sam") and not parking.still.call(view, "Sam"), "someone used the planks")
