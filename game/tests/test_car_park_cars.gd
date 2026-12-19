extends "res://tests/helper.gd"

# Car parks: cars that book a space, stay on the road until their turn, turn in and park nose first.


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


# One car park, as in test_car_park_route: a crossing at x 20..25 down to a lane at y 10..15 running x 10..35, 13 spaces
# below the lane facing up and 10 above it facing down. leave is cells left without driveway.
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


# The sample with the lane carried on 4 tiles past each end of the rows of spaces, so every space can be used.
func roomy(seed := -1, leave: Array = []) -> void:
	sample(seed, leave)
	pave(Vector2i(6, 10), Vector2i(9, 15))
	pave(Vector2i(36, 10), Vector2i(39, 15))


func map() -> LaneMap:
	return LaneMap.of(land.state)


# Runs the road, with nobody asleep and no day ending.
func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


# Without wiping the land: a crate of stock on free grass, and a sign by the road selling it. Gives the crate's id.
func stock_up(sells: Array, stock: Dictionary, crate_at := Vector2i(27, 2), sign_at := Vector2i(28, 0)) -> int:
	land.stand(SAM, Vector2(crate_at) + Vector2(0.5, 1.5))
	var crate := build(SAM, "crate", crate_at)
	give(SAM, stock)
	land.request(SAM, "store_all", {"id": crate})
	land.stand(SAM, Vector2(sign_at) + Vector2(1.0, 1.5))
	var sign := build(SAM, "sign", sign_at)
	land.request(SAM, "paint", {"id": sign, "sells": sells})
	return crate


# A wiped land with the crate and sign, as in test_traffic.
func open_up(sells: Array, stock: Dictionary, crate_at := Vector2i(27, 2), sign_at := Vector2i(28, 0)) -> int:
	fresh()
	return stock_up(sells, stock, crate_at, sign_at)


# The roomy car park with wood for sale by it.
func car_park_open() -> int:
	roomy()
	return stock_up(["wood"], {"wood": 40})


# The build id's cell.
func cell_of(id: int) -> Vector2i:
	return Vector2i(land.state.builds[id].cell)


# Steps until the car is doing that, for at most this long. Whether it got there.
func until(car: Dictionary, doing: int, seconds := 40.0) -> bool:
	for i in int(seconds / 0.05):
		if car.doing == doing:
			return true
		land.traffic.step(0.05)
	return car.doing == doing


# The tiles of the space at this cell.
func space_rect(lanes: LaneMap, cell: Vector2i) -> Rect2i:
	var faces: Vector2i = lanes.spaces[cell].faces
	return Rect2i(cell, Vector2i(2, 4) if faces.x == 0 else Vector2i(4, 2))


# As in test_car_park_route: the first point whose ute isn't all on lane, the space or the road, or -1.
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


# A car parked on the roadside at x, with nobody out of it.
func parked_on_roadside(x: float) -> Dictionary:
	var car := land.traffic.add(true, "car", ["wood"])
	car.merge({"wants": [], "rests": false, "doing": Traffic.PARKED, "spot": x, "x": x, "y": Plot.LAYBY, "speed": 0.0, "passes": true}, true)
	return car


func test_a_car_parks_nose_first_in_a_space(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until(car, Traffic.IN_SPACE), "parked in a space, doing %d" % car.doing)
	if car.doing != Traffic.IN_SPACE:
		return
	var parked := CarParkRoute.parked_at(map(), cell_of(car.lot))
	t.ok(Vector2(car.x, car.y).distance_to(parked.position) <= 0.05, "at %s, the space's middle is %s" % [Vector2(car.x, car.y), parked.position])
	t.ok(absf(angle_difference(car.facing, parked.facing)) <= 0.05, "nose in: %.3f, wants %.3f" % [car.facing, parked.facing])
	t.eq(car.speed, 0.0, "stopped")
	t.ok(map().lanes.has(Vector2i(car.door.floor())), "the driver gets out in the lane behind it, at %s" % car.door)
	t.eq(land.state.in_spaces.get(car.lot), {"id": car.id, "kind": "car"}, "everyone hears the space is taken")
	t.ok(land._changes.any(func(one): return one.do == "in_space" and one.space == car.lot), "sent as a change")


