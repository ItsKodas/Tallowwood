extends "res://tests/helper.gd"

# Car parks: parked cars are in the way of walkers. Drivers and staff walk round them, a car parking across someone's way
# doesn't send them home, and a driver at their door is clear of cars passing in the lane.

const CAR_PARK_CARS := preload("res://tests/test_car_park_cars.gd")
const FRAME := 1.0 / 60.0
# Ids for cars that are only in state.in_spaces, like the host's, which are in the millions.
const PARKED_FROM := 1400000

var lot
var _next_car := PARKED_FROM


# The roomy car park from test_car_park_cars, with nothing else about.
func roomy() -> void:
	lot = CAR_PARK_CARS.new()
	lot.roomy()
	land = lot.land


# The roomy car park with plenty of wood for sale by it, and no parking on the roadside, so customers only use spaces.
func busy_car_park(crate_at := Vector2i(27, 2)) -> void:
	roomy()
	lot.stock_up(["wood"], {"wood": 2000}, crate_at)
	lot.strip_full()


# The id of the space at this cell.
func space_at(cell: Vector2i) -> int:
	for id: int in land.state.builds:
		var build: Dictionary = land.state.builds[id]
		if build.what == Parking.SPACE and Vector2i(build.cell) == cell:
			return id
	return 0


func spaces() -> Array[int]:
	var out: Array[int] = []
	for id: int in land.state.builds:
		if land.state.builds[id].what == Parking.SPACE:
			out.append(id)
	return out


# A car in this space, as the host says so: only in state.in_spaces.
func park(space: int, kind := "car") -> void:
	land.change({"do": "in_space", "space": space, "car": {"id": _next_car, "kind": kind}})
	_next_car += 1


func unpark(space: int) -> void:
	land.change({"do": "in_space", "space": space, "car": {}})


# The body of the car in this space, as Highway.show_parked draws it.
func body_in(space: int) -> Box:
	var build: Dictionary = land.state.builds[space]
	var car: Dictionary = land.state.in_spaces[space]
	return Box.of(Plot.middle_of(build), Vector2(Traffic.LENGTHS[car.kind], 2.0 * Traffic.HALF_WIDE), Vector2(-Plot.side_way("front", build.turn)).angle())


# How near the nearest parked car's body is to a spot, and which space it's in.
func nearest_car(at: Vector2) -> Array:
	var out := [99.0, 0]
	for space: int in land.state.in_spaces:
		var far := body_in(space).far_from(at)
		if far < out[0]:
			out = [far, space]
	return out


func shopper_of(car: Dictionary) -> Dictionary:
	return land.traffic.shopper(car.id)


func test_drivers_walk_round_parked_cars(t):
	# The crate's up past the cars at (30, 6) and (32, 6), so the way there is round them.
	busy_car_park(Vector2i(31, 2))
	var gap := space_at(Vector2i(26, 6))
	for id in spaces():
		if land.state.builds[id].cell.y == 6:
			park(id)
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	for i in int(20.0 / 0.05):
		if car.has("lot"):
			break
		land.traffic.step(0.05)
	t.ok(car.has("lot") and land.state.builds[car.lot].cell.y == 16, "it booked a bottom-row space: %s" % [car.get("lot")])
	# The gap opens once it's booked, so there's a way through the top row.
	unpark(gap)
	var closest := [99.0, 0, Vector2.ZERO]
	var reached := false
	for i in int(90.0 / FRAME):
		land.traffic.step(FRAME)
		var shopper := shopper_of(car)
		if shopper.is_empty():
			continue
		var near := nearest_car(shopper.at)
		if near[0] < closest[0]:
			closest = [near[0], near[1], shopper.at]
		if shopper.doing == "shopping":
			reached = true
			break
	t.ok(reached, "the driver got to the crate")
	t.ok(closest[0] >= Walking.ELBOW - 0.01, "never in a parked car: %.3f from the one in %s, at %s" % closest)


