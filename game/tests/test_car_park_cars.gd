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
	# Stopped in the lane short of where it turns onto the road. Further back, a car stopped there would let it out.
	var held := land.traffic.add(true, "car")
	held.merge({"wants": [], "rests": false, "x": car.joins + 6.0, "speed": 0.0, "cruise": 0.0, "passes": true}, true)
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
	t.eq(held.x, joins + 6.0, "the other car is still held")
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


# A car whose driver is back but who can't get out of its space: its own space taken up from round it.
func stuck_leaving() -> Dictionary:
	car_park_open()
	var car := parked_in_space()
	land.change({"do": "build", "id": car.lot, "build": null})
	back_now(car)
	land.traffic.step(0.05)
	return car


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


func test_turned_away_from_a_full_car_park_is_nowhere_to_park(t):
	var both := one_turning_in(true)
	t.eq(both[0].doing, Traffic.TURNING_IN, "the first is turning in")
	t.ok(not both[1].has("lot") and both[1].doing == Traffic.DRIVING and both[1].wants.is_empty(), "the next made up its mind and drove on")
	t.eq(land.today.no_space, 1, "because there was nowhere left")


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
	var counter := put("counter", Vector2i(31, 2))
	put("menu_board", Vector2i(33, 1), 0, {"menu": ["garden_salad"], "is_open": true})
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
	# Nothing's built on the road.
	var missed := under.keys().filter(func(cell: Vector2i) -> bool: return cell.y >= -2 and not in_use.has(cell))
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


# Many cars at once: each books the tiles ahead of it, and those holding nothing take turns.


# The roomy car park with a second crossing at x 36..41, down to the lane's east end, which it widens to x 41. As in
# test_car_park_route.
func two_ways() -> void:
	roomy()
	pave(Vector2i(36, -2), Vector2i(41, 9))
	pave(Vector2i(40, 10), Vector2i(41, 15))


# A car park customers can only park in: no parking all along the roadside, and 2000 wood in the crate by it.
func busy_car_park(is_two_ways := false) -> void:
	if is_two_ways:
		two_ways()
	else:
		roomy()
	var crate := stock_up(["wood"], {"wood": 40})
	land.set_build(crate, {"slots": [{"item": "wood", "count": 2000}, null, null, null]})
	strip_full()


# A car that only drives by.
func quiet_car() -> Dictionary:
	var car := land.traffic.add(true, "car")
	car.merge({"wants": [], "rests": false, "hungry": []}, true)
	return car


# Adds a near car wanting wood every so many seconds, this many times, while driving this long in all, and calls check
# with the time every step. Gives the cars.
func customers(many: int, every: float, seconds: float, check: Callable) -> Array:
	var out := []
	var next := 0.0
	var time := 0.0
	while time < seconds - 0.001:
		if out.size() < many and time >= next - 0.001:
			out.append(land.traffic.add(true, "car", ["wood"]))
			next += every
		land.traffic.step(0.05)
		time += 0.05
		check.call(time)
	return out


# The car space build at this cell.
func space_at(cell: Vector2i) -> int:
	for id: int in land.state.builds:
		if land.state.builds[id].what == Parking.SPACE and Vector2i(land.state.builds[id].cell) == cell:
			return id
	return 0


# A car parked in the space at this cell, its driver out, as everyone's heard.
func parked_car(cell: Vector2i) -> Dictionary:
	var car := quiet_car()
	land.traffic._book(car, space_at(cell))
	land.traffic._let_go(car)
	var parked := CarParkRoute.parked_at(map(), cell)
	car.merge({"doing": Traffic.IN_SPACE, "x": parked.position.x, "y": parked.position.y, "facing": parked.facing, "speed": 0.0}, true)
	land.change({"do": "in_space", "space": car.lot, "car": {"id": car.id, "kind": car.kind}})
	return car


# A body's middle, the way along it and across it, and how far it reaches each way: along facing, or along x with none.
func body_of(car: Dictionary) -> Array:
	var forward := Vector2.from_angle(car.facing) if car.has("facing") else Vector2.RIGHT
	return [Vector2(car.x, car.y), forward, forward.orthogonal(), Traffic.LENGTHS[car.kind] / 2.0 - 0.02, Traffic.HALF_WIDE - 0.02]


# Whether two bodies, each 0.02 smaller all round, overlap.
func bodies_touch(a: Dictionary, b: Dictionary) -> bool:
	var one := body_of(a)
	var other := body_of(b)
	var apart: Vector2 = other[0] - one[0]
	for axis: Vector2 in [one[1], one[2], other[1], other[2]]:
		var reach_one: float = one[3] * absf(one[1].dot(axis)) + one[4] * absf(one[2].dot(axis))
		var reach_other: float = other[3] * absf(other[1].dot(axis)) + other[4] * absf(other[2].dot(axis))
		if absf(apart.dot(axis)) >= reach_one + reach_other:
			return false
	return true


