extends "res://tests/helper.gd"

# How vehicles look as they come in and go out, with news of them every tenth of a second.

const FRAME := 1.0 / 60.0


func test_they_turn_smoothly(t):
	for kind in Traffic.LENGTHS:
		start()
		clear_land()
		land.traffic._until_next = [1e9, 1e9]
		var crate := build(SAM, "crate", Vector2i(24, 3))
		land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
		build(SAM, "sign", Vector2i(20, 1))
		till_selling(["wood"], Vector2i(22, 3))
		var vehicle := land.traffic.add(true, kind, ["wood"])
		var highway := Highway.new()
		var last := {}
		var worst := 0.0
		var most := 0.0
		for frame in 60 * 60:
			land.traffic.step(FRAME)
			if frame % 6 == 0:
				highway.hear(land.traffic.packed())
			highway.step(FRAME, 0.0)
			if not highway._vehicles.has(vehicle.id):
				break
			var turned := wrapf(highway._vehicles[vehicle.id].look.rotation.y - PI, -PI, PI)
			most = maxf(most, absf(turned))
			if last.has("turned"):
				var turning: float = (turned - last.turned) / FRAME
				if last.has("turning"):
					worst = maxf(worst, absf(turning - last.turning))
				last.turning = turning
			last.turned = turned
		highway.free()
		# The delivery truck and the ambulance aren't customers.
		t.eq(land.today.stopped, 0 if kind in Traffic.AT_WORK else 1, "the %s stopped" % kind)
		t.ok(rad_to_deg(worst) < 15.0, "%s: turning never changes by more than %.1f degrees a second in a frame" % [kind, rad_to_deg(worst)])
		t.ok(rad_to_deg(most) > 5.0 and rad_to_deg(most) < 35.0, "%s: %.0f degrees at most" % [kind, rad_to_deg(most)])


# News that comes half a second late doesn't carry it past its spot, so it never has to roll backwards.
func test_late_news_never_makes_one_reverse(t):
	start()
	var highway := Highway.new()
	var one := func(x, speed, doing): return {"vehicles": PackedFloat32Array([1, 0, x, Plot.LAYBY, speed, -1, doing, 20.0, 0.0, 0.0, -1.0, 0.0]), "people": PackedFloat32Array()}
	highway.hear(one.call(21.0, 3.0, Traffic.PULLING_IN))
	var last := 99.0
	var is_backwards := false
	for frame in 60:
		if frame == 30:
			highway.hear(one.call(20.0, 0.0, Traffic.PARKED))
		highway.step(FRAME, 0.0)
		var x: float = highway._vehicles[1].x
		is_backwards = is_backwards or x > last + 0.001
		last = x
	highway.free()
	t.ok(not is_backwards and last >= 19.95, "ends at %.2f" % last)


# The made-up traffic on the loading screen has every field the highway reads, so it shows without a script error.
func test_the_first_look_traffic_is_whole(t):
	var traffic := FirstLook._traffic(Plot.START)
	t.eq(traffic.vehicles.size() % Traffic.VEHICLE_FIELDS, 0, "whole vehicles")
	t.eq(traffic.people.size() % Traffic.SHOPPER_FIELDS, 0, "whole people")
	var highway := Highway.new()
	# It's drawn behind the loading screen.
	highway.is_loading = true
	highway.hear(traffic)
	t.eq(highway._shoppers.size(), traffic.people.size() / Traffic.SHOPPER_FIELDS, "everyone heard")
	highway.free()


# Some cars are a tall 4WD wagon, the same length on the road. Half of them are silver, like the owner's, and the rest
# come in the other cars' colours.
func test_some_cars_are_a_four_wd(t):
	var fours := range(60).filter(func(id): return VehicleLook.is_four_wd({"kind": "car", "id": id, "col": false}))
	t.ok(fours.size() >= 15 and fours.size() <= 25, "about a third: %d" % fours.size())
	t.ok(not VehicleLook.is_four_wd({"kind": "ute", "id": 6, "col": false}), "never a ute")
	var paints := fours.map(func(id): return VehicleLook.four_wd_paint(id))
	t.eq(paints.count(VehicleLook.SILVER), fours.size() / 2, "half are silver")
	var others := {}
	for paint in paints:
		if paint != VehicleLook.SILVER:
			t.ok(paint in VehicleLook.CABS, "the rest in a car colour: %s" % paint)
			others[paint] = true
	t.eq(others.size(), VehicleLook.CABS.size(), "in every colour")
	var look := VehicleLook.new({"kind": "car", "id": fours[0], "col": false})
	t.ok(look.shapes()[0].mesh.get_aabb().end.y > 0.95, "taller than a station wagon")
	look.free()