func test_a_car_parking_across_a_walker_doesnt_send_them_home(t):
	roomy()
	lot.strip_full()
	land.state.hour = 12.0
	land.traffic._until_hungry = 1e9
	lot.put("counter", Vector2i(31, 2))
	lot.put("menu_board", Vector2i(33, 1), 0, {"menu": ["garden_salad"], "is_open": true})
	# Every top-row space taken while it books, so it books one in the bottom row and walks across the top row.
	var top := spaces().filter(func(id): return land.state.builds[id].cell.y == 6)
	for id in top:
		park(id)
	var car := land.traffic.add_hungry(["garden_salad"])
	for i in int(20.0 / 0.05):
		if car.has("lot"):
			break
		land.traffic.step(0.05)
	t.ok(car.has("lot") and land.state.builds[car.lot].cell.y == 16, "it booked a bottom-row space: %s" % [car.get("lot")])
	for id in top:
		unpark(id)
	var shopper := {}
	for i in int(60.0 / 0.05):
		land.traffic.step(0.05)
		shopper = shopper_of(car)
		if not shopper.is_empty() and shopper.doing == "to_queue" and shopper.wait <= 0.0 and not shopper.way.is_empty():
			break
	t.eq(shopper.get("doing"), "to_queue", "the driver's off to the counter")
	# The first empty space on their way, a few steps on.
	var across := 0
	for step in range(2, shopper.get("way", []).size()):
		var cell: Vector2i = shopper.way[step]
		for id in spaces():
			if id != car.get("lot", 0) and not land.state.in_spaces.has(id) and Plot.area(land.state.builds[id]).has_point(cell):
				across = id
		if across != 0:
			break
	t.ok(across != 0, "their way crosses an empty space: %s" % [shopper.get("way")])
	if across == 0:
		return
	park(across)
	var closest := 99.0
	for i in int(60.0 / FRAME):
		land.traffic.step(FRAME)
		closest = minf(closest, body_in(across).far_from(shopper.at))
		if shopper.doing != "to_queue":
			break
	t.eq(shopper.doing, "queued", "they still got to the queue")
	t.ok(closest >= Walking.ELBOW - 0.01, "round the car, never nearer than %.3f" % closest)


func test_the_way_opens_when_a_car_leaves(t):
	roomy()
	var space := space_at(Vector2i(26, 6))
	var under := Vector2i(26, 7)
	var blocked := land.in_the_way()
	t.ok(not blocked.is_taken(under) and blocked.is_open(Vector2i(26, 7), Vector2i(26, 8)), "an empty space is open")
	t.ok(Plot.way(Vector2i(27, 4), {Vector2i(27, 11): true}, blocked).has(Vector2i(27, 8)), "and the way goes through it")
	park(space)
	t.ok(land.in_the_way() == blocked, "a car parking doesn't build it all again")
	t.ok(blocked.is_taken(under), "the car's in the way")
	t.ok(not blocked.is_open(Vector2i(26, 7), Vector2i(26, 8)), "and nobody gets through it")
	t.ok(not Plot.way(Vector2i(27, 4), {Vector2i(27, 11): true}, blocked).has(Vector2i(27, 8)), "so the way goes round")
	unpark(space)
	t.ok(land.in_the_way() == blocked, "nor does it leaving")
	t.ok(not blocked.is_taken(under) and blocked.is_open(Vector2i(26, 7), Vector2i(26, 8)), "the space is open again")
	t.ok(Plot.way(Vector2i(27, 4), {Vector2i(27, 11): true}, blocked).has(Vector2i(27, 8)), "and the way goes through it again")
	park(space)
	park(space_at(Vector2i(28, 6)))
	land.change({"do": "in_space", "space": 0, "car": {}})
	t.ok(land.in_the_way() == blocked, "nor do they all going")
	t.ok(not blocked.is_taken(under) and not blocked.is_taken(Vector2i(28, 7)), "and they're all open")
	park(space)
	land._in_the_way = null
	t.ok(land.in_the_way().is_taken(under), "built again, the car's still in the way")


# Spots all over the biggest car park.
func spot(i: int) -> Vector2:
	return Vector2(6.5 + fmod(i * 7.37, Plot.SIZE.x - 12.0), 0.5 + fmod(i * 3.71, 64.0))


# Walking.is_free at 1000 spots, for each of these, best of 3: microseconds for 1000. Each round times them all one after
# the other, so a busy PC slows them alike.
func is_free_takes(all: Array) -> Array:
	var best := all.map(func(_one): return 1 << 30)
	for again in 3:
		for one in all.size():
			var began := Time.get_ticks_usec()
			for i in 1000:
				Walking.is_free(spot(i), all[one])
			best[one] = mini(best[one], Time.get_ticks_usec() - began)
	return best


