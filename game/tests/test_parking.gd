extends "res://tests/helper.gd"

# Parking bays: the rules, where they go, who parks in them, and deliveries.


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


# Puts something straight into the world, finished, without anyone building it. Gives its id.
func put(what: String, cell: Vector2i, turn := 0, extra := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": turn, "left": 0}.merged(extra, true)})
	return id


# A bay on the roadside strip, running along the road, starting at x.
func put_bay(what: String, x: int, parks := "") -> int:
	return put(what, Vector2i(x, -2), 1, {} if parks == "" else {"parks": parks})


# The rules.

func test_bays_fit_by_length(t):
	t.ok(Parking.fits("parking_bay", "car"), "a car")
	t.ok(Parking.fits("parking_bay", "truck"), "the delivery truck")
	t.ok(not Parking.fits("parking_bay", "caravan"), "not a caravan")
	t.ok(not Parking.fits("parking_bay", "semi"), "not a semi")
	t.ok(Parking.fits("long_bay", "semi"), "a semi in a long bay")


func test_who_a_bay_is_for(t):
	var bay := {"what": "parking_bay", "cell": Vector2i(10, -2), "turn": 1, "left": 0}
	t.ok(Parking.is_for(bay, "car"), "anyone means a car")
	t.ok(not Parking.is_for(bay, "ambulance"), "but never the ambulance")
	var rigs := {"what": "long_bay", "cell": Vector2i(10, -2), "turn": 1, "left": 0, "parks": "big_rigs"}
	t.ok(Parking.is_for(rigs, "semi"), "big rigs means a semi")
	t.ok(Parking.is_for(rigs, "caravan"), "or a caravan")
	t.ok(not Parking.is_for(rigs, "car"), "not a car")
	t.ok(not Parking.is_for(bay.merged({"parks": "big_rigs"}, true), "semi"), "big rigs only on a long bay")
	t.ok(Parking.is_for(bay.merged({"parks": "deliveries"}, true), "truck"), "deliveries means the truck")
	t.ok(not Parking.is_for(bay.merged({"parks": "deliveries"}, true), "car"), "and nobody else")
	for kind in Traffic.LENGTHS:
		t.ok(not Parking.is_for(bay.merged({"parks": "closed"}, true), kind), "closed to a %s" % kind)


func test_usable_takes_the_smallest_first(t):
	start()
	var long := put_bay("long_bay", 4)
	var short := put_bay("parking_bay", 30)
	t.eq(Parking.usable(land.state, "car"), [short, long], "the parking bay first")
	t.eq(Parking.usable(land.state, "semi"), [long], "a semi only fits the long one")
	var deliveries := put_bay("parking_bay", 20, "deliveries")
	t.eq(Parking.usable(land.state, "truck"), [deliveries, short, long], "the truck tries the delivery bay first")


func test_unfinished_and_land_bays_are_not_usable(t):
	start()
	put("parking_bay", Vector2i(10, -2), 1, {"left": 1})
	put("parking_bay", Vector2i(10, 6), 1)
	t.eq(Parking.usable(land.state, "car"), [], "")


func test_paths_and_bays_never_share(t):
	t.ok(not Things.can_share("gravel_path", "parking_bay"), "a path and a bay")
	t.ok(not Things.can_share("long_bay", "stone_path"), "a bay and a path")
	t.ok(not Things.can_share("parking_bay", "crate"), "a bay and a crate")
	t.ok(Things.can_share("gravel_path", "crate"), "a path and a crate still can")


func test_clear_behind(t):
	start()
	clear_land()
	put("crate", Vector2i(20, 1))
	t.ok(not Parking.is_clear_behind(land.state, 20.5, "car"), "a crate right behind")
	t.ok(Parking.is_clear_behind(land.state, 30.0, "car"), "nothing behind")
	put("gravel_path", Vector2i(36, 1))
	t.ok(Parking.is_clear_behind(land.state, 36.5, "car"), "a path doesn't count")
	put("crate", Vector2i(36, 3))
	t.ok(Parking.is_clear_behind(land.state, 36.5, "car"), "nor does anything three rows back")
	put_bay("parking_bay", 28)
	t.ok(not Parking.is_clear_behind(land.state, 30.0, "car"), "nor on top of a bay")


func test_a_strip_bay(t):
	var bay := {"what": "long_bay", "cell": Vector2i(10, -2), "turn": 3, "left": 0}
	t.ok(Parking.is_on_strip(bay), "")
	t.eq(Parking.spot_of(bay), 16.0, "its middle")
	t.eq(Parking.nose(bay), Vector2.LEFT, "facing the way the traffic goes, whichever way it's turned")
	t.eq(Parking.kind_words(bay), "Parallel", "")
	t.eq(Parking.setting(bay), "anyone", "")
	t.ok(not Parking.is_on_strip(bay.merged({"cell": Vector2i(10, -1)}, true)), "half on the land")


# How many fit tonight, without bays, is how many really stop.
func test_count_without_bays_is_what_really_fits(t):
	open_up(["wood"], {"wood": 200})
	var counted := Parking.capacity(land.state)
	var most := 0
	for i in 14:
		land.traffic.add(true, "car", ["wood"])
		for step in 24:
			drive(0.05)
			most = maxi(most, land.traffic.vehicles.filter(func(one): return one.doing in [Traffic.PULLING_IN, Traffic.PARKED, Traffic.LEAVING]).size())
	t.ok(land.today.no_space > 0, "some had to drive on")
	t.eq(counted, most, "counted %d, at most %d stopped at once" % [counted, most])


func test_count_changes_with_the_first_bay(t):
	start()
	clear_land()
	put("sign", Vector2i(20, 1), 0, {"sells": ["wood"]})
	for x in range(2, 42, 2):
		if x != 20:
			put("crate", Vector2i(x, 1))
	var was := Parking.capacity(land.state)
	var bay := {"what": "parking_bay", "cell": Vector2i(30, -2), "turn": 1}
	t.eq(Parking.count_words(land.state, bay), "Parks 1 (was %d)" % was, "the crates take the overflow away")
	var id := put_bay("parking_bay", 30)
	t.eq(Parking.count_words(land.state, land.state.builds[id], id), "Parks 1", "moving it where it is changes nothing")


# Placing them, and saying who they're for.

func test_a_bay_goes_on_the_strip(t):
	start()
	clear_land()
	land.stand(SAM, Vector2(13.0, 0.5))
	t.ok(build(SAM, "parking_bay", Vector2i(10, -2), 1) != 0, "along the road")
	t.eq(Homestead.why_not_here(land.state, "parking_bay", Vector2i(4, -2), 0, []), Parking.NOT_BOTH, "turned across it")
	t.eq(Homestead.why_not_here(land.state, "parking_bay", Vector2i(4, 4), 1, []), Parking.ROADSIDE_ONLY, "on the land")
	t.eq(Homestead.why_not_here(land.state, "crate", Vector2i(4, -1), 0, []), Homestead.NOT_CLEAR, "nothing else goes there")
	t.eq(Homestead.why_not_here(land.state, "parking_bay", Vector2i(12, -2), 1, []), Homestead.NOT_CLEAR, "nor on another bay")


func test_setting_a_bay(t):
	start()
	var bay := put_bay("parking_bay", 10)
	t.eq(land.request(SAM, "parking", {"id": bay, "parks": "closed"}), "", "")
	t.eq(land.state.builds[bay].parks, "closed", "")
	t.eq(land.request(SAM, "parking", {"id": bay, "parks": "valet"}), Homestead.NONSENSE, "no such setting")
	t.eq(land.request(SAM, "parking", {"id": bay, "parks": "big_rigs"}), Parking.LONG_ONLY, "big rigs need a long bay")
	var crate := put("crate", Vector2i(20, 3))
	t.eq(land.request(SAM, "parking", {"id": crate, "parks": "closed"}), Homestead.NONSENSE, "only bays")
	var long := put_bay("long_bay", 24)
	t.eq(land.request(SAM, "parking", {"id": long, "parks": "big_rigs"}), "", "")


func test_cant_take_up_a_bay_in_use(t):
	start()
	land.stand(SAM, Vector2(13.0, 0.5))
	var bay := put_bay("parking_bay", 10)
	var car := land.traffic.add(true, "car")
	car.bay = bay
	t.ok(land.traffic.is_parked_in(bay), "")
	t.eq(land.request(SAM, "take_down", {"id": bay}), Parking.PARKED_THERE, "")
	t.eq(land.request(SAM, "move", {"id": bay, "cell": Vector2i(4, -2), "turn": 1}), Parking.PARKED_THERE, "")
	land.traffic.vehicles.clear()
	t.eq(land.request(SAM, "take_down", {"id": bay}), "", "gone, so it can come up")


# Drivers and bays.

const FRAME := 1.0 / 60.0


# Drives until this one has parked, or gives up. Whether it parked.
func until_parked(car: Dictionary, seconds := 30.0) -> bool:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		if car.doing == Traffic.PARKED:
			return true
	return false


func test_cars_park_in_a_bay_not_by_the_sign(t):
	open_up(["wood"], {"wood": 10})
	var bay := put_bay("parking_bay", 30)
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until_parked(car), "it parked")
	t.eq([car.bay, car.spot], [bay, Parking.spot_of(land.state.builds[bay])], "in the bay")