# The 4WD is drawn after the owner's: tinted windows, a black bull bar with amber and white driving lights, tall red tail
# lights, and chunky all-terrain tyres on dark alloys.
func test_the_four_wd_looks_like_the_owners(t):
	var id: int = range(60).filter(func(id): return VehicleLook.is_four_wd({"kind": "car", "id": id, "col": false}))[0]
	var look := VehicleLook.new({"kind": "car", "id": id, "col": false})
	var colors: PackedColorArray = look.shapes()[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	t.ok(VehicleLook.SILVER in colors, "silver")
	t.ok(VehicleLook.TINT in colors and VehicleLook.WINDSCREEN in colors and not VehicleLook.GLASS in colors, "tinted glass")
	t.ok(VehicleLook.PLASTIC in colors and not VehicleLook.CHROME in colors, "black plastic, no chrome")
	for lamp in [VehicleLook.AMBER, VehicleLook.HEADLIGHT, VehicleLook.TAIL]:
		t.ok(Blocks.lamp(lamp) in colors, "lights up at night: %s" % lamp)
	for wheel in look._turning:
		t.eq(wheel.mesh, VehicleLook.wheel_mesh(0.21, "all_terrain"), "all-terrain tyres")
	var tread: Array = Array(look._turning[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]).map(func(p): return Vector2(p.x, p.y).length())
	t.ok(tread.max() <= 0.21 * 1.01, "the tread reaches the road and no further: %.3f" % tread.max())
	look.free()
	var wagon := VehicleLook.new({"kind": "car", "id": 1, "col": false})
	t.ok(wagon._turning[0].mesh != VehicleLook.wheel_mesh(0.17, "all_terrain"), "a station wagon's are ordinary")
	var wagon_colors: PackedColorArray = wagon.shapes()[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	t.ok(VehicleLook.GLASS in wagon_colors, "and its glass is clear")
	t.ok(not VehicleLook.SILVER in wagon_colors, "and it's never silver")
	wagon.free()


# Wheels turn as it rolls along, the other way when it backs up, and still while it's stopped.
func test_wheels_turn_as_it_goes(t):
	var look := VehicleLook.new({"kind": "car", "id": 1, "col": false})
	var wheel: MeshInstance3D = look._turning[0]
	look._roll()
	var was := wheel.rotation.z
	look.position.x += 1.0
	look._roll()
	var turned := wheel.rotation.z
	t.ok(turned < was - 1.0, "forwards turns it: %.2f" % (turned - was))
	t.ok(not is_equal_approx(look._turning[0].rotation.z, look._turning[1].rotation.z), "each wheel at its own angle")
	look._roll()
	t.eq(wheel.rotation.z, turned, "stopped, it stays")
	look.position.x -= 0.5
	look._roll()
	t.ok(wheel.rotation.z > turned, "backing up turns it back")
	t.eq(look._turning.size(), 2, "both axles")
	look.free()


# Hubs aren't all alike.
func test_hubs_differ(t):
	var hubs := {}
	# Only station wagons: a 4WD always has the same.
	for id in [0, 1, 2, 3, 4, 5, 12, 13, 14, 15, 16, 17]:
		var look := VehicleLook.new({"kind": "car", "id": id, "col": false})
		hubs[look._turning[0].mesh] = true
		look.free()
	t.ok(hubs.size() >= VehicleLook.HUBS.size(), "every kind of hub turns up: %d" % hubs.size())


# Car parks, with test_car_park_cars' layout: news of a car as it turns in, parks and leaves, on every PC.

const CAR_PARK_CARS := preload("res://tests/test_car_park_cars.gd")
const CAR_PARK_ROUTE := preload("res://tests/test_car_park_route.gd")
const IN_CAR_PARK := [Traffic.TURNING_IN, Traffic.IN_SPACE, Traffic.BACKING_OUT]
# How often there's news of the road in these tests, and how long after the car park something drawn a moment late has
# caught up with the road.
const NEWS_EVERY := 6 * FRAME
const CATCHES_UP := 0.5


# The roomy car park with wood for sale by it. Gives test_car_park_cars' helpers, on this land.
func car_park_open() -> RefCounted:
	var lot := CAR_PARK_CARS.new()
	lot.car_park_open()
	land = lot.land
	return lot


# The drawn middle of a vehicle on the ground, and the way its nose points.
func drawn(highway: Highway, id: int) -> Dictionary:
	var look: Node3D = highway._vehicles[id].look
	return {"at": Vector2(look.position.x, look.position.z), "facing": -look.rotation.y}


# The host's place for the car at this time, between the frames it was at.
func host_at(past: Array, time: float) -> Dictionary:
	for i in range(past.size() - 1, -1, -1):
		if past[i].time <= time:
			if i + 1 >= past.size():
				return past[i]
			var share: float = (time - past[i].time) / (past[i + 1].time - past[i].time)
			return {"time": time, "at": (past[i].at as Vector2).lerp(past[i + 1].at, share), "doing": past[i].doing}
	return past[0]


func test_a_car_park_car_is_drawn_where_the_host_has_it(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	var highway := Highway.new()
	var shown := {}
	var past := []
	var time := 0.0
	var seen := {}
	var worst_behind := 0.0
	var worst_now := 0.0
	var worst_between := 0.0
	var most_step := 0.0
	var most_turn := 0.0
	var lost := 0
	var last := {}
	# How late it's drawn on the road at the least and most, when the host has it back on the road, and how long after that
	# it's drawn where the host has it.
	var lates := Vector2(INF, -INF)
	var rejoined := -1.0
	var caught_up := -1.0
	for frame in 60 * 150:
		land.traffic.step(FRAME)
		time += FRAME
		if land.state.in_spaces != shown:
			shown = land.state.in_spaces.duplicate(true)
			highway.show_parked(land.state.in_spaces, land.state.builds)
		if frame % roundi(NEWS_EVERY / FRAME) == 0:
			highway.hear(land.traffic.packed())
		highway.step(FRAME, 0.0)
		if not land.traffic.vehicles.any(func(one: Dictionary) -> bool: return one.id == car.id):
			break
		past.append({"time": time, "at": Vector2(car.x, car.y), "doing": car.doing})
		if rejoined < 0.0 and car.doing == Traffic.DRIVING and seen.has(Traffic.BACKING_OUT):
			rejoined = time
		seen[car.doing] = true
		if not highway._vehicles.has(car.id):
			if not last.is_empty():
				lost += 1
			continue
		var now := drawn(highway, car.id)
		# What's drawn is the car park a moment late, and the road where the host has it now, or as late as the car park for
		# a car on its way in, or catching up after. Back on the road, for a moment it's anywhere between.
		var then := host_at(past, time - SmoothWalk.BEHIND_SECONDS)
		if then.doing in IN_CAR_PARK:
			worst_behind = maxf(worst_behind, now.at.distance_to(then.at))
		elif past.any(func(one: Dictionary) -> bool: return one.time > time - CATCHES_UP and one.doing in IN_CAR_PARK):
			var nearest := 99.0
			for one: Dictionary in past.slice(-int((SmoothWalk.BEHIND_SECONDS + NEWS_EVERY) / FRAME) - 2):
				nearest = minf(nearest, now.at.distance_to(one.at))
			worst_between = maxf(worst_between, nearest)
		else:
			# A car on its way to a space, or back from one, is drawn as late as the car park is, or catching up.
			var late: float = highway._vehicles[car.id].get("late", 0.0)
			lates.x = minf(lates.x, late)
			lates.y = maxf(lates.y, late)
			worst_now = maxf(worst_now, now.at.distance_to(host_at(past, time - late).at))
			if rejoined >= 0.0 and caught_up < 0.0 and late == 0.0:
				caught_up = time - rejoined
		if not last.is_empty():
			most_step = maxf(most_step, now.at.distance_to(last.at))
			most_turn = maxf(most_turn, absf(angle_difference(last.facing, now.facing)))
		last = now
	highway.free()
	print("  drawn %.2f tiles at most from the host's car %.2f s before in the car park, %.2f between, %.2f on the road; at most %.2f tiles and %.3f rad a frame" % [worst_behind, SmoothWalk.BEHIND_SECONDS, worst_between, worst_now, most_step, most_turn])
	t.ok(seen.has(Traffic.TURNING_IN) and seen.has(Traffic.IN_SPACE) and seen.has(Traffic.BACKING_OUT), "it went in, parked and backed out: %s" % [seen.keys()])
	t.ok(not land.traffic.vehicles.any(func(one: Dictionary) -> bool: return one.id == car.id), "and drove off")
	t.eq(lost, 0, "it never vanished")
	t.ok(worst_behind <= 0.6, "in the car park, %.2f tiles at most from where the host had it %.2f s before" % [worst_behind, SmoothWalk.BEHIND_SECONDS])
	t.ok(worst_between <= 0.6, "going between them, %.2f tiles at most from where the host was since then" % worst_between)
	t.ok(worst_now <= 0.6, "on the road, %.2f tiles at most from where the host has it, or had it as late as it's drawn" % worst_now)
	t.ok(lates.x >= 0.0 and lates.y <= 2.0 * Highway.LATE, "drawn %.3f to %.3f s late on the road" % [lates.x, lates.y])
	var catches_up_in := 2.0 * Highway.LATE / Highway.LATE_CHANGES
	t.ok(caught_up >= 0.0 and caught_up <= catches_up_in, "drawn where the host has it %.2f s after it's back on the road, within %.2f" % [caught_up, catches_up_in])
	t.ok(most_step <= 0.35, "never moves more than %.2f tiles in a frame" % most_step)
	t.ok(most_turn <= 0.2, "nor turns more than %.3f rad" % most_turn)


# The busy car park with wood for sale by it, as test_car_park_cars has it. Gives test_car_park_cars' helpers, on this land.
func busy_open(is_two_ways := false) -> RefCounted:
	var lot := CAR_PARK_CARS.new()
	lot.busy_car_park(is_two_ways)
	land = lot.land
	return lot


# Many customers, one more every few seconds, drawn from the host's news. Every car in the car park is drawn where the
# host had it a moment before, and no frame moves any of them far. Gives what it saw.
func watch_many(many: int, every: float, seconds: float) -> Dictionary:
	var highway := Highway.new()
	var out := {"worst": 0.0, "step": 0.0, "most_moving": 0, "checked": 0, "lost": 0, "seen": {}}
	var cars := []
	var pasts := {}
	var lasts := {}
	var shown := {"never": true}
	var next := 0.0
	var time := 0.0
	for frame in int(seconds / FRAME):
		if cars.size() < many and time >= next - 0.001:
			cars.append(land.traffic.add(true, "car", ["wood"]))
			next += every
		land.traffic.step(FRAME)
		time += FRAME
		if land.state.in_spaces != shown:
			shown = land.state.in_spaces.duplicate(true)
			highway.show_parked(land.state.in_spaces, land.state.builds)
		if frame % roundi(NEWS_EVERY / FRAME) == 0:
			highway.hear(land.traffic.packed())
		highway.step(FRAME, 0.0)
		var moving := 0
		for car: Dictionary in cars:
			if not land.traffic.vehicles.has(car):
				continue
			if car.doing in [Traffic.TURNING_IN, Traffic.BACKING_OUT]:
				moving += 1
			var past: Array = pasts.get_or_add(car.id, [])
			past.append({"time": time, "at": Vector2(car.x, car.y), "doing": car.doing})
			if not highway._vehicles.has(car.id):
				if lasts.has(car.id):
					out.lost += 1
				continue
			var now := drawn(highway, car.id)
			if lasts.has(car.id):
				var jump: float = now.at.distance_to(lasts[car.id])
				if jump > out.step:
					out.step = jump
					out.where_step = "car %d doing %d at %s at %.2f s" % [car.id, car.doing, now.at, time]
			lasts[car.id] = now.at
			var then := host_at(past, time - SmoothWalk.BEHIND_SECONDS)
			if car.doing in IN_CAR_PARK and then.doing in IN_CAR_PARK:
				out.checked += 1
				out.seen[car.doing] = true
				var off: float = now.at.distance_to(then.at)
				if off > out.worst:
					out.worst = off
					out.where_worst = "car %d doing %d at %s at %.2f s" % [car.id, car.doing, now.at, time]
		out.most_moving = maxi(out.most_moving, moving)
	out.parked = land.state.in_spaces.size()
	out.cars = cars
	highway.free()
	return out


func test_many_moving_cars_are_drawn_where_the_host_has_them(t):
	busy_open()
	var saw := watch_many(8, 2.0, 60.0)
	print("  %d cars moving at once: drawn %.2f tiles at most from the host's car %.2f s before, at most %.2f tiles a frame" % [saw.most_moving, saw.worst, SmoothWalk.BEHIND_SECONDS, saw.step])
	t.ok(saw.most_moving >= 2, "several moved in the car park at once: %d" % saw.most_moving)
	t.ok(saw.seen.has(Traffic.TURNING_IN) and saw.seen.has(Traffic.IN_SPACE) and saw.seen.has(Traffic.BACKING_OUT), "turning in, parked and backing out: %s" % [saw.seen.keys()])
	t.eq(saw.lost, 0, "none vanished")
	t.ok(saw.worst <= 0.6, "at most %.2f tiles from where the host had it: %s" % [saw.worst, saw.get("where_worst", "")])
	t.ok(saw.step <= 0.35, "no frame moves one more than %.2f tiles: %s" % [saw.step, saw.get("where_step", "")])


# A car held at its turn by someone else's claim stops where it is drawn, and turns in when the claim's gone, never
# jumping.
func test_a_car_waiting_at_its_turn_is_drawn_without_a_jump(t):
	var lot := busy_open()
	var car: Dictionary = lot.quiet_car()
	land.traffic._book(car, lot.space_at(Vector2i(28, 6)))
	car.x = car.spot + 30.0
	var moves: PackedInt32Array = car.moves
	var cell: Vector2i = car.cells[moves[1]][-1]
	land.traffic.claims()[cell] = {999: 1}
	land.traffic._bump()
	var highway := Highway.new()
	var shown := {"never": true}
	var last := Vector2.INF
	var most_step := 0.0
	var held := 0.0
	var turned := false
	for frame in 60 * 25:
		land.traffic.step(FRAME)
		if car.get("stopped_for", "") == "claim" and car.speed < 0.01:
			held += FRAME
			if held >= 3.0 and land.traffic.claims().has(cell):
				land.traffic.claims().erase(cell)
				land.traffic._bump()
		if land.state.in_spaces != shown:
			shown = land.state.in_spaces.duplicate(true)
			highway.show_parked(land.state.in_spaces, land.state.builds)
		if frame % roundi(NEWS_EVERY / FRAME) == 0:
			highway.hear(land.traffic.packed())
		highway.step(FRAME, 0.0)
		turned = turned or car.doing == Traffic.TURNING_IN
		if highway._vehicles.has(car.id):
			var now: Vector2 = drawn(highway, car.id).at
			if last != Vector2.INF:
				most_step = maxf(most_step, now.distance_to(last))
			last = now
		if car.doing == Traffic.IN_SPACE:
			break
	highway.free()
	print("  held %.2f s at its turn, at most %.3f tiles a frame" % [held, most_step])
	t.ok(held >= 3.0, "it waited at its turn: %.2f s" % held)
	t.ok(turned, "then it turned in")
	t.ok(most_step <= 0.35, "never moves more than %.3f tiles in a frame" % most_step)


# Thirty cars moving in the biggest car park, and the rest parked, with the road and a shopper to each car, still fit in
# one message with nobody left out.
func test_many_moving_and_the_biggest_full_fit_the_message(t):
	var lot := CAR_PARK_CARS.new()
	lot.biggest_full()
	land = lot.land
	var moved := 0
	for one: Dictionary in land.traffic.vehicles:
		if moved < 30 and one.kind == "car":
			var bay: int = one.bay
			land.state.in_spaces.erase(bay)
			one.merge({"doing": Traffic.TURNING_IN, "speed": Traffic.IN_CAR_PARK, "way": -1.0, "spot": 20.0}, true)
			moved += 1
	for one: Dictionary in land.traffic.shoppers:
		one.merge({"way": [], "wait": 0.0}, true)
	var traffic := land.traffic.packed()
	var size := Messages.pack("traffic", traffic).size()
	print("  30 moving among %d parked, 60 on the road and a shopper to each car: %d bytes of traffic news (at most %d)" % [land.state.in_spaces.size(), size, Messages.KINDS.traffic.most_bytes])
	t.eq(moved, 30, "thirty moving")
	t.eq(traffic.vehicles.size(), (60 + 30) * Traffic.VEHICLE_FIELDS, "with the road's cars: only those not parked are sent")
	t.ok(size <= Messages.KINDS.traffic.most_bytes, "fits in %d bytes: %d" % [Messages.KINDS.traffic.most_bytes, size])
	t.eq(Session.fitted_traffic(traffic), traffic, "without trimming")


# Turning off the road and back onto it, the drawn car keeps about the host's speed of a moment before: it doesn't stop
# for a moment as it turns in, nor spurt to catch up as it rejoins the road.
func test_a_car_park_car_never_stalls_or_spurts(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	var highway := Highway.new()
	check_speeds(t, watch_speeds(car, highway), [Traffic.DRIVING, Traffic.TURNING_IN, Traffic.BACKING_OUT])
	highway.free()


# Booked only a few tiles before its turn, as when a car park opens just as a car reaches it, it falls behind
# faster: it's drawn slower on the road, but never at less than half speed, and it doesn't stop as it turns in.
func test_a_car_booked_close_to_its_turn_never_stalls(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	var highway := Highway.new()
	var books_late := func(news: Dictionary) -> void:
		var vehicles: PackedFloat32Array = news.vehicles
		for from in range(0, vehicles.size(), Traffic.VEHICLE_FIELDS):
			if int(vehicles[from]) == car.id and int(vehicles[from + 6]) == Traffic.DRIVING and vehicles[from + 2] - vehicles[from + 7] > 2.5:
				vehicles[from + 8] = 0.0
		news.vehicles = vehicles
	var watched := watch_speeds(car, highway, books_late)
	check_speeds(t, watched, [Traffic.DRIVING, Traffic.TURNING_IN, Traffic.BACKING_OUT], 1.0 - Highway.LATE_CHANGES_AT_MOST)
	t.ok(watched.late_at_turn >= Highway.LATE - 0.01, "as late as the car park when it turned in: %.3f s" % watched.late_at_turn)
	highway.free()


# Someone who first hears of a car just before it turns in, such as someone who's just joined, sees it turn in smoothly.
func test_a_car_first_seen_just_before_its_turn_never_stalls(t):
	car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	var highway := Highway.new()
	var close := {}
	var unheard := func(news: Dictionary) -> void:
		if car.has("lot") and car.x - car.spot <= 1.5:
			close.yes = true
		if not close.has("yes"):
			news.vehicles = PackedFloat32Array()
	var watched := watch_speeds(car, highway, unheard)
	check_speeds(t, watched, [Traffic.TURNING_IN, Traffic.BACKING_OUT])
	t.ok(watched.first_heard >= 0.0 and watched.first_heard < 1.0, "first heard %.2f s before it turned in" % watched.first_heard)
	highway.free()


# Seen first parked, as by someone who's just joined, a car backs out and rejoins the road without a spurt.
func test_a_car_first_seen_parked_never_spurts_as_it_rejoins(t):
	var lot := car_park_open()
	var car: Dictionary = lot.parked_in_space()
	var highway := Highway.new()
	highway.show_parked(land.state.in_spaces, land.state.builds)
	for frame in 30:
		highway.step(FRAME, 0.0)
	lot.back_now(car)
	check_speeds(t, watch_speeds(car, highway), [Traffic.DRIVING, Traffic.BACKING_OUT])
	highway.free()


# Runs the host and draws the car from its news until it's gone, comparing how fast it's drawn with the host's speed as
# it was when what's drawn happened. changes(news) alters the news first, as it might have been for some other host.
func watch_speeds(car: Dictionary, highway: Highway, changes := func(_news: Dictionary) -> void: pass) -> Dictionary:
	var out := {"slowest": INF, "fastest": 0.0, "where": {}, "checked": {}, "late_at_turn": -1.0, "first_heard": -1.0}
	# Never what the land has, so the land's shown at the first frame.
	var shown := {"never": true}
	var speeds := []
	var last := Vector2.INF
	var time := 0.0
	var turned := -1.0
	var heard := -1.0
	# The host's speed as it was when what's drawn now happened, give or take a few frames.
	var back := roundi((SmoothWalk.BEHIND_SECONDS + SmoothWalk.SETTLE_SECONDS) / FRAME)
	for frame in 60 * 150:
		land.traffic.step(FRAME)
		time += FRAME
		if turned < 0.0 and car.doing == Traffic.TURNING_IN:
			turned = time
		if land.state.in_spaces != shown:
			shown = land.state.in_spaces.duplicate(true)
			highway.show_parked(land.state.in_spaces, land.state.builds)
		if frame % roundi(NEWS_EVERY / FRAME) == 0:
			var news := land.traffic.packed()
			changes.call(news)
			highway.hear(news)
		if heard < 0.0 and highway._vehicles.has(car.id):
			heard = time
		var record: Dictionary = highway._vehicles.get(car.id, {})
		if out.late_at_turn < 0.0 and record.has("walk"):
			out.late_at_turn = record.get("late", 0.0)
		highway.step(FRAME, 0.0)
		if not land.traffic.vehicles.any(func(one: Dictionary) -> bool: return one.id == car.id):
			break
		speeds.append(absf(car.speed))
		if not highway._vehicles.has(car.id):
			last = Vector2.INF
			continue
		var at: Vector2 = drawn(highway, car.id).at
		var drawn_speed := at.distance_to(last) / FRAME if last != Vector2.INF else -1.0
		last = at
		if drawn_speed < 0.0 or speeds.size() <= back + 6:
			continue
		var was: Array = speeds.slice(-back - 6, -back + 6)
		var low: float = was.min()
		var high: float = was.max()
		# Only while it's going somewhere: not as it stops in its space or changes from backwards to forwards.
		if low < 2.0:
			continue
		out.checked[car.doing] = true
		if drawn_speed / low < out.slowest:
			out.slowest = drawn_speed / low
			out.where.slowest = "%.2f tiles/s against %.2f, doing %d at %s" % [drawn_speed, low, car.doing, Vector2(car.x, car.y)]
		if drawn_speed / high > out.fastest:
			out.fastest = drawn_speed / high
			out.where.fastest = "%.2f tiles/s against %.2f, doing %d at %s" % [drawn_speed, high, car.doing, Vector2(car.x, car.y)]
	if turned >= 0.0 and heard >= 0.0:
		out.first_heard = turned - heard
	return out


func check_speeds(t, watched: Dictionary, doings: Array, slowest_ok := 0.6) -> void:
	print("  drawn at %.2f to %.2f of the host's speed" % [watched.slowest, watched.fastest])
	t.ok(doings.all(func(doing: int) -> bool: return watched.checked.has(doing)), "watched it %s: %s" % [doings, watched.checked.keys()])
	t.ok(watched.slowest >= slowest_ok, "never much slower than the host had it: %.2f of it at the slowest, %s" % [watched.slowest, watched.where.get("slowest", "")])
	t.ok(watched.fastest <= 1.4, "never much faster: %.2f of it at the fastest, %s" % [watched.fastest, watched.where.get("fastest", "")])


# At night a car parked in a space, with nobody in it, has its lights off. They come on as it backs out.
func test_a_parked_car_has_its_lights_off(t):
	var lot := car_park_open()
	var car: Dictionary = lot.parked_in_space()
	var highway := Highway.new()
	highway.show_parked(land.state.in_spaces, land.state.builds)
	highway.step(FRAME, 1.0)
	var look: VehicleLook = highway._vehicles[car.id].look
	t.ok(not look._light.visible and not look._beam.visible, "parked, its lights are off")
	lot.back_now(car)
	t.ok(lot.until(car, Traffic.BACKING_OUT, 1.0), "backing out")
	highway.show_parked(land.state.in_spaces, land.state.builds)
	highway.hear(land.traffic.packed())
	highway.step(FRAME, 1.0)
	t.ok(look._light.visible and look._beam.visible, "backing out, they're on")
	highway.step(FRAME, 0.0)
	t.ok(not look._light.visible, "and off by day")
	highway.free()


# Let go by the land with no news of it yet, as every parked car is at the end of the night, a car keeps its lights off.
func test_a_released_car_keeps_its_lights_off(t):
	var lot := car_park_open()
	var car: Dictionary = lot.parked_in_space()
	var highway := Highway.new()
	highway.show_parked(land.state.in_spaces, land.state.builds)
	highway.show_parked({}, land.state.builds)
	t.eq(highway._vehicles[car.id].doing, Traffic.BACKING_OUT, "let go")
	highway.step(FRAME, 1.0)
	var look: VehicleLook = highway._vehicles[car.id].look
	t.ok(not look._light.visible and not look._beam.visible, "its lights are off")
	highway.free()


func test_a_late_snapshot_doesnt_undo_parking(t):
	var lot := car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(lot.until(car, Traffic.TURNING_IN), "turning in")
	lot.drive(0.5)
	var old := land.traffic.packed()
	t.eq([int(old.vehicles[0]), int(old.vehicles[6])], [car.id, Traffic.TURNING_IN], "news of it turning in")
	t.ok(lot.until(car, Traffic.IN_SPACE), "parked")
	var highway := Highway.new()
	highway.hear(old)
	highway.show_parked(land.state.in_spaces, land.state.builds)
	var parked := Plot.middle_of(land.state.builds[car.lot])
	highway.hear(old)
	for frame in 30:
		highway.step(FRAME, 0.0)
	t.eq(highway._vehicles[car.id].doing, Traffic.IN_SPACE, "still parked")
	t.ok(drawn(highway, car.id).at.distance_to(parked) < 0.01, "where it's parked: %s, the space's middle %s" % [drawn(highway, car.id).at, parked])
	t.eq(highway.bays_in_use(), {car.lot: true}, "in its space")
	highway.free()


# Seen first on its way to a space, a car's drawn a little late, but once it's parked it's forgotten, so it backs out as
# late as anything in a car park.
func test_a_parked_car_forgets_it_came_late(t):
	var lot := car_park_open()
	var car := land.traffic.add(true, "car", ["wood"])
	for i in 400:
		if car.has("lot"):
			break
		land.traffic.step(0.05)
	var highway := Highway.new()
	highway.hear(land.traffic.packed())
	t.ok(highway._vehicles[car.id].has("late"), "drawn late on its way")
	t.ok(lot.until(car, Traffic.IN_SPACE), "parked")
	highway.show_parked(land.state.in_spaces, land.state.builds)
	t.ok(not highway._vehicles[car.id].has("late"), "and not once it's parked")
	highway.free()


func test_a_dropped_snapshot_doesnt_lose_a_car(t):
	var lot := car_park_open()
	var car: Dictionary = lot.parked_in_space()
	var highway := Highway.new()
	highway.show_parked(land.state.in_spaces, land.state.builds)
	var look: Node3D = highway._vehicles[car.id].look
	lot.back_now(car)
	t.ok(lot.until(car, Traffic.BACKING_OUT, 1.0), "backing out")
	highway.show_parked(land.state.in_spaces, land.state.builds)
	highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array()})
	for frame in 60:
		highway.step(FRAME, 0.0)
	t.ok(highway._vehicles.has(car.id) and is_instance_valid(look) and not look.is_queued_for_deletion(), "a second without news, it's still there")
	for frame in 150:
		highway.step(FRAME, 0.0)
	t.ok(not highway._vehicles.has(car.id), "but not three seconds after")
	highway.free()


func test_parked_cars_arent_in_the_traffic_message(t):
	var lot := car_park_open()
	var car: Dictionary = lot.parked_in_space()
	t.eq(car.doing, Traffic.IN_SPACE, "parked")
	land.traffic.add(false, "semi")
	var moving := land.traffic.vehicles.filter(func(one: Dictionary) -> bool: return one.doing != Traffic.IN_SPACE).size()
	t.ok(moving >= 1, "and something on the road")
	var news: PackedFloat32Array = land.traffic.packed().vehicles
	t.eq(news.size(), Traffic.VEHICLE_FIELDS * moving, "twelve numbers for each car not in a space")
	t.eq(Traffic.VEHICLE_FIELDS, 12, "")
	for from in range(0, news.size(), Traffic.VEHICLE_FIELDS):
		t.ok(int(news[from]) != car.id, "not the parked one")


func test_a_reversing_car_is_sent_backwards(t):
	var lot := car_park_open()
	var car: Dictionary = lot.parked_in_space()
	lot.back_now(car)
	t.ok(lot.until(car, Traffic.BACKING_OUT, 1.0), "backing out")
	lot.drive(0.5)
	t.ok(car.at < car.along[car.backs] and car.speed > 0.0, "reversing, at %.2f before %.2f" % [car.at, car.along[car.backs]])
	var news: PackedFloat32Array = land.traffic.packed().vehicles
	var fields := news.slice(0, Traffic.VEHICLE_FIELDS)
	t.eq(int(fields[0]), car.id, "")
	t.ok(fields[4] < 0.0 and is_equal_approx(fields[4], -car.speed), "sent as backwards: %.2f" % fields[4])
	t.ok(absf(angle_difference(fields[9], car.facing)) < 0.001, "with the way its nose points")
	var highway := Highway.new()
	highway.hear(land.traffic.packed())
	t.ok(highway._vehicles[car.id].speed < 0.0, "heard as backwards")
	highway.free()
	while car.doing == Traffic.BACKING_OUT and car.at <= car.along[car.backs] + 0.5:
		land.traffic.step(0.05)
	if car.doing == Traffic.BACKING_OUT and car.speed > 0.0:
		t.ok(land.traffic.packed().vehicles[4] > 0.0, "forwards again after it changes")


# The way a parked car's drawn facing matches where its way in ends, so it never flips as it stops.
func test_a_parked_car_faces_the_way_it_drove_in(t):
	var layouts := CAR_PARK_ROUTE.new()
	for name in ["roomy", "sideways"]:
		layouts.call(name)
		var lanes: LaneMap = layouts.map()
		var wrong := []
		var count := 0
		for id: int in layouts.land.state.builds:
			var build: Dictionary = layouts.land.state.builds[id]
			if build.what != Parking.SPACE or not CarParkRoute.is_routable(lanes, Vector2i(build.cell)):
				continue
			count += 1
			var way_in := CarParkRoute.way_in(lanes, Vector2i(build.cell))
			var facing := Vector2(-Plot.side_way("front", build.turn)).angle()
			var ends: Vector2 = way_in.points[-1]
			if absf(angle_difference(way_in.facings[-1], facing)) > 0.01 or ends.distance_to(Plot.middle_of(build)) > 0.01:
				wrong.append(build.cell)
		t.ok(count > 10, "%s: %d spaces" % [name, count])
		t.eq(wrong, [], "%s: every way in ends where and as it's drawn parked" % name)


func test_the_day_end_takes_parked_cars_away(t):
	var lot := car_park_open()
	var car: Dictionary = lot.parked_in_space()
	var highway := Highway.new()
	highway.show_parked(land.state.in_spaces, land.state.builds)
	t.eq(highway._vehicles[car.id].doing, Traffic.IN_SPACE, "drawn parked")
	land.end_day()
	highway.show_parked(land.state.in_spaces, land.state.builds)
	highway.hear(land.traffic.packed())
	for frame in 60 * 4:
		highway.step(FRAME, 0.0)
	t.eq(highway._vehicles.size(), 0, "gone by morning")
	highway.free()


func test_in_the_way_marks_car_park_cars(t):
	start()
	var highway := Highway.new()
	Engine.get_main_loop().root.add_child(highway)
	await Engine.get_main_loop().process_frame
	var news := PackedFloat32Array()
	# [id, kind, x, y, speed, way, doing, spot, bay, facing, eases.x, eases.y]
	news.append_array([1, 0, 30.0, 8.0, 1.0, -1, Traffic.TURNING_IN, 30.0, 5, 1.0, -1.0, 0.0])
	news.append_array([2, 0, 32.0, 8.0, -1.2, -1, Traffic.BACKING_OUT, 32.0, 6, 1.0, -1.0, 0.0])
	news.append_array([3, 0, 34.0, 8.0, 0.0, -1, Traffic.BACKING_OUT, 34.0, 7, 1.0, -1.0, 0.0])
	news.append_array([4, 0, 36.0, 8.0, 0.0, -1, Traffic.BACKING_OUT, 36.0, 8, 1.0, -1.0, 0.0])
	news.append_array([5, 0, 20.0, Plot.LAYBY, 2.0, -1, Traffic.PULLING_IN, 20.0, 0, 0.0, -1.0, 0.0])
	highway.hear({"vehicles": news, "people": PackedFloat32Array()})
	# 3 is released and not driving yet; 4 is parked in its space.
	highway._vehicles[3].erase("walk")
	highway._vehicles[3].speed = 0.0
	highway._vehicles[4].merge({"doing": Traffic.IN_SPACE, "speed": 0.0}, true)
	var by_id := {}
	for one in highway.in_the_way():
		by_id[one.id] = one
	highway.free()
	t.ok(by_id[1].get("off_road", false) and not by_id[1].get("backwards", false), "turning in: off the road, forwards")
	t.ok(by_id[2].get("off_road", false) and by_id[2].get("backwards", false), "reversing: off the road, backwards")
	t.ok(by_id[3].get("off_road", false) and not by_id[3].get("backwards", false), "released, not moving: off the road, not backwards")
	t.ok(by_id[4].get("off_road", false) and not by_id[4].get("backwards", false), "parked: off the road, not backwards")
	t.ok(not by_id[5].has("off_road") and not by_id[5].has("backwards"), "a road car has neither")


# A crate of wood and a sign for it, with a semi on its way in for some. Gives the semi.
func _semi_for_wood() -> Dictionary:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	var crate := build(SAM, "crate", Vector2i(24, 3))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	build(SAM, "sign", Vector2i(20, 1))
	till_selling(["wood"], Vector2i(22, 3))
	return land.traffic.add(true, "semi", ["wood"])


# Truckers stretch as they get out, and everyone watching sees it.
func test_stretch_is_the_same_on_every_pc(t):
	var semi := _semi_for_wood()
	var was := Session.state
	Session.state = land.state
	var mine := Highway.new()
	var yours := Highway.new()
	var out_for := -1.0
	var seen := [false, false]
	for frame in 60 * 90:
		land.traffic.step(FRAME)
		if frame % 6 == 0:
			mine.hear(land.traffic.packed())
			yours.hear(land.traffic.packed())
		mine.step(FRAME, 0.0)
		yours.step(FRAME, 0.0)
		if not land.traffic.shoppers.is_empty():
			out_for = maxf(out_for, 0.0) + FRAME
		if out_for > 1.0 or not mine._shoppers.has(semi.id):
			if out_for > 1.0:
				break
			continue
		for i in 2:
			seen[i] = seen[i] or [mine, yours][i]._shoppers[semi.id].person.manner.idle == Moving.stretch_pose(semi.id)
	Session.state = was
	mine.free()
	yours.free()
	t.eq(seen, [true, true], "both saw the stretch")


# A friend who joins as the trucker walks off doesn't see them stretch where they are.
func test_a_joiner_sees_no_late_stretch(t):
	var semi := _semi_for_wood()
	var was := Session.state
	Session.state = land.state
	for i in 60 * 90:
		land.traffic.step(FRAME)
		var shopper := land.traffic.shopper(semi.id)
		if not shopper.is_empty() and shopper.at.distance_to(Traffic._door_of(semi)) > 1.0:
			break
	var joiner := Highway.new()
	var stretched := false
	for frame in 60 * 4:
		land.traffic.step(FRAME)
		if frame % 6 == 0:
			joiner.hear(land.traffic.packed())
		joiner.step(FRAME, 0.0)
		if joiner._shoppers.has(semi.id):
			var manner: Manner = joiner._shoppers[semi.id].person.manner
			stretched = stretched or manner.idle in ["stretch", "stretch_back"] or manner._next in ["stretch", "stretch_back"]
	Session.state = was
	joiner.free()
	t.ok(not stretched, "no stretch halfway along")


# Staff come to work, not off a long drive.
func test_staff_never_stretch(t):
	start()
	var id := 1
	while not Moving.stretches(id, Kinds.of(id, "car")):
		id += 1
	var was := Session.state
	Session.state = land.state
	land.state.staff = {"Kim": {"look": id, "job": "counter"}}
	var highway := Highway.new()
	PersonLook.body(highway.look_of(id))
	var door := Traffic._door_of({"spot": 20.0, "kind": "car"})
	highway.hear({"vehicles": PackedFloat32Array([id, 0, 20.0, Plot.LAYBY, 0.0, -1, Traffic.PARKED, 20.0, 0.0, 0.0, -1.0, 0.0]), "people": PackedFloat32Array([id, door.x, door.y, 0.0, -1, -1.0])})
	var manner: Manner = highway._shoppers[id].person.manner
	t.eq(manner._next, "", "no stretch")
	Session.state = was
	highway.free()


# Someone the camera can't see isn't posed, but still goes where the news says, and walks on from there when seen again.
func test_people_out_of_sight_are_not_posed(t):
	start()
	var highway := Highway.new()
	highway.sees = func(at: Vector2, _reach := 0.0) -> bool: return at.x < 25.0 or at.x > 30.0
	PersonLook.body(highway.look_of(5))
	var x := 20.0
	var posed_hidden := 0
	var last_steps := 0
	var jump := 0
	for frame in 60 * 6:
		x += 2.1 * FRAME
		if frame % 6 == 0:
			highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([5, x, 4.5, 0.0, -1, -1.0])})
		var person: Person = highway._shoppers[5].person
		var posed := person.posed
		highway.step(FRAME, 0.0)
		if not person.visible:
			posed_hidden += person.posed - posed
			t.ok(absf(person.position.x - highway._shoppers[5].walk.step(highway._time, 0.0).position.x) < 0.01, "follows the news")
		jump = maxi(jump, person.steps() - last_steps)
		last_steps = person.steps()
	highway.free()
	t.eq(posed_hidden, 0, "not posed out of sight")
	t.ok(jump <= 1, "no jump in steps: %d" % jump)
	t.ok(last_steps > 10, "walked on: %d" % last_steps)


func test_face_name_is_worked_out_once(t):
	start()
	var highway := Highway.new()
	var before := FarFace.keys_made
	var x := 20.0
	for frame in 60:
		x += 2.1 * FRAME
		if frame % 6 == 0:
			highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([6, x, 4.5, 0.0, -1, -1.0])})
		highway.step(FRAME, 0.0)
	highway.free()
	t.eq(FarFace.keys_made - before, 1, "once, as they came")