func test_on_its_way_its_body_stays_on_driveway_or_road(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	var lanes := map()
	var ticks := 0
	var bad := ""
	for i in 800:
		land.traffic.step(0.05)
		if car.doing == Traffic.TURNING_IN:
			ticks += 1
			var at := {"points": PackedVector2Array([Vector2(car.x, car.y)]), "facings": PackedFloat32Array([car.facing])}
			if bad == "" and first_misfit(lanes, cell_of(car.lot), at) >= 0:
				bad = "%s facing %.2f" % [Vector2(car.x, car.y), car.facing]
		if car.doing == Traffic.IN_SPACE:
			break
	t.ok(ticks > 20, "turned in for %d steps" % ticks)
	t.eq(bad, "", "its corners all on lane, its space or the road")
	t.eq(car.doing, Traffic.IN_SPACE, "and parked")


func test_cars_behind_never_overlap_one_turning_in(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	# Both well onto the road, where nothing's taken off it, the second close behind at the same speed.
	car.x = 100.0
	var behind := land.traffic.add(true, "car")
	behind.merge({"wants": [], "rests": false, "x": car.x + 6.0, "cruise": car.cruise}, true)
	var closest := INF
	var closest_turning := INF
	var turning := 0
	var seen := 0
	for i in 800:
		land.traffic.step(0.05)
		if car.y < Plot.ROAD_EDGE + Traffic.LENGTHS.car / 2.0:
			t.ok(land.traffic.vehicles.has(behind), "the one behind is still on the road")
			if not land.traffic.vehicles.has(behind):
				return
			seen += 1
			closest = minf(closest, absf(car.x - behind.x))
			if car.doing == Traffic.TURNING_IN:
				turning += 1
				closest_turning = minf(closest_turning, absf(car.x - behind.x))
		if car.doing == Traffic.IN_SPACE:
			break
	t.ok(turning > 10, "measured %d steps while it turned in on the road, %d in all" % [turning, seen])
	t.ok(closest >= Traffic.LENGTHS.car, "%.2f apart at the closest" % closest)
	t.ok(closest_turning < 10.0, "the one behind was close while it turned in, %.2f behind" % closest_turning)


# Someone parked on the roadside just past the crossing isn't in the way of a car turning off the road, even at the moment
# it's nearly across the road's edge, level with them.
func test_a_car_turning_in_doesnt_brake_for_the_roadside(t):
	car_park_open()
	parked_on_roadside(18.5)
	var car := land.traffic.add(true, "car", ["wood"])
	car.merge({"doing": Traffic.TURNING_IN, "x": 24.0, "y": Plot.ROAD_EDGE - 0.05, "lot": 1}, true)
	t.ok(absf(car.y - Plot.LAYBY) < 1.2, "level with the parked car")
	t.ok(land.traffic._room_ahead(car) > Traffic.IN_CAR_PARK, "room %.2f" % land.traffic._room_ahead(car))


func test_only_one_car_moves_in_the_car_park(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until(car, Traffic.TURNING_IN), "the first turns in")
	t.ok(land.traffic.is_car_park_busy(), "so the car park's busy")
	var next := land.traffic.add(true, "car", ["wood"])
	next.x = 95.0
	land.traffic.step(0.05)
	t.ok(car.doing == Traffic.TURNING_IN and next.doing != Traffic.DRIVING, "the next decided while the first was turning in")
	t.ok(until(next, Traffic.PARKED), "the next parks, doing %d" % next.doing)
	t.ok(not next.has("lot"), "on the roadside")


func test_a_far_space_loses_to_a_near_roadside_spot(t):
	roomy()
	stock_up(["wood"], {"wood": 40}, Vector2i(70, 2), Vector2i(70, 0))
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until(car, Traffic.PARKED), "parked, doing %d" % car.doing)
	t.ok(not car.has("lot"), "on the roadside, by the sign")


# One of those on its own on a land with the car park open: the caravan, the truck, a staff car or an applicant.
func comes(who: String) -> Dictionary:
	var crate := car_park_open()
	var sign: int = land.state.next_id - 1
	match who:
		"caravan":
			return land.traffic.add(true, "caravan", ["wood"])
		"truck":
			land.traffic.send_truck(999)
		"staff":
			land.change({"do": "staff", "name": "Kim", "by": SAM, "staff": {"look": 424242, "job": "counter", "post": crate, "start": 0, "end": 23, "worked": 0.0}})
			land.staff._send_for("Kim", land.state.staff.Kim)
		"applicant":
			land.traffic.add(true, "car").merge({"applying": sign, "rests": false, "wants": []}, true)
	return land.traffic.vehicles[0]


func test_trucks_staff_and_caravans_never_use_spaces(t):
	for who in ["caravan", "truck", "staff", "applicant"]:
		var vehicle := comes(who)
		var booked := false
		for i in 800:
			land.traffic.step(0.05)
			booked = booked or vehicle.has("lot") or vehicle.doing > Traffic.LEAVING
			if vehicle.doing == Traffic.PARKED:
				break
		# Stopped on the roadside, so it really did make up its mind with spaces free.
		t.eq(vehicle.doing, Traffic.PARKED, "the %s stopped on the roadside" % who)
		t.ok(not booked, "the %s never took a space" % who)


func test_an_unused_space_is_never_chosen(t):
	var gap: Array = []
	for y in range(10, 16):
		gap.append_array([Vector2i(18, y), Vector2i(19, y)])
	roomy(-1, gap)
	# Goods are only sold from storage near the sign, so the sign's by the crate too.
	var crate := stock_up(["wood"], {"wood": 200}, Vector2i(12, 2), Vector2i(12, 0))
	var lanes := map()
	t.ok(not CarParkRoute.is_routable(lanes, Vector2i(12, 16)) and not CarParkRoute.is_routable(lanes, Vector2i(12, 6)), "the spaces by the crate can't be used")
	var nearest := Vector2i(-1, -1)
	for cell: Vector2i in lanes.spaces:
		var far: float = CarParkRoute.parked_at(lanes, cell).position.distance_to(Plot.middle_of(land.state.builds[crate]))
		if nearest.x < 0 or far < CarParkRoute.parked_at(lanes, nearest).position.distance_to(Plot.middle_of(land.state.builds[crate])):
			nearest = cell
	t.ok(nearest.x < 19, "the nearest space to the crate is one of them, %s" % nearest)
	var booked := {}
	for i in 10:
		land.traffic.add(true, "car", ["wood"])
		for step in 240:
			land.traffic.step(0.05)
			for one in land.traffic.vehicles:
				if one.has("lot"):
					booked[cell_of(one.lot)] = true
	t.ok(land.today.stopped > 0, "%d stopped" % land.today.stopped)
	t.eq(booked.keys().filter(func(cell: Vector2i) -> bool: return cell.x < 19), [], "none past the gap")
	t.eq(booked.keys().filter(func(cell: Vector2i) -> bool: return not CarParkRoute.is_routable(lanes, cell)), [], "none that can't be used")


func test_a_car_park_upstream_of_the_sign_is_used(t):
	roomy()
	# Goods are only sold from storage near the sign, so the crate's by the sign.
	stock_up(["wood"], {"wood": 40}, Vector2i(7, 2), Vector2i(5, 0))
	var car := land.traffic.add(true, "car", ["wood"])
	var crossed_at := INF
	for i in 400:
		land.traffic.step(0.05)
		if car.has("lot"):
			crossed_at = car.x
			break
	t.ok(car.has("lot"), "it booked a space")
	t.ok(crossed_at > 26.0, "before it reached the crossing, at %.1f" % crossed_at)


func test_a_booked_car_stays_a_road_car_until_its_turn(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	var was_booked := false
	var wrong := []
	var turned_at := -1.0
	for i in 800:
		land.traffic.step(0.05)
		if car.doing in [Traffic.PULLING_IN, Traffic.PARKED, Traffic.LEAVING]:
			wrong.append("got a roadside place")
		if car.has("lot") and car.doing == Traffic.DRIVING:
			was_booked = true
			if car.x < car.spot:
				wrong.append("on the road past its turn at %.2f" % car.x)
			if car.bay != car.lot:
				wrong.append("bay %d isn't its space" % car.bay)
		if car.doing == Traffic.TURNING_IN and turned_at < 0.0:
			turned_at = car.speed
			t.near(car.x, car.spot, "turns where its way in starts")
		if car.doing == Traffic.IN_SPACE:
			break
	t.ok(was_booked, "booked while on the road")
	t.ok(turned_at >= 0.0 and turned_at <= Traffic.IN_CAR_PARK + 0.3, "slowed to %.2f for the turn" % turned_at)
	t.eq(wrong, [], "")
	t.eq(car.doing, Traffic.IN_SPACE, "and parked")


func test_no_one_pulls_out_in_front_of_a_booked_car(t):
	car_park_open()
	var waiting := parked_on_roadside(31.0)
	var car := land.traffic.add(true, "car", ["wood"])
	for i in 800:
		land.traffic.step(0.05)
		if car.has("lot") and car.x < waiting.x + Traffic.LOOKS_BACK:
			break
	t.ok(car.has("lot") and car.doing == Traffic.DRIVING, "the booked car is coming")
	waiting.doing = Traffic.LEAVING
	var moved_too_soon := ""
	var on_road := 0
	for i in 400:
		var is_on_road: bool = car.doing == Traffic.DRIVING or car.doing == Traffic.TURNING_IN and car.y < Plot.ROAD_EDGE
		if not is_on_road:
			break
		on_road += 1
		land.traffic.step(0.05)
		if moved_too_soon == "" and (waiting.speed > 0.0 or waiting.x != 31.0):
			moved_too_soon = "with the booked car at %s" % Vector2(car.x, car.y)
	t.ok(on_road > 10, "the booked car was on the road for %d steps" % on_road)
	t.eq(moved_too_soon, "", "the roadside car waited")
	drive(3.0)
	t.ok(waiting.x < 31.0, "then pulled out")


func test_the_roadside_is_unchanged_without_a_car_park(t):
	open_up(["wood"], {"wood": 200}, Vector2i(24, 3), Vector2i(20, 1))
	var odd := []
	for i in 20:
		land.traffic.add(true, "car", ["wood"])
		for step in 60:
			land.traffic.step(0.05)
			for one in land.traffic.vehicles:
				if one.has("lot") or one.doing > Traffic.LEAVING:
					odd.append(one.doing)
	drive(60.0)
	t.ok(land.today.stopped > 0, "%d stopped" % land.today.stopped)
	t.eq(land.today.stopped + land.today.no_space, 20, "everyone stopped or had no room")
	t.eq(odd, [], "nobody did anything new")
	t.ok(not land._changes.any(func(one): return one.do == "in_space"), "nothing said about spaces")
	t.eq(land.state.in_spaces, {}, "")
	# Two parked side by side, their drivers back in the same moment: only one starts to pull out.
	land.traffic.clear()
	var a := parked_on_roadside(30.0)
	var b := parked_on_roadside(36.0)
	a.doing = Traffic.LEAVING
	b.doing = Traffic.LEAVING
	var started := {}
	for i in 200:
		land.traffic.step(0.05)
		for one in [a, b]:
			if one.speed > 0.0 and not started.has(one.id):
				started[one.id] = i
	t.eq(started.size(), 2, "both went")
	t.ok(started.size() == 2 and started[a.id] != started[b.id], "one after the other: %s" % [started.values()])


# Getting out, coming back, reversing out and leaving.


# The end of its body nearest the road: its nose, or its tail while it's backing towards the road. A car without a facing
# is on the strip or the road, side on, so it's the side nearest the road.
func reach(car: Dictionary) -> float:
	if not car.has("facing"):
		return car.y - Traffic.HALF_WIDE
	var half: Vector2 = Vector2.from_angle(car.facing) * Traffic.LENGTHS[car.kind] / 2.0
	return minf(car.y + half.y, car.y - half.y)


# The car's driver is back at the car, now: their walk's done, or, with nobody out, they hop straight in.
func back_now(car: Dictionary) -> void:
	for one in land.traffic.shoppers:
		if one.id == car.id:
			one.merge({"doing": "back", "way": [], "wait": 0.0}, true)
			return
	land.traffic._leave(car)


# A car in a space, its driver out shopping.
func parked_in_space() -> Dictionary:
	var car := land.traffic.add(true, "car", ["wood"])
	until(car, Traffic.IN_SPACE)
	return car


func test_the_driver_gets_out_behind_the_car_and_comes_back(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	var first := Vector2(-99, -99)
	var door := Vector2(-1, -1)
	var was_parked := false
	for i in int(90.0 / 0.05):
		land.traffic.step(0.05)
		if car.doing == Traffic.IN_SPACE and not was_parked:
			was_parked = true
			door = car.door
			var shopper: Dictionary = land.traffic.shopper(car.id)
			first = shopper.get("at", first)
		if land.traffic.vehicles.is_empty() and land.traffic.shoppers.is_empty():
			break
	t.ok(was_parked, "it parked in a space")
	t.eq(first, door, "the driver got out at its door")
	t.ok(map().lanes.has(Vector2i(door.floor())), "in the lane behind it, at %s" % door)
	t.eq(land.state.money, 16, "four at 4 each")
	t.eq([land.traffic.vehicles.size(), land.traffic.shoppers.size()], [0, 0], "and drove off")
	t.eq(land.state.in_spaces, {}, "leaving the space empty")


func test_it_reverses_out_then_drives_forward(t):
	car_park_open()
	var car := parked_in_space()
	t.eq(car.doing, Traffic.IN_SPACE, "parked")
	var cell := cell_of(car.lot)
	var parked := CarParkRoute.parked_at(map(), cell)
	var out := CarParkRoute.way_out(map(), cell, "car")
	back_now(car)
	t.ok(until(car, Traffic.BACKING_OUT, 1.0), "backing out")
	t.ok(Vector2(car.x, car.y).distance_to(parked.position) <= 0.05, "from where it's parked")
	var cusp: float = out.along[out.backs]
	var was := {"at": car.at, "x": car.x, "y": car.y, "facing": car.facing}
	var back := 0
	var on := 0
	var wrong := []
	var last := {}
	for i in 1200:
		land.traffic.step(0.05)
		if car.doing != Traffic.BACKING_OUT:
			break
		var moved := Vector2(car.x - was.x, car.y - was.y)
		if moved.length() > 0.0001:
			var dot := moved.normalized().dot(Vector2.from_angle(was.facing))
			if car.at <= cusp:
				back += 1
				if dot >= -0.9:
					wrong.append("forwards at %.2f before the cusp: %.2f" % [car.at, dot])
			elif was.at >= cusp:
				on += 1
				if dot <= 0.9:
					wrong.append("backwards at %.2f after the cusp: %.2f" % [car.at, dot])
		was = {"at": car.at, "x": car.x, "y": car.y, "facing": car.facing}
		last = was
	t.ok(back > 10, "reversed for %d steps" % back)
	t.ok(on > 10, "then drove forwards for %d steps" % on)
	t.eq(wrong, [], "")
	t.ok(absf(last.get("y", 0.0) - Plot.NEAR_LANE) < 0.3, "out on the near lane: %s" % [last])
	t.ok(absf(angle_difference(last.get("facing", 0.0), PI)) < 0.1, "going -x")
	t.eq(car.doing, Traffic.DRIVING, "and back on the road")
	t.eq([car.y, car.way, car.bay], [Plot.NEAR_LANE, -1, 0], "in the near lane, with no space")
	t.ok(car.speed > 1.0, "and kept going, at %.2f" % car.speed)
	var kept := []
	for key in ["lot", "route", "facings", "along", "at", "backs", "holds", "goes", "joins", "facing", "door", "wants_out"]:
		if car.has(key):
			kept.append(key)
	t.eq(kept, [], "forgot the car park")
	t.ok(car.get("passes", false), "and passes")
	t.eq(land.state.in_spaces, {}, "the space is empty")


func test_it_waits_for_a_gap_in_the_near_lane(t):
	car_park_open()
	var car := parked_in_space()
	back_now(car)
	t.ok(until(car, Traffic.BACKING_OUT, 1.0), "backing out")
	var held := land.traffic.add(true, "car")
	held.merge({"wants": [], "rests": false, "x": car.spot + 10.0, "speed": 0.0, "cruise": 0.0, "passes": true}, true)
	var joins: float = car.joins
	var early := ""
	var held_for := 0.0
	# Until it's stopped at the road, and then 5 s more.
	for i in int(40.0 / 0.05):
		land.traffic.step(0.05)
		if early == "" and reach(car) < Plot.ROAD_EDGE:
			early = "at %s facing %.2f" % [Vector2(car.x, car.y), car.facing]
		if car.doing == Traffic.BACKING_OUT and car.at > car.along[car.backs] and car.speed == 0.0:
			held_for += 0.05
		if held_for >= 5.0:
			break
	t.ok(held_for >= 5.0, "stopped at the road for %.2f s" % held_for)
	t.eq(early, "", "behind the road's edge")
	t.ok(car.doing == Traffic.BACKING_OUT and car.at >= car.along[car.holds] - 0.05, "where it holds")
	t.eq(held.x, car.spot + 10.0, "the other car is still held")
	held.cruise = Traffic.CRUISE
	var went_at := INF
	for i in int(30.0 / 0.05):
		land.traffic.step(0.05)
		if car.doing != Traffic.BACKING_OUT:
			break
		if reach(car) < Plot.ROAD_EDGE and went_at == INF:
			went_at = held.x
	t.ok(went_at < joins, "it went once the other car had passed where it joins: %.2f, joins at %.2f" % [went_at, joins])
	t.eq(car.doing, Traffic.DRIVING, "and left")


# Where it joins the near lane is where it looks for a gap, not where it is at the road's edge, nor where its way in started
# up the road: a car stopped in the lane a little past where it joins is in its way.
func test_it_waits_for_a_car_just_ahead_of_where_it_joins(t):
	car_park_open()
	var car := parked_in_space()
	back_now(car)
	t.ok(until(car, Traffic.BACKING_OUT, 1.0), "backing out")
	var ahead: float = car.joins - Traffic.LOOKS_AHEAD - Traffic.LENGTHS.car + 1.0
	var looks_x: float = car.route[maxi(car.holds - 4, 0)].x
	t.ok(ahead < looks_x - Traffic.LOOKS_AHEAD - Traffic.LENGTHS.car and ahead < car.spot - Traffic.LOOKS_AHEAD - Traffic.LENGTHS.car, "only in the way from where it joins: %.2f, joins at %.2f, looks from %.2f, came in at %.2f" % [ahead, car.joins, looks_x, car.spot])
	var held := land.traffic.add(true, "car")
	held.merge({"wants": [], "rests": false, "x": ahead, "speed": 0.0, "cruise": 0.0, "passes": true}, true)
	var early := ""
	var held_for := 0.0
	for i in int(40.0 / 0.05):
		land.traffic.step(0.05)
		if early == "" and reach(car) < Plot.ROAD_EDGE:
			early = "at %s facing %.2f" % [Vector2(car.x, car.y), car.facing]
		if car.doing == Traffic.BACKING_OUT and car.at > car.along[car.backs] and car.speed == 0.0:
			held_for += 0.05
		if held_for >= 3.0 or car.doing != Traffic.BACKING_OUT:
			break
	t.eq(early, "", "it waited behind the road's edge")
	t.ok(held_for >= 3.0, "stopped at the road for %.2f s" % held_for)
	held.cruise = Traffic.CRUISE
	t.ok(until(car, Traffic.DRIVING, 30.0), "then went once it moved off")


# The car park car leaves its space, and the roadside car's driver gets back in when told to: at the same moment, or just
# before the other car looks at the road, or just after. Each is pulling out while it's on its way across into the near
# lane: from the strip, or from the car park until it's in the lane, from where it only drives along it.
func pull_out_race(when: String) -> String:
	car_park_open()
	var car := parked_in_space()
	var roadside := parked_on_roadside(31.0)
	if car.doing != Traffic.IN_SPACE:
		return "never parked"
	back_now(car)
	if when == "same":
		land.traffic._leave(roadside)
	var both := ""
	var roadside_went := false
	var car_waited := false
	for i in int(60.0 / 0.05):
		land.traffic.step(0.05)
		if roadside.doing == Traffic.PARKED and car.doing == Traffic.BACKING_OUT:
			var looks: float = car.along[car.holds] - 1.0
			if when == "before" and car.at >= looks - 0.3 or when == "after" and car.at >= looks:
				land.traffic._leave(roadside)
		roadside_went = roadside_went or roadside.speed > 0.0
		car_waited = car_waited or car.doing == Traffic.BACKING_OUT and car.at > car.along[car.backs] and car.speed == 0.0
		var is_pulling_out: bool = roadside.doing == Traffic.LEAVING and roadside.speed > 0.0 and reach(roadside) < Plot.ROAD_EDGE
		var is_backing_out: bool = car.doing == Traffic.BACKING_OUT and car.speed > 0.0 and reach(car) < Plot.ROAD_EDGE and car.y > Plot.NEAR_LANE + 0.05
		if both == "" and is_pulling_out and is_backing_out and absf(car.x - roadside.x) < Traffic.LOOKS_BACK:
			both = "%s: both at once, the car park car at %s, the roadside car at %s" % [when, Vector2(car.x, car.y), Vector2(roadside.x, roadside.y)]
		if not land.traffic.vehicles.has(car) and not land.traffic.vehicles.has(roadside):
			break
	if not roadside_went:
		return "%s: the roadside car never went" % when
	# Just before it looks, the roadside car's already going, so the car park car has to wait for it.
	if when == "before" and not car_waited:
		return "before: the car park car never waited"
	if land.traffic.vehicles.has(car) or land.traffic.vehicles.has(roadside):
		return "%s: still here, %d and %d" % [when, car.doing, roadside.doing]
	return both


func test_a_roadside_car_and_a_car_park_car_never_pull_out_together(t):
	for when in ["same", "before", "after"]:
		t.eq(pull_out_race(when), "", "")


func test_a_car_leaving_waits_while_another_moves_in(t):
	car_park_open()
	var first := parked_in_space()
	var next := land.traffic.add(true, "car", ["wood"])
	t.ok(until(next, Traffic.TURNING_IN), "another turns in")
	back_now(first)
	var wrong := []
	for i in 400:
		land.traffic.step(0.05)
		if next.doing == Traffic.IN_SPACE:
			break
		if wrong.is_empty() and (first.doing != Traffic.IN_SPACE or not first.has("wants_out")):
			wrong.append("doing %d while the other was %d" % [first.doing, next.doing])
	t.eq(wrong, [], "the first waited in its space")
	t.eq(next.doing, Traffic.IN_SPACE, "the other parked")
	land.traffic.step(0.05)
	t.eq(first.doing, Traffic.BACKING_OUT, "and then the first backed out")
	t.ok(not first.has("wants_out"), "")


# A car whose driver is back but who can't get out of its space: its own space taken up from round it.
func stuck_leaving() -> Dictionary:
	car_park_open()
	var car := parked_in_space()
	land.change({"do": "build", "id": car.lot, "build": null})
	back_now(car)
	land.traffic.step(0.05)
	return car


func test_leavers_go_first(t):
	var stuck := stuck_leaving()
	t.ok(stuck.doing == Traffic.IN_SPACE and stuck.has("wants_out"), "a car waits to leave")
	var car := land.traffic.add(true, "car", ["wood"])
	var is_refused: bool = not land.traffic._space_for(car, Vector2(27.5, 2.5)).has("space")
	stuck.erase("wants_out")
	var would := land.traffic._space_for(car, Vector2(27.5, 2.5))
	stuck.wants_out = true
	t.ok(is_refused and would.has("space"), "a space it would take, but for the car waiting to leave")
	t.ok(until(car, Traffic.PARKED), "parked, doing %d" % car.doing)
	t.ok(not car.has("lot"), "on the roadside")


# No parking all along the roadside, so the only places left are in the car park.
func strip_full() -> void:
	land.change({"do": "no_parking", "from": 0, "to": Plot.SIZE.x - 1, "is_on": true, "by": SAM})


# A car turning into the car park, so it's busy, and the next coming up to make up its mind. Gives both. Before the next
# comes, every space but the first's has someone in it if is_full.
func one_turning_in(is_full := false) -> Array:
	car_park_open()
	strip_full()
	var car := land.traffic.add(true, "car", ["wood"])
	until(car, Traffic.TURNING_IN)
	if is_full:
		for id: int in land.state.builds:
			if land.state.builds[id].what == Parking.SPACE and id != car.lot:
				land.state.in_spaces[id] = {"id": 0, "kind": "car"}
	var next := land.traffic.add(true, "car", ["wood"])
	next.x = 95.0
	land.traffic.step(0.05)
	return [car, next]


func test_turned_away_while_a_car_moves_isnt_nowhere_to_park(t):
	var both := one_turning_in()
	t.eq(both[0].doing, Traffic.TURNING_IN, "the first is turning in")
	t.ok(not both[1].has("lot") and both[1].doing == Traffic.DRIVING and both[1].wants.is_empty(), "the next made up its mind and drove on")
	t.eq([land.today.get("car_park_busy", 0), land.today.no_space], [1, 0], "because the car park was busy, not full")


func test_turned_away_from_a_full_car_park_is_nowhere_to_park(t):
	var both := one_turning_in(true)
	t.eq(both[0].doing, Traffic.TURNING_IN, "the first is turning in")
	t.ok(not both[1].has("lot") and both[1].doing == Traffic.DRIVING and both[1].wants.is_empty(), "the next made up its mind and drove on")
	t.eq([land.today.get("car_park_busy", 0), land.today.no_space], [0, 1], "because there was nowhere left")


func test_the_busy_count_keeps_with_the_day(t):
	one_turning_in()
	t.eq(land.today.car_park_busy, 1, "one turned away")
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	t.eq(Homestead.new(save.state.duplicate(true), save.today.duplicate(true)).today.car_park_busy, 1, "kept in the save")
	var older: Dictionary = save.today.duplicate(true)
	older.erase("car_park_busy")
	var loaded := Homestead.new(save.state.duplicate(true), older)
	t.eq(loaded.today.get("car_park_busy"), 0, "a day saved before it was counted starts at none")
	land.end_day()
	t.eq(land.state.report.car_park_busy, 1, "the morning hears it")
	t.eq(land.today.car_park_busy, 0, "and the new day starts at none")


func test_a_hungry_driver_turned_away_while_a_car_moves(t):
	roomy()
	strip_full()
	land.state.hour = 12.0
	land.traffic._until_hungry = 1e9
	put("counter", Vector2i(31, 2), 0, {"till": {"items": ["garden_salad"], "every_dish": false, "everything": false, "is_open": true}})
	var first := land.traffic.add_hungry(["garden_salad"])
	t.ok(until(first, Traffic.TURNING_IN), "the first turns in, doing %d" % first.doing)
	var next := land.traffic.add_hungry(["garden_salad"])
	next.x = 95.0
	land.traffic.step(0.05)
	t.ok(not next.has("lot") and next.hungry.is_empty(), "the next made up its mind and drove on")
	t.eq([land.today.get("car_park_busy", 0), land.today.no_space], [1, 0], "because the car park was busy, not full")


# The car park, and a rest stop well along the road from it, with room on the roadside by the sign for this many cars.
# Gives a car coming to rest there.
func rest_far_from_the_car_park(room: int) -> Dictionary:
	roomy()
	land.state.hour = 21.0
	land.stand(SAM, Vector2(71.0, 1.5))
	var sign := build(SAM, "sign", Vector2i(70, 0))
	land.request(SAM, "rest_board", {"id": sign, "is_up": true})
	put("bench", Vector2i(72, 3))
	put("campfire", Vector2i(72, 5))
	land.traffic.step(1.1)
	# A car at 71 needs 69 to 72 unmarked, and the next one along two tiles more.
	strip_full()
	land.change({"do": "no_parking", "from": 69, "to": 72 + (room - 1) * 2, "is_on": false, "by": SAM})
	var car := land.traffic.add(true, "car")
	car.merge({"rests": true, "wants": []}, true)
	return car


# A space left over is no room for a semi, so it isn't room left for someone else.
func test_a_resting_driver_leaves_the_last_roadside_spot(t):
	var car := rest_far_from_the_car_park(1)
	t.eq(land.state.get("rest_open", false), true, "a good seat by the fire")
	var places := land.traffic.places_for(car.merged({"x": 95.0}), Vector2(72.5, 3.5), 71.0)
	t.eq(places.map(func(one: Dictionary) -> bool: return one.has("space")), [false, true], "one roadside spot, then a space")
	drive(40.0)
	t.ok(not car.get("is_resting", false) and not car.has("lot") and not car.doing in [Traffic.PULLING_IN, Traffic.PARKED], "it drove on, doing %d" % car.doing)
	car = rest_far_from_the_car_park(2)
	t.ok(until(car, Traffic.PARKED), "with two roadside spots it stops, doing %d" % car.doing)
	t.ok(car.get("is_resting", false) and not car.has("lot"), "to rest by the road")


func test_a_car_with_no_way_out_quietly_goes(t):
	var stuck := stuck_leaving()
	var lot: int = stuck.lot
	drive(Traffic.WAITS_TO_LEAVE - 1.0)
	t.ok(land.traffic.vehicles.has(stuck), "still waiting")
	t.eq(stuck.doing, Traffic.IN_SPACE, "")
	drive(2.0)
	t.ok(not land.traffic.vehicles.has(stuck), "then gone")
	t.ok(not land.state.in_spaces.has(lot), "from its space")


func test_a_rung_visitor_with_no_seat_backs_out(t):
	car_park_open()
	var car := land.traffic.call_in(4242, "car")
	car.wants = ["wood"]
	var stopped: int = land.today.stopped
	var seen := []
	var was_leaving := false
	var got_out := false
	for i in int(90.0 / 0.05):
		land.traffic.step(0.05)
		got_out = got_out or land.traffic.shoppers.any(func(one): return one.id == 4242)
		# Booked: with nothing it still wants, it's only come to sit.
		if car.has("lot") and not car.wants.is_empty() and car.doing == Traffic.DRIVING:
			car.wants = []
		if not car.doing in seen:
			seen.append(car.doing)
		was_leaving = was_leaving or car.doing == Traffic.LEAVING
		if not land.traffic.vehicles.has(car):
			break
	t.ok(land._changes.any(func(one): return one.do == "in_space" and one.car.get("id", 0) == 4242), "parked in a space")
	t.ok(Traffic.BACKING_OUT in seen, "then backed out")
	t.ok(not was_leaving, "never pulled out from the roadside")
	t.ok(not got_out, "nobody got out")
	t.eq(land.today.stopped, stopped, "")
	t.eq(land.state.in_spaces, {}, "the space is empty")
	t.ok(not land.traffic.vehicles.has(car), "gone")


# Steps until the car's gone, for at most this long, with the kitchen too. Whether it went, and the doings it went through.
func until_gone(car: Dictionary, seconds: float) -> Array:
	var seen := []
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)
		if not car.doing in seen:
			seen.append(car.doing)
		if not land.traffic.vehicles.has(car):
			return [true, seen]
	return [false, seen]


func test_resting_and_hungry_visitors_use_spaces_too(t):
	roomy()
	land.state.hour = 21.0
	land.stand(SAM, Vector2(29.0, 1.5))
	var sign := build(SAM, "sign", Vector2i(28, 0))
	t.eq(land.request(SAM, "rest_board", {"id": sign, "is_up": true}), "", "the board's up")
	put("bench", Vector2i(30, 3))
	put("campfire", Vector2i(30, 5))
	land.traffic.step(1.1)
	t.eq(land.state.get("rest_open", false), true, "a good seat by the fire")
	var resting := land.traffic.add(true, "car")
	resting.merge({"rests": true, "wants": []}, true)
	var rested := until_gone(resting, 240.0)
	t.ok(resting.get("is_resting", false), "it stopped for a rest")
	t.ok(Traffic.IN_SPACE in rested[1] and Traffic.BACKING_OUT in rested[1], "in a space: %s" % [rested[1]])
	t.ok(rested[0], "and left")
	t.eq(land.state.in_spaces, {}, "")
	land.state.hour = 12.0
	land.traffic._until_hungry = 1e9
	var counter := put("counter", Vector2i(31, 2), 0, {"till": {"items": ["garden_salad"], "every_dish": false, "everything": false, "is_open": true}})
	t.ok(land.traffic._open_counters().has(counter), "the counter's open")
	var hungry := land.traffic.add_hungry(["garden_salad"])
	var ate := until_gone(hungry, Dishes.PATIENCE + Dishes.PATIENCE_SEAT + 90.0)
	t.eq(hungry.get("hungry_for", 0), counter, "it stopped for a feed")
	t.ok(Traffic.IN_SPACE in ate[1] and Traffic.BACKING_OUT in ate[1], "in a space: %s" % [ate[1]])
	t.ok(ate[0], "and left")
	t.eq(land.state.in_spaces, {}, "")


# Keeping it straight: what can't be taken up while a car uses it, and the day's end.


# The id of the driveway at this cell, or 0.
func driveway_at(cell: Vector2i) -> int:
	for id: int in land.state.builds:
		var build: Dictionary = land.state.builds[id]
		if build.what == "driveway" and Vector2i(build.cell) == cell:
			return id
	return 0


# Sam, standing beside this cell, in reach of it.
func reach_for(cell: Vector2i) -> void:
	land.stand(SAM, Vector2(cell) + Vector2(0.5, 0.5))


func test_a_space_in_use_cant_be_taken_up(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	for i in int(20.0 / 0.05):
		if car.has("lot"):
			break
		land.traffic.step(0.05)
	t.ok(car.has("lot") and car.doing == Traffic.DRIVING, "booked, still on the road")
	if not car.has("lot"):
		return
	var lot: int = car.lot
	var cell := cell_of(lot)
	reach_for(cell + Vector2i(0, -1) if land.state.builds[lot].turn == 0 else cell + Vector2i(0, 4))
	var here := {"id": lot, "cell": cell, "turn": int(land.state.builds[lot].turn)}
	t.eq(land.request(SAM, "take_down", {"id": lot}), Parking.PARKED_THERE, "booked")
	t.ok(until(car, Traffic.IN_SPACE), "parked")
	t.ok(land.state.in_spaces.has(lot), "")
	t.eq(land.request(SAM, "take_down", {"id": lot}), Parking.PARKED_THERE, "parked in it")
	t.eq(land.request(SAM, "move", here), Parking.PARKED_THERE, "nor moved")
	t.eq(land.request(SAM, "carry", {"id": lot}), Parking.PARKED_THERE, "nor picked up")
	# Only in_spaces says so: a car that's there on every PC, whatever the host's traffic.
	car.erase("lot")
	t.eq(land.request(SAM, "take_down", {"id": lot}), Parking.PARKED_THERE, "while everyone sees a car in it")
	car.lot = lot
	back_now(car)
	var gone := until_gone(car, 60.0)
	t.ok(gone[0], "it left")
	t.eq(land.state.in_spaces, {}, "")
	t.eq(land.request(SAM, "move", here), "", "it can be moved")
	t.eq(land.request(SAM, "take_down", {"id": lot}), "", "and taken up")


func test_driveway_under_a_moving_car_cant_be_taken_up(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until(car, Traffic.TURNING_IN), "turning in")
	var in_use: Dictionary = land.traffic.cells_in_use()
	var route: PackedVector2Array = car.route
	var facings: PackedFloat32Array = car.facings
	var half: float = Traffic.LENGTHS[car.kind] / 2.0
	var under := {}
	var middles := {}
	for i in route.size():
		var forward := Vector2.from_angle(facings[i])
		var side := forward.orthogonal()
		middles[Vector2i(route[i].floor())] = true
		under[Vector2i(route[i].floor())] = true
		for a in [1.0, -1.0]:
			for b in [1.0, -1.0]:
				under[Vector2i((route[i] + forward * half * a + side * Traffic.HALF_WIDE * b).floor())] = true
	var missed := under.keys().filter(func(cell: Vector2i) -> bool: return not in_use.has(cell))
	t.eq(missed, [], "every cell under its body, all along its way")
	t.ok(under.size() > middles.size() + 10, "more than its middle's: %d, %d" % [under.size(), middles.size()])
	# A lane tile under a wheel but never under its middle.
	var cell := Vector2i(-1, -1)
	for one: Vector2i in under:
		if one.y >= 0 and not middles.has(one) and map().lanes.has(one) and driveway_at(one) != 0:
			cell = one
			break
	t.ok(cell != Vector2i(-1, -1), "a lane tile only its side goes over")
	var lane := driveway_at(cell)
	reach_for(cell)
	t.eq(land.request(SAM, "take_down", {"id": lane}), Parking.PARKED_THERE, "under a wheel at %s" % cell)
	t.eq(land.request(SAM, "move", {"id": lane, "cell": cell, "turn": 0}), Parking.PARKED_THERE, "nor moved")
	var middle := driveway_at(Vector2i(route[route.size() / 2].floor()))
	reach_for(Vector2i(route[route.size() / 2].floor()))
	t.eq(land.request(SAM, "take_down", {"id": middle}), Parking.PARKED_THERE, "under its middle")
	t.ok(until(car, Traffic.IN_SPACE), "parked")
	t.eq(land.traffic.cells_in_use(), {}, "nobody's moving")
	reach_for(cell)
	t.eq(land.request(SAM, "take_down", {"id": lane}), "", "so it can come up")


func test_a_space_cant_go_down_under_a_moving_car(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until(car, Traffic.TURNING_IN), "turning in")
	var route: PackedVector2Array = car.route
	var cell := Vector2i(-1, -1)
	for at in route:
		var one := Vector2i(at.floor())
		if one.y >= 10 and one.y <= 13 and one.x >= 7 and one.x <= 37:
			cell = one
			break
	t.ok(cell != Vector2i(-1, -1), "its way crosses the lane")
	var spot := Vector2i(cell.x, 10)
	reach_for(spot)
	give(SAM, Things.BUILDS.car_space.cost)
	var placing := {"what": "car_space", "cell": spot, "turn": 0}
	t.eq(Homestead.why_not_here(land.state, "car_space", spot, 0, []), "", "a space could go there")
	t.eq(land.request(SAM, "place", placing), Parking.PARKED_THERE, "but not on its way, at %s" % spot)
	# An idle space close by, below the lane.
	var idle := 0
	for id: int in land.state.builds:
		var one: Dictionary = land.state.builds[id]
		if one.what == "car_space" and id != car.lot and one.cell.y == 16 and absi(one.cell.x - spot.x) <= 2:
			idle = id
	t.ok(idle != 0, "a space to move")
	land.stand(SAM, Vector2(spot.x + 1.0, 14.5))
	t.eq(land.request(SAM, "move", {"id": idle, "cell": spot, "turn": 0}), Parking.PARKED_THERE, "nor moved onto it")
	t.ok(until(car, Traffic.IN_SPACE), "parked")
	t.eq(land.request(SAM, "place", placing), "", "then it can go down")


func test_driveway_on_the_way_out_cant_be_taken_up(t):
	car_park_open()
	var car := parked_in_space()
	back_now(car)
	t.ok(until(car, Traffic.BACKING_OUT, 2.0), "backing out")
	var crossing := Vector2i(-1, -1)
	for at in car.route:
		var one := Vector2i(at.floor())
		if one.y == -1 and driveway_at(one) != 0:
			crossing = one
			break
	t.ok(crossing != Vector2i(-1, -1), "its way out crosses the roadside")
	reach_for(Vector2i(crossing.x, 0))
	t.eq(land.request(SAM, "take_down", {"id": driveway_at(crossing)}), Parking.PARKED_THERE, "the crossing at %s" % crossing)
	t.eq(land.request(SAM, "take_down", {"id": car.lot}), Parking.PARKED_THERE, "and its space")


func test_a_cut_way_out_waits_then_gives_up(t):
	car_park_open()
	var car := parked_in_space()
	t.eq(car.doing, Traffic.IN_SPACE, "parked")
	var lot: int = car.lot
	reach_for(Vector2i(22, 0))
	var refused := []
	for y in [-2, -1]:
		for x in range(20, 26):
			var why := land.request(SAM, "take_down", {"id": driveway_at(Vector2i(x, y))})
			if why != "":
				refused.append([Vector2i(x, y), why])
	t.eq(refused, [], "nothing's moving, so the crossing comes up")
	back_now(car)
	drive(1.0)
	t.eq(car.doing, Traffic.IN_SPACE, "it can't get out")
	t.ok(car.has("wants_out"), "and waits")
	t.ok(land.state.in_spaces.has(lot), "")
	drive(Traffic.WAITS_TO_LEAVE + 1.0)
	t.ok(not land.traffic.vehicles.has(car), "then it's gone")
	t.eq(land.state.in_spaces, {}, "")


func test_the_day_ends_with_the_spaces_empty(t):
	car_park_open()
	var car := parked_in_space()
	t.eq(car.doing, Traffic.IN_SPACE, "parked")
	land.take_changes()
	land.end_day()
	t.eq(land.state.in_spaces, {}, "the spaces are empty")
	t.eq([land.traffic.vehicles.size(), land.traffic.shoppers.size()], [0, 0], "and so's everywhere else")
	t.ok(land._changes.any(func(one): return one.do == "in_space" and one.space == 0 and one.car == {}), "everyone hears")
	land.take_changes()
	land.end_day()
	t.ok(not land._changes.any(func(one): return one.do == "in_space"), "with nobody in a space, nothing's sent")


func test_a_loaded_save_has_empty_spaces(t):
	car_park_open()
	var car := parked_in_space()
	t.eq(car.doing, Traffic.IN_SPACE, "parked")
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	t.ok(not save.state.in_spaces.is_empty(), "the save has the car in it")
	t.eq(Homestead.new(save.state, save.today).state.in_spaces, {}, "but nobody's in a space next time")


# Sending them.


# Someone walking about, for the news.
func walker(id: int) -> Dictionary:
	return {"id": id, "at": Vector2(20.5 + id % 50, 5.5 + id % 7), "facing": 1.0, "carries": "wood", "doing": "shopping", "seat": {}}


# The whole land under car park, as in test_car_parks' test_the_biggest_car_park_is_quick, with a car in every space and
# its driver out, 60 more on the road and 20 more people about.
func biggest_full() -> void:
	fresh()
	var id := 1000
	for y in range(-2, 66):
		for x in Plot.SIZE.x:
			if y >= 0 or posmod(x, 12) < 8:
				land.state.builds[id] = {"what": "driveway", "cell": Vector2i(x, y), "turn": 0, "left": 0}
				id += 1
	var spaces: Array[Dictionary] = []
	for top in range(6, 62, 14):
		for x in range(6, Plot.SIZE.x - 6, 2):
			spaces.append({"cell": Vector2i(x, top), "turn": 0})
			spaces.append({"cell": Vector2i(x, top + 4), "turn": 2})
	for x in range(6, Plot.SIZE.x - 6, 2):
		spaces.append({"cell": Vector2i(x, 62), "turn": 0})
	# Ids like the host's, which are in the millions.
	var car := 1400000
	for one in spaces:
		land.state.builds[id] = {"what": Parking.SPACE, "cell": one.cell, "turn": one.turn, "left": 0}
		land.state.in_spaces[id] = {"id": car, "kind": "car"}
		land.traffic.vehicles.append({"id": car, "kind": "car", "x": float(one.cell.x), "y": float(one.cell.y), "speed": 0.0, "way": -1.0, "doing": Traffic.IN_SPACE, "spot": 0.0, "bay": id, "lot": id, "facing": PI / 2.0})
		land.traffic.shoppers.append(walker(car))
		id += 1
		car += 1
	for i in 60:
		land.traffic.vehicles.append({"id": car, "kind": "semi", "x": 128.0 - i * 4.0, "y": Plot.FAR_LANE if i % 2 == 0 else Plot.NEAR_LANE, "speed": 8.5, "way": 1.0 if i % 2 == 0 else -1.0, "doing": Traffic.DRIVING, "spot": 0.0, "bay": 0})
		car += 1
	for i in 20:
		land.traffic.shoppers.append(walker(car))
		car += 1


func test_the_biggest_car_park_full_fits_the_messages(t):
	biggest_full()
	print("  %d cars in spaces" % land.state.in_spaces.size())
	var traffic := land.traffic.packed()
	var size := Messages.pack("traffic", traffic).size()
	print("  the biggest car park full, with 60 on the road and 20 more about, is %d bytes of traffic news" % size)
	t.ok(land.state.in_spaces.size() > 300, "a car in each of %d spaces" % land.state.in_spaces.size())
	t.eq(traffic.vehicles.size(), 60 * Traffic.VEHICLE_FIELDS, "only the road's cars are sent")
	t.ok(size <= Messages.KINDS.traffic.most_bytes, "fits in %d bytes: %d" % [Messages.KINDS.traffic.most_bytes, size])
	t.eq(Session.fitted_traffic(traffic), traffic, "so nobody's left out")
	var welcome := {"player": SAM, "position": Vector2.ZERO, "facing": 0.0, "state": land.state, "party": ""}
	t.ok(not Messages.is_too_big("welcome", welcome), "and the land still goes to someone joining")
	for i in 600:
		land.traffic.shoppers.append(walker(2000000 + i))
	traffic = land.traffic.packed()
	t.ok(Messages.pack("traffic", traffic).size() > Messages.KINDS.traffic.most_bytes, "600 more people is too many")
	var fitted: Dictionary = Session.fitted_traffic(traffic)
	var fitted_size := Messages.pack("traffic", fitted).size()
	t.ok(fitted_size <= Messages.KINDS.traffic.most_bytes, "until the last of them are left out: %d bytes" % fitted_size)
	t.eq(fitted.vehicles, traffic.vehicles, "every car's still there")
	t.eq(fitted.people.size() % Traffic.SHOPPER_FIELDS, 0, "whole people")
	t.eq(fitted.people, traffic.people.slice(0, fitted.people.size()), "the first of them")
	t.ok(fitted_size > Messages.KINDS.traffic.most_bytes - Traffic.SHOPPER_FIELDS * 4 * 2, "no more left out than need be")