func test_closed_and_delivery_bays_leave_customers_alone(t):
	for parks in ["closed", "deliveries"]:
		open_up(["wood"], {"wood": 10})
		put_bay("parking_bay", 30, parks)
		var car := land.traffic.add(true, "car", ["wood"])
		t.ok(until_parked(car), "%s: it parked" % parks)
		t.eq(car.bay, 0, "%s: not in the bay" % parks)
		t.ok(absf(car.spot - 20.5) <= 20.0, "%s: by the sign, as before" % parks)


func test_overflow_keeps_off_nice_spots(t):
	open_up(["wood"], {"wood": 40})
	build(SAM, "bench", Vector2i(26, 1))
	land.stand(SAM, Vector2(36.0, 0.5))
	var bay := put_bay("parking_bay", 34)
	var first := land.traffic.add(true, "car", ["wood"])
	t.ok(until_parked(first), "the first one parked")
	t.eq(first.bay, bay, "in the bay")
	var second := land.traffic.add(true, "car", ["wood"])
	drive(14.0)
	t.ok(second.doing != Traffic.DRIVING or land.today.no_space > 0, "it stopped or drove on")
	if second.doing != Traffic.DRIVING:
		t.eq(second.bay, 0, "on the strip")
		t.ok(Parking.is_clear_behind(land.state, second.spot, "car"), "nothing built behind it at %.1f" % second.spot)