# Far from where we are, strangers are posed every other frame, and walk on just the same.
func test_far_people_are_posed_every_other_frame(t):
	start()
	var highway := Highway.new()
	highway.near = Vector2(0.0, 4.5)
	var posed := []
	var steps := []
	for x in [5.0, 30.0]:
		var id := 40 + int(x)
		# Their shapes are made, so they're dressed the frame they're heard.
		PersonLook.body(highway.look_of(id))
		for frame in 120:
			x += 2.1 * FRAME
			if frame % 6 == 0:
				highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([id, x, 4.5, 0.0, -1, -1.0])})
			highway.step(FRAME, 0.0)
		posed.append(highway._shoppers[id].person.posed)
		steps.append(highway._shoppers[id].person.steps())
	highway.free()
	t.eq(posed[0], 120, "near, every frame")
	t.ok(posed[1] >= 58 and posed[1] <= 62, "far, every other: %d" % posed[1])
	t.ok(absi(steps[0] - steps[1]) <= 1, "the same steps: %s" % [steps])


# One new person a frame: a rush of strangers never makes a frame stutter.

func _news(people: Array) -> Dictionary:
	var fields := PackedFloat32Array()
	for one: Array in people:
		fields.append_array(PackedFloat32Array(one))
	return {"vehicles": PackedFloat32Array(), "people": fields}


