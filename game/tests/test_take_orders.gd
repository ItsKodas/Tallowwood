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


# Review I1: a busy lunch's crowd never stands behind the counter, where whoever serves goes, or in the kitchen, nor where
# whoever serves stands, and can walk to every spot from the front of the queue.
func test_a_crowd_stays_on_the_customers_side(t):
	cafe()
	var till: Dictionary = land.state.builds[counter]
	var middle := Plot.middle_of(till)
	var back := Dishes.behind(land.state, till) - middle
	var first: Vector2 = Dishes.queue_spots(land.state, till)[0]
	var taken := {}
	for i in 30:
		var spot := land.traffic._stand_spot(till, taken)
		var tile := Vector2i(spot.floor())
		t.ok((spot - middle).dot(back) <= 0.0, "%d: %s is on the customers' side" % [i, tile])
		t.ok(tile != Vector2i(Dishes.behind(land.state, till).floor()), "%d" % i)
		t.ok(Plot.way(Vector2i(first.floor()), {tile: true}, land.in_the_way()) != null, "%d: %s can be walked to" % [i, tile])
		t.ok(not taken.has(tile), "%d: %s" % [i, tile])
		taken[tile] = true


# Review I1: a tile just across a wall is nearer as the crow flies, but a long way round, so it's never picked.
func test_nobody_stands_across_a_wall(t):
	cafe()
	for y in range(-2, 16):
		piece(Edges.between(Vector2i(24, y), Vector2i(25, y)), "timber_wall")
	var till: Dictionary = land.state.builds[counter]
	var first: Vector2 = Dishes.queue_spots(land.state, till)[0]
	assert(Plot.way(Vector2i(first.floor()), {Vector2i(25, 7): true}, land.in_the_way()) == null or \
		Plot.way(Vector2i(first.floor()), {Vector2i(25, 7): true}, land.in_the_way()).size() > 7, "the wall's a long way round")
	var taken := {}
	for i in 20:
		var tile := Vector2i(land.traffic._stand_spot(till, taken).floor())
		t.ok(tile.x <= 24, "%d: %s" % [i, tile])
		taken[tile] = true


# Review M4: an order that hasn't changed isn't sent again.
func test_only_changed_orders_are_sent(t):
	cafe()
	salads()
	var one := ordered()
	land.take_changes()
	drive(5.0)
	t.ok(land.service.passes > 0, "")
	t.eq(land.take_changes().filter(func(change): return change.do == "meal_order").size(), 0, "")
	t.ok(order_of(one).state == MealOrders.READY, "")


# Review M3: taking an order sends it once, worked out.
func test_an_order_is_sent_once_worked_out(t):
	cafe()
	salads()
	var one := at_front()
	behind()
	land.take_changes()
	land.request(SAM, "serve", {"id": counter})
	var sent := land.take_changes().filter(func(change): return change.do == "meal_order")
	t.eq(sent.size(), 1, "")
	t.eq([sent[0].id, sent[0].order.state], [one.id, MealOrders.READY], "")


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
	t.ok(land.traffic._stand_spot({}, {}, order_of(one)).distance_to(first) <= 3.5, "")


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


# Review focus 4, with a plate held for the order, saved as claimed.
func test_orders_end_with_the_day_and_never_load(t):
	cafe()
	salads()
	var one := ordered()
	t.eq(hold(), "", "")
	t.eq(order_of(one).by, SAM, "")
	var save := land.saved()
	t.ok(save.state.meal_orders.has(one.id), "saved as it is")
	t.eq(save.state.meal_orders[one.id].by, SAM, "saved as claimed")
	var loaded := Homestead.new(save.state.duplicate(true), save.today)
	t.eq(loaded.state.meal_orders, {}, "the customers don't load, so nor do their orders")
	land.end_day()
	t.eq(land.state.meal_orders, {}, "")
	t.eq(land.traffic.shoppers.filter(func(one): return one.has("awaits")), [], "nobody's left waiting")


# Whoever gives up or goes home takes their order with them.
func test_going_home_takes_the_order_off(t):
	cafe()
	salads()
	var one := ordered()
	land.traffic.head_back(one)
	t.eq([land.state.meal_orders.has(one.id), one.has("awaits"), one.has("stand")], [false, false, false], "")


func test_ordered_outside_they_sit_nearest_the_till(t):
	cafe([SAM], true, true)
	salads()
	put("picnic_table", Vector2i(40, 20))
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	t.eq([one.seat.id, one.get("awaits", false)], [seat, true], "the nearer table")
	t.eq([order_of(one).where, order_of(one).seated], ["Table outside", true], "")