func test_cars_leave_long_bays_for_rigs(t):
	open_up(["wood"], {"wood": 10})
	put_bay("long_bay", 22)
	var short := put_bay("parking_bay", 34)
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until_parked(car), "")
	t.eq(car.bay, short, "the parking bay, though the long one's nearer")


func test_far_bays_are_reached(t):
	open_up(["wood"], {"wood": 10})
	var bay := put_bay("parking_bay", 37)
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until_parked(car), "")
	t.eq(car.bay, bay, "past the sign's reading distance, but still used")


# Cars in bays side by side never touch, going in, parked, or coming out.
func test_neighbouring_bays_never_touch(t):
	open_up(["wood"], {"wood": 200})
	for x in [10, 17, 24, 31]:
		put_bay("parking_bay", x)
	var most := 0
	var touched := ""
	for i in 12:
		land.traffic.add(true, "car", ["wood"])
		for step in 40:
			land.traffic.step(0.05)
			var cars := land.traffic.vehicles.filter(func(one): return one.doing != Traffic.DRIVING)
			most = maxi(most, cars.filter(func(one): return one.bay != 0).size())
			for a in cars.size():
				for b in range(a + 1, cars.size()):
					if touched == "" and box_of(cars[a]).overlaps(box_of(cars[b])):
						touched = "%.1f and %.1f" % [cars[a].x, cars[b].x]
	t.ok(most >= 3, "%d in bays at once" % most)
	t.eq(touched, "", "nobody touched")


func box_of(car: Dictionary) -> Box:
	var y := Traffic.across(car.kind, car.way, car.doing, car.spot, car.x, car.bay != 0)
	var ahead := Traffic.across(car.kind, car.way, car.doing, car.spot, car.x + 0.1, car.bay != 0)
	return Box.of(Vector2(car.x, y), Vector2(Traffic.LENGTHS[car.kind], Traffic.HALF_WIDE * 2.0), atan2(ahead - y, 0.1))


