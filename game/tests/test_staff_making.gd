extends "res://tests/restaurant_land.gd"

# Prep and Whatever's needed hands make what's ordered first, with no more slow looks than before.


func test_prep_staff_make_whats_ordered_first(t):
	cafe()
	# The crate has four slots, so the fruit's in the fridge with the one salad.
	fill(crate_in, {"lettuces": 2, "tomatoes": 2, "radishes": 2})
	fill(fridge, {"garden_salad": 1, "strawberries": 4, "pineapples": 1})
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	# wanted_dish alone would make fruit cups (none in the fridge, one salad). The first order holds the one salad, so
	# the second is Make it from the moment it's taken: that's what Pat makes.
	ordered(["garden_salad"])
	var two := ordered(["garden_salad"])
	assert(order_of(two).state == MealOrders.MAKE)
	worker("prep", table, "Pat")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).has("Pat"), 60.0), "")
	t.eq(land.state.prepping.Pat.dish, "garden_salad", "the ordered dish, not the emptiest")


func test_whatevers_needed_takes_makes_and_carries(t):
	cafe()
	makings()
	var ash := handy("Ash")
	var car := land.traffic.add_hungry(["garden_salad"])
	t.ok(drive_until(func(): return not land.state.meal_orders.is_empty(), 240.0), "took it")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).get("Ash", {}).get("dish", "") == "garden_salad", 120.0), "made it")
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 300.0), "and carried it out")


# Builder review I6: a full fridge refuses the batch, so the hand gets on with something else, asking once per change.
# The fridge is filled to within its room (fill asserts it fits): eight stacks of fruit cups leave no slot for a salad.
func test_a_full_fridge_doesnt_stall_the_prep_hand(t):
	cafe()
	makings()
	fill(fridge, {"fruit_cup": 150})
	assert(Kitchen.fridge_room(land.state, land.state.builds[table], "garden_salad") == 0)
	var one := ordered()
	assert(order_of(one).state == MealOrders.MAKE)
	worker("prep", table, "Pat")
	var looks := land.staff.make_looks
	for i in int(5.0 / 0.05):
		var slow: int = land.staff.make_looks + land.staff.trips.plans_made + land.staff.asks_made
		drive(0.05)
		t.ok(land.staff.make_looks + land.staff.trips.plans_made + land.staff.asks_made - slow <= 1, "one slow look a step")
	t.ok(land.staff.make_looks - looks >= 1, "it was looked at")
	t.ok(land.staff.make_looks - looks <= 2, "asked once, not every step: %d" % (land.staff.make_looks - looks))
	t.ok(not land.state.get("prepping", {}).has("Pat") or land.state.prepping.Pat.dish != "garden_salad", "")


# Task 7 found plan_marker moves on every slot change, a plate put back included. A refused look is remembered against
# what it read (the fridges and what the table cooks from), so plates going in and out of another store never bring it
# back every step, while room made in the fridge does.
func test_a_refused_order_is_looked_at_again_when_its_fridge_changes(t):
	cafe()
	makings()
	fill(fridge, {"fruit_cup": 150})
	var other := put("fridge", Vector2i(40, 30))
	var one := ordered()
	assert(order_of(one).state == MealOrders.MAKE)
	worker("prep", table, "Pat")
	drive(3.0)
	var looks := land.staff.make_looks
	t.ok(looks >= 1, "looked")
	# Somewhere it never read, changing every step: the plan marker moves on, but the look isn't had again.
	for i in int(5.0 / 0.05):
		fill(other, {"fruit_cup": 1 + i % 2})
		drive(0.05)
	t.eq(land.staff.make_looks, looks, "not looked at again for a change it doesn't read")
	# Room in its fridge: made now.
	fill(fridge, {"fruit_cup": 20})
	t.ok(drive_until(func(): return land.state.get("prepping", {}).get("Pat", {}).get("dish", "") == "garden_salad", 30.0), "made once there's room")


# A lot just finished: until the orders are worked out again and see its plates, nobody starts the same dish over.
func test_a_finished_lot_isnt_made_again_before_its_plates_are_seen(t):
	cafe()
	fill(crate_in, {"lettuces": 4, "tomatoes": 4, "radishes": 4})
	var one := ordered()
	assert(order_of(one).state == MealOrders.MAKE)
	worker("prep", table, "Pat")
	t.ok(drive_until(func(): return land.state.get("prepping", {}).has("Pat"), 30.0), "on it")
	land.service.rests = true
	t.ok(drive_until(func(): return not land.state.get("prepping", {}).has("Pat"), 120.0), "made")
	# The orders aren't worked out again while the service rests, so the order still says Make it.
	assert(order_of(one).state == MealOrders.MAKE)
	drive(3.0)
	t.ok(not land.state.get("prepping", {}).has("Pat"), "not made over again")
	land.service.rests = false
	drive(3.0)
	t.eq(order_of(one).state, MealOrders.READY, "")