# Someone at x along the road, standing, carrying nothing.
func _at(id: int, x: float, y := 6.5) -> Array:
	return [id, x, y, 0.0, -1, -1.0]


func _ready_shapes(ids: Array) -> void:
	for id: int in ids:
		PersonLook.body(Kinds.look_of(id, Kinds.of(id, "car")))


# A day of strangers coming and going leaves behind no faces nobody wears.
func test_far_faces_nobody_wears_are_let_go(t):
	start()
	var was := Session.state
	Session.state = land.state
	var tree: SceneTree = Engine.get_main_loop()
	var highway := Highway.new()
	tree.root.add_child(highway)
	highway.hear(_news([]))
	for batch in 50:
		var ids := range(9001 + batch * 10, 9011 + batch * 10)
		_ready_shapes(ids)
		highway.hear(_news(ids.map(func(id): return _at(id, 10.0 + id % 10))))
		for frame in 12:
			highway.step(FRAME, 0.0)
		# A few faces each while they're here.
		for id in ids:
			if highway._shoppers.has(id):
				var one: Person = highway._shoppers[id].person
				for face in ["smile", "left", "beam"]:
					FarFace.of(one._look, PersonLook.HEAD, face, false, one._face_key)
		highway.hear(_news([]))
		highway.step(FRAME, 0.0)
		await tree.process_frame
	for frame in 70:
		highway.step(FRAME, 0.0)
	var left: Array = Blocks.kept.keys().filter(func(name): return name.begins_with("far face ") and name.contains("[") and not FarFace.wearers.has(name.substr(name.find("["))))
	t.eq(left.size(), 0, "faces nobody wears: %s" % [left.slice(0, 3)])
	highway.free()
	Session.state = was