# The lowest row the body reaches into: it's on the strip or land from -2.
func reaches_down(car: Dictionary) -> float:
	var body := body_of(car)
	return car.y + body[3] * absf(body[1].y) + body[4] * absf(body[2].y)


static func is_pushing(traffic: Traffic, id: int) -> bool:
	return traffic.vehicles.any(func(one: Dictionary) -> bool: return one.id == id and one.get("pushes", false))


# The rules, checked every step: (1) no tile held by two cars, (2) no two bodies on the strip or land touching, (3) no car
# with a route stopped for a claim 0.2 s or more inside a move, and (4) no 30 s with cars waiting in or for the car park
# and none of them moving. Unless one's pushing. The first case of each that's broken is kept in watch.bad.
func invariants(watch: Dictionary, seconds := 0.05) -> void:
	var traffic := land.traffic
	var bad: Dictionary = watch.get_or_add("bad", {})
	var stopped: Dictionary = watch.get_or_add("stopped", {})
	watch.time = watch.get("time", 0.0) + seconds
	for tile: Vector2i in traffic.claims():
		var by: Dictionary = traffic.claims()[tile]
		if by.size() > 1 and not by.keys().any(func(id: int) -> bool: return is_pushing(traffic, id)) and not bad.has("claims"):
			bad.claims = "%s held by %s at %.2f s" % [tile, by, watch.time]
	var cars := traffic.vehicles
	for i in cars.size():
		var a: Dictionary = cars[i]
		var is_low := reaches_down(a) > -2.0
		for j in range(i + 1, cars.size()):
			var b: Dictionary = cars[j]
			if not (is_low or reaches_down(b) > -2.0) or absf(a.x - b.x) > 8.0 or absf(a.y - b.y) > 8.0:
				continue
			if bodies_touch(a, b) and not a.get("pushes", false) and not b.get("pushes", false) and not bad.has("touch"):
				bad.touch = "%d (doing %d at %s) and %d (doing %d at %s) at %.2f s" % [a.id, a.doing, Vector2(a.x, a.y), b.id, b.doing, Vector2(b.x, b.y), watch.time]
	var waiting := false
	var moving := false
	for car in cars:
		if car.doing in [Traffic.TURNING_IN, Traffic.BACKING_OUT]:
			waiting = true
			moving = moving or car.speed > 0.01
			if car.speed == 0.0 and car.get("stopped_for", "") == "claim" and is_inside_a_move(car):
				stopped[car.id] = stopped.get(car.id, 0.0) + seconds
				if stopped[car.id] >= 0.2 and not bad.has("stopped"):
					bad.stopped = "%d stopped at %.2f inside a move at %.2f s, blocked by %d" % [car.id, car.at, watch.time, car.get("blocked_by", 0)]
			else:
				stopped.erase(car.id)
		elif car.doing == Traffic.IN_SPACE and car.has("wants_out") or car.doing == Traffic.DRIVING and car.has("lot") and car.speed < 0.1:
			waiting = true
	watch.still = watch.get("still", 0.0) + seconds if waiting and not moving else 0.0
	watch.stillest = maxf(watch.get("stillest", 0.0), watch.still)
	if watch.still >= 30.0 and not bad.has("still"):
		bad.still = "nobody moved in the car park for 30 s, to %.2f s" % watch.time


# Whether the car's strictly inside one of its moves: past its first point and short of its last.
func is_inside_a_move(car: Dictionary) -> bool:
	var along: PackedFloat32Array = car.along
	var moves: PackedInt32Array = car.moves
	for p in range(0, moves.size(), 2):
		if car.at > along[moves[p]] and car.at < along[moves[p + 1]]:
			return true
	return false


# Whose claims or wants there are of this car's, or an empty one kept: "" for none.
func forgot(car: Dictionary) -> String:
	var traffic := land.traffic
	for tile: Vector2i in traffic.claims():
		if traffic.claims()[tile].has(car.id) or traffic.claims()[tile].is_empty():
			return "it still holds %s: %s" % [tile, traffic.claims()[tile]]
	for tile: Vector2i in traffic.wanted():
		if traffic.wanted()[tile][2] == car.id:
			return "it still wants %s" % tile
	return ""


# How many cars are moving in the car park.
func moving_now() -> int:
	return land.traffic.vehicles.filter(func(one: Dictionary) -> bool: return one.doing in [Traffic.TURNING_IN, Traffic.BACKING_OUT]).size()