func test_bays_turn_smoothly(t):
	for kind in ["car", "ute", "truck", "caravan", "semi"]:
		start()
		clear_land()
		land.traffic._until_next = [1e9, 1e9]
		var crate := build(SAM, "crate", Vector2i(24, 3))
		land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
		var sign := build(SAM, "sign", Vector2i(20, 1))
		land.request(SAM, "paint", {"id": sign, "sells": ["wood"]})
		var bay := put_bay("long_bay", 26, "anyone")
		var vehicle := land.traffic.add(true, kind, ["wood"] if kind != "truck" else [])
		if kind == "truck":
			vehicle.wants = ["wood"]
		var highway := Highway.new()
		var last := {}
		var worst := 0.0
		var most := 0.0
		var was_in := false
		var parked_for := 0
		var parked_at := -1.0
		for frame in 60 * 60:
			land.traffic.step(FRAME)
			was_in = was_in or vehicle.get("bay", 0) == bay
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
			# How straight it's drawn once it's stood still a second.
			parked_for = parked_for + 1 if vehicle.doing == Traffic.PARKED else 0
			if parked_for == 60:
				parked_at = absf(turned)
		highway.free()
		t.ok(was_in, "the %s used the bay" % kind)
		# The delivery truck doesn't stay.
		t.ok(kind == "truck" or parked_at >= 0.0 and rad_to_deg(parked_at) < 8.0, "%s: parked %.0f degrees crooked" % [kind, rad_to_deg(parked_at)])
		t.ok(rad_to_deg(worst) < 15.0, "%s: turning never changes by more than %.1f degrees a second in a frame" % [kind, rad_to_deg(worst)])
		t.ok(rad_to_deg(most) < 35.0, "%s: %.0f degrees at most" % [kind, rad_to_deg(most)])


# Deliveries.

# Orders something and runs the morning it comes. Gives every change on the way.
func deliver(seconds := 60.0) -> Array:
	land.traffic._until_next = [1e9, 1e9]
	land.state.money = 500
	land.state.hour = 10.0
	land.request(SAM, "order", {"from": "seeds", "goods": {"radish_seeds": 10}, "way": Pages.STANDARD})
	land.state.day += 1
	land.state.hour = 8.1
	var changes := []
	for i in int(seconds / 0.05):
		land.orders.step(0.05)
		land.traffic.step(0.05)
		changes.append_array(land.take_changes())
	return changes


func pallets() -> Array:
	return land.state.builds.values().filter(func(one): return one.what == "pallet")


func put_offs(changes: Array) -> Array:
	return changes.filter(func(one): return one.do == "put_off").map(func(one): return one.why)


func test_the_truck_uses_the_delivery_bay(t):
	start()
	clear_land()
	put_bay("parking_bay", 12)
	var bay := put_bay("parking_bay", 34, "deliveries")
	var used := false
	land.traffic._until_next = [1e9, 1e9]
	land.state.money = 500
	land.state.hour = 10.0
	land.request(SAM, "order", {"from": "seeds", "goods": {"radish_seeds": 10}, "way": Pages.STANDARD})
	land.state.day += 1
	land.state.hour = 8.1
	for i in 1200:
		land.orders.step(0.05)
		land.traffic.step(0.05)
		used = used or land.traffic.vehicles.any(func(one): return one.kind == "truck" and one.bay == bay)
	t.ok(used, "the truck went to the delivery bay")
	t.eq(pallets().size(), 1, "and left a pallet")
	if pallets().size() == 1:
		var x: float = Plot.middle_of(pallets()[0]).x
		t.ok(absf(x - Parking.spot_of(land.state.builds[bay])) <= Orders.ALONG + Orders.BEHIND, "beside it, at %.1f" % x)


func test_the_truck_waits_when_bays_are_full(t):
	start()
	clear_land()
	var bay := put_bay("parking_bay", 30, "deliveries")
	land.traffic.vehicles.append({"id": 77, "kind": "car", "x": 33.5, "y": Plot.LAYBY, "way": -1, "speed": 0.0, "cruise": 0.0,
		"doing": Traffic.PARKED, "spot": 33.5, "bay": bay, "wants": [], "many": 1})
	for x in range(0, Plot.SIZE.x):
		put("crate", Vector2i(x, 1))
	t.eq(put_offs(deliver()), [Orders.NO_PARKING], "nowhere to stop, rather than nowhere to put it")


func test_no_room_by_the_bay(t):
	start()
	clear_land()
	var bay := put_bay("parking_bay", 30, "deliveries")
	for x in range(0, Plot.SIZE.x):
		for y in Orders.BACK:
			put("crate", Vector2i(x, y))
	t.ok(not Orders.has_pallet_room(land.state, land.state.builds[bay]), "")
	t.eq(put_offs(deliver()), [Orders.NO_ROOM_BY_BAY], "")