func test_one_new_person_a_frame(t):
	start()
	var was := Session.state
	Session.state = land.state
	var highway := Highway.new()
	highway.hear(_news([]))
	var ids := range(7001, 7011)
	_ready_shapes(ids)
	highway.hear(_news(ids.map(func(id): return _at(id, 10.0 + id - 7000))))
	t.eq(highway._shoppers.size(), 0, "nobody dressed in the news itself")
	for frame in 10:
		highway.step(1.0 / 60.0, 0.0)
		t.eq(highway._shoppers.size(), frame + 1, "one more on frame %d" % frame)
		# They keep moving while they wait.
		highway.hear(_news(ids.map(func(id): return _at(id, 10.0 + id - 7000 + frame * 0.05))))
	var last: Person = highway._shoppers[7010].person
	t.ok(absf(last.position.x - (20.0 + 0.45)) < 0.2, "drawn where they are now: %s" % last.position)
	highway.free()
	Session.state = was


func test_gone_before_dressed_is_never_made(t):
	start()
	var was := Session.state
	Session.state = land.state
	var highway := Highway.new()
	highway.hear(_news([]))
	_ready_shapes([7101, 7102])
	highway.hear(_news([_at(7101, 10.0), _at(7102, 11.0)]))
	highway.hear(_news([_at(7102, 11.0)]))
	highway.step(1.0 / 60.0, 0.0)
	highway.step(1.0 / 60.0, 0.0)
	t.eq(highway._shoppers.keys(), [7102], "")
	highway.free()
	Session.state = was


