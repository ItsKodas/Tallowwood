extends "res://tests/helper.gd"

# Getting about near thin walls, for people and for drivers.

const FLOOR := {"what": "timber_floor", "drew": SAM, "built": SAM}
const WALL := {"what": "timber_wall", "drew": SAM, "built": SAM}
const DOOR := {"what": "door", "drew": SAM, "built": SAM}

# A room of these tiles, with its door in the middle of the side facing the road.
var room := Rect2i(20, 6, 5, 4)
var door := Edges.between(Vector2i(22, 5), Vector2i(22, 6))


func put(at: Vector2i, piece: Variant) -> void:
	land.change({"do": "piece", "at": at, "piece": piece})


func build_room(has_door := true) -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for cell in Plot.cells(room):
		put(Edges.of_cell(cell), FLOOR)
	for at in Pieces.laid("timber_wall", Edges.of_cell(room.position), Edges.of_cell(room.end - Vector2i.ONE), true):
		put(at, WALL)
	if has_door:
		put(door, DOOR)


func test_nobody_walks_through_a_wall(t):
	build_room(false)
	var inside := Rect2(room)
	var got_out := 0
	for seconds in [1.0 / 240.0, 1.0 / 60.0, 1.0 / 13.0, 1.0]:
		for i in 48:
			var spot := Plot.middle(room)
			var direction := Vector2.from_angle(i * TAU / 48.0)
			for frame in int(minf(4.0 / seconds, 400.0)):
				spot = Walking.step(spot, direction, seconds, land.in_the_way())
				if not inside.grow(-Walking.ELBOW).has_point(spot):
					got_out += 1
					break
	t.eq(got_out, 0, "out of 192 tries")


func test_nobody_gets_in_either(t):
	build_room(false)
	var got_in := 0
	for i in 72:
		var out := Vector2.from_angle(i * TAU / 72.0)
		var spot := Plot.middle(room) + out * 5.0
		for frame in 240:
			spot = Walking.step(spot, -out, 1.0 / 30.0, land.in_the_way())
		got_in += 1 if Rect2(room).grow(Walking.ELBOW - 0.01).has_point(spot) else 0
	t.eq(got_in, 0, "out of 72 tries")


func test_a_doorway_never_catches(t):
	build_room()
	var caught := []
	for from_inside in [false, true]:
		for i in 11:
			# Keys mostly go slanting across the map. Nobody starts so far over that they're walking away from it.
			for slant in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				for seconds in [1.0 / 144.0, 1.0 / 60.0, 1.0 / 12.0]:
					var way := 1.0 if from_inside else -1.0
					var spot := Vector2(22.5 + (i - 5) * 0.09 - slant * 0.6, 6.0 + way)
					if from_inside and not Rect2(room).grow(-0.4).has_point(spot):
						continue
					for frame in int(1.0 / seconds):
						spot = Walking.step(spot, Vector2(slant, -way).normalized(), seconds, land.in_the_way())
					if (spot.y < 6.0) != from_inside:
						caught.append([from_inside, i, slant, snappedf(seconds, 0.001), spot])
	t.eq(caught, [], "")


func test_sliding_along_a_wall(t):
	build_room(false)
	var spot := Vector2(21.0, 8.0)
	for frame in 60:
		spot = Walking.step(spot, Vector2(1.0, -1.0).normalized(), 1.0 / 30.0, land.in_the_way())
	t.near(spot.y, 6.0 + Edges.THIN + Walking.ELBOW, "up against it")
	t.near(spot.x, 25.0 - Edges.THIN - Walking.ELBOW, "and along to the corner")


func test_the_way_out_is_never_through_a_wall(t):
	build_room(false)
	land.state.builds[90] = {"what": "crate", "cell": Vector2i(20, 6), "turn": 0, "left": 0, "slots": Bag.empty(4)}
	var out := Walking.way_out(Vector2(20.3, 6.5), Plot.blocked(land.state))
	t.ok(Rect2(room).has_point(out), "still inside, at %s" % out)


func shop_inside() -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(22, 9), "turn": 0, "left": 0, "slots": [{"item": "wood", "count": 20}, null, null, null]}})
	land.change({"do": "build", "id": id + 1, "build": {"what": "sign", "cell": Vector2i(18, 1), "turn": 0, "left": 0, "sells": ["wood"]}})
	return id


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


func wait_for_shopper() -> void:
	land.traffic.add(true, "car", ["wood"])
	while land.traffic.shoppers.is_empty():
		drive(0.1)


func test_drivers_use_the_door(t):
	build_room()
	shop_inside()
	wait_for_shopper()
	var crossed := []
	var last: Vector2 = land.traffic.shoppers[0].at
	while not land.traffic.shoppers.is_empty():
		drive(0.05)
		if not land.traffic.shoppers.is_empty():
			var now: Vector2 = land.traffic.shoppers[0].at
			if not Edges.is_clear(last, now, land.in_the_way().edges):
				crossed.append(now)
			last = now
	t.eq(crossed, [], "never through a wall")
	t.ok(land.state.money > 0, "they bought some")


func test_with_no_door_they_leave(t):
	build_room(false)
	shop_inside()
	wait_for_shopper()
	drive(60.0)
	t.eq([land.state.money, land.today.no_way, land.traffic.vehicles.size()], [0, 1, 0], "and it counts for the morning report")


func test_walled_in_while_shopping(t):
	build_room()
	shop_inside()
	wait_for_shopper()
	while land.traffic.shoppers[0].at.y < 7.5:
		drive(0.05)
	put(door, WALL)
	drive(90.0)
	t.eq([land.traffic.shoppers.size(), land.traffic.vehicles.size()], [0, 0], "back to the car and gone")


func test_built_in_front_of_a_driver(t):
	build_room()
	shop_inside()
	var back := Edges.between(Vector2i(20, 9), Vector2i(20, 10))
	put(back, DOOR)
	wait_for_shopper()
	while land.traffic.shoppers[0].at.y < 4.0:
		drive(0.05)
	put(door, WALL)
	drive(90.0)
	t.ok(land.state.money > 0, "they went round to the other door")
	t.eq(land.traffic.vehicles.size(), 0, "and left")
