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