func test_loading_dresses_everyone_at_once(t):
	start()
	var was := Session.state
	Session.state = land.state
	var ids := range(7201, 7211)
	var news := _news(ids.map(func(id): return _at(id, 10.0 + id - 7200)))
	var loading := Highway.new()
	loading.hear(_news([]))
	loading.is_loading = true
	loading.hear(news)
	t.eq(loading._shoppers.size(), 10, "behind the loading screen")
	var joined := Highway.new()
	joined.hear(news)
	t.eq(joined._shoppers.size(), 10, "the first news a friend hears")
	joined.clear()
	joined.hear(news)
	t.eq(joined._shoppers.size(), 10, "and the first after it's cleared")
	loading.free()
	joined.free()
	Session.state = was


func test_cleared_nobody_waiting_is_dressed(t):
	start()
	var was := Session.state
	Session.state = land.state
	var highway := Highway.new()
	highway.hear(_news([]))
	highway.hear(_news([_at(7301, 10.0), _at(7302, 11.0)]))
	highway.clear()
	highway.step(1.0 / 60.0, 0.0)
	highway.step(1.0 / 60.0, 0.0)
	t.eq(highway._shoppers.size(), 0, "")
	highway.free()
	Session.state = was


# A friend joining mid-rush sees at once everyone whose shapes are made. Nobody's shapes are made in the news itself: the
# others wait their turn, a shape a frame, so joining never freezes.
func test_a_cold_join_never_freezes(t):
	start()
	var was := Session.state
	Session.state = land.state
	for key in Blocks.kept.keys():
		if key is String and key.begins_with(PersonLook.SHAPES):
			Blocks.kept.erase(key)
	_ready_shapes([7501])
	var cold := range(7502, 7512).filter(func(id): return not PersonLook.is_ready(Kinds.look_of(id, Kinds.of(id, "car"))))
	t.ok(cold.size() >= 5, "most of them need shapes: %d" % cold.size())
	var highway := Highway.new()
	var before := PersonLook.made
	highway.hear(_news([_at(7501, 10.0)] + cold.map(func(id): return _at(id, 12.0 + id - 7500))))
	t.eq(PersonLook.made, before, "no shapes made in the news")
	t.ok(highway._shoppers.has(7501), "the one with shapes is there at once")
	t.eq(highway._waiting.size(), cold.size(), "the rest wait")
	for frame in 400:
		if highway._waiting.is_empty():
			break
		before = PersonLook.made
		highway.step(1.0 / 60.0, 0.0)
		t.ok(PersonLook.made - before <= 1, "a shape a frame at most")
	t.eq(highway._shoppers.size(), cold.size() + 1, "and they're all there in the end")
	highway.free()
	Session.state = was