# The tiles of these points of a route, from and to both included.
func tiles_of(cells: Array, from: int, to: int) -> Dictionary:
	var out := {}
	for i in range(from, to + 1):
		for tile: Vector2i in cells[i]:
			out[tile] = true
	return out


func test_two_cars_park_at_once(t):
	busy_car_park()
	var seen := {"most": 0}
	var cars := customers(2, 4.0, 60.0, func(_time: float) -> void:
		seen.most = maxi(seen.most, moving_now()))
	t.ok(seen.most >= 2, "both moved in the car park at once")
	t.ok(cars.all(func(car: Dictionary) -> bool: return land._changes.any(func(one): return one.do == "in_space" and one.car.get("id", 0) == car.id)), "and both parked")


# Customers come every few seconds to a car park, with cars driving by: the rules hold, the car park never freezes, and
# everyone leaves. Gives what it saw.
func many_cars(t, layout: String, many: int, every: float, seconds: float) -> Dictionary:
	var watch := {}
	var seen := {"most": 0, "next_quiet": 0.0, "gone": -1.0}
	var starts := {}
	var booked := {}
	# {id: seconds}: how long each car has waited stopped on the road at its turn, and in its space to leave.
	var on_road := {}
	var in_space := {}
	var cars := customers(many, every, seconds, func(time: float) -> void:
		invariants(watch)
		seen.most = maxi(seen.most, moving_now())
		for one in land.traffic.vehicles:
			if one.has("lot") and not booked.has(one.id):
				booked[one.id] = true
				starts[roundi(one.spot)] = true
			if one.has("lot") and one.doing == Traffic.DRIVING and one.speed < 0.1:
				on_road[one.id] = on_road.get(one.id, 0.0) + 0.05
			if one.doing == Traffic.IN_SPACE and one.has("wants_out"):
				in_space[one.id] = in_space.get(one.id, 0.0) + 0.05
		if seen.gone < 0.0 and time > many * every + 30.0 and not land.traffic.vehicles.any(func(one: Dictionary) -> bool: return booked.has(one.id)):
			seen.gone = time
		if time >= seen.next_quiet and time < 300.0:
			seen.next_quiet += 6.0
			quiet_car())
	var most: int = seen.most
	print("  %s: at most %d cars moving in the car park at once, the longest it stood still %.1f s, %d of %d booked a space, %d had nowhere" % [layout, most, watch.get("stillest", 0.0), booked.size(), many, land.today.no_space])
	print("  %s: the longest wait on the road %.1f s, in a space %.1f s, the last customer gone at %.0f s" % [layout, on_road.values().max() if not on_road.is_empty() else 0.0, in_space.values().max() if not in_space.is_empty() else 0.0, seen.gone])
	t.eq(watch.get("bad", {}), {}, "%s: the rules held" % layout)
	t.eq(cars.filter(func(car: Dictionary) -> bool: return not booked.has(car.id)).size(), land.today.no_space, "%s: everyone booked a space or had nowhere to park" % layout)
	t.ok(most >= 4, "%s: %d moving at once" % [layout, most])
	t.eq(cars.filter(func(car: Dictionary) -> bool: return land.traffic.vehicles.has(car)).size(), 0, "%s: everyone left" % layout)
	t.eq([land.state.in_spaces, land.traffic.claims(), land.traffic.wanted(), land.traffic.pushed_through], [{}, {}, {}, 0], "%s: nothing left held" % layout)
	return starts


func test_many_cars_never_touch(t):
	busy_car_park()
	many_cars(t, "roomy", 24, 3.0, 420.0)
	busy_car_park(true)
	var starts := many_cars(t, "two_ways", 24, 3.0, 420.0)
	t.ok(starts.keys().any(func(x: int) -> bool: return x < 30) and starts.keys().any(func(x: int) -> bool: return x > 35), "ways in start on both crossings: %s" % [starts.keys()])


# The whole land under car park, as in test_car_parks, but for its top left corner, x 0..5 and y -2..5, kept for the
# crate and sign. No parking along the roadside.
func biggest_open() -> void:
	fresh()
	var id := 1000
	for y in range(-2, 66):
		for x in Plot.SIZE.x:
			if (y >= 0 or posmod(x, 12) < 8) and not (x < 6 and y < 6):
				land.state.builds[id] = {"what": "driveway", "cell": Vector2i(x, y), "turn": 0, "left": 0}
				id += 1
	for top in range(6, 62, 14):
		for x in range(6, Plot.SIZE.x - 6, 2):
			land.state.builds[id] = {"what": Parking.SPACE, "cell": Vector2i(x, top), "turn": 0, "left": 0}
			land.state.builds[id + 1] = {"what": Parking.SPACE, "cell": Vector2i(x, top + 4), "turn": 2, "left": 0}
			id += 2
	land.state.next_id = id
	land.state.builds = land.state.builds.duplicate()
	LaneMap.changed()
	Parking.builds_changed()
	Zones.builds_changed()
	var crate := stock_up(["wood"], {"wood": 40}, Vector2i(2, 3), Vector2i(2, 0))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 2000}, null, null, null]})
	strip_full()


