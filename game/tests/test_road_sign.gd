extends "res://tests/kitchen_land.gd"

# One road sign per plot, which everyone reads: hungry drivers decide there, the switch on it opens and closes the place,
# and REST AREA shows under it whenever there's a free seat somewhere nice.


func test_one_road_sign_per_plot(t):
	start()
	clear_land()
	var first := build(SAM, "sign", Vector2i(20, 1))
	give(SAM, Things.BUILDS.sign.cost)
	land._spots[SAM] = Vector2(41.0, 2.5)
	land._time += 1.0
	t.eq(land.request(SAM, "place", {"what": "sign", "cell": Vector2i(40, 1), "turn": 0}), Homestead.ONE_SIGN, "")
	var moved: Dictionary = land.state.builds[first].merged({"cell": Vector2i(40, 1)})
	t.eq(Homestead.why_not_there(land.state, moved, [], first), "", "moving the one you have is fine")

func test_a_planned_sign_counts(t):
	start()
	clear_land()
	land.state.wanted[land.state.next_id] = {"what": "sign", "cell": Vector2i(20, 1), "turn": 0, "by": SAM}
	t.eq(Homestead.why_not_there(land.state, {"what": "sign", "cell": Vector2i(40, 1), "turn": 0}, []), Homestead.ONE_SIGN, "")

func test_a_planned_sign_can_be_built(t):
	start()
	clear_land()
	var plan: int = land.state.next_id
	t.eq(land.request(SAM, "want", {"what": "sign", "cell": Vector2i(20, 1), "turn": 0}), "", "")
	t.eq(land.request(SAM, "want", {"what": "sign", "cell": Vector2i(40, 1), "turn": 0}), Homestead.ONE_SIGN, "one plan is enough")
	give(SAM, Things.BUILDS.sign.cost)
	land._spots[SAM] = Vector2(21.0, 2.5)
	land._time += 1.0
	t.eq(land.request(SAM, "start", {"id": plan}), "", "its own plan is no second sign")
	t.eq(land.state.builds.values().filter(func(b): return b.what == "sign").size(), 1, "")

func test_one_sign_can_never_wait(t):
	t.ok(not Homestead.ONE_SIGN in Carpentry.CAN_WAIT, "")

func test_no_hungry_driver_stops_without_a_sign(t):
	kitchen()
	land.change({"do": "build", "id": sign, "build": null})
	var car := land.traffic.add_hungry(["garden_salad"])
	drive(60.0)
	t.eq([land.today.stopped, car.hungry, car.has("hungry_for")], [0, [], false], "made up its mind: nothing to read")

# With the counter well down the road from the sign, it's the sign they decide at, within reading distance of it.
func test_hungry_drivers_decide_at_the_sign(t):
	kitchen()
	land.set_build(sign, {"cell": Vector2i(62, 1)})
	var sign_at := Plot.middle(Plot.area(land.state.builds[sign])).x
	t.ok(Plot.middle_of(land.state.builds[counter]).x + Traffic.READS_FROM < sign_at, "the counter's past where the sign can be read")
	var car := land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return car.get("ordered", "") != "")
	t.ok(car.x > sign_at - 1.0 and car.x <= sign_at + Traffic.READS_FROM, "decided reading the sign: x %s, sign %s" % [car.x, sign_at])
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(car.get("ordered", ""), "garden_salad", "chosen when they decided")
	t.eq(land.state.builds[counter].ticket.dish, "garden_salad", "")

func test_nobody_new_stops_while_closed(t):
	kitchen()
	land.request(SAM, "open_up", {"is_closed": true})
	var car := land.traffic.add_hungry(["garden_salad"])  # add_hungry skips _send_hungry: _think_about_eating must say no too
	drive(60.0)
	t.eq([land.today.stopped, land.traffic.shoppers.size(), car.hungry], [0, 0, []], "hungry drivers obey the switch now")