# What everyone sees.

func test_news_says_which_bay(t):
	open_up(["wood"], {"wood": 10})
	var bay := put_bay("parking_bay", 30)
	var car := land.traffic.add(true, "car", ["wood"])
	until_parked(car)
	var news: PackedFloat32Array = land.traffic.packed().vehicles
	t.eq(news.size() % 10, 0, "ten numbers each")
	t.eq(int(news[8]), bay, "the ninth is the bay")
	t.eq(news[9], 0.0, "and the tenth, which way a car in a car park faces, is 0 by the road")


func test_placing_a_bay_shows_its_nose_and_way_in(t):
	start()
	clear_land()
	var bay := {"what": "parking_bay", "cell": Vector2i(30, -2), "turn": 1}
	var arrows := SideMarks.arrows_for(bay, land.state)
	t.eq(arrows.size(), 1, "one arrow")
	t.eq(arrows[0].way, Vector2.LEFT, "pointing the way the car faces")
	t.eq(arrows[0].at, Vector2(33.5, Plot.LAYBY), "in the middle of where it parks")
	var tiles := SideMarks.tiles_for(bay, Obstacles.new())
	t.eq(tiles.size(), 7, "the lane beside it")
	t.ok(tiles.keys().all(func(cell): return cell.y == -4 and tiles[cell] == SideMarks.COLORS[Things.ANYONE]), "green, where cars come in")
	t.eq(SideMarks.words(bay, land.state), "Parallel. Anyone. " + Parking.count_words(land.state, bay), "")
	t.ok(Parking.count_words(land.state, bay).contains("(was %d)" % Parking.capacity(land.state)), "with what it was")


func test_building_near_the_road_shows_the_count(t):
	start()
	clear_land()
	put_bay("parking_bay", 30)
	t.ok(SideMarks.words({"what": "crate", "cell": Vector2i(10, 1), "turn": 0}, land.state).contains("Parks"), "by the road")
	t.ok(not SideMarks.words({"what": "crate", "cell": Vector2i(10, 6), "turn": 0}, land.state).contains("Parks"), "not further back")


func test_a_delivery_bay_says_when_theres_no_room(t):
	start()
	clear_land()
	var bay := put_bay("parking_bay", 30, "deliveries")
	for x in range(0, Plot.SIZE.x):
		for y in Orders.BACK:
			put("crate", Vector2i(x, y))
	t.ok(SideMarks.words(land.state.builds[bay], land.state, bay).contains(Parking.NO_PALLET), "")


# From the final review.

func test_with_no_bays_cars_still_stop_by_the_sign(t):
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	var crate := put("crate", Vector2i(30, 3))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	var sign := put("sign", Vector2i(21, 1), 0, {"sells": ["wood"]})
	var by: float = Plot.middle(Plot.area(land.state.builds[sign])).x
	var car := land.traffic.add(true, "car", ["wood"])
	until_parked(car)
	t.ok(absf(car.spot - by) < absf(car.spot - 30.5), "by the sign at %.1f, not the crate: %.1f" % [by, car.spot])


func test_nobody_parks_over_a_closed_bay(t):
	open_up(["wood"], {"wood": 50})
	var closed := put_bay("parking_bay", 17, "closed")
	var area := Rect2(Plot.area(land.state.builds[closed]))
	for kind in ["car", "semi", "car"]:
		var one := land.traffic.add(true, kind, ["wood"])
		until_parked(one)
		var half: float = Traffic.LENGTHS[kind] / 2.0
		t.ok(one.spot + half <= area.position.x or one.spot - half >= area.end.x, "the %s kept off it: %.1f" % [kind, one.spot])


func test_utes_park_side_by_side(t):
	open_up(["wood"], {"wood": 200})
	for x in [10, 17, 24, 31]:
		put_bay("parking_bay", x)
	var most := 0
	# The road is longer than when this was written, so the last ones are still on their way at the end: watch that much longer.
	var longer := ceili((Plot.SIZE.x - Plot.FIRST_SIZE.x) / Traffic.CRUISE / 0.05)
	for i in 8:
		land.traffic.add(true, "ute", ["wood"])
		for step in 40 + (longer if i == 7 else 0):
			land.traffic.step(0.05)
			most = maxi(most, land.traffic.vehicles.filter(func(one): return one.bay != 0 and one.doing == Traffic.PARKED).size())
	t.ok(most >= 3, "%d utes in bays at once" % most)