# Driven 900 s: a car turning west into a long lane books the whole lane to its space, so cars into one lane go one at a
# time, and the drivers waiting to leave from it go after them.
func test_many_cars_never_touch_on_the_biggest_car_park(t):
	biggest_open()
	t.ok(Traffic.routable_spaces(map()) > 200, "%d spaces used" % Traffic.routable_spaces(map()))
	many_cars(t, "biggest", 40, 3.0, 900.0)


# Cars into spaces in the minute from when the first customer turns in, as in the model, where cars start at their
# turns: the first takes about 11 s to drive to it from the end of the road. The traffic's luck and the cars' ids are set,
# so a run can be had again.
func a_minute_of_customers(is_two_ways: bool, luck: int) -> int:
	busy_car_park(is_two_ways)
	# Drivers' own luck, how they walk and when they stop for a stretch, goes by their car's id.
	land.traffic._luck.seed = luck
	land.traffic._next_id = 1000 + luck * 1000
	var parked := {}
	var first := {"turned": -1.0}
	customers(30, 2.0, 90.0, func(time: float) -> void:
		for one in land.traffic.vehicles:
			if one.doing == Traffic.TURNING_IN and first.turned < 0.0:
				first.turned = time
			if one.doing == Traffic.IN_SPACE and time <= first.turned + 60.0:
				parked[one.id] = true)
	return parked.size()


# Six runs on two_ways, as the model's figure is over many: in about half, a driver who's quickly back backs out within
# the minute and holds the lane while they go, and it's 11 then, against 14 or 15.
func test_the_car_park_takes_many_cars_a_minute(t):
	var counts := []
	for luck in 6:
		counts.append(a_minute_of_customers(true, luck))
	var average: float = counts.reduce(func(sum: int, many: int) -> int: return sum + many, 0) / float(counts.size())
	print("  two_ways: %s in spaces in a minute, %.1f on average" % [counts, average])
	print("  roomy: %d in spaces in a minute" % a_minute_of_customers(false, 0))
	t.ok(average >= 12.0, "at least 12 in a minute on average: %.1f" % average)


# Two cars heading opposite ways along the lane between two_ways' crossings, each turning into a space on the far side of
# the lane, timed to get there together. (roomy has one crossing, so cars on its lane never head towards each other.)
func test_cars_coming_the_other_way_both_turn_in(t):
	two_ways()
	var lanes := map()
	var east := 0
	var west := 0
	# A space below the lane come to from the west crossing, and one above it from the east crossing, close together.
	for x in range(26, 36, 2):
		var from_west: Dictionary = CarParkRoute.way_in(lanes, Vector2i(x, 16))
		if east == 0 and not from_west.is_empty() and from_west.starts < 30.0:
			for other in range(x, 36, 2):
				var from_east: Dictionary = CarParkRoute.way_in(lanes, Vector2i(other, 6))
				if west == 0 and not from_east.is_empty() and from_east.starts > 35.0:
					east = space_at(Vector2i(x, 16))
					west = space_at(Vector2i(other, 6))
	t.ok(east != 0 and west != 0, "two spaces like that")
	if east == 0 or west == 0:
		return
	var a := quiet_car()
	var b := quiet_car()
	land.traffic._book(a, east)
	land.traffic._book(b, west)
	a.merge({"x": a.spot + 20.0, "cruise": Traffic.CRUISE, "speed": Traffic.CRUISE}, true)
	b.merge({"x": b.spot + 20.0, "cruise": Traffic.CRUISE, "speed": Traffic.CRUISE}, true)
	var watch := {}
	var met := false
	# Their drivers want nothing, so each backs out again as soon as it's parked: what counts is that each got there.
	var parked := {}
	for i in int(60.0 / 0.05):
		land.traffic.step(0.05)
		invariants(watch)
		met = met or a.doing == Traffic.TURNING_IN and b.doing == Traffic.TURNING_IN
		for car in [a, b]:
			if car.doing == Traffic.IN_SPACE:
				parked[car.id] = true
		if parked.size() == 2:
			break
	t.ok(met, "both on their way in at once")
	t.eq([parked.has(a.id), parked.has(b.id)], [true, true], "both parked")
	t.eq(watch.get("bad", {}), {}, "the rules held")
	t.eq(land.traffic.pushed_through, 0, "nobody pushed")