func test_ordered_inside_they_sit_in_that_building(t):
	cafe([SAM], true, true)
	var stump := in_a_room_with_a_stump()
	salads()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	t.eq([one.seat.id, order_of(one).where], [stump, "Inside"], "")
	var two := ordered()
	t.ok(drive_until(func(): return two.doing == "sitting", 60.0), "")
	t.eq(two.seat.id, seat, "the stump's taken: outside")


func test_waiting_patience_and_ring(t):
	cafe([SAM], true, true)
	salads()
	var one := ordered()
	t.eq(one.patience_of, MealOrders.WAITS, "the table's not at a good spot")
	var rings: PackedFloat32Array = land.traffic.packed().rings
	t.eq([int(rings[0]), Traffic.carried(int(rings[1]))], [one.id, "garden_salad"], "")


func test_they_give_up_and_their_order_comes_off(t):
	cafe([SAM], true, true)
	makings()
	var one := ordered()
	var gave_up: int = land.today.get("gave_up", 0)
	t.ok(drive_until(func(): return order_of(one).is_empty(), MealOrders.WAITS + 30.0), "")
	t.eq([one.doing in ["back", "gone"], land.today.gave_up], [true, gave_up + 1], "")


# Review focus 1.
func test_a_seat_taken_while_waiting_moves_them(t):
	cafe([SAM], true, true)
	makings()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	var patience: float = one.patience
	land.change({"do": "build", "id": seat, "build": null})
	drive(0.5)
	t.eq([one.get("awaits", false), order_of(one).where, order_of(one).seated], [true, "Standing by the counter", false], "")
	t.ok(one.patience <= patience, "the ring carries on")



# Fix round 1 ruling: the closest seating area wins. A good spot far off doesn't beat a plain table by the till.
func test_the_nearest_seat_beats_a_good_spot_far_off(t):
	cafe([SAM], true, true)
	salads()
	var good := put("picnic_table", Vector2i(34, 14))
	put("planter", Vector2i(37, 14))
	put("birdbath", Vector2i(34, 17))
	assert(Rest.score(land.state, Plot.middle_of(land.state.builds[good]), 12.0) >= Rest.GOOD)
	var one := ordered()
	t.eq([one.seat.id, one.patience_of], [seat, MealOrders.WAITS], "")


# ...but a good spot no more than 3 tiles further off than the nearest is taken over it, and waiting there is longer.
func test_a_good_spot_near_the_nearest_wins(t):
	cafe([SAM], true, true)
	salads()
	var good := put("picnic_table", Vector2i(30, 8))
	put("planter", Vector2i(36, 6))
	put("birdbath", Vector2i(36, 9))
	var middle := Plot.middle_of(land.state.builds[counter])
	assert(Rest.score(land.state, Plot.middle_of(land.state.builds[good]), 12.0) >= Rest.GOOD)
	assert(Rest.score(land.state, Plot.middle_of(land.state.builds[seat]), 12.0) < Rest.GOOD)
	assert(Plot.middle_of(land.state.builds[good]).distance_to(middle) - Plot.middle_of(land.state.builds[seat]).distance_to(middle) < 2.5)
	var one := ordered()
	t.eq(one.seat.id, good, "")
	t.eq([one.patience, one.patience_of], [MealOrders.WAITS + Dishes.PATIENCE_SEAT, MealOrders.WAITS + Dishes.PATIENCE_SEAT], "")


# Fix round 1: a seat inside is a good spot only for what's in its building. A planter and a birdbath just outside the
# wall don't count...
func test_outdoor_comforts_dont_make_an_inside_seat_good(t):
	cafe()
	in_a_room_with_a_stump()
	put("planter", Vector2i(19, 4))
	put("birdbath", Vector2i(19, 6))
	salads()
	var one := ordered()
	t.eq([one.seat.get("is_good", true), one.patience_of], [false, MealOrders.WAITS], "")


# ...and the same inside do.
func test_indoor_comforts_make_an_inside_seat_good(t):
	cafe()
	in_a_room_with_a_stump()
	put("planter", Vector2i(25, 3))
	put("birdbath", Vector2i(25, 5))
	salads()
	var one := ordered()
	t.eq([one.seat.get("is_good", false), one.patience_of], [true, MealOrders.WAITS + Dishes.PATIENCE_SEAT], "")


