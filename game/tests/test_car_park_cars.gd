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


# Without wiping the land: a crate of stock on free grass, an honesty box beside it selling it, and a sign by the road.
# Gives the crate's id.
func stock_up(sells: Array, stock: Dictionary, crate_at := Vector2i(27, 2), sign_at := Vector2i(28, 0)) -> int:
	land.stand(SAM, Vector2(crate_at) + Vector2(0.5, 1.5))
	var crate := build(SAM, "crate", crate_at)
	give(SAM, stock)
	land.request(SAM, "store_all", {"id": crate})
	land.stand(SAM, Vector2(sign_at) + Vector2(1.0, 1.5))
	build(SAM, "sign", sign_at)
	till_selling(sells, crate_at + Vector2i(1, 0))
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
	t.eq(paid(), 16, "four at 4 each")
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
	t.ok(absf(last.get("y", 0.0) - Plot.TURNS_FROM) < 0.3, "out on the land side of the near lane: %s" % [last])
	t.ok(absf(angle_difference(last.get("facing", 0.0), PI)) < 0.1, "going -x")
	t.eq(car.doing, Traffic.DRIVING, "and back on the road")
	t.eq([car.y, car.way, car.bay], [Plot.TURNS_FROM, -1, 0], "on the land side of the near lane, with no space")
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
		var is_backing_out: bool = car.doing == Traffic.BACKING_OUT and car.speed > 0.0 and reach(car) < Plot.ROAD_EDGE and car.y > Plot.TURNS_FROM + 0.05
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
	build(SAM, "sign", Vector2i(70, 0))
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
	t.ok(build(SAM, "sign", Vector2i(28, 0)) != 0, "the sign's up")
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
	var counter := put("counter", Vector2i(31, 2), 0, {"till": Tills.only(["garden_salad"])})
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
	return {"id": id, "at": Vector2(20.5 + id % 50, 5.5 + id % 7), "facing": 1.0, "carries": "wood", "doing": "shopping", "seat": {}, "way": []}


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
	# Nobody's against the body of a car moving in the car park, unless it's pushing through: not us, not visitors walking
	# about, not staff.
	if not bad.has("person"):
		var near := []
		for car in cars:
			if car.doing in [Traffic.TURNING_IN, Traffic.BACKING_OUT] and not car.get("pushes", false):
				near.append(car)
		var people := people_about() if not near.is_empty() else []
		for car: Dictionary in near:
			var box := Box.of(Vector2(car.x, car.y), Vector2(Traffic.LENGTHS[car.kind], Traffic.HALF_WIDE * 2.0), car.facing)
			for one: Array in people:
				if not (one[0] is int and one[0] == car.id) and box.far_from(one[1]) < 0.05 and not bad.has("person"):
					bad.person = "%s at %s against %d (doing %d at %s, %s) at %.2f s" % [one[0], one[1], car.id, car.doing, Vector2(car.x, car.y), car.get("stopped_for", ""), watch.time]
	watch.still = watch.get("still", 0.0) + seconds if waiting and not moving else 0.0
	watch.stillest = maxf(watch.get("stillest", 0.0), watch.still)
	if watch.still >= 30.0 and not bad.has("still"):
		bad.still = "nobody moved in the car park for 30 s, to %.2f s" % watch.time