func test_a_car_waits_at_its_turn_for_the_way_in(t):
	busy_car_park()
	var car := quiet_car()
	land.traffic._book(car, space_at(Vector2i(28, 6)))
	car.x = car.spot + 30.0
	var moves: PackedInt32Array = car.moves
	var cell: Vector2i = car.cells[moves[1]][-1]
	land.traffic.claims()[cell] = {999: 1}
	land.traffic._bump()
	var behind := quiet_car()
	behind.merge({"x": car.x + 8.0, "cruise": car.cruise}, true)
	var closest := INF
	for i in int(15.0 / 0.05):
		land.traffic.step(0.05)
		closest = minf(closest, absf(behind.x - car.x))
	t.eq(car.doing, Traffic.DRIVING, "still on the road")
	t.ok(car.x >= car.spot - 0.05 and car.speed < 0.01, "stopped at its turn: %.2f, turns at %.2f, at %.2f" % [car.x, car.spot, car.speed])
	t.eq([car.stopped_for, car.blocked_by], ["claim", 999], "for the claim")
	t.ok(closest >= Traffic.LENGTHS.car + 0.5, "the car behind stopped behind it: %.2f" % closest)
	land.traffic.claims().erase(cell)
	land.traffic._bump()
	t.ok(until(car, Traffic.TURNING_IN, 2.0), "then it turns in")
	drive(10.0)
	t.ok(behind.x < car.spot - 10.0, "and the car behind drives on: %.2f" % behind.x)


func test_a_leaver_waits_its_turn(t):
	busy_car_park()
	var lanes := map()
	# A space whose way in goes over the way out of another, from a tile it doesn't use.
	var leaving := Vector2i(-1, -1)
	var passing := Vector2i(-1, -1)
	var cell := Vector2i(-1, -1)
	for one: Vector2i in lanes.spaces:
		var out: Dictionary = CarParkRoute.way_out(lanes, one, "car")
		if out.is_empty() or leaving.x >= 0:
			continue
		var first := tiles_of(out.cells, 0, out.moves[1])
		for other: Vector2i in lanes.spaces:
			var way_in: Dictionary = CarParkRoute.way_in(lanes, other)
			if other == one or way_in.is_empty() or leaving.x >= 0:
				continue
			var used := tiles_of(way_in.cells, 0, way_in.cells.size() - 1)
			var spare: Array = first.keys().filter(func(tile: Vector2i) -> bool: return not used.has(tile) and tile.y >= 10)
			if first.keys().any(func(tile: Vector2i) -> bool: return used.has(tile)) and not spare.is_empty():
				leaving = one
				passing = other
				cell = spare[0]
	t.ok(leaving.x >= 0, "a way in over a way out")
	if leaving.x < 0:
		return
	var car := parked_car(leaving)
	land.traffic.claims()[cell] = {999: 1}
	land.traffic._bump()
	land.traffic._leave(car)
	land.traffic.step(0.05)
	t.ok(car.doing == Traffic.IN_SPACE and car.has("wants_out") and car.has("ticket"), "it waits in its space with a ticket")
	var out: Dictionary = CarParkRoute.way_out(lanes, leaving, "car")
	var first := tiles_of(out.cells, 0, out.moves[1])
	t.ok(first.keys().all(func(tile: Vector2i) -> bool: return land.traffic.wanted().get(tile, [0, 0, 0])[2] == car.id), "wanting its way out")
	var other := quiet_car()
	land.traffic._book(other, space_at(passing))
	other.x = other.spot + 6.0
	t.ok(until(other, Traffic.IN_SPACE, 40.0), "a car on its way in goes over the tiles it wants, doing %d" % other.doing)
	t.ok(car.doing == Traffic.IN_SPACE and car.has("wants_out"), "while it waits")
	land.traffic.claims().erase(cell)
	land.traffic._bump()
	t.ok(until(car, Traffic.BACKING_OUT, 1.0), "then it backs out")