func test_customers_leave_room_for_the_delivery_truck(t):
	open_up(["wood"], {"wood": 50})
	var deliveries := put_bay("parking_bay", 24, "deliveries")
	var beside := put_bay("parking_bay", 31)
	var car := land.traffic.add(true, "car", ["wood"])
	until_parked(car)
	t.ok(car.bay != beside, "not in the bay that would shut the truck out")
	var truck := {"id": 99, "kind": "truck", "x": 60.0, "way": -1, "doing": Traffic.DRIVING}
	t.ok(land.traffic.places_for(truck, Vector2(27.5, 0.0), 27.5).any(func(one): return one.bay == deliveries), "the delivery bay's still free for it")


# No parking, marked on the roadside from the phone.

func test_marking_no_parking(t):
	start([SAM, JO])
	t.eq(land.request(SAM, "no_parking", {"from": 12, "to": 9, "is_on": true}), "", "either way round")
	t.eq(land.state.no_parking.keys(), [9, 10, 11, 12], "")
	t.eq(land.request(JO, "no_parking", {"from": 10, "to": 11, "is_on": false}), "", "anyone can clear it")
	t.eq(land.state.no_parking.keys(), [9, 12], "")
	t.eq(land.request(SAM, "no_parking", {"from": Plot.SIZE.x - 4, "to": Plot.SIZE.x, "is_on": true}), Homestead.NONSENSE, "past the land's width")
	t.eq(land.request(SAM, "no_parking", {"from": -9, "to": -3, "is_on": true}), Homestead.NONSENSE, "or before it")
	t.eq(land.request(SAM, "no_parking", {"from": "a", "to": 3, "is_on": true}), Homestead.NONSENSE, "")
	t.eq(land.state.no_parking.keys(), [9, 12], "nothing marked by those")
	t.eq(land.request(SAM, "no_parking", {"from": Plot.SIZE.x - 1, "to": 0, "is_on": true}), "", "the whole width")
	t.eq(land.state.no_parking.size(), Plot.SIZE.x, "")
	t.eq(land.take_changes().filter(func(one): return one.do == "no_parking").size(), 3, "every PC hears each one")


func test_old_saves_have_no_marks(t):
	start()
	var old: Dictionary = land.saved().state
	old.erase("no_parking")
	t.eq(Homestead.new(old, land.saved().today).state.no_parking, {}, "")
	land.request(SAM, "no_parking", {"from": 3, "to": 4, "is_on": true})
	t.eq(Homestead.new(land.saved().state, land.saved().today).state.no_parking, {3: SAM, 4: SAM}, "and marks are kept, with who made them")
	var broken: Dictionary = land.saved().state
	broken.no_parking = {5: SAM, "6": SAM, 99: SAM, 7: 3, -1: SAM}
	t.eq(Homestead.new(broken, land.saved().today).state.no_parking, {5: SAM}, "and nonsense is dropped")


func test_is_marked(t):
	start()
	land.request(SAM, "no_parking", {"from": 20, "to": 20, "is_on": true})
	t.ok(Parking.is_marked(land.state, 20.5, "car"), "right on it")
	t.ok(Parking.is_marked(land.state, 22.4, "car"), "the back of the car over it")
	t.ok(not Parking.is_marked(land.state, 22.5, "car"), "just clear")
	t.ok(Parking.is_marked(land.state, 24.0, "semi"), "a semi's longer")


func test_cars_keep_off_no_parking(t):
	open_up(["wood"], {"wood": 50})
	land.request(SAM, "no_parking", {"from": 10, "to": 30, "is_on": true})
	for kind in ["car", "car", "truck", "semi"]:
		var one := land.traffic.add(true, kind, ["wood"])
		if until_parked(one):
			var half: float = Traffic.LENGTHS[kind] / 2.0
			t.ok(one.spot + half <= 10.0 or one.spot - half >= 31.0, "the %s kept off it: %.1f" % [kind, one.spot])
	t.ok(not land.traffic.vehicles.filter(func(one): return one.doing == Traffic.PARKED).is_empty(), "somebody still parked")