func test_resting_drivers_still_stop_while_closed(t):
	kitchen()
	land.state.hour = 21.0
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "bench", "cell": Vector2i(22, 3), "turn": 0, "left": 0, "by": SAM}})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "campfire", "cell": Vector2i(22, 5), "turn": 0, "left": 0, "by": SAM}})
	land.request(SAM, "open_up", {"is_closed": true})
	var car := land.traffic.add(true, "car")
	car.rests = true
	drive_until(func(): return land.traffic.shoppers.any(func(s): return s.doing == "sitting"))
	t.eq(land.today.stopped, 1, "")

func test_rest_area_shows_whenever_theres_a_free_good_seat(t):
	kitchen()
	land.state.hour = 21.0
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "bench", "cell": Vector2i(22, 3), "turn": 0, "left": 0, "by": SAM}})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "campfire", "cell": Vector2i(22, 5), "turn": 0, "left": 0, "by": SAM}})
	drive(1.5)
	t.eq(land.state.rest_open, true, "no board, no switch")
	land.change({"do": "build", "id": sign, "build": null})
	drive(1.5)
	t.eq(land.state.rest_open, false, "no sign, no rest area")

# Closing late in their wait still lets them be served, and past when they'd have run out of patience they've eaten.
func test_someone_queueing_is_served_after_closing(t):
	kitchen()
	var car := land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	land.request(SAM, "open_up", {"is_closed": true})
	drive(Dishes.PATIENCE - 10.0)
	t.ok(land.state.builds[counter].get("ticket") != null, "still taken")
	land.set_person(SAM, {"plates": ["garden_salad"]})
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	t.eq(land.kitchen.serve(SAM, counter), "", "")
	drive(20.0)
	t.eq([land.today.get("gave_up", 0), land.today.sold.get("garden_salad", {}).get("many", 0)], [0, 1], "")
	t.ok(land.traffic.shopper(car.id).get("carries", "") == "garden_salad" or land.traffic.shopper(car.id).get("doing", "back") in ["to_seat", "sitting", "to_eat", "eating", "back"], "off with it")

func test_a_list_change_after_deciding_still_gets_their_dish(t):
	kitchen()
	var car := land.traffic.add_hungry(["garden_salad"])
	drive_until(func(): return car.get("ordered", "") != "")
	land.request(SAM, "till_sells", {"id": counter, "what": "garden_salad", "is_on": false})
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq(land.state.builds[counter].ticket.dish, "garden_salad", "")

func test_an_old_rest_board_is_forgotten(t):
	start()
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "sign", "cell": Vector2i(20, 1), "turn": 0, "left": 0, "by": SAM, "rests": true}})
	var loaded := Homestead.new(land.state.duplicate(true), land.today.duplicate(true))
	t.ok(not loaded.state.builds[id].has("rests"), "")
	t.eq(land.request(SAM, "rest_board", {"id": id, "is_up": true}), Homestead.NONSENSE, "no board to put up")

# Only the roadside, with the counter well up the road from the sign: the hungry still reach the spots by the counter,
# further along than they could stop from where they read the sign.
func test_a_counter_up_the_road_from_the_sign_keeps_its_roadside(t):
	kitchen()
	land.set_build(sign, {"cell": Vector2i(4, 1)})
	var sign_at := Plot.middle(Plot.area(land.state.builds[sign])).x
	var counter_at: float = Plot.middle_of(land.state.builds[counter]).x
	# Nowhere to stop until well past the counter.
	land.change({"do": "no_parking", "from": 0, "to": int(counter_at) + 8, "is_on": true, "by": SAM})
	t.ok(Parking.usable(land.state, "car").is_empty() and Traffic.routable_spaces(LaneMap.of(land.state)) == 0, "only the roadside")
	var car := land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return car.doing == Traffic.PARKED or not car in land.traffic.vehicles), "it stopped or went")
	t.eq(car.get("hungry_for", 0), counter, "it stopped for a feed")
	t.ok(car.get("spot", 0.0) > sign_at + 16.0, "beyond the sign's reach: spot %s, sign %s" % [car.get("spot"), sign_at])