func test_a_waiting_car_on_the_road_goes_before_a_leaver(t):
	busy_car_park()
	# roomy has no first move out sharing a tile with a first move in, so a space beside the crossing, facing it.
	pave(Vector2i(16, 1), Vector2i(19, 5))
	put(Parking.SPACE, Vector2i(16, 2), 1)
	var lanes := map()
	# A space whose first move off the road shares a tile with the first move out of another.
	var leaving := Vector2i(-1, -1)
	var coming := Vector2i(-1, -1)
	var cell := Vector2i(-1, -1)
	for one: Vector2i in lanes.spaces:
		var out: Dictionary = CarParkRoute.way_out(lanes, one, "car")
		if out.is_empty() or leaving.x >= 0:
			continue
		var first := tiles_of(out.cells, 0, out.moves[1])
		for other: Vector2i in lanes.spaces:
			var way_in: Dictionary = CarParkRoute.way_in(lanes, other)
			if other == one or way_in.is_empty() or leaving.x >= 0:
				continue
			var shared: Array = tiles_of(way_in.cells, 0, way_in.moves[1]).keys().filter(func(tile: Vector2i) -> bool: return first.has(tile))
			if not shared.is_empty():
				leaving = one
				coming = other
				cell = shared[0]
	t.ok(leaving.x >= 0, "a first move in and a first move out that share a tile")
	if leaving.x < 0:
		return
	var car := parked_car(leaving)
	land.traffic.claims()[cell] = {999: 1}
	land.traffic._bump()
	land.traffic._leave(car)
	var road := quiet_car()
	land.traffic._book(road, space_at(coming))
	road.x = road.spot + 6.0
	drive(5.0)
	t.ok(car.doing == Traffic.IN_SPACE and car.has("ticket"), "the leaver waits")
	t.ok(road.doing == Traffic.DRIVING and road.has("ticket") and road.speed < 0.01, "and so does the car on the road")
	land.traffic.claims().erase(cell)
	land.traffic._bump()
	var order := []
	for i in int(40.0 / 0.05):
		land.traffic.step(0.05)
		if road.doing == Traffic.TURNING_IN and not "road" in order:
			order.append("road")
		if car.doing == Traffic.BACKING_OUT and not "leaver" in order:
			order.append("leaver")
		if order.size() == 2:
			break
	t.eq(order, ["road", "leaver"], "the car on the road turns in first")


func test_stopped_traffic_lets_a_car_out(t):
	for behind in [10.0, 3.0]:
		car_park_open()
		var car := parked_in_space()
		back_now(car)
		until(car, Traffic.BACKING_OUT, 1.0)
		var held := quiet_car()
		held.merge({"x": car.joins + behind, "speed": 0.0, "cruise": 0.0, "passes": true}, true)
		var touched := false
		var held_for := 0.0
		for i in int(30.0 / 0.05):
			land.traffic.step(0.05)
			touched = touched or bodies_touch(car, held)
			if car.doing == Traffic.BACKING_OUT and car.at > car.along[car.backs] and car.speed == 0.0:
				held_for += 0.05
			if car.doing != Traffic.BACKING_OUT or held_for >= 5.0:
				break
		if behind > 5.0:
			t.eq(car.doing, Traffic.DRIVING, "%.0f tiles behind where it joins, it goes" % behind)
		else:
			t.ok(car.doing == Traffic.BACKING_OUT and held_for >= 5.0, "%.0f tiles behind, it waits" % behind)
		t.ok(not touched, "never touching the held car")
	car_park_open()
	var roadside := parked_on_roadside(60.0)
	var held := quiet_car()
	held.merge({"x": 70.0, "speed": 0.0, "cruise": 0.0, "passes": true}, true)
	land.traffic._leave(roadside)
	drive(5.0)
	t.ok(roadside.x == 60.0 and roadside.speed == 0.0, "a roadside car still waits for it")


func test_strip_cars_and_car_park_cars_keep_apart(t):
	var wrong := []
	for k in 20:
		car_park_open()
		var clear := Parking.kept_clear(land.state)
		var spot := 19.5
		while Parking.covers(clear, spot, "car"):
			spot -= 0.5
		var leaver := parked_car(Vector2i(16, 16))
		land.traffic._leave(leaver)
		var watch := {}
		var roadside := {}
		var touched := ""
		var parked := {"done": false}
		var after := -1.0
		for i in int(40.0 / 0.05):
			land.traffic.step(0.05)
			invariants(watch)
			if after < 0.0 and leaver.doing == Traffic.BACKING_OUT and leaver.at >= leaver.along[leaver.holds] - 5.0:
				after = 0.0
			if after >= 0.0:
				after += 0.05
			if roadside.is_empty() and after >= k * 0.25:
				roadside = quiet_car()
				roadside.merge({"doing": Traffic.PULLING_IN, "spot": spot, "bay": 0, "x": spot + 25.0, "speed": Traffic.CRUISE, "cruise": Traffic.CRUISE}, true)
			# Once one's driven off the end of the road it's gone, though the test still has it.
			var both_here: bool = land.traffic.vehicles.has(leaver) and land.traffic.vehicles.has(roadside)
			if not roadside.is_empty() and touched == "" and both_here and bodies_touch(leaver, roadside):
				touched = "at %s and %s" % [Vector2(leaver.x, leaver.y), Vector2(roadside.x, roadside.y)]
			# Its driver wants nothing, so it pulls out again once it's parked.
			if not roadside.is_empty() and roadside.doing == Traffic.PARKED:
				parked.done = true
			if parked.done and not leaver.has("lot") and after >= 30.0:
				break
		var is_done: bool = parked.done and not leaver.has("lot")
		if watch.get("bad", {}) != {} or touched != "" or not is_done:
			wrong.append("%d: %s %s, roadside doing %d, leaver %d" % [k, watch.get("bad", {}), touched, roadside.get("doing", -1), leaver.doing])
	t.eq(wrong, [], "kept apart every time, and both done")