func test_bays_ignore_marks(t):
	open_up(["wood"], {"wood": 10})
	var bay := put_bay("parking_bay", 30)
	land.request(SAM, "no_parking", {"from": 0, "to": 43, "is_on": true})
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(until_parked(car), "it parked")
	t.eq(car.bay, bay, "in the bay")


func test_marked_everywhere_nobody_stops(t):
	open_up(["wood"], {"wood": 10})
	var was := Parking.capacity(land.state)
	land.request(SAM, "no_parking", {"from": 0, "to": 43, "is_on": true})
	t.eq(Parking.capacity(land.state), 0, "the count says so: was %d" % was)
	var car := land.traffic.add(true, "car", ["wood"])
	t.ok(not until_parked(car, 20.0), "it drove on")
	t.ok(land.today.no_space > 0, "and it's counted")


func test_the_count_follows_marks(t):
	open_up(["wood"], {"wood": 10})
	var was := Parking.capacity(land.state)
	land.request(SAM, "no_parking", {"from": 0, "to": 34, "is_on": true})
	t.ok(Parking.capacity(land.state) < was, "fewer fit: %d, was %d" % [Parking.capacity(land.state), was])


func test_the_truck_says_when_marks_shut_it_out(t):
	start()
	t.ok(Parking.has_room_for(land.state, "truck"), "room to begin with")
	land.request(SAM, "no_parking", {"from": 0, "to": Plot.SIZE.x - 1, "is_on": true})
	t.ok(not Parking.has_room_for(land.state, "truck"), "none once it's all marked")
	var truck := land.traffic.add(true, "truck")
	t.eq(land.traffic._why_no_room(truck, 20.0, true), Orders.NO_PARKING_MARKED, "and it says why")
	land.request(SAM, "no_parking", {"from": 0, "to": Plot.SIZE.x - 1, "is_on": false})
	t.eq(land.traffic._why_no_room(truck, 20.0, true), Orders.NO_PARKING, "with no marks it's something else")
	land.request(SAM, "no_parking", {"from": 0, "to": 0, "is_on": true})
	# Paths to the road every other column, so nowhere's left between them.
	for x in range(1, Plot.SIZE.x, 2):
		put("gravel_path", Vector2i(x, 0))
		put("gravel_path", Vector2i(x, 1))
	t.eq(land.traffic._why_no_room(truck, 20.0, true), Orders.NO_PARKING_PATHS, "a mark that isn't what's in the way gets no blame, and the paths do")
	land.request(SAM, "no_parking", {"from": 0, "to": Plot.SIZE.x - 1, "is_on": true})
	put_bay("parking_bay", 30)
	t.ok(Parking.has_room_for(land.state, "truck"), "a bay it fits gives it room")
	t.ok(not Parking.has_room_for(land.state, "semi"), "but not a semi")


# Paths to the road are kept clear by themselves.

func test_path_ends(t):
	start()
	clear_land()
	put("gravel_path", Vector2i(10, 0))
	put("gravel_path", Vector2i(10, 1))
	put("gravel_path", Vector2i(11, 0))
	put("stone_path", Vector2i(30, 1))
	t.eq(Parking.path_ends(land.state), {10: true}, "only where the path goes inland from the front row")
	t.ok(Parking.covers(Parking.kept_clear(land.state), 11.0, "car"), "across it")
	t.ok(not Parking.covers(Parking.kept_clear(land.state), 13.0, "car"), "beside it")
	for x in range(20, 30):
		put("deck", Vector2i(x, 0))
		put("deck", Vector2i(x, 1))
	t.eq(Parking.path_ends(land.state), {10: true, 25: true}, "a wide boardwalk only keeps its middle clear")


func test_cars_keep_off_paths_to_the_road(t):
	open_up(["wood"], {"wood": 50})
	for x in [17, 18]:
		for y in 3:
			put("gravel_path", Vector2i(x, y))
	var ends := Parking.path_ends(land.state)
	t.eq(ends.keys(), [17, 18], "a path two wide comes down to the road by the sign")
	for kind in ["car", "car", "truck"]:
		var one := land.traffic.add(true, kind, ["wood"])
		if until_parked(one):
			var half: float = Traffic.LENGTHS[kind] / 2.0
			for x: int in ends:
				t.ok(one.spot + half <= x or one.spot - half >= x + 1, "the %s kept off the path at %d: %.1f" % [kind, x, one.spot])