# Everyone the host knows of standing or walking about: [[key, at], ...], for us with a spot, visitors not gone and staff
# walking about.
func people_about() -> Array:
	var out := []
	for name: String in land.people_here():
		if land.has_spot(name):
			out.append([name, land.spot_of(name)])
	for one: Dictionary in land.traffic.shoppers:
		if one.doing != "gone":
			out.append([one.id, one.at])
	for one in land.staff.walkers:
		out.append([one.id, one.at])
	return out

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
	# Booked cars that turned in, and those that gave up at their turn and drove on.
	var turned := {}
	var gave_up := {}
	# {what for: how many} of the pushes through, and who's pushing now.
	var pushes := {}
	var pushing := {}
	# How to have this run again.
	var again := "luck %d, ids from %d" % [land.traffic._luck.seed, land.traffic._next_id]
	print("  %s: %s" % [layout, again])
	var cars := customers(many, every, seconds, func(time: float) -> void:
		invariants(watch)
		seen.most = maxi(seen.most, moving_now())
		for one in land.traffic.vehicles:
			if one.has("lot") and not booked.has(one.id):
				booked[one.id] = true
				starts[roundi(one.spot)] = true
			if one.get("pushes", false) and not pushing.has(one.id):
				pushes[one.push_for] = pushes.get(one.push_for, 0) + 1
			if one.get("pushes", false):
				pushing[one.id] = true
			else:
				pushing.erase(one.id)
			if one.doing != Traffic.DRIVING:
				turned[one.id] = true
			elif booked.has(one.id) and not one.has("lot") and not turned.has(one.id):
				gave_up[one.id] = true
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
	print("  %s: the longest wait on the road %.1f s, in a space %.1f s, the last customer gone at %.0f s, %d gave up at their turn, pushed through %s" % [layout, on_road.values().max() if not on_road.is_empty() else 0.0, in_space.values().max() if not in_space.is_empty() else 0.0, seen.gone, gave_up.size(), pushes])
	t.eq(watch.get("bad", {}), {}, "%s: the rules held (%s)" % [layout, again])
	t.eq(cars.filter(func(car: Dictionary) -> bool: return not booked.has(car.id)).size() + gave_up.size(), land.today.no_space, "%s: everyone booked a space or had nowhere to park (%s)" % [layout, again])
	t.ok(most >= 4, "%s: %d moving at once (%s)" % [layout, most, again])
	t.eq(cars.filter(func(car: Dictionary) -> bool: return land.traffic.vehicles.has(car)).size(), 0, "%s: everyone left (%s)" % [layout, again])
	t.eq([land.state.in_spaces, land.traffic.claims(), land.traffic.wanted()], [{}, {}, {}], "%s: nothing left held (%s)" % [layout, again])
	# Someone walking that a car stops dead can still be pushed past, as the backstop's for. Never a car.
	t.eq([pushes.get("claim", 0), pushes.get("strip", 0)], [0, 0], "%s: no car pushed through a car (%s)" % [layout, again])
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
# With this luck and these ids, two cars leaving by neighbouring crossings once waited for each other round through a
# booked car stopped at its turn, and the car park froze at about 541 s.
func test_many_cars_never_touch_on_the_biggest_car_park(t):
	biggest_open()
	land.traffic._luck.seed = 16
	land.traffic._next_id = 583217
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
	t.ok(counts.all(func(many: int) -> bool: return many >= 9), "and at least 9 with every luck: %s" % [counts])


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


# At dusk the near lane is seldom clear for all of LOOKS_BACK and LOOKS_AHEAD at once, and a car leaving a car park holds
# up everyone behind it on the one way out (test_a_dusk_where_a_leaver_waits_for_the_road). With a car every 22 tiles it's
# never clear: the leaver waits EDGES_OUT_AFTER, then goes in a gap of half that, as an ambulance does, and nobody
# touches.
func test_a_leaver_in_steady_traffic_edges_out(t):
	car_park_open()
	var car := parked_in_space()
	back_now(car)
	t.ok(until(car, Traffic.BACKING_OUT, 1.0), "backing out")
	var apart := 22.0
	var stream := []
	var x: float = car.joins - 30.0
	while x < Plot.SIZE.x + Traffic.BEYOND:
		var one := quiet_car()
		one.merge({"x": x, "cruise": Traffic.CRUISE, "speed": Traffic.CRUISE, "passes": true}, true)
		stream.append(one)
		x += apart
	var next := (x - Plot.SIZE.x - Traffic.BEYOND) / Traffic.CRUISE
	var time := 0.0
	var waited := 0.0
	var touched := ""
	while time < 40.0 and car.doing == Traffic.BACKING_OUT:
		if time >= next:
			var one := quiet_car()
			one.merge({"cruise": Traffic.CRUISE, "speed": Traffic.CRUISE, "passes": true}, true)
			stream.append(one)
			next += apart / Traffic.CRUISE
		land.traffic.step(0.05)
		time += 0.05
		if not car.get("goes", false) and car.speed == 0.0 and car.at >= car.along[car.holds] - 0.3:
			waited += 0.05
		for one: Dictionary in stream:
			if touched == "" and land.traffic.vehicles.has(one) and bodies_touch(car, one):
				touched = "%d at %s and the leaver at %s at %.2f s" % [one.id, Vector2(one.x, one.y), Vector2(car.x, car.y), time]
	# Until it's well on its way. Cars that have driven off the end of the road are gone.
	for i in int(5.0 / 0.05):
		land.traffic.step(0.05)
		for one: Dictionary in stream:
			if touched == "" and land.traffic.vehicles.has(one) and bodies_touch(car, one):
				touched = "%d at %s and the leaver at %s after it left" % [one.id, Vector2(one.x, one.y), Vector2(car.x, car.y)]
	t.ok(waited >= Traffic.EDGES_OUT_AFTER - 0.05, "it waited at the road's edge first: %.2f s" % waited)
	t.ok(waited <= Traffic.EDGES_OUT_AFTER + 3.0, "and then not long: %.2f s" % waited)
	t.eq(car.doing, Traffic.DRIVING, "it left")
	t.eq(touched, "", "nobody touched")
	t.eq(land.traffic.pushed_through, 0, "nobody pushed")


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


# People in the way, the toot, and the backstop.


# A car booked into the space at this cell, on the road a little before its turn.
func booked(cell: Vector2i, before := 6.0) -> Dictionary:
	var car := quiet_car()
	land.traffic._book(car, space_at(cell))
	car.x = car.spot + before
	return car


# The first point of the car's way in that's on the lane west of x, where someone can stand in its way.
func on_its_way(car: Dictionary, x: float) -> Vector2:
	var points: PackedVector2Array = car.route
	for at in points:
		if at.x <= x and at.y >= 10.0:
			return at
	return Vector2.ZERO


# How far the car's body is from a spot.
func body_from(car: Dictionary, spot: Vector2) -> float:
	return Box.of(Vector2(car.x, car.y), Vector2(Traffic.LENGTHS[car.kind], Traffic.HALF_WIDE * 2.0), car.get("facing", 0.0)).far_from(spot)


# How many toots have gone out since the changes were last taken.
func toots() -> int:
	return land._changes.filter(func(one: Dictionary) -> bool: return one.do == "toot").size()


# Steps until the car's stopped for someone, for at most this long. Whether it did.
func until_stopped_for_people(car: Dictionary, seconds := 40.0) -> bool:
	for i in int(seconds / 0.05):
		if car.get("stopped_for", "") == "person" and car.speed == 0.0:
			return true
		land.traffic.step(0.05)
	return false


func test_a_car_waits_for_someone_standing_in_its_way(t):
	busy_car_park()
	var car := booked(Vector2i(12, 16))
	var sam := on_its_way(car, 16.0)
	land.stand(SAM, sam)
	land.take_changes()
	t.ok(until_stopped_for_people(car), "it stopped for Sam, doing %d, stopped for %s" % [car.doing, car.get("stopped_for", "")])
	t.ok(body_from(car, sam) >= Walking.ELBOW - 0.01, "an elbow short of Sam: %.3f" % body_from(car, sam))
	var stopped_at: float = car.at
	drive(Traffic.CREEPS_AFTER - 0.2)
	t.eq([toots(), car.at], [0, stopped_at], "no toot yet, and still")
	drive(0.4)
	t.eq(toots(), 1, "a toot")
	var toot: Dictionary = land._changes.filter(func(one: Dictionary) -> bool: return one.do == "toot")[0]
	t.eq([toot.id, toot.kind], [car.id, car.kind], "from the car")
	t.ok(toot.at.distance_to(Vector2(car.x, car.y)) < 0.1, "at its middle: %s" % toot.at)
	var fastest := 0.0
	for i in int(5.0 / 0.05):
		land.traffic.step(0.05)
		fastest = maxf(fastest, car.speed)
	t.ok(car.at - stopped_at <= Traffic.CREEP + 0.05, "then it creeps at most a little: %.3f" % (car.at - stopped_at))
	t.ok(fastest <= Traffic.CREEP + 0.001, "slowly: %.3f" % fastest)
	t.ok(body_from(car, sam) >= Walking.ELBOW - 0.02, "still an elbow short: %.3f" % body_from(car, sam))
	t.eq(toots(), 1, "and toots once")


func test_someone_who_never_moves_is_driven_through(t):
	busy_car_park()
	var car := booked(Vector2i(12, 16))
	var sam := on_its_way(car, 16.0)
	land.stand(SAM, sam)
	t.ok(until_stopped_for_people(car), "it stopped for Sam")
	var stopped_at: float = car.at
	var moved := -1.0
	var time := 0.0
	var passed := false
	while time < 40.0 and car.doing != Traffic.IN_SPACE:
		land.traffic.step(0.05)
		time += 0.05
		if moved < 0.0 and car.speed > Traffic.CREEP + 0.01:
			moved = time
		passed = passed or car.has("facing") and (sam - Vector2(car.x, car.y)).dot(Vector2.from_angle(car.facing)) < -Traffic.LENGTHS.car / 2.0
	print("  it drove on %.2f s after it stopped" % moved)
	t.ok(moved > 0.0 and moved <= 11.0, "moving again by 11 s: %.2f" % moved)
	t.ok(car.at > stopped_at + 1.0 or car.doing == Traffic.IN_SPACE, "it went on")
	t.ok(passed, "past Sam")
	t.eq(car.doing, Traffic.IN_SPACE, "and parked")
	t.eq(land.traffic.pushed_through, 1, "pushing through once")


func test_a_driver_standing_in_the_lane_steps_aside(t):
	busy_car_park()
	var parked := parked_car(Vector2i(30, 16))
	var car := booked(Vector2i(12, 16))
	var spot := on_its_way(car, 16.0)
	var driver := {"id": parked.id, "at": spot, "facing": 0.0, "way": [], "doing": "eating", "item": "", "many": 1, "from": 0, "wait": 60.0,
		"carries": "", "rests": false, "seat": {}, "sat": 0.0, "rung": false, "speed": Traffic.WALK}
	land.traffic.shoppers.append(driver)
	t.ok(until_stopped_for_people(car), "it stopped for them")
	var watch := {}
	for i in int(40.0 / 0.05):
		land.traffic.step(0.05)
		invariants(watch)
		if car.doing == Traffic.IN_SPACE:
			break
	var way_in := tiles_of(car.cells, 0, car.cells.size() - 1) if car.has("cells") else tiles_of(CarParkRoute.way_in(map(), Vector2i(12, 16)).cells, 0, CarParkRoute.way_in(map(), Vector2i(12, 16)).cells.size() - 1)
	var tile := Vector2i(driver.at.floor())
	t.ok(tile != Vector2i(spot.floor()), "they stepped aside, to %s" % driver.at)
	t.ok(driver.way.is_empty() and driver.doing == "eating", "and went on eating")
	t.ok(not way_in.has(tile), "off its way in: %s" % tile)
	t.eq(car.doing, Traffic.IN_SPACE, "it parked")
	t.eq(land.traffic.pushed_through, 0, "without pushing")
	t.eq(watch.get("bad", {}), {}, "the rules held")


func test_a_queue_behind_a_waiting_car_never_pushes(t):
	busy_car_park()
	# Sam stands on the front car's way, west of where the car behind turns into its space.
	var front := booked(Vector2i(10, 16))
	land.stand(SAM, on_its_way(front, 13.0))
	var behind := booked(Vector2i(18, 16), 20.0)
	behind.cruise = front.cruise
	var pushed := {}
	var parked := {}
	var touched := ""
	var waited := false
	for i in int(60.0 / 0.05):
		land.traffic.step(0.05)
		for car in [front, behind]:
			if car.get("pushes", false):
				pushed[car.id] = true
			if car.doing == Traffic.IN_SPACE:
				parked[car.id] = true
		waited = waited or behind.get("stopped_for", "") == "claim" and behind.get("blocked_by", 0) == front.id and behind.speed == 0.0
		if touched == "" and bodies_touch(front, behind):
			touched = "at %s and %s" % [Vector2(front.x, front.y), Vector2(behind.x, behind.y)]
		if parked.size() == 2:
			break
	t.ok(waited, "the car behind waited on the one in front")
	t.eq(pushed.keys(), [front.id], "only the front car pushed")
	t.eq(land.traffic.pushed_through, 1, "once")
	t.eq(touched, "", "never touching")
	t.eq([parked.has(front.id), parked.has(behind.id)], [true, true], "both parked")
	# Two leavers queued at one exit, with the road busy.
	busy_car_park()
	var leavers := [parked_car(Vector2i(26, 6)), parked_car(Vector2i(28, 6))]
	for one in leavers:
		land.traffic._leave(one)
	var watch := {}
	var time := 0.0
	var next := 0.0
	while time < 90.0:
		if time >= next and time < 20.0:
			next += 1.5
			quiet_car()
		land.traffic.step(0.05)
		time += 0.05
		invariants(watch)
		if leavers.all(func(one: Dictionary) -> bool: return not one.has("lot")):
			break
	t.ok(leavers.all(func(one: Dictionary) -> bool: return not one.has("lot")), "both leavers went")
	t.eq(land.traffic.pushed_through, 0, "and nobody pushed")
	t.eq(watch.get("bad", {}), {}, "the rules held")


# On two_ways, a space come to from the west crossing and one from the east crossing, and for each, a tile its first move
# goes over early on that the other's way in doesn't use and that it doesn't park on: [cell, cell, tile, tile], or [] for
# none. (Every way in from one crossing starts with the same move off the road.)
func jammed_pair() -> Array:
	var lanes := map()
	var cells: Array = lanes.spaces.keys()
	cells.sort()
	for one: Vector2i in cells:
		for other: Vector2i in cells:
			var a: Dictionary = CarParkRoute.way_in(lanes, one)
			var b: Dictionary = CarParkRoute.way_in(lanes, other)
			if a.is_empty() or b.is_empty() or a.starts > 30.0 or b.starts < 35.0:
				continue
			var tile_a: Variant = only_on(a, b)
			var tile_b: Variant = only_on(b, a)
			if tile_a != null and tile_b != null:
				return [one, other, tile_a, tile_b]
	return []


# The tile on the land that way's first move goes over soonest, that the other way doesn't, and that isn't under the
# parked car, or null.
func only_on(way: Dictionary, other: Dictionary) -> Variant:
	var theirs := tiles_of(other.cells, 0, other.cells.size() - 1)
	var parked := tiles_of(way.cells, way.cells.size() - 1, way.cells.size() - 1)
	for i in range(0, way.moves[1] + 1):
		for tile: Vector2i in way.cells[i]:
			if tile.y >= 0 and not theirs.has(tile) and not parked.has(tile):
				return tile
	return null


func test_a_jam_always_clears(t):
	busy_car_park(true)
	var pair := jammed_pair()
	t.ok(not pair.is_empty(), "two ways in, each with a tile the other doesn't use")
	if pair.is_empty():
		return
	var a := booked(pair[0])
	var b := booked(pair[1])
	# Each one's next tiles held under the other's id, so each waits on the other.
	var fake := {pair[2]: b.id, pair[3]: a.id}
	for tile: Vector2i in fake:
		land.traffic.claims()[tile] = {fake[tile]: 1}
	land.traffic._bump()
	var both := -1.0
	var pushed := -1.0
	var pusher := {}
	var went := 0.0
	var ended := -1.0
	var touched := ""
	var parked := {}
	var time := 0.0
	while time < 60.0 and parked.size() < 2:
		land.traffic.step(0.05)
		time += 0.05
		for car in [a, b]:
			if car.doing == Traffic.IN_SPACE:
				parked[car.id] = true
		var is_still := func(car: Dictionary) -> bool: return car.speed < 0.05 and car.get("stopped_for", "") == "claim"
		if both < 0.0 and is_still.call(a) and is_still.call(b):
			both = time
		for car in [a, b]:
			if pusher.is_empty() and car.get("pushes", false):
				pusher = car
				pushed = time
		if not pusher.is_empty() and pusher.get("pushes", false):
			went += pusher.speed * 0.05
		if not pusher.is_empty() and ended < 0.0 and not pusher.get("pushes", false):
			ended = time
			if bodies_touch(a, b):
				touched = "at %s and %s" % [Vector2(a.x, a.y), Vector2(b.x, b.y)]
		# The test lets go of its own claims: one on the pusher's way once it's past it, the other's once the push is over.
		for tile: Vector2i in fake.keys():
			if pusher.is_empty():
				continue
			var is_mine: bool = pusher.has("cells") and tiles_of(pusher.cells, 0, pusher.cells.size() - 1).has(tile)
			var is_past: bool = is_mine and pusher.held_to >= 0 and not tiles_of(pusher.cells, pusher.held_from, pusher.cells.size() - 1).has(tile)
			if is_past or not is_mine and ended >= 0.0 or not pusher.has("cells"):
				var by: Dictionary = land.traffic.claims().get(tile, {})
				by.erase(fake[tile])
				if by.is_empty():
					land.traffic.claims().erase(tile)
				fake.erase(tile)
				land.traffic._bump()
	print("  both stopped at %.2f s, one pushed at %.2f s and went %.2f tiles" % [both, pushed, went])
	t.ok(both >= 0.0, "both stopped")
	t.ok(pushed >= 0.0 and pushed - both <= 10.5, "one pushed within 10.5 s: %.2f" % (pushed - both))
	t.eq(land.traffic.pushed_through, 1, "just one")
	t.ok(went > 1.0, "more than a tile: %.2f" % went)
	t.eq(touched, "", "ending clear of the other")
	t.eq([parked.has(a.id), parked.has(b.id)], [true, true], "both parked")


func test_a_car_waits_for_a_car_stopped_across_its_way(t):
	for kind in ["car", "ambulance"]:
		busy_car_park()
		var across := parked_on_roadside(22.0)
		across.kind = kind
		var leaver := parked_car(Vector2i(16, 16))
		land.traffic._leave(leaver)
		var stopped := -1.0
		var pushed := -1.0
		var time := 0.0
		while time < 40.0 and leaver.has("lot"):
			land.traffic.step(0.05)
			time += 0.05
			if stopped < 0.0 and leaver.get("stopped_for", "") == "strip" and leaver.speed < 0.05:
				stopped = time
			if pushed < 0.0 and leaver.get("pushes", false):
				pushed = time
		t.ok(stopped >= 0.0, "%s: it stopped for the car across its way" % kind)
		if kind == "car":
			t.ok(pushed - stopped >= Traffic.BACKSTOP - 0.1 and pushed - stopped <= Traffic.BACKSTOP + 0.5, "then pushed through after %.2f s" % (pushed - stopped))
			t.ok(not leaver.has("lot"), "and went")
			t.eq(land.traffic.pushed_through, 1, "once")
		else:
			t.ok(pushed < 0.0 and leaver.has("lot"), "it waits for an ambulance")
			t.eq(land.traffic.pushed_through, 0, "without pushing")


# A booked car on the road whose turn off it goes over a car stopped on the strip waits there, then pushes through it, and
# turns in.
func test_a_booked_car_pushes_through_a_car_on_the_strip_and_turns_in(t):
	busy_car_park()
	land.stand(SAM, Vector2(80.5, 60.5))
	var car := booked(Vector2i(12, 16))
	var across := Vector2.ZERO
	for at: Vector2 in car.route:
		if at.y > -2.0 and at.y < -1.0:
			across = at
			break
	t.ok(across != Vector2.ZERO, "its way in crosses the strip")
	var parked := parked_on_roadside(across.x)
	var stopped := -1.0
	var pushed := -1.0
	var turned := -1.0
	var time := 0.0
	while time < 30.0 and turned < 0.0:
		land.traffic.step(0.05)
		time += 0.05
		if stopped < 0.0 and car.doing == Traffic.DRIVING and car.get("stopped_for", "") == "strip" and car.speed < 0.05:
			stopped = time
		if pushed < 0.0 and car.get("pushes", false):
			pushed = time
		if car.doing == Traffic.TURNING_IN:
			turned = time
	t.ok(stopped >= 0.0, "it stopped on the road for the car on the strip, blocked by %d (it's %d)" % [car.get("blocked_by", 0), parked.id])
	t.ok(pushed - stopped >= Traffic.BACKSTOP - 0.1 and pushed - stopped <= Traffic.BACKSTOP + 0.5, "then pushed after %.2f s" % (pushed - stopped))
	t.ok(turned >= pushed and turned - pushed <= 1.0, "and turned in %.2f s later" % (turned - pushed))
	t.eq(land.traffic.pushed_through, 1, "once")


# A push that's still going over tiles held by someone else after PUSHES_MOST goes on to the end of the move it's on, or,
# between moves, to the next point, and stops pushing there.
func test_a_long_push_stops_at_the_end_of_its_move(t):
	# From 0.5 in, it's gone PUSHES_MOST between moves; from 3.0 in, inside its last move.
	for from in [0.5, 3.0]:
		busy_car_park()
		land.stand(SAM, Vector2(80.5, 60.5))
		var car := booked(Vector2i(12, 16))
		var time := 0.0
		while time < 20.0 and not (car.doing == Traffic.TURNING_IN and car.at > from):
			land.traffic.step(0.05)
			time += 0.05
		t.eq(car.doing, Traffic.TURNING_IN, "turning in")
		var along: PackedFloat32Array = car.along
		t.ok(along[along.size() - 1] - car.at > Traffic.PUSHES_MOST + 2.0, "with more than PUSHES_MOST to go: %.1f" % (along[along.size() - 1] - car.at))
		# Someone who isn't there holds every tile of its way, and it's stuck behind them.
		var traffic := land.traffic
		for cell: Array in car.cells:
			for tile: Vector2i in cell:
				var holders: Dictionary = traffic._claims.get_or_add(tile, {})
				holders[999999] = 1
		car.merge({"stopped_for": "claim", "blocked_by": 999999}, true)
		traffic._push(car)
		var crossed := -1
		var until := -1.0
		var ended := -1.0
		while time < 60.0 and car.get("pushes", false):
			land.traffic.step(0.05)
			time += 0.05
			if crossed < 0 and car.get("pushed", 0.0) >= Traffic.PUSHES_MOST:
				crossed = clampi(along.bsearch(car.at, false) - 1, 0, along.size() - 1)
				until = along[maxi(Traffic._end_of_move(car, crossed), crossed + 1)]
			if not car.get("pushes", false):
				ended = car.at
		t.ok(crossed >= 0, "from %.1f: it went PUSHES_MOST" % from)
		t.ok(ended >= until - 0.01 and ended <= until + 0.2, "from %.1f: and stopped pushing at %.2f, going to %.2f" % [from, ended, until])


# A car pushing past someone doesn't push through the car waiting in front of it: it only books what that car doesn't hold.
func test_a_car_pushing_past_someone_stops_behind_a_waiting_car(t):
	var ahead_at := {}
	for is_dry in [true, false]:
		busy_car_park()
		land.stand(SAM, Vector2(80.5, 60.5))
		land.traffic._luck.seed = 1
		var first := parked_car(Vector2i(16, 16))
		var then := parked_car(Vector2i(12, 16))
		land.traffic._leave(first)
		# A car stopped in the lane where it comes out, so it waits for the road.
		var road := quiet_car()
		road.merge({"x": first.joins, "y": Plot.NEAR_LANE, "speed": 0.0, "cruise": 0.0}, true)
		var time := 0.0
		while time < 30.0 and first.get("stopped_for", "") != "road":
			land.traffic.step(0.05)
			time += 0.05
		land.traffic._leave(then)
		if not is_dry:
			# Someone standing a little short of where it stops behind the first.
			var stand: Vector2 = Traffic._pose_at(then, ahead_at.at - 2.5)[0]
			land.arrive("Jo", Looks.clean({"name": "Jo"}))
			land.stand("Jo", stand)
		var touched := ""
		var pushed := false
		var waited := 0.0
		while time < 60.0:
			land.traffic.step(0.05)
			time += 0.05
			pushed = pushed or then.get("pushes", false)
			if touched == "" and bodies_touch(first, then):
				touched = "at %.2f s: %s and %s" % [time, Vector2(first.x, first.y), Vector2(then.x, then.y)]
			waited = waited + 0.05 if then.speed < 0.01 and then.get("blocked_by", 0) == first.id else 0.0
			if waited >= 2.0 and (is_dry or pushed):
				break
		t.eq(first.get("stopped_for", ""), "road", "the first waits for the road")
		t.eq(then.get("blocked_by", 0), first.id, "the next waits behind it, stopped for %s" % then.get("stopped_for", ""))
		t.eq(touched, "", "and they never touch")
		if is_dry:
			ahead_at.at = then.at
			t.eq(land.traffic.pushed_through, 0, "with nobody about, nobody pushes")
		else:
			t.ok(pushed, "it pushed past Jo")
			t.eq(land.traffic.pushed_through, 1, "once")
			t.ok(then.at <= ahead_at.at + 0.01, "and stopped where it stops with nobody about: %.2f, %.2f" % [then.at, ahead_at.at])


# A wait that goes round through the road, on the biggest car park. A car leaving by the crossing at x 12 waits at the road
# for one leaving by the crossing at x 24, which is about to come out behind it. That one waits for a booked car stopped
# at its turn in front of it, at x 21.5, which waits for the tiles the first holds. A car behind the first waits for it too.
# It clears, and nobody touches.
func test_a_wait_through_the_road_clears(t):
	biggest_open()
	land.stand(SAM, Vector2(80.5, 60.5))
	var traffic := land.traffic
	traffic._luck.seed = 1
	# A car stopped in the lane in front of where the first comes out, so it waits for the road until all are in place.
	var road := quiet_car()
	road.merge({"x": 7.0, "y": Plot.NEAR_LANE, "speed": 0.0, "cruise": 0.0}, true)
	var first := parked_car(Vector2i(16, 6))
	var behind := parked_car(Vector2i(10, 6))
	var second := parked_car(Vector2i(22, 6))
	traffic._leave(first)
	var time := 0.0
	while time < 30.0 and first.get("stopped_for", "") != "road":
		traffic.step(0.05)
		time += 0.05
	# Booked and stopped at its turn, as the first holds its crossing.
	var car := booked(Vector2i(8, 6), 0.05)
	car.speed = 0.0
	traffic._leave(second)
	traffic._leave(behind)
	while time < 60.0 and second.get("stopped_for", "") != "road":
		traffic.step(0.05)
		time += 0.05
	traffic.vehicles.erase(road)
	var setup := "the first %s, the second %s, the booked car %s by %d at x %.2f, behind %s by %d" % [first.get("stopped_for", ""), second.get("stopped_for", ""), car.get("stopped_for", ""), car.get("blocked_by", 0), car.x, behind.get("stopped_for", ""), behind.get("blocked_by", 0)]
	t.eq([first.get("stopped_for", ""), second.get("stopped_for", ""), car.get("stopped_for", ""), car.get("blocked_by", 0), car.doing], ["road", "road", "claim", first.id, Traffic.DRIVING], "set up: %s" % setup)
	var watch := {}
	var cleared := -1.0
	var touched := ""
	var cars := [first, second, car, behind]
	var start := time
	while time < start + 20.0:
		traffic.step(0.05)
		time += 0.05
		invariants(watch)
		for i in cars.size():
			for j in range(i + 1, cars.size()):
				if touched == "" and traffic.vehicles.has(cars[i]) and traffic.vehicles.has(cars[j]) and bodies_touch(cars[i], cars[j]):
					touched = "%d and %d at %.2f s" % [cars[i].id, cars[j].id, time]
		# The booked car's turned in, and both leavers are out on the road or gone.
		var is_out := func(one: Dictionary) -> bool: return not one.has("lot") or one.get("goes", false)
		if cleared < 0.0 and car.doing != Traffic.DRIVING and is_out.call(first) and is_out.call(second):
			cleared = time - start
	print("  a wait through the road: %s; cleared in %.1f s" % [setup, cleared])
	t.ok(cleared >= 0.0, "it cleared within 20 s: the first %s, the second %s, the booked car %s, behind %s" % [first.get("stopped_for", "gone"), second.get("stopped_for", "gone"), car.get("stopped_for", "") if car.doing == Traffic.DRIVING else "in", behind.get("stopped_for", "gone")])
	t.eq(touched, "", "and nobody touched")
	t.eq(watch.get("bad", {}).get("touch", ""), "", "nor anyone else")
	t.eq(traffic.pushed_through, 0, "without anyone pushing")


# A car waiting at the road's edge to leave by the east crossing, held up by a car stopped in front of where it comes out,
# isn't road traffic yet. A car leaving by the west crossing doesn't wait for it, and nobody touches.
func test_a_car_waiting_at_the_roads_edge_doesnt_hold_up_one_leaving_by_another_crossing(t):
	busy_car_park(true)
	land.stand(SAM, Vector2(80.5, 60.5))
	var west := parked_car(Vector2i(10, 16))
	var east := parked_car(Vector2i(32, 16))
	var traffic := land.traffic
	back_now(east)
	# A car stopped in the near lane in the east car's way out.
	var held := quiet_car()
	held.merge({"x": east.joins - 3.0, "y": Plot.NEAR_LANE, "speed": 0.0, "cruise": 0.0}, true)
	var time := 0.0
	var waited := 0.0
	while time < 40.0 and waited < 1.0:
		traffic.step(0.05)
		time += 0.05
		waited = waited + 0.05 if east.get("stopped_for", "") == "road" and east.speed < 0.05 else 0.0
	t.ok(waited >= 1.0, "the east car waits at the road's edge")
	back_now(west)
	var out := -1.0
	var touched := ""
	var start := time
	var cars := [west, east, held]
	while time < start + 40.0:
		traffic.step(0.05)
		time += 0.05
		for i in cars.size():
			for j in range(i + 1, cars.size()):
				if touched == "" and traffic.vehicles.has(cars[i]) and traffic.vehicles.has(cars[j]) and bodies_touch(cars[i], cars[j]):
					touched = "%d and %d at %.2f s" % [cars[i].id, cars[j].id, time]
		if out < 0.0 and west.doing == Traffic.DRIVING:
			out = time - start
	t.ok(out >= 0.0 and out <= 25.0, "the west car's out on the road in %.1f s, waiting for %s" % [out, west.get("stopped_for", "")])
	t.ok(east.doing == Traffic.BACKING_OUT and not east.get("goes", false), "while the east car still waits")
	t.eq(touched, "", "and nobody touches")


# A booked car held at its turn by a claim nothing ever lets go gives up after WAITS_AT_TURN: it lets go of all it held, and
# drives on as a car on the road, counted as nowhere to park, and the cars behind it on the road go on too.
func test_a_car_held_at_its_turn_for_ever_gives_up_and_drives_on(t):
	busy_car_park()
	var traffic := land.traffic
	var car := booked(Vector2i(28, 6))
	var spot: float = car.spot
	var moves: PackedInt32Array = car.moves
	var cell: Vector2i = car.cells[moves[1]][-1]
	traffic.claims()[cell] = {999999: 1}
	traffic._bump()
	var behind := [quiet_car(), quiet_car()]
	behind[0].x = spot + 20.0
	behind[1].x = spot + 30.0
	var time := 0.0
	var gave_up := -1.0
	var turned := false
	var waited := 0.0
	while time < 100.0 and gave_up < 0.0:
		traffic.step(0.05)
		time += 0.05
		turned = turned or car.doing != Traffic.DRIVING
		if behind[0].speed < 0.05:
			waited += 0.05
		if not car.has("lot"):
			gave_up = time
	print("  held at its turn for ever, it gave up at %.1f s; the car behind waited %.1f s" % [gave_up, waited])
	t.ok(gave_up >= Traffic.WAITS_AT_TURN and gave_up <= 95.0, "it gave up at %.1f s" % gave_up)
	t.ok(waited >= 60.0, "the car behind was held up on the road meanwhile: %.1f s" % waited)
	t.ok(not turned, "it never turned in")
	t.eq(land.today.no_space, 1, "counted as nowhere to park")
	t.eq([traffic.claims(), traffic.wanted()], [{cell: {999999: 1}}, {}], "it holds and wants nothing")
	t.ok(not traffic.vehicles.any(func(one: Dictionary) -> bool: return one.get("waits_for", 0) == car.id or one.get("blocked_by", 0) == car.id), "nobody waits on it")
	var start := time
	while time < start + 15.0:
		traffic.step(0.05)
		time += 0.05
	t.ok(car.doing == Traffic.DRIVING and car.x < spot - 10.0 and car.wants.is_empty(), "it's driven on, to x %.1f" % car.x)
	t.ok(behind.all(func(one: Dictionary) -> bool: return not traffic.vehicles.has(one) or one.x < spot - 5.0), "and the cars behind it have gone on: %s" % [behind.map(func(one): return one.x)])


# Visitors whose ways cross a car turning in, held still in the lane, never walk into it: they slide round it, or wait an
# elbow from it, and go on when it's gone. Across it, along it head on, and slantwise, one at a time.
func test_a_walker_never_walks_into_a_car_turning_in(t):
	busy_car_park()
	var traffic := land.traffic
	var car := booked(Vector2i(28, 6))
	car.merge({"doing": Traffic.TURNING_IN, "x": 30.0, "y": 12.5, "facing": 0.0, "speed": 0.0}, true)
	var box := Box.of(Vector2(car.x, car.y), Vector2(Traffic.LENGTHS[car.kind], Traffic.HALF_WIDE * 2.0), car.facing)
	var nearest := INF
	var most_step := 0.0
	var ends := []
	var arrived := 0
	var ways := [[Vector2i(30, 10), Vector2i(30, 15)], [Vector2i(29, 15), Vector2i(29, 10)], [Vector2i(24, 12), Vector2i(36, 12)],
		[Vector2i(27, 10), Vector2i(33, 15)], [Vector2i(36, 13), Vector2i(24, 11)]]
	for way: Array in ways:
		traffic.shoppers.clear()
		var found: Variant = Plot.way(way[0], {way[1]: true}, land.in_the_way())
		var one := {"id": 5, "at": Vector2(way[0]) + Vector2.ONE * 0.5, "facing": 0.0, "way": found if found != null else [], "doing": "in", "item": "",
			"wait": 0.0, "carries": "", "seat": {}, "speed": Traffic.WALK}
		traffic.shoppers.append(one)
		# 15 s with the car there, and then 10 s with it gone.
		for frame in 60 * 25:
			if frame == 60 * 15:
				ends.append("%s to %s: at %s" % [way[0], way[1], one.at])
				traffic.vehicles.erase(car)
			if one.way.is_empty():
				break
			traffic.crowd_frame()
			var was: Vector2 = one.at
			traffic._walk(one, 1.0 / 60.0)
			if traffic.vehicles.has(car):
				nearest = minf(nearest, box.far_from(one.at))
			if not one.way.is_empty():
				most_step = maxf(most_step, was.distance_to(one.at))
		if one.way.is_empty():
			arrived += 1
		traffic.vehicles.append(car)
	print("  walkers crossing a car turning in: at nearest %.3f from it, at most %.3f a frame; %s" % [nearest, most_step, ends])
	t.ok(nearest >= Walking.ELBOW - 0.01, "never nearer than an elbow: %.3f" % nearest)
	t.ok(most_step <= 0.1, "and never jumping: %.3f a frame" % most_step)
	t.eq(arrived, ways.size(), "everyone got there once it had gone")


# A visitor walking up the crossing to the crate as a car turns in down it, on the side where they meet, to spaces each
# way: they keep an elbow from it, both go on, and nobody pushes.
func test_a_walker_up_the_crossing_and_a_car_turning_in_both_go_on(t):
	busy_car_park()
	var traffic := land.traffic
	var crate := 0
	for id: int in land.state.builds:
		if land.state.builds[id].what == "crate":
			crate = id
	var blocked := land.in_the_way()
	var results := []
	var tries := []
	for x in [20, 21]:
		for cell in [Vector2i(28, 6), Vector2i(14, 6), Vector2i(30, 16), Vector2i(12, 16)]:
			tries.append([x, cell])
	for each: Array in tries:
		var x: int = each[0]
		var cell: Vector2i = each[1]
		busy_car_park()
		traffic = land.traffic
		blocked = land.in_the_way()
		# Their own car's parked down the lane.
		var theirs := parked_car(Vector2i(14, 16))
		var car := booked(cell, 2.0)
		var from := Vector2i(x, 9)
		var way: Variant = Plot.way(from, Plot.beside(land.state.builds[crate], blocked), blocked)
		var one := {"id": theirs.id, "at": Vector2(from) + Vector2.ONE * 0.5, "facing": -PI / 2.0, "way": way, "doing": "in", "item": "wood", "many": 1,
			"from": crate, "wait": 0.0, "carries": "", "rests": false, "seat": {}, "sat": 0.0, "rung": false, "speed": Traffic.WALK}
		var nearest := INF
		var got_there := -1.0
		var time := 0.0
		while time < 40.0 and (got_there < 0.0 or car.doing != Traffic.IN_SPACE):
			# They set off up the crossing as it turns in at the top.
			if car.doing == Traffic.TURNING_IN and not traffic.shoppers.has(one):
				traffic.shoppers.append(one)
			traffic.step(1.0 / 60.0)
			time += 1.0 / 60.0
			if car.doing in [Traffic.TURNING_IN, Traffic.BACKING_OUT] and one.doing != "gone":
				var box := Box.of(Vector2(car.x, car.y), Vector2(Traffic.LENGTHS[car.kind], Traffic.HALF_WIDE * 2.0), car.facing)
				nearest = minf(nearest, box.far_from(one.at))
			if got_there < 0.0 and traffic.shoppers.has(one) and one.doing != "in":
				got_there = time
		results.append([x, nearest, got_there, car.doing == Traffic.IN_SPACE, traffic.pushed_through, cell])
	print("  head on up the crossing, [from x, nearest, got there, parked, pushes]: %s" % [results])
	for one: Array in results:
		t.ok(one[1] >= Walking.ELBOW - 0.01, "from x %d, never inside an elbow of it: %.3f" % [one[0], one[1]])
		t.ok(one[2] >= 0.0 and one[3], "from x %d, they got there and it parked: %s" % [one[0], one])
		t.eq(one[4], 0, "from x %d, nobody pushed" % one[0])


# Someone who doesn't move, standing just behind where a car backing out of its space stops backing: it creeps up to them
# going slower than creeping, as it's about to stop there anyway, and still counts as stopped for them, so in the end it
# pushes past. It once waited there for good.
func test_a_car_creeping_back_to_where_it_turns_still_pushes_past(t):
	busy_car_park()
	var car := parked_car(Vector2i(18, 6))
	back_now(car)
	var traffic := land.traffic
	var cusp: float = car.along[car.backs]
	var pose := traffic._pose_at(car, cusp)
	var forward := Vector2.from_angle(pose[1])
	var spot: Vector2 = pose[0] - forward * (Traffic.LENGTHS[car.kind] / 2.0 + Walking.ELBOW - 0.005)
	players_at([spot])
	var time := 0.0
	var slow := 0.0
	while time < 60.0 and car.doing == Traffic.BACKING_OUT and traffic.pushed_through == 0:
		traffic.step(0.05)
		time += 0.05
		if car.get("creeps", false) and car.speed < 0.05 and car.at < cusp:
			slow = maxf(slow, cusp - car.at)
	print("  creeping back to where it turns: stopped %.3f short of it, pushed past at %.1f s" % [slow, time])
	t.ok(slow > 0.0 and slow < 0.1, "it crept to just short of where it turns: %.3f" % slow)
	t.eq(traffic.pushed_through, 1, "and pushed past them, at %.1f s" % time)


# Seconds to spare in test_a_crowd_in_the_car_park, for the two runs' different luck.
const CROWD_SPARE := 20.0


# Players standing about: each arrives, and stands there.
func players_at(spots: Array) -> void:
	for i in spots.size():
		var name := "Player %d" % i
		land.arrive(name, Looks.clean({"name": name}))
		land.stand(name, spots[i])


# Ten customers 3 s apart, with these players standing about. Gives [the time the last of them left or -1, the cars, the
# watch].
func crowd_run(spots: Array, seconds: float) -> Array:
	busy_car_park()
	players_at(spots)
	land.take_changes()
	var watch := {"gone": -1.0, "again": "luck %d, ids from %d" % [land.traffic._luck.seed, land.traffic._next_id]}
	print("  %d players about: %s" % [spots.size(), watch.again])
	var cars := customers(10, 3.0, seconds, func(time: float) -> void:
		invariants(watch)
		if watch.gone < 0.0 and time > 40.0 and not land.traffic.vehicles.any(func(one: Dictionary) -> bool: return one.has("lot")):
			watch.gone = time)
	return [watch.gone, cars, watch]


# Players who never move (the host can't move a player) are driven through, one by one, and the car park still empties.
# With nobody about, the last of these ten has gone at 144 to 158 s: one way out, and drivers waiting in their spaces for
# the cars coming in. Each car driving through someone waits BACKSTOP first and then goes slowly, and they go one after
# another on the one way out. So they're given as long as with nobody about, BACKSTOP and 2 s more for each push, and
# CROWD_SPARE for the luck being different in the two runs.
func test_a_crowd_in_the_car_park(t):
	var nobody: Array = crowd_run([], 300.0)
	t.ok(nobody[0] >= 0.0, "with nobody about, the last customer's gone at %.0f s (%s)" % [nobody[0], nobody[2].again])
	# About the lanes: between the two ways along them, at the edges by the spaces, and at the ends. Some are in the way of
	# cars turning in or out of the spaces beside them.
	var run := crowd_run([Vector2(8.0, 12.5), Vector2(14.0, 12.5), Vector2(30.0, 12.5), Vector2(37.5, 12.5), Vector2(16.0, 10.2),
		Vector2(28.0, 14.8), Vector2(11.0, 14.8), Vector2(33.0, 10.2), Vector2(7.0, 14.5), Vector2(38.5, 10.5)], 600.0)
	var cars: Array = run[1]
	var pushes: int = land.traffic.pushed_through
	var most: float = nobody[0] + pushes * (Traffic.BACKSTOP + 2.0) + CROWD_SPARE
	var again: String = run[2].again
	print("  ten players about: the last customer gone at %.0f s, against %.0f s with nobody about; %d pushed through, %d toots; given %.0f s" % [run[0], nobody[0], pushes, toots(), most])
	t.ok(cars.all(func(car: Dictionary) -> bool: return land._changes.any(func(one): return one.do == "in_space" and one.car.get("id", 0) == car.id)), "every car parked (%s)" % again)
	t.ok(run[0] >= 0.0 and run[0] <= most, "and the last left at %.0f s, within %.0f s (%s)" % [run[0], most, again])
	t.eq(land.state.in_spaces, {}, "the spaces are empty (%s)" % again)
	t.eq(run[2].get("bad", {}), {}, "the rules held (%s)" % again)


# Each step, people are only sorted into squares as far as the cars on their routes could look. A car that looks further
# than that has them sorted again, so nobody's missed.
func test_people_further_off_are_found_when_a_car_looks_there(t):
	fresh()
	var traffic := land.traffic
	traffic.shoppers.append({"id": 77, "at": Vector2(60.5, 30.5), "doing": "in", "way": []})
	traffic._people = null
	var near := traffic._people_by_square(Rect2(10.0, 10.0, 2.0, 2.0))
	t.ok(not near.values().any(func(here: Array) -> bool: return here.has(77)), "nobody that far off is sorted")
	var far := traffic._people_by_square(Rect2(59.0, 29.0, 3.0, 3.0))
	t.ok(far.values().any(func(here: Array) -> bool: return here.has(77)), "until a car looks there")
	t.ok(traffic._people_in.encloses(Rect2(10.0, 10.0, 2.0, 2.0)), "and it still covers the first")


# The biggest car park, with ten players and 300 people walking about its edges and below it. Busy: as in timed_land,
# cars backing out of spaces all over it and more booked in. Bare: no car park cars.
func people_land(how: String) -> void:
	timed_land(how)
	var spots := []
	for i in 10:
		spots.append(Vector2(8.5 + i * 7.0, 66.5 + i % 2))
	players_at(spots)
	var traffic := land.traffic
	for i in 300:
		var way := []
		var at := Vector2.ZERO
		if i < 150:
			# Along the grass below the car park, towards its further end.
			var y := 66 + i % 2
			var x := 2 + (i * 7) % 80
			var way_x := 1 if x < Plot.SIZE.x / 2 else -1
			at = Vector2(x + 0.5, y + 0.5)
			for step in range(1, 30):
				way.append(Vector2i(x + step * way_x, y))
		else:
			# Up or down the ends of the lanes, past the ends of the rows of spaces.
			var x: int = [1, 3, 84, 86][i % 4]
			var y := 6 + (i * 5) % 50
			var way_y := 1 if y < 34 else -1
			at = Vector2(x + 0.5, y + 0.5)
			for step in range(1, 25):
				way.append(Vector2i(x, y + step * way_y))
		traffic.shoppers.append({"id": 3000000 + i, "at": at, "facing": 0.0, "way": way, "doing": "in", "item": "", "many": 1, "from": 0,
			"wait": 0.0, "carries": "", "rests": false, "seat": {}, "sat": 0.0, "rung": false, "speed": Traffic.WALK})
	traffic.lively = false


# What looking out for people costs: the same busy car park with the cars looking (busy) and not (off). And, as a ceiling,
# against no car park cars at all (bare), as the cars moving at all cost about 1 ms.
func test_people_checks_are_quick(t):
	var took := {"bare": [], "busy": [], "off": []}
	var average := 1e9
	# Taking turns, each in every place in the order twice, as steps get slower round by round, and the best of six
	# each, as other programs on the PC slow some rounds.
	var hows := ["bare", "busy", "off"]
	for round in 6:
		var order := hows.slice(round % 3) + hows.slice(0, round % 3)
		if round >= 3:
			order.reverse()
		for how: String in order:
			people_land("bare" if how == "bare" else "busy")
			land.traffic.sees_people = how != "off"
			var timed := step_time()
			took[how].append(timed[0])
			if how != "bare":
				average = minf(average, timed[2])
	var walking := land.traffic.shoppers.filter(func(one: Dictionary) -> bool: return not one.way.is_empty()).size()
	var best := {}
	for how: String in took:
		best[how] = took[how].min()
		print("  a step with %d people walking and ten players, %s: %s ms" % [walking, how, took[how].map(func(ms: float) -> String: return "%.3f" % ms)])
	print("  busy and off: %.1f car park cars moving on average, at least" % average)
	t.ok(walking >= 300, "300 walking: %d" % walking)
	t.ok(average >= 15.0, "15 or more moving on average while timed: %.1f" % average)
	t.ok(best.busy - best.off <= 1.0, "looking out for people, at most 1.0 ms more: %.3f against %.3f" % [best.busy, best.off])
	t.ok(best.busy - best.bare <= 3.0, "at most 3.0 ms more than with no car park cars: %.3f against %.3f" % [best.busy, best.bare])


func test_a_dusk_with_a_counter_by_the_car_park(t):
	dusk_by_the_counter(t)


# With this luck and these ids, a car leaving waits at the road's edge for a gap the dusk traffic seldom leaves, past
# EDGES_OUT_AFTER (asserted), where before that rule it waited 69 s and the car park stood still behind it for 30 s.
func test_a_dusk_where_a_leaver_waits_for_the_road(t):
	dusk_by_the_counter(t, LEAVER_LUCK, 1072561)


const LEAVER_LUCK := 1
const HUNGRY_UNTIL := 150.0
const END_BY := 480.0


# A busy dusk, with an open counter beside the car park and five players about, for 240 s: the rules hold, and every car
# leaves. With ids given, a run again: the traffic's luck, and the luck hungry drivers' dishes are shuffled with, both
# start from luck.
func dusk_by_the_counter(t, luck := 0, ids := 0) -> void:
	busy_car_park()
	for name in ["Jo", "Kit", "Lee", "Max"]:
		land.arrive(name, Looks.clean({"name": name}))
		land.stand(name, Vector2(42.5, 20.5))
	land.stand(SAM, Vector2(43.5, 20.5))
	pave(Vector2i(40, 10), Vector2i(41, 15))
	var counter := put("counter", Vector2i(42, 12), 0, {"till": Tills.only(["garden_salad"])})
	t.ok(land.traffic._open_counters().has(counter), "the counter's open")
	land.state.hour = 18.5
	land.traffic._until_next = [1.0, 2.5]
	land.traffic._until_hungry = 5.0
	land.take_changes()
	if ids > 0:
		land.traffic._luck.seed = luck
		land.traffic._next_id = ids
	else:
		# From the start of its luck, as a run again starts.
		land.traffic._luck.seed = land.traffic._luck.seed
	seed(land.traffic._luck.seed)
	var again := "luck %d, ids from %d" % [land.traffic._luck.seed, land.traffic._next_id]
	print("  a dusk by the counter: %s" % again)
	var watch := {}
	var visits := {}
	var stops := {}
	var on_road := {}
	var in_space := {}
	var at_edge := {}
	var time := 0.0
	# Nobody serves the counter, so a diner who came just before 240 s waits out all their patience, up to
	# PATIENCE + PATIENCE_SEAT + PATIENCE_BACK for each one ahead, then walks back and leaves. From HUNGRY_UNTIL no one new
	# decides to eat (cars on the road that haven't are put off), so the queue stops growing, and the last diner has had all
	# their patience run out well before END_BY. Traffic goes on to 240 s.
	while time < END_BY:
		if time >= HUNGRY_UNTIL:
			land.traffic._until_hungry = 1e9
			for one in land.traffic.vehicles:
				if not one.has("hungry_for"):
					one.hungry = []
		if time >= 240.0:
			land.traffic._until_next = [1e9, 1e9]
		land.traffic.step(0.05)
		time += 0.05
		invariants(watch)
		for one in land.traffic.vehicles:
			if not one.has("lot"):
				continue
			visits[one.id] = true
			var is_stopped: bool = one.get("stopped_for", "") == "person" and one.speed == 0.0
			if is_stopped and not stops.get(one.id, {}).get("now", false):
				stops.get_or_add(one.id, {}).many = stops.get(one.id, {}).get("many", 0) + 1
			stops.get_or_add(one.id, {}).now = is_stopped
			if one.doing == Traffic.DRIVING and one.speed < 0.1:
				on_road[one.id] = on_road.get(one.id, 0.0) + 0.05
			if one.doing == Traffic.IN_SPACE and one.has("wants_out"):
				in_space[one.id] = in_space.get(one.id, 0.0) + 0.05
			at_edge[one.id] = maxf(at_edge.get(one.id, 0.0), one.get("at_edge", 0.0))
		if time > 240.0 and not land.traffic.vehicles.any(func(one: Dictionary) -> bool: return one.has("lot")):
			break
	var stopped := 0
	for id: int in stops:
		stopped += stops[id].get("many", 0)
	print("  a dusk by the counter: %d visits to the car park, %.2f stops for people a visit, %d toots, %d backstops, the longest wait on the road %.1f s, in a space to leave %.1f s, at the road's edge to leave %.1f s, all gone at %.0f s" % [
		visits.size(), stopped / maxf(visits.size(), 1.0), toots(), land.traffic.pushed_through, on_road.values().max() if not on_road.is_empty() else 0.0,
		in_space.values().max() if not in_space.is_empty() else 0.0, at_edge.values().max() if not at_edge.is_empty() else 0.0, time])
	t.ok(visits.size() >= 5, "cars came: %d (%s)" % [visits.size(), again])
	if ids > 0:
		t.ok(at_edge.values().max() >= Traffic.EDGES_OUT_AFTER, "a leaver waited out EDGES_OUT_AFTER at the road's edge: %.1f s (%s)" % [at_edge.values().max(), again])
	t.ok(not land.traffic.vehicles.any(func(one: Dictionary) -> bool: return one.has("lot")), "every car left (%s)" % again)
	t.eq(land.state.in_spaces, {}, "the spaces are empty (%s)" % again)
	t.eq(watch.get("bad", {}), {}, "the rules held (%s)" % again)

