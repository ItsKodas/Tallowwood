extends "res://tests/helper.gd"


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


func test_nobody_stops_without_a_sign(t):
	start()
	land.traffic._until_next = [1e9, 1e9]
	for i in 12:
		land.traffic.add(true, "car", ["wood"])
		drive(5.0)
	t.eq(land.today.stopped, 0, "")


func test_someone_stops_buys_and_leaves(t):
	var crate := open_up(["wood"], {"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive(60.0)
	t.eq(land.state.money, 16, "four at 4 each")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 6, "taken out of the crate")
	t.eq(land.today.sold, {"wood": {"many": 4, "paid": 16}}, "")
	t.eq([land.traffic.vehicles.size(), land.traffic.shoppers.size()], [0, 0], "and drove off")


func test_only_for_what_is_on_the_sign_and_in_stock(t):
	open_up(["wood", "stone"], {"stone": 3, "flowers": 5})
	for wants in [["wood"], ["flowers"], ["gravel"]]:
		land.traffic.add(true, "car", wants)
		drive(40.0)
		t.eq(land.today.stopped, 0, "nobody for %s" % wants[0])
	land.traffic.add(true, "car", ["wood", "stone"])
	drive(60.0)
	t.eq(land.today.sold.keys(), ["stone"], "stone, though")


func test_a_full_layby_means_they_drive_on(t):
	open_up(["wood"], {"wood": 80})
	for i in 7:
		land.traffic.add(true, "car", ["wood"])
		drive(1.6)
	drive(120.0)
	t.ok(land.today.no_space > 0, "%d had nowhere to stop" % land.today.no_space)
	t.eq(land.today.stopped + land.today.no_space, 7, "everyone did one or the other")


func test_walled_off_goods_are_not_sold(t):
	open_up(["wood"], {"wood": 10})
	for cell in Plot.cells(Rect2i(23, 2, 3, 3)):
		if cell != Vector2i(24, 3):
			grow(cell, "rock")
	land.traffic.add(true, "car", ["wood"])
	drive(60.0)
	t.eq([land.state.money, land.today.no_way], [0, 1], "couldn't get to it")
	t.eq(land.traffic.vehicles.size(), 0, "and left")


func test_taking_the_storage_away_while_someone_shops(t):
	var crate := open_up(["wood"], {"wood": 10})
	land.traffic.add(true, "car", ["wood"])
	while land.traffic.shoppers.is_empty():
		drive(0.1)
	land.change({"do": "build", "id": crate, "build": null})
	drive(60.0)
	t.eq([land.state.money, land.traffic.vehicles.size()], [0, 0], "they leave with nothing")


# However busy it gets, nobody's stuck and no two park in one place.
func test_a_busy_dusk(t):
	var crate := open_up(["wood", "stone", "grass"], {"wood": 40})
	var full := [{"item": "wood", "count": 20}, {"item": "stone", "count": 20}, {"item": "grass", "count": 20}, null]
	land.traffic._until_next = [0.0, 0.0]
	land.state.hour = 18.5
	var most := 0
	var is_apart := true
	for i in 6000:
		land.traffic.step(0.05)
		most = maxi(most, land.traffic.vehicles.size())
		if i % 400 == 0:
			land.set_build(crate, {"slots": full.duplicate(true)})
		var parked := land.traffic.vehicles.filter(func(one): return one.doing == Traffic.PARKED)
		for a in parked:
			for b in parked:
				is_apart = is_apart and (a.id == b.id or absf(a.x - b.x) > (Traffic.LENGTHS[a.kind] + Traffic.LENGTHS[b.kind]) / 2.0 + 1.0)
	t.ok(is_apart, "room between everyone parked")
	t.ok(land.today.stopped >= 10 and land.today.stopped <= 45, "%d stopped in 5 hours of dusk, %d had no room" % [land.today.stopped, land.today.no_space])
	t.ok(most < 24, "%d at once" % most)
	land.traffic._until_next = [1e9, 1e9]
	drive(120.0)
	t.eq([land.traffic.vehicles.size(), land.traffic.shoppers.size()], [0, 0], "the road empties")


func test_dusk_is_busiest(t):
	var busiest := 0.0
	for i in 81:
		busiest = maxf(busiest, Day.traffic(6.0 + i * 0.25))
	t.eq(Day.traffic(18.5), busiest, "")
	var hours := [6.0, 12.5, 18.34, 24.0, 25.99]
	t.eq(hours.map(Day.words), ["6:00 am", "12:30 pm", "6:15 pm", "12:00 am", "1:45 am"], "")


# Wherever the sign is, the road keeps moving through a long dusk.
func test_no_sign_jams_the_highway(t):
	for x in Plot.SIZE.x - 1:
		start()
		clear_land()
		land.stand(SAM, Vector2(clampi(x, 3, 40) + 0.5, 5.5))
		var crate := build(SAM, "crate", Vector2i(clampi(x, 3, 40), 3))
		land.set_build(crate, {"slots": [{"item": "wood", "count": 9999}, {"item": "stone", "count": 9999}, null, null]})
		var sign: int = land.state.next_id
		land.change({"do": "build", "id": sign, "build": {"what": "sign", "cell": Vector2i(x, 0), "turn": 0, "left": 0, "sells": ["wood", "stone"]}})
		land.state.hour = 18.5
		land.traffic._luck.seed = x
		drive(600.0)
		land.take_changes()
		t.ok(land.traffic.vehicles.size() < 40, "a sign at %d: %d vehicles on the road" % [x, land.traffic.vehicles.size()])


func test_drivers_park_somewhere_nobody_is_standing(t):
	open_up(["wood"], {"wood": 80})
	land.stand(SAM, Vector2(21.0, -1.5))
	var car := land.traffic.add(true, "car", ["wood"])
	drive(12.0)
	t.ok(car.doing >= Traffic.PULLING_IN and absf(car.spot - 21.0) > Traffic.LENGTHS.car / 2.0 + Walking.ELBOW, "parked at %s" % car.spot)
	# With someone everywhere, they still stop.
	land.traffic.clear()
	for i in 22:
		land.state.people["P%d" % i] = land.state.people[SAM].duplicate(true)
		land.stand("P%d" % i, Vector2(i * 2.0 + 1.0, -1.5))
	var other := land.traffic.add(true, "car", ["wood"])
	drive(12.0)
	t.ok(other.doing >= Traffic.PULLING_IN, "")


func test_nobody_walks_through_a_vehicle(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	var parked := {"box": Box.of(Vector2(20.0, Plot.LAYBY), Vector2(3.0, Highway.WIDE), PI), "speed": 0.0}
	for turn in 32:
		var direction := Vector2.from_angle(turn * TAU / 32.0)
		var spot := Vector2(20.0, -0.5) - direction * 3.0
		spot.y = maxf(spot.y, -1.7)
		if parked.box.far_from(spot) < Walking.ELBOW:
			continue
		for i in 120:
			var was := spot
			spot = Walking.round_vehicles(was, Walking.step(was, direction, 1.0 / 60.0, blocked), 1.0 / 60.0, [parked], blocked)
			t.ok(parked.box.far_from(spot) >= Walking.ELBOW - 0.01, "walked in from %d to %s" % [turn, spot])
			t.ok(was.distance_to(spot) < 0.15, "thrown from %s to %s" % [was, spot])


func test_a_vehicle_pulling_in_nudges_people_aside(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	for speed in [1.0, 4.0, 8.0]:
		var spot := Vector2(20.0, -1.7)
		var x := 30.0
		while x > 14.0:
			x -= speed / 60.0
			var was := spot
			spot = Walking.round_vehicles(was, was, 1.0 / 60.0, [{"box": Box.of(Vector2(x, Plot.LAYBY), Vector2(3.0, Highway.WIDE), PI), "speed": speed}], blocked)
			t.ok(Box.of(Vector2(x, Plot.LAYBY), Vector2(3.0, Highway.WIDE), PI).far_from(spot) > 0.0, "run over at %s" % speed)
			t.ok(was.distance_to(spot) < 0.1, "gently")
		t.ok(spot.y > -1.0 and spot.y < 0.2 and is_equal_approx(spot.x, 20.0), "ended up at %s" % spot)


func test_a_player_inside_a_parked_car_steps_out_the_side(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	var car := {"box": Box.of(Vector2(30.0, 8.0), Vector2(3.0, Highway.WIDE), PI / 2.0), "speed": 0.0, "off_road": true}
	var spot := Vector2(30.0, 8.0)
	for i in 60:
		spot = Walking.round_vehicles(spot, spot, 1.0 / 60.0, [car], blocked)
	t.ok(car.box.far_from(spot) >= Walking.ELBOW - 0.01, "still in it at %s" % spot)
	t.ok(absf(spot.x - 30.0) > 0.5 and is_equal_approx(spot.y, 8.0), "went out the end, not the side: %s" % spot)


func test_a_reversing_car_pushes_from_its_back(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	# Facing +y at (30, 8), so its back is towards smaller y and its nose towards larger.
	var car := {"box": Box.of(Vector2(30.0, 8.0), Vector2(3.0, Highway.WIDE), PI / 2.0), "speed": -1.2, "off_road": true, "backwards": true}
	var gap := Walking.ELBOW + 0.2
	var behind := Vector2(30.0, 8.0 - 1.5 - gap)
	var in_front := Vector2(30.0, 8.0 + 1.5 + gap)
	t.ok(Walking.round_vehicles(behind, behind, 1.0 / 60.0, [car], blocked).x != behind.x, "behind it, nudged")
	t.ok(Walking.round_vehicles(in_front, in_front, 1.0 / 60.0, [car], blocked) == in_front, "in front of it, not nudged")


func test_a_road_car_still_nudges_towards_the_land(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	var car := {"box": Box.of(Vector2(30.0, Plot.LAYBY), Vector2(3.0, Highway.WIDE), PI), "speed": 2.0}
	var spot := Vector2(30.0, -1.7)
	var next := Walking.round_vehicles(spot, spot, 1.0 / 60.0, [car], blocked)
	t.ok(next.y > spot.y and is_equal_approx(next.x, spot.x), "went from %s to %s" % [spot, next])


# Out of whichever long side they're nearer, for any way the car's turned.
func test_a_player_in_a_parked_car_steps_out_the_nearer_side(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	for angle in [0.0, PI / 2.0, 0.6, -2.0]:
		var car := {"box": Box.of(Vector2(30.0, 8.0), Vector2(3.0, Highway.WIDE), angle), "speed": 0.0, "off_road": true}
		for off in [-0.3, 0.3]:
			var side: Vector2 = Vector2.DOWN.rotated(angle) * off
			var start_at: Vector2 = car.box.middle + side
			var spot := start_at
			for i in 60:
				spot = Walking.round_vehicles(spot, spot, 1.0 / 60.0, [car], blocked)
			t.ok(car.box.far_from(spot) >= Walking.ELBOW - 0.01, "angle %.1f off %.1f: still in it at %s" % [angle, off, spot])
			var moved := (spot - start_at).rotated(-angle)
			t.ok(moved.y * signf(off) > 0.5 and absf(moved.x) < 0.01, "angle %.1f off %.1f: moved %s in the car's own terms" % [angle, off, moved])


func test_a_blocked_side_step_tries_the_other_side(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	var half := Vector2(3.0, Highway.WIDE) / 2.0
	var middle_y := 8.7 - half.y - 0.1
	var car := {"box": Box.of(Vector2(27.0, middle_y), Vector2(3.0, Highway.WIDE), 0.0), "speed": 2.0, "off_road": true}
	# Someone just below it, with a wall of tiles on the side they'd step to.
	var spot := Vector2(30.5, 8.7)
	for x in range(26, 36):
		blocked.cells[Vector2i(x, int(spot.y) + 1)] = true
	for i in 120:
		car.box = Box.of(car.box.middle + Vector2(2.0 / 60.0, 0.0), Vector2(3.0, Highway.WIDE), 0.0)
		spot = Walking.round_vehicles(spot, spot, 1.0 / 60.0, [car], blocked)
		t.ok(car.box.far_from(spot) > 0.0, "never inside it, at step %d: %s" % [i, spot])
		t.ok(Walking.is_free(spot, blocked), "never in the wall, at step %d: %s" % [i, spot])
	t.ok(spot.y < middle_y - half.y, "ended on the other side: %s" % spot)


func test_the_stopped_car_push_never_puts_someone_in_a_wall(t):
	start()
	clear_land()
	var blocked := land.in_the_way()
	var car := {"box": Box.of(Vector2(30.0, 8.0), Vector2(3.0, Highway.WIDE), 0.0), "speed": 0.0, "off_road": true}
	# Standing in it, with the near side walled off.
	var spot := Vector2(30.0, 8.1)
	for x in range(26, 36):
		blocked.cells[Vector2i(x, 9)] = true
	for i in 60:
		spot = Walking.round_vehicles(spot, spot, 1.0 / 60.0, [car], blocked)
		t.ok(Walking.is_free(spot, blocked), "not in the wall, at step %d: %s" % [i, spot])
