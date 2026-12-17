extends "res://tests/helper.gd"

# Strangers walk at their own speed, which wanders a little, and some stop for a look on the way back to the car.

const FRAME := 1.0 / 60.0


# Runs the road, with nobody asleep and no day ending.
func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


# A crate and a sign. Nobody else drives past unless they're added. Gives the crate's id.
func open_up(sells: Array, stock: Dictionary) -> int:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	var crate := build(SAM, "crate", Vector2i(24, 3))
	give(SAM, stock)
	land.request(SAM, "store_all", {"id": crate})
	var sign := build(SAM, "sign", Vector2i(20, 1))
	land.request(SAM, "paint", {"id": sign, "sells": sells})
	return crate


# A car pulls in for wood, and its driver is out.
func _someone_out() -> Dictionary:
	land.traffic.add(true, "car", ["wood"])
	for i in 2000:
		if not land.traffic.shoppers.is_empty():
			break
		drive(0.05)
	return land.traffic.shoppers[0]


# How far someone gets in a second along a straight way, well away from anything.
func _one_second_of(shopper: Dictionary) -> float:
	shopper.at = Vector2(10.5, 8.5)
	shopper.wait = 0.0
	shopper.way = []
	for x in range(11, 20):
		shopper.way.append(Vector2i(x, 8))
	var was: Vector2 = shopper.at
	for i in 60:
		land.traffic._walk(shopper, FRAME)
	return was.distance_to(shopper.at)


# Everyone who comes by car is who eats here, so on average they walk as everyone walked before kinds.
func test_food_customers_average_today(t):
	var all := 0.0
	for id in range(1, 4001):
		all += Moving.speed_of(id, Kinds.of(id, "car"))
	t.ok(absf(all / 4000.0 - Traffic.WALK) < 0.03, "within 0.03 of today's walk: %s" % (all / 4000.0))
	for kind in Kinds.ALL:
		for id in range(1, 4001):
			var speed := Moving.speed_of(id, kind)
			if speed < Moving.SLOWEST or speed > Moving.QUICKEST:
				t.ok(false, "%s %d walks %s" % [kind, id, speed])
				return
	t.ok(true, "nobody slower than 1.4 or quicker than 2.4")


func test_tradies_are_brisker_than_locals(t):
	var tradies := 0.0
	var locals := 0.0
	for id in range(1, 2001):
		tradies += Moving.speed_of(id, "tradie")
		locals += Moving.speed_of(id, "local")
	t.ok((tradies - locals) / 2000.0 >= 0.15, "%.3f against %.3f" % [tradies / 2000.0, locals / 2000.0])


# How often each kind turns up across everything that pulls in, as Traffic picks vehicles.
func _kind_shares() -> Dictionary:
	var out := {}
	for vehicle_kind: String in Traffic.KINDS:
		for kind: String in Kinds.IN[vehicle_kind]:
			out[kind] = out.get(kind, 0.0) + Kinds.IN[vehicle_kind][kind] / Traffic.KINDS.size()
	return out


func test_pausing_averages_today(t):
	var shares := _kind_shares()
	var all := 0.0
	for kind in shares:
		all += shares[kind] * Kinds.ALL[kind].pause
	t.ok(absf(all - 0.3) <= 0.02, "%.3f pause" % all)


func test_sitting_averages_today(t):
	var shares := _kind_shares()
	var all := 0.0
	for kind in shares:
		all += shares[kind] * Kinds.ALL[kind].sits
	t.ok(absf(all - 1.0) <= 0.02, "%.3f as long" % all)


# Who sits down how long, with the same luck: the id is the one that comes in a car as this kind.
func _sits(kind: String, eats: bool) -> float:
	var id := 1
	while Kinds.of(id, "car") != kind:
		id += 1
	var car := land.traffic.add(true, "car")
	car.id = id
	var shopper := {"id": id, "seat": {"at": Vector2(20.5, 5.5), "facing": 0.0}, "eats": eats}
	land.traffic._luck.seed = 99
	land.traffic._sit_down(shopper)
	return shopper.wait


func test_locals_sit_longer(t):
	start()
	var local := _sits("local", false)
	var traveller := _sits("traveller", false)
	t.ok(absf(local / traveller - 1.2) < 0.001, "%.2f against %.2f" % [local, traveller])


func test_eaters_sit_as_today(t):
	start()
	t.eq(_sits("local", true), _sits("tradie", true), "eating takes as long as it takes")


func test_drift_stays_close(t):
	for id in range(1, 21):
		var last := Moving.drift(id, 0.0)
		for i in range(1, 601):
			var now := Moving.drift(id, i * 0.1)
			t.ok(now >= 0.9 and now <= 1.1, "drift %s" % now)
			t.ok(absf(now - last) <= 0.02, "a jump of %s" % (now - last))
			last = now


func test_a_shopper_walks_at_their_own_speed(t):
	open_up(["wood"], {"wood": 10})
	var shopper := _someone_out()
	t.eq(shopper.get("speed"), Moving.speed_of(shopper.id, land.traffic.kind_of(shopper)))
	var expected: float = shopper.speed * Moving.drift(shopper.id, land.traffic.walked)
	var got := _one_second_of(shopper)
	# A little is lost at the middle of each cell, as it always has been.
	t.ok(absf(got - expected) < 0.05, "%s cells in a second, not %s" % [got, expected])