# Staff never fry: a fried order waits for one of us, and the Prep hand makes something else.
func test_a_fried_order_isnt_made_by_staff(t):
	cafe()
	t.eq(land.service.make_next(table), "", "nothing ordered")
	land.change({"do": "meal_order", "id": 777, "order": MealOrders.entry("hot_chips", counter, "counter",
		Plot.middle_of(land.state.builds[counter]), zone, 1).merged({"state": MealOrders.MAKE, "station": table}, true)})
	t.eq(land.service.make_next(table), "", "never at a prep table")


# make_next: the oldest Make it order the table could make, not one someone's making in its zone already.
func test_make_next_names_the_oldest_nobody_is_making(t):
	cafe()
	var at := Plot.middle_of(land.state.builds[counter])
	land.change({"do": "meal_order", "id": 701, "order": MealOrders.entry("fruit_cup", counter, "counter", at, zone, 2).merged({"state": MealOrders.MAKE, "station": table}, true)})
	land.change({"do": "meal_order", "id": 702, "order": MealOrders.entry("garden_salad", counter, "counter", at, zone, 1).merged({"state": MealOrders.MAKE, "station": table}, true)})
	land.change({"do": "meal_order", "id": 703, "order": MealOrders.entry("pumpkin_wrap", counter, "counter", at, zone, 0).merged({"state": MealOrders.READY, "plate": fridge}, true)})
	t.eq(land.service.make_next(table), "garden_salad", "the oldest Make it")
	land.change({"do": "prepping", "name": SAM, "job": {"id": table, "dish": "garden_salad", "by_hand": true, "took": 0.0, "lot": 1}})
	t.eq(land.service.make_next(table), "fruit_cup", "the salad's being made")
	var far := put("prep_table", Vector2i(60, 30))
	t.eq(land.service.make_next(far), "", "a table in no zone, not the station")


# Builder review I11: 1b's four-hands test, with an order at each till to make. Everything that would let a hand skip
# the work is reset each run, and the counts check the work was done. The first step isn't timed: it builds the zones'
# index and the stations' lists, as in 1b.
func test_staff_with_orders_are_quick(t):
	full_land()
	land.state.hour = 12.0
	for spot in Dishes.serving_spots(land.state):
		land.set_build(spot, {"till": Tills.list_of(land.state, spot).merged({"takes_orders": true}, true)})
	for name in ["Ash", "Bo", "Cy", "Di"]:
		handy(name)
	var n := 0
	for spot in Dishes.serving_spots(land.state):
		n += 1
		var spot_zone := Zones.zone_of(land.state, spot)
		var order := MealOrders.entry("fruit_cup", spot, land.state.builds[spot].what, Plot.middle_of(land.state.builds[spot]), spot_zone, n)
		order.merge({"state": MealOrders.MAKE, "station": Zones.prep_tables_in(land.state, spot_zone)[0]}, true)
		land.change({"do": "meal_order", "id": 90000 + n, "order": order})
	var warm := 1 << 30
	for i in 6:
		land.state.prepping = {}
		land.staff._unmade.clear()
		for one in land.staff.walkers:
			one.plan_in = 0.0
			one.marker = -1
			one.wait = 0.0
			for field in ["table", "looking", "order", "telling"]:
				one.erase(field)
			land.staff.trips.put_away_now(one)
		var looked: int = land.staff.orders_looked
		var made: int = land.staff.make_looks
		var slow: int = land.staff.make_looks + land.staff.trips.plans_made + land.staff.asks_made
		var began := Time.get_ticks_usec()
		land.staff.step(0.05)
		if i > 0:
			warm = mini(warm, Time.get_ticks_usec() - began)
		t.ok(land.staff.orders_looked - looked >= 4, "every hand looked at the orders")
		t.eq(land.staff.make_looks - made, 1, "a make look each step")
		t.eq(land.staff.make_looks + land.staff.trips.plans_made + land.staff.asks_made - slow, 1, "one slow look a step")
	# 1b's bar for four hands (6 ms budget): the orders add only reads of state.meal_orders, and a make look is the one
	# slow look in place of a plan.
	print("  four hands with orders took %d us warm (budget 6 ms)" % warm)
	t.ok(warm < 12000, "warm under 12 ms: %d us" % warm)
