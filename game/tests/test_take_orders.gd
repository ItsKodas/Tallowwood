extends "res://tests/restaurant_land.gd"

# At a Take orders only till the customer orders, pays nothing yet, and waits for it.


func test_taking_an_order_needs_no_plate(t):
	cafe()
	salads()
	var one := at_front()
	t.eq(land.state.builds[counter].ticket.get("order", false), true, "")
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "no plate in hand")
	var order := order_of(one)
	t.eq([order.dish, order.till, order.kind, order.zone, order.by], ["garden_salad", counter, "counter", zone, ""], "")
	t.eq([order.state, order.plate], [MealOrders.READY, fridge], "worked out at once, not at the next recheck")
	t.eq([land.state.money, land.today.sold.has("garden_salad")], [0, false], "paid when it arrives")
	t.eq([land.state.builds[counter].get("ticket"), land.state.builds[counter].served_by], [null, SAM], "the queue moves on")


func test_goods_are_still_paid_at_the_till(t):
	cafe()
	fill(crate_in, {"wood": 20})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.else_roll = 0.9
	land.traffic.add(true, "car", ["wood"]).many = 4
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 240.0), "")
	behind()
	land.request(SAM, "serve", {"id": counter})
	t.eq([land.state.money, land.state.get("meal_orders", {})], [16, {}], "")


func test_they_stand_by_the_till(t):
	cafe()
	salads()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "awaiting", 60.0), "")
	t.ok(one.at.distance_to(Dishes.queue_spots(land.state, land.state.builds[counter])[0]) <= 3.5, "")
	t.eq([order_of(one).where, order_of(one).seated], ["Standing by the counter", false], "")


# Player review 4: a crowd with no seats spreads out to 7 tiles before anyone shares a tile.
func test_a_crowd_spreads_out_standing(t):
	cafe()
	var till: Dictionary = land.state.builds[counter]
	var queue := Dishes.queue_spots(land.state, till).map(func(spot): return Vector2i(spot.floor()))
	var first: Vector2 = Dishes.queue_spots(land.state, till)[0]
	var taken := {}
	for i in 25:
		var spot := land.traffic._stand_spot(till, taken)
		var tile := Vector2i(spot.floor())
		t.ok(not taken.has(tile) and not tile in queue, "%d: %s" % [i, tile])
		t.ok(spot.distance_to(first) <= 7.5, "%d within 7" % i)
		taken[tile] = true


# Pre-flight P5: each order keeps where its till's queue started, so with the till gone they still stand round there.
func test_with_the_till_gone_they_stand_where_its_queue_was(t):
	cafe()
	salads()
	var one := ordered()
	var first: Vector2 = Dishes.queue_spots(land.state, land.state.builds[counter])[0]
	t.eq(order_of(one).queue_at, first, "kept when it's taken")
	behind()
	t.eq(land.request(SAM, "take_down", {"id": counter}), "", "")
	t.eq(land.traffic.wait_for_food(one.id, counter), {"where": "Standing by the counter", "seated": false}, "")
	t.ok(drive_until(func(): return one.doing == "awaiting", 60.0), "")
	t.ok(one.stand.distance_to(first) <= 3.5, "%s" % one.stand)
	t.ok(land.traffic._stand_spot({}, {}, first).distance_to(first) <= 3.5, "")


func test_the_mode_is_kept_from_the_sign(t):
	cafe()
	salads()
	var car := land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return car.has("hungry_for"), 60.0), "decided at the sign")
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 240.0), "")
	t.eq(land.state.builds[counter].ticket.get("order", false), true, "served as if nothing changed")


func test_take_and_serve_is_unchanged(t):
	cafe([SAM], false)
	salads()
	at_front()
	behind()
	t.eq(land.request(SAM, "serve", {"id": counter}), Dishes.NO_PLATE, "")


func test_states_follow_the_fridge(t):
	cafe()
	makings()
	var one := ordered()
	t.eq([order_of(one).state, order_of(one).station], [MealOrders.MAKE, table], "")
	salads(1)
	drive(1.1)
	t.eq([order_of(one).state, order_of(one).plate], [MealOrders.READY, fridge], "")


func test_service_rests_with_no_orders(t):
	cafe()
	var passes: int = land.service.passes
	drive(5.0)
	t.eq(land.service.passes, passes, "nothing worked out with nothing ordered")


func test_a_hot_dish_can_be_ordered_with_no_hot_plate_yet(t):
	cafe()
	var hotbox := put("hotbox", Vector2i(22, 10))
	assert(Zones.zone_of(land.state, hotbox) == zone)
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	t.ok("hot_chips" in land.traffic._open_counters().get(counter, []), "")
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	t.ok(not "hot_chips" in land.traffic._open_counters().get(counter, []), "Take and serve keeps the hot food rule")


# Review focus 3, and builder review C1: kitchen()'s zone is an auto zone, which goes with the counter.
func test_orders_outlive_their_till_and_its_zone(t):
	cafe()
	makings()
	var one := ordered()
	behind()
	land.request(SAM, "take_down", {"id": counter})
	t.eq(land.state.zones.has(zone), false, "")
	salads()
	drive(2.1)
	t.eq([order_of(one).state, order_of(one).plate, order_of(one).where], [MealOrders.READY, fridge, "Standing by the counter"], "")


func test_switching_back_keeps_the_waiting_orders(t):
	cafe()
	salads()
	var one := ordered()
	land.request(SAM, "till_orders", {"id": counter, "takes_orders": false})
	drive(1.1)
	t.eq(order_of(one).state, MealOrders.READY, "")
	at_front()
	t.eq(land.state.builds[counter].ticket.has("order"), false, "the next customer is Take and serve")


# Review focus 4. Task 5 adds a plate held for the order, and that it's saved as claimed.
func test_orders_end_with_the_day_and_never_load(t):
	cafe()
	salads()
	var one := ordered()
	var save := land.saved()
	t.ok(save.state.meal_orders.has(one.id), "saved as it is")
	var loaded := Homestead.new(save.state.duplicate(true), save.today)
	t.eq(loaded.state.meal_orders, {}, "the customers don't load, so nor do their orders")
	land.end_day()
	t.eq(land.state.meal_orders, {}, "")


# Whoever gives up or goes home takes their order with them.
func test_going_home_takes_the_order_off(t):
	cafe()
	salads()
	var one := ordered()
	land.traffic.head_back(one)
	t.eq([land.state.meal_orders.has(one.id), one.has("awaits"), one.has("stand")], [false, false, false], "")