# A trucker heard at the semi's door. stretches says whether they do, dressed after this many frames of 1/60 s.
func _trucker_stretches(frames: int) -> bool:
	var id := 7401
	var highway := Highway.new()
	highway.hear(_news([]))
	_ready_shapes([id])
	PersonLook.body(Kinds.look_of(id, "trucker"))
	var door := Traffic._door_of({"spot": 20.0, "kind": "semi"})
	var news := {"vehicles": PackedFloat32Array([id, Traffic.LENGTHS.keys().find("semi"), 20.0, Plot.LAYBY, 0.0, -1, Traffic.PARKED, 20.0, 0.0, 0.0, -1.0, 0.0]), "people": PackedFloat32Array([id, door.x, door.y, 0.0, -1, -1.0])}
	highway.hear(news)
	# Still waiting their turn for this long.
	highway._time += frames / 60.0
	highway.step(1.0 / 60.0, 0.0)
	var manner: Manner = highway._shoppers[id].person.manner
	var does := manner._next != "" or manner.idle != ""
	highway.free()
	return does


func test_a_late_trucker_still_stretches(t):
	start()
	var was := Session.state
	Session.state = land.state
	t.ok(_trucker_stretches(3), "dressed three frames late")
	t.ok(not _trucker_stretches(240), "but not four seconds late: they're already walking")
	Session.state = was