# Nobody waits on a seat behind the counter, in the kitchen, nor on one too far off: they stand.
func test_no_seat_behind_the_counter_or_far_off(t):
	cafe()
	salads()
	var stump := put("stump", Vector2i(24, 10))
	assert(Zones.zone_of(land.state, stump) == zone)
	put("picnic_table", Vector2i(50, 20))
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "awaiting", 60.0), "")
	t.eq([one.seat, order_of(one).seated], [{}, false], "")


# Whoever gives up leaves the seat for someone else.
func test_giving_up_frees_the_seat(t):
	cafe([SAM], true, true)
	makings()
	var one := ordered()
	t.ok(drive_until(func(): return one.doing == "sitting", 60.0), "")
	t.eq(land.state.get("visitors_on", {}).has(seat), true, "")
	one.patience = 0.01
	drive(0.1)
	t.eq([one.doing, one.seat, land.traffic._taken_seats(), land.state.visitors_on], ["back", {}, {}, {}], "")


# Review I1: choosing a seat on a crew's whole land, with 24 picnic tables round a counter, takes under 1 ms a pick: the
# free seats listed, scored and one picked, and the words for where it is. The way there (Plot.way) isn't barred here:
# it's the pathfinder every walk in the game pays, about 1.3 ms of the whole pick, which is printed for the record.
func test_choosing_a_seat_is_quick(t):
	full_land()
	var state := land.state
	# Room below zone 2's square for the tables, keeping 6000 builds.
	var cleared := 0
	for id in state.builds.keys():
		var cell: Vector2i = state.builds[id].cell
		if cell.x >= 10 and cell.x <= 45 and cell.y >= 16 and cell.y <= 34 and state.builds[id].what in ["fence", "light_post", "crate", "planter"]:
			state.builds.erase(id)
			cleared += 1
	for k in cleared:
		Homestead.apply(state, {"do": "build", "id": state.next_id, "build": {"turn": 0, "left": 0, "by": SAM, "what": "fence", "cell": Vector2i(50 + k % 38, 50 + (k / 38) % 18)}})
	var placed := 0
	for y in range(20, 34, 4):
		for x in range(12, 46, 4):
			if placed < 24:
				Homestead.apply(state, {"do": "build", "id": state.next_id, "build": {"turn": 0, "left": 0, "by": SAM, "what": "picnic_table", "cell": Vector2i(x, y)}})
				placed += 1
	for x in range(14, 46, 8):
		Homestead.apply(state, {"do": "build", "id": state.next_id, "build": {"turn": 0, "left": 0, "by": SAM, "what": "planter", "cell": Vector2i(x, 22)}})
	Zones.changed()
	land._in_the_way = null
	var till_id := 0
	for id in state.builds:
		if state.builds[id].what == "counter" and state.builds[id].cell == Vector2i(30, 10):
			till_id = id
	var till: Dictionary = state.builds[till_id]
	var first: Vector2 = Dishes.queue_spots(state, till)[0]
	var middle := Plot.middle_of(till)
	var zone_of_till := Zones.zone_at(state, Zones.cell_of(state, till))
	var one := {"id": 999999, "at": first, "seat": {}, "doing": "queued", "wait": 0.0, "way": []}
	land.in_the_way()
	var choosing := 1e9
	var whole := 1e9
	var cold := 0.0
	var picked := {}
	for i in 6:
		# Taking an order changes the till, as take_order does.
		land.set_build(till_id, {"served_by": "Kim %d" % i})
		till = state.builds[till_id]
		var began := Time.get_ticks_usec()
		var lists: Array = land.traffic._seat_lists(first, middle, zone_of_till)
		var outside: Array = lists[-1][0]
		var scores := {}
		picked = land.traffic._pick_seat(outside, {}, middle, scores)
		land.traffic._seat_score(picked, {}, scores)
		MealOrders.where_words(state, picked, "counter")
		var took := (Time.get_ticks_usec() - began) / 1000.0
		one.merge({"at": first, "seat": {}, "doing": "queued"}, true)
		began = Time.get_ticks_usec()
		land.traffic._wait_somewhere(one, till, "counter")
		var all := (Time.get_ticks_usec() - began) / 1000.0
		# The first works out Rest's lists. Then best of five.
		if i == 0:
			cold = took
		else:
			choosing = minf(choosing, took)
			whole = minf(whole, all)
	print("  choosing a seat on a full land: %.2f ms (the first %.2f ms); the whole pick, way and all: %.2f ms" % [choosing, cold, whole])
	t.ok(not picked.is_empty() and not one.seat.is_empty(), "a table was found")
	t.eq(one.seat.id, picked.id, "the same table")
	t.ok(choosing < 1.0, "%.2f ms" % choosing)