func test_parked_cars_are_cheap_for_walkers(t):
	lot = CAR_PARK_CARS.new()
	lot.biggest_full()
	land = lot.land
	var full: Dictionary = land.state.in_spaces
	land.state.in_spaces = {}
	land._in_the_way = null
	var nobody := land.in_the_way()
	land.state.in_spaces = full
	land._in_the_way = null
	var blocked := land.in_the_way()
	var took := is_free_takes([nobody, blocked])
	var empty: int = took[0]
	var parked: int = took[1]
	print("  Walking.is_free 1000 times over the biggest car park: %d us empty, %d us full" % [empty, parked])
	t.eq(blocked.car_boxes.size(), full.size(), "every car's in the way")
	t.ok(parked <= empty * 2, "at most twice as long full: %d us, %d us empty" % [parked, empty])
	# Only the cars within reach of a spot's tile are looked at, and that gives the same answers as looking at them all.
	var looked := 0
	var wrong := []
	for i in 1000:
		looked += blocked.car_near.get(Vector2i(spot(i).floor()), []).size()
		var by_all: bool = Walking._is_free_of_tiles(spot(i), blocked) and blocked.car_boxes.values().all(func(box: Box) -> bool: return box.far_from(spot(i)) >= Walking.ELBOW - Walking.CLOSE)
		if Walking.is_free(spot(i), blocked) != by_all:
			wrong.append(spot(i))
	print("  cars looked at a spot: %.2f" % (looked / 1000.0))
	t.eq(wrong, [], "the same answers as looking at every car")
	var space: int = full.keys()[full.size() / 2]
	var box: Box = blocked.car_boxes[space]
	var best := 1 << 30
	for again in 20:
		var began := Time.get_ticks_usec()
		blocked.unpark(space)
		blocked.park(space, box)
		best = mini(best, Time.get_ticks_usec() - began)
	# And with nothing known about where cars keep people out, as for a car in a space nobody's parked in yet.
	var cold := 1 << 30
	for again in 3:
		Obstacles._known.clear()
		var began := Time.get_ticks_usec()
		blocked.unpark(space)
		blocked.park(space, box)
		cold = mini(cold, Time.get_ticks_usec() - began)
	print("  a car leaving and parking again: %d us, %d us the first time" % [best, cold])
	t.ok(best < 500, "a car parking and leaving is under 0.5 ms: %d us" % best)
	t.ok(cold < 500, "even the first time: %d us" % cold)