func test_lively_off_is_today(t):
	open_up(["wood"], {"wood": 10})
	land.traffic.lively = false
	var shopper := _someone_out()
	t.eq(shopper.speed, Traffic.WALK, "today's speed")
	var moving := Moving.speed_of(shopper.id, land.traffic.kind_of(shopper)) * Moving.drift(shopper.id, land.traffic.walked)
	var got := _one_second_of(shopper)
	# A little is lost at the middle of each cell, as it always has been.
	t.ok(absf(got - Traffic.WALK) < 0.05, "today's walk, not %s" % got)
	t.ok(absf(got - Traffic.WALK) < absf(got - moving) or absf(moving - Traffic.WALK) < 0.1, "not their own")
	land.traffic._head_back(shopper)
	t.eq(shopper.wait, 0.0, "no pause")


func test_staff_walk_as_today(t):
	open_up(["wood"], {"wood": 10})
	var walker := {"name": "Kim", "id": 77, "at": Vector2(10.5, 8.5), "facing": 0.0, "way": [], "doing": "to_post", "carries": "", "wait": 0.0, "seen": 0}
	for x in range(11, 20):
		walker.way.append(Vector2i(x, 8))
	for i in 60:
		land.staff._walk(walker, FRAME)
	t.ok(absf(walker.at.x - 10.5 - Staff.WALK) < 0.05, "%s cells in a second" % (walker.at.x - 10.5))


func test_some_pause_on_the_way_back(t):
	var crate := open_up(["wood"], {"wood": 40})
	var paused := 0
	for i in 40:
		# Kept full: it holds less than forty cars want.
		give(SAM, {"wood": 10})
		land.request(SAM, "store_all", {"id": crate})
		var shopper := _someone_out()
		for j in 2000:
			if shopper.doing == "back":
				break
			drive(0.05)
		var pause := Moving.pause_of(shopper.id, land.traffic.kind_of(shopper))
		t.ok(shopper.carries == "wood", "bought something")
		if pause > 0.0:
			paused += 1
			t.ok(pause >= Moving.PAUSES.x and pause <= Moving.PAUSES.y, "a pause of %s" % pause)
			t.ok(shopper.wait > pause - 0.1, "stands still for it: %s of %s" % [shopper.wait, pause])
		# Gone before the next.
		drive(30.0)
	t.ok(paused > 0, "%d of 40 paused" % paused)


func test_no_pausing_when_room_is_short(t):
	var crate := open_up(["wood"], {"wood": 40})
	var shopper := {}
	for i in 40:
		give(SAM, {"wood": 10})
		land.request(SAM, "store_all", {"id": crate})
		shopper = _someone_out()
		if Moving.pause_of(shopper.id, land.traffic.kind_of(shopper)) > 0.0:
			break
		drive(30.0)
	t.ok(Moving.pause_of(shopper.id, land.traffic.kind_of(shopper)) > 0.0, "found someone who'd pause")
	shopper.wait = 0.0
	# Someone else is pulling in.
	var other := land.traffic.add(true, "car", ["wood"])
	other.doing = Traffic.PULLING_IN
	land.traffic._head_back(shopper)
	t.eq(shopper.wait, 0.0, "nobody dawdles while someone pulls in")
	other.doing = Traffic.LEAVING
	# Nearly all the spaces for hungry cars are taken.
	for i in Dishes.MOST_PARKED - 1:
		var hungry := land.traffic.add(true, "car")
		hungry.merge({"doing": Traffic.PARKED, "hungry_for": 1, "wants": [], "hungry": []}, true)
	land.traffic._head_back(shopper)
	t.eq(shopper.wait, 0.0, "nor while the hungry are nearly out of room")


func test_truckers_always_stretch(t):
	var locals := 0
	for id in range(1, 101):
		t.ok(Moving.stretches(id, Kinds.of(id, "semi")), "trucker %d" % id)
		locals += 1 if Moving.stretches(id, "local") else 0
		t.ok(not Moving.stretches(id, "") and not Moving.stretches(id, "nobody"), "nobody else")
	t.ok(locals >= 2 and locals <= 25, "%d of 100 locals" % locals)


func test_travellers_in_cars_stretch_often(t):
	var travellers := 0
	var stretch := 0
	for id in range(1, 6001):
		if Kinds.of(id, "car") == "traveller":
			travellers += 1
			stretch += 1 if Moving.stretches(id, "traveller") else 0
	t.ok(stretch >= travellers * 0.55 and stretch <= travellers * 0.65, "%d of %d" % [stretch, travellers])


func test_the_stretch_holds_them_at_the_door(t):
	open_up(["wood"], {"wood": 10})
	land.traffic.add(true, "semi", ["wood"])
	for i in 4000:
		if not land.traffic.shoppers.is_empty():
			break
		land.traffic.step(FRAME)
	var shopper: Dictionary = land.traffic.shoppers[0]
	# Less the moment of the step they got out in.
	t.ok(absf(shopper.wait - (0.6 + Moving.STRETCH_SECONDS)) <= FRAME + 0.001, "held for the stretch: %s" % shopper.wait)
	var door: Vector2 = shopper.at
	for i in int((0.6 + Moving.STRETCH_SECONDS - 0.05) / FRAME):
		land.traffic.step(FRAME)
	t.eq(shopper.at, door, "still at the door")
	for i in 60:
		land.traffic.step(FRAME)
	t.ok(shopper.at != door, "and then off")


func test_staff_are_never_held_to_stretch(t):
	open_up(["wood"], {"wood": 10})
	var id := 1
	while not Moving.stretches(id, Kinds.of(id, "car")):
		id += 1
	var car := land.traffic.add(true, "car")
	car.merge({"id": id, "staff": "Kim", "rests": false, "wants": [], "spot": 20.0}, true)
	land.traffic._send_in(car)
	t.eq(land.staff.walkers.size(), 1, "")
	t.eq(land.staff.walkers[0].wait, 0.6, "only the usual moment at the door")