func test_claims_go_with_the_car(t):
	busy_car_park()
	var car := land.traffic.add(true, "car", ["wood"])
	until(car, Traffic.IN_SPACE, 40.0)
	t.eq(car.doing, Traffic.IN_SPACE, "parked")
	t.eq(forgot(car), "", "parked")
	back_now(car)
	until(car, Traffic.DRIVING, 40.0)
	t.eq(car.doing, Traffic.DRIVING, "back on the road")
	t.eq(forgot(car), "", "back on the road")
	# A rung visitor with no seat: parks, and backs out in the same step.
	car_park_open()
	var rung := land.traffic.call_in(4242, "car")
	rung.wants = ["wood"]
	var held := ""
	for i in int(60.0 / 0.05):
		land.traffic.step(0.05)
		if rung.has("lot") and not rung.wants.is_empty() and rung.doing == Traffic.DRIVING:
			rung.wants = []
		if rung.doing == Traffic.BACKING_OUT:
			var mine := tiles_of(rung.cells, rung.held_from, rung.held_to)
			for tile: Vector2i in land.traffic.claims():
				var by: Dictionary = land.traffic.claims()[tile]
				if by.has(rung.id) and not mine.has(tile) and held == "":
					held = "%s isn't on its way out" % tile
			t.ok(rung.cells == CarParkRoute.way_out(map(), cell_of(rung.lot), "car").cells, "its way out")
			break
	t.eq(rung.doing, Traffic.BACKING_OUT, "it backed out")
	t.eq(held, "", "holding only its way out")
	# The day ends with cars moving.
	busy_car_park()
	for i in 3:
		land.traffic.add(true, "car", ["wood"])
		drive(2.0)
	for i in int(40.0 / 0.05):
		land.traffic.step(0.05)
		if land.traffic.vehicles.filter(func(one: Dictionary) -> bool: return one.has("lot") and one.doing != Traffic.IN_SPACE).size() >= 3 \
				and not land.traffic.claims().is_empty():
			break
	t.ok(not land.traffic.claims().is_empty(), "cars hold tiles")
	land.end_day()
	t.eq([land.traffic.claims(), land.traffic.wanted(), land.traffic.cells_in_use()], [{}, {}, {}], "and at the day's end nothing's held")


func test_a_busy_opening_clears(t):
	busy_car_park()
	var leavers := []
	for x in [26, 28, 30]:
		leavers.append(parked_car(Vector2i(x, 6)))
	for one in leavers:
		land.traffic._leave(one)
	var watch := {}
	var parked := {}
	var cars := []
	var time := 0.0
	var next_quiet := 0.0
	while time < 90.0:
		if cars.size() < 4 and time >= cars.size() * 1.5:
			cars.append(land.traffic.add(true, "car", ["wood"]))
		if time >= next_quiet and time < 20.0:
			next_quiet += 5.0
			quiet_car()
		land.traffic.step(0.05)
		time += 0.05
		invariants(watch)
		for one in cars:
			if one.doing == Traffic.IN_SPACE:
				parked[one.id] = true
		if parked.size() == 4 and leavers.all(func(one: Dictionary) -> bool: return not one.has("lot")):
			break
	print("  the busy opening cleared in %.1f s" % time)
	t.eq(parked.size(), 4, "every customer parked")
	t.ok(leavers.all(func(one: Dictionary) -> bool: return not one.has("lot")), "and every leaver went")
	t.eq(watch.get("bad", {}), {}, "the rules held")
	t.eq(land.traffic.pushed_through, 0, "nobody pushed")