func test_staff_look_again_only_beside_whats_in_the_way(t):
	roomy()
	land.state.hour = 12.0
	land.change({"do": "staff", "name": "Mo", "by": SAM, "staff": {"look": 901, "job": "stocker", "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	land.staff.arrived({"staff": "Mo", "id": 901, "door": Vector2(27.5, 3.5)})
	var mo := land.staff.walker_of("Mo")
	# A rock where they're going, so there's no way there and they go straight for it, down the same column.
	grow(Vector2i(27, 12), "rock")
	var way := [Vector2i(27, 12)]
	mo.merge({"wait": 0.0, "plan_in": 1e9, "way": way}, true)
	land.staff._walk(mo, FRAME)
	t.ok(is_same(mo.way, way), "a tile far down the same column isn't looked at again: %s" % [mo.way])
	mo.at = Vector2(27.5, 11.4)
	land.staff._walk(mo, FRAME)
	t.ok(not is_same(mo.way, way) and mo.way == way, "beside it, they look again, and there's still no way round: %s" % [mo.way])


func test_staff_walk_round_a_car_that_parks_on_their_way(t):
	roomy()
	land.state.hour = 12.0
	land.change({"do": "staff", "name": "Mo", "by": SAM, "staff": {"look": 901, "job": "stocker", "post": 0, "start": 8, "end": 16, "worked": 0.0}})
	land.staff.arrived({"staff": "Mo", "id": 901, "door": Vector2(27.5, 3.5)})
	var mo := land.staff.walker_of("Mo")
	var goal := Vector2i(27, 12)
	mo.merge({"wait": 0.0, "plan_in": 1e9, "doing": "carrying"}, true)
	mo.way = Plot.way(Vector2i(27, 3), {goal: true}, land.in_the_way())
	t.ok(mo.way.has(Vector2i(27, 7)), "Mo's way goes across the empty space: %s" % [mo.way])
	var space := space_at(Vector2i(26, 6))
	var closest := 99.0
	for i in int(30.0 / FRAME):
		if not land.state.in_spaces.has(space) and Vector2i(mo.at.floor()) == Vector2i(27, 5):
			park(space)
		land.staff.step(FRAME)
		if land.state.in_spaces.has(space):
			closest = minf(closest, body_in(space).far_from(mo.at))
		if mo.way.is_empty():
			break
	t.ok(land.state.in_spaces.has(space), "a car parked on their way")
	t.ok(closest >= Walking.ELBOW - 0.01, "they went round it, never nearer than %.3f" % closest)
	t.eq(Vector2i(mo.at.floor()), goal, "and got there")


# The roomy car park with its lane this wide, the bottom row of spaces moved down to fit.
func roomy_wide(wide: int) -> void:
	lot = CAR_PARK_CARS.new()
	lot.fresh()
	land = lot.land
	var bottom := 10 + wide
	lot.pave(Vector2i(20, -2), Vector2i(25, 9))
	lot.pave(Vector2i(10, 6), Vector2i(19, 9))
	lot.pave(Vector2i(26, 6), Vector2i(35, 9))
	lot.pave(Vector2i(6, 10), Vector2i(39, bottom - 1))
	lot.pave(Vector2i(10, bottom), Vector2i(35, bottom + 3))
	for x in range(10, 36, 2):
		lot.put(Parking.SPACE, Vector2i(x, bottom), 0)
	for x in [10, 12, 14, 16, 18, 26, 28, 30, 32, 34]:
		lot.put(Parking.SPACE, Vector2i(x, 6), 2)


# The nearest a ute comes to this spot on any way in or out of the other spaces, where it runs straight along a lane, not
# turning into or out of a space: [how near, the space, the point].
func nearest_passing(map: LaneMap, spot: Vector2, own: int) -> Array:
	var out := [99.0, 0, Vector2.ZERO]
	for id in spaces():
		var cell := Vector2i(land.state.builds[id].cell)
		if id == own or not CarParkRoute.is_routable(map, cell):
			continue
		for route: Dictionary in [CarParkRoute.way_in(map, cell), CarParkRoute.way_out(map, cell, "ute")]:
			var points: PackedVector2Array = route.points
			var facings: PackedFloat32Array = route.facings
			for i in points.size():
				if absf(sin(2.0 * facings[i])) > 0.001:
					continue
				var far := Box.of(points[i], Vector2(Traffic.LENGTHS.ute, 2.0 * Traffic.HALF_WIDE), facings[i]).far_from(spot)
				if far < out[0]:
					out = [far, id, points[i]]
	return out


func test_a_driver_at_their_door_is_clear_of_passing_cars(t):
	for wide in [6, 7, 8]:
		if wide == 6:
			roomy()
		else:
			roomy_wide(wide)
		var map := LaneMap.of(land.state)
		var used := 0
		for id in spaces():
			var cell := Vector2i(land.state.builds[id].cell)
			if not CarParkRoute.is_routable(map, cell):
				continue
			used += 1
			var car := {"kind": "ute"}
			land.traffic._book(car, id)
			var door: Vector2 = car.door
			var tile := Vector2i(door.floor())
			t.ok(map.lanes.has(tile), "lane %d wide: the door of %s is on a lane tile, at %s" % [wide, cell, door])
			var build: Dictionary = land.state.builds[id]
			var own := Box.of(Plot.middle_of(build), Vector2(Traffic.LENGTHS.ute, 2.0 * Traffic.HALF_WIDE), Vector2(-Plot.side_way("front", build.turn)).angle())
			t.ok(own.far_from(Vector2(tile) + Vector2.ONE * 0.5) >= Walking.ELBOW, "lane %d wide: the door of %s isn't under its own car" % [wide, cell])
			var near := nearest_passing(map, door, id)
			t.ok(near[0] >= Walking.ELBOW, "lane %d wide: the door of %s at %s is %.3f from a ute on the way to or from %s, at %s" % [wide, cell, door, near[0], land.state.builds.get(near[1], {}).get("cell"), near[2]])
		t.ok(used >= 20, "lane %d wide: %d spaces used" % [wide, used])