func test_a_new_space_while_cars_move(t):
	busy_car_park()
	var watch := {}
	var cars := customers(2, 3.0, 60.0, func(time: float) -> void:
		invariants(watch)
		if not watch.has("placed") and moving_now() >= 2:
			watch.placed = time
			pave(Vector2i(36, 16), Vector2i(37, 19))
			put("car_space", Vector2i(36, 16), 0))
	t.ok(watch.has("placed"), "placed while two moved")
	var next := land.traffic.add(true, "car", ["wood"])
	for i in int(60.0 / 0.05):
		land.traffic.step(0.05)
		invariants(watch)
		if next.doing == Traffic.IN_SPACE:
			break
	t.ok(cars.all(func(car: Dictionary) -> bool: return land._changes.any(func(one): return one.do == "in_space" and one.car.get("id", 0) == car.id)), "they both parked")
	t.eq(next.doing, Traffic.IN_SPACE, "and so did the next")
	watch.erase("placed")
	t.eq(watch.get("bad", {}), {}, "the rules held")


# The average time of a step at 60 a second, in ms, over 300 steps, and the fewest and the average number of cars moving
# in the car park over them (counted between the timed steps): [ms, fewest, average].
func step_time() -> Array:
	var took := 0
	var fewest := 1 << 30
	var all := 0
	for i in 300:
		var began := Time.get_ticks_usec()
		land.traffic.step(1.0 / 60.0)
		took += Time.get_ticks_usec() - began
		var now := land.traffic.vehicles.filter(func(one: Dictionary) -> bool: return Traffic.is_in_car_park(one) and one.doing != Traffic.IN_SPACE and one.speed > 0.05).size()
		fewest = mini(fewest, now)
		all += now
	return [took / 300.0 / 1000.0, fewest, all / 300.0]


# The biggest car park, for timing a step, with the same drivers walking from the roadside to the crate. Busy: twenty-four
# cars backing out of spaces all over it at once, and six more booked in along its long lanes, queued at their turn.
# Quiet: as many cars held still in the far lane instead. Bare: neither. Run for 11 s, when the first leavers are out on
# the road and the rest are on their way.
func timed_land(how: String) -> void:
	biggest_open()
	for x in range(8, 84, 4):
		var parked := parked_on_roadside(float(x))
		parked.merge({"many": 2, "wants": ["wood"]}, true)
		land.traffic._send_in(parked)
	if how == "quiet":
		for i in 30:
			var car := quiet_car()
			car.merge({"x": -20.0 + i * 4.0, "y": Plot.FAR_LANE, "way": 1, "speed": 0.0, "cruise": 0.0, "passes": true}, true)
	elif how == "busy":
		var lanes := map()
		var cells: Array = lanes.spaces.keys().filter(func(cell: Vector2i) -> bool: return CarParkRoute.is_routable(lanes, cell))
		cells.sort()
		var leavers := []
		for i in 24:
			leavers.append(parked_car(cells[int(i * cells.size() / 24.0)]))
		for car in leavers:
			land.traffic._leave(car)
		# The furthest spaces in from the east crossing, every so many.
		var long := cells.filter(func(cell: Vector2i) -> bool: return CarParkRoute.way_in(lanes, cell).along[-1] > 60.0 and not land.state.in_spaces.has(space_at(cell)))
		for i in 6:
			var car := quiet_car()
			land.traffic._book(car, space_at(long[int(i * long.size() / 6.0)]))
			car.x = car.spot + 1.0 + i * 4.0
	for i in 110:
		land.traffic.step(0.1)


# Taking turns, so a busy moment on the PC hits each alike, and the quickest of each counts. The car park cars are
# measured against the bare land, as the brief has it. Quiet, as many cars held still in the far lane, is only printed:
# they hold up the traffic behind them, which costs more than the car park cars do.
func test_booking_is_quick(t):
	var took := {"bare": [], "quiet": [], "busy": []}
	var fewest := 1 << 30
	var average := 1e9
	for round in 3:
		for how: String in took:
			timed_land(how)
			var timed := step_time()
			took[how].append(timed[0])
			if how == "busy":
				fewest = mini(fewest, timed[1])
				average = minf(average, timed[2])
	var best := {}
	for how: String in took:
		best[how] = took[how].min()
		print("  a step on the biggest car park, %s: %s ms" % [how, took[how].map(func(ms: float) -> String: return "%.3f" % ms)])
	print("  busy, while timed: at least %d car park cars moving at every step, %.1f on average; %d people walking" % [fewest, average, land.traffic.shoppers.size()])
	t.ok(average >= 15.0, "15 or more moving on average while timed: %.1f" % average)
	t.ok(best.busy - best.bare <= 1.5, "at most 1.5 ms more than the bare land: %.3f against %.3f" % [best.busy, best.bare])
