extends "res://tests/restaurant_land.gd"

# Staff take orders, say what's run out, and carry the food out when it's quiet.


func hungry(wants := ["garden_salad"], dish := "") -> Dictionary:
	var car := land.traffic.add_hungry(wants)
	assert(drive_until(func(): return car.has("hungry_for"), 120.0))
	car.ordered = dish if dish != "" else wants[0]
	assert(drive_until(func(): return land.traffic.shopper(car.id).has("id"), 120.0))
	return land.traffic.shopper(car.id)


func test_a_counter_hand_takes_orders_without_fetching(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	var fetched := false
	for i in int(240.0 / 0.05):
		drive(0.05)
		fetched = fetched or (kim.doing == "fetching" and not kim.has("order"))
		if not order_of(one).is_empty():
			break
	t.eq([order_of(one).dish, fetched], ["garden_salad", false], "")


func test_when_its_quiet_the_counter_hand_carries_it_out(t):
	cafe([SAM], true, true)
	salads()
	worker("counter", counter, "Kim")
	hungry()
	t.ok(drive_until(func(): return land.today.sold.has("garden_salad"), 300.0), "")
	t.eq(land.state.money, Dishes.price("garden_salad") + MealOrders.TIP, "brought to the table")


func test_staff_say_when_its_out(t):
	cafe()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	fill(fridge, {"fruit_cup": 1})
	worker("counter", counter, "Kim")
	var one := hungry(["garden_salad", "fruit_cup"], "garden_salad")
	t.ok(drive_until(func(): return order_of(one).get("dish", "") == "fruit_cup", 240.0), "told at the till, chose again")


# Pre-flight C3: ordered while there were makings, so the order's taken, and out once the till's gone. Ash comes after,
# so she can't make a lot from those makings first.
func test_staff_leave_telling_to_us_when_the_till_is_gone(t):
	cafe()
	makings()
	var one := ordered()
	behind()
	t.eq(land.request(SAM, "take_down", {"id": counter}), "", "")
	land._spots[SAM] = AWAY
	fill(crate_in, {})
	var ash := handy("Ash")
	drive(10.0)
	t.eq([order_of(one).state, ash.get("telling", false), land.staff.orders_looked > 0], [MealOrders.OUT, false, true], "")


func test_a_hand_with_a_plate_let_go_puts_it_back(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order"), 300.0), "")
	land.request(SAM, "staff_set", {"name": "Kim", "fields": {"job": "stocker"}})
	drive(1.1)
	t.eq([order_of(one).by, Bag.count(land.state.builds[fridge].slots, "garden_salad"), kim.has("order"), land.staff.is_free(kim)],
		["", 5, false, true], "")


func test_a_players_pickup_leaves_a_staff_order_alone(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.get("order", 0) == one.id and kim.doing == "fetching", 300.0), "")
	hold()
	t.eq(order_of(one).by, "", "Kim's on it")


# Task 5's staff branch of claim: the plate in hand claims the order, from the fridge it came out of.
func test_the_plate_in_hand_claims_the_order(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order"), 300.0), "")
	t.eq([kim.order, order_of(one).by, kim.from, land.service._from.get(one.id, 0), land.staff.is_free(kim)],
		[one.id, "Kim", fridge, fridge, false], "")


# Review of Task 5: one of us serves the customer Kim's carrying to. The order's gone, so the plate goes back.
func test_a_player_serving_kims_customer_sends_her_plate_back(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order"), 300.0), "")
	t.eq(hold(), "", "")
	beside(one)
	t.eq(land.request(SAM, "bring", {"id": one.id}), "", "")
	drive(1.0)
	t.eq([order_of(one), kim.carries, kim.has("order"), Bag.count(land.state.builds[fridge].slots, "garden_salad")], [{}, "", false, 4],
		"one gone to the customer, Kim's back in the fridge")
	t.eq(land.state.money, Dishes.price("garden_salad"), "paid once")


# Taken by Sam, carried by a Whatever's needed hand.
func test_a_whatever_needed_hand_carries_it_out(t):
	cafe([SAM], true, true)
	salads()
	var one := ordered()
	var ash := handy("Ash")
	var claimed := false
	for i in int(120.0 / 0.05):
		drive(0.05)
		claimed = claimed or order_of(one).get("by", "") == "Ash"
		if order_of(one).is_empty():
			break
	t.eq([order_of(one), claimed, ash.has("order"), land.state.money], [{}, true, false, Dishes.price("garden_salad") + MealOrders.TIP], "")


# Out of it where they wait: a Whatever's needed hand walks over and says so, and they choose again.
func test_a_whatever_needed_hand_tells_them_where_they_wait(t):
	cafe()
	land.request(SAM, "till_sells", {"id": counter, "what": "fruit_cup", "is_on": true})
	fill(fridge, {"fruit_cup": 2})
	makings()
	var one := ordered(["garden_salad", "fruit_cup"], "garden_salad")
	fill(crate_in, {})
	drive(2.1)
	t.eq(order_of(one).state, MealOrders.OUT, "")
	var ash := handy("Ash")
	var told := false
	for i in int(60.0 / 0.05):
		drive(0.05)
		told = told or ash.get("telling", false)
		if order_of(one).get("dish", "") == "fruit_cup":
			break
	t.eq([order_of(one).get("dish", ""), told], ["fruit_cup", true], "")


# Task 6's hook: tell looks again first, and a dish that can be made now isn't out. They let it go.
func test_a_dish_makeable_again_isnt_told(t):
	cafe()
	makings()
	var one := ordered()
	fill(crate_in, {})
	drive(2.1)
	var ash := handy("Ash", Staff.ANYWHERE, Vector2(5.5, 20.5))
	t.ok(drive_until(func(): return ash.get("telling", false), 60.0), "off to tell")
	makings()
	t.ok(drive_until(func(): return not ash.has("order"), 60.0), "")
	t.eq([order_of(one).dish, order_of(one).state, ash.get("telling", false)], ["garden_salad", MealOrders.MAKE, false], "")


# The till's taken down while she's on her way to tell them: that's left for us now.
func test_the_till_gone_on_the_way_to_tell(t):
	cafe()
	makings()
	var one := ordered()
	fill(crate_in, {})
	drive(2.1)
	var ash := handy("Ash", Staff.ANYWHERE, Vector2(5.5, 20.5))
	t.ok(drive_until(func(): return ash.get("telling", false), 60.0), "off to tell")
	behind()
	t.eq(land.request(SAM, "take_down", {"id": counter}), "", "")
	land._spots[SAM] = AWAY
	drive(20.0)
	t.eq([order_of(one).get("dish", ""), order_of(one).get("state", ""), ash.has("order")], ["garden_salad", MealOrders.OUT, false], "")


func test_a_hand_working_elsewhere_leaves_it(t):
	cafe()
	salads()
	var other := till_selling(["pumpkins"], Vector2i(44, 4))
	var elsewhere := Zones.zone_of(land.state, other)
	var one := ordered()
	var ash := handy("Ash", elsewhere)
	drive(10.0)
	t.eq([ash.has("order"), order_of(one).by, land.staff.orders_looked > 0], [false, "", true], "")


# Two hands never go for the same order.
func test_one_hand_an_order(t):
	cafe()
	salads()
	var one := ordered()
	var ash := handy("Ash")
	var jo := handy("Jo")
	t.ok(drive_until(func(): return ash.has("order") or jo.has("order"), 30.0), "")
	var first := ash if ash.has("order") else jo
	var second := jo if first == ash else ash
	t.eq([first.order, land.staff._next_order(second, land.state.staff[second.name])], [one.id, 0], "")


func test_going_home_drops_the_order(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order"), 300.0), "")
	land.state.hour = 17.0
	drive(0.5)
	t.eq([kim.has("order"), kim.get("telling", false), kim.carries, Bag.count(land.state.builds[fridge].slots, "garden_salad")],
		[false, false, "", 5], "")
	drive(0.5)
	t.eq(order_of(one).by, "", "")


# Nobody's waiting for food: nobody looks.
func test_no_orders_no_looking(t):
	cafe()
	salads()
	worker("counter", counter, "Kim")
	handy("Ash")
	drive(10.0)
	t.eq(land.staff.orders_looked, 0, "")


func test_where_to_hand_it_over(t):
	cafe([SAM], true, true)
	salads()
	var one := ordered()
	t.ok(drive_until(func(): return land.traffic.shopper(one.id).get("doing", "") == "sitting", 60.0), "")
	t.eq(land.traffic.customer_spot(one.id), land.traffic.shopper(one.id).seat.front, "at their seat")
	t.eq(land.traffic.customer_spot(12345), null, "gone")


# A Whatever's needed hand with nothing else to do looks every step while orders wait, so a look is kept cheap: 18 Ready
# orders (about the most at ten players), none in her zone, best of five.
func test_looking_for_an_order_is_cheap(t):
	cafe()
	var elsewhere := Zones.zone_of(land.state, till_selling(["pumpkins"], Vector2i(44, 4)))
	var ash := handy("Ash", elsewhere)
	var orders := {}
	for i in 18:
		var order := MealOrders.entry("garden_salad", counter, "counter", Plot.middle_of(land.state.builds[counter]), zone, i + 1)
		order.merge({"state": MealOrders.READY, "plate": fridge}, true)
		orders[5000 + i] = order
	land.state.meal_orders = orders
	var best := INF
	for round in 5:
		var began := Time.get_ticks_usec()
		for i in 100:
			land.staff._next_order(ash, land.state.staff.Ash)
		best = minf(best, (Time.get_ticks_usec() - began) / 100.0)
	print("  a look at 18 orders took %d us (bar 40)" % best)
	t.eq(land.staff._next_order(ash, land.state.staff.Ash), 0, "")
	t.ok(best < 40.0, "")


# Review I1: Kim's out with a plate when the next diner reaches the front. She's serving the till still, so no bell; she
# takes the order once she's back.
func test_a_diner_at_the_front_while_kim_carries_rings_no_bell(t):
	cafe([SAM], true, true)
	salads()
	var next := held_shopper()
	var kim := worker("counter", counter, "Kim")
	hungry()
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order"), 300.0), "")
	# Held out there with the plate, so the diner's at the front while she's away.
	kim.wait = 1e9
	land.take_changes()
	land.traffic.shoppers.append(next)
	t.ok(drive_until(func(): return land.state.builds[counter].get("ticket") != null, 120.0), "at the front")
	t.eq(land.take_changes().filter(func(c): return c.do == "bell").size(), 0, "no bell")
	kim.wait = 0.0
	t.ok(drive_until(func(): return not order_of(next).is_empty(), 120.0), "Kim's back and takes it")


# Review I1: a goods buyer queues for Kim while she carries, never off to the honesty box.
func test_a_goods_buyer_waits_for_kim_while_she_carries(t):
	cafe([SAM], true, true)
	salads()
	fill(crate_in, {"wood": 20})
	land.request(SAM, "till_sells", {"id": counter, "what": "wood", "is_on": true})
	land.traffic.else_roll = 0.9
	var box := till_selling(["wood"], Vector2i(26, 8))
	var kim := worker("counter", counter, "Kim")
	hungry()
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order"), 300.0), "")
	kim.wait = 1e9
	t.ok(land.traffic.could_serve(counter), "Kim could serve there")
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	var went := false
	var queued := 0.0
	for i in int(180.0 / 0.05):
		drive(0.05)
		went = went or land.traffic.shopper(car.id).get("doing", "") == "to_box"
		var ticket: Variant = land.state.builds[counter].get("ticket")
		if ticket != null and ticket.has("item"):
			queued += 0.05
			if queued >= 3.0:
				break
	t.eq([queued >= 3.0, went, land.state.builds[box].get("coins", 0)], [true, false, 0], "waited in the queue")
	kim.wait = 0.0
	t.ok(drive_until(func(): return land.today.sold.has("wood"), 120.0), "sold at the counter")


# Review I1: on her way to the fridge, nothing in hand yet, Kim's called back the moment someone queues.
func test_on_the_way_to_the_fridge_kim_is_called_back(t):
	cafe()
	salads()
	var next := held_shopper()
	var kim := worker("counter", counter, "Kim")
	var one := hungry()
	t.ok(drive_until(func(): return kim.get("order", 0) == one.id and kim.doing == "fetching", 300.0), "")
	kim.wait = 1e9
	land.traffic.shoppers.append(next)
	t.ok(drive_until(func(): return land.state.builds[counter].get("waiting", 0) > 0 or land.state.builds[counter].get("ticket") != null, 60.0), "")
	kim.wait = 0.0
	drive(0.1)
	t.eq([kim.has("order"), kim.carries, order_of(one).by, order_of(one).state, Bag.count(land.state.builds[fridge].slots, "garden_salad")],
		[false, "", "", MealOrders.READY, 5], "let go, nothing taken")
	t.ok(drive_until(func(): return not order_of(next).is_empty(), 60.0), "back to take the order")


# Review I2: a customer staff can't walk to is left alone until something changes, and she gets on with restocking.
func test_a_customer_she_cant_get_to_is_left_for_restocking(t):
	cafe()
	salads()
	till_selling(["pumpkins"], Vector2i(24, 4))
	out_back(Vector2i(33, 8), {"pumpkins": 40})
	var one := ordered()
	t.ok(drive_until(func(): return land.traffic.shopper(one.id).get("doing", "") == "awaiting", 60.0), "standing")
	var cell := Vector2i(land.traffic.shopper(one.id).stand.floor())
	for side in Plot.SIDES:
		piece(Edges.between(cell, cell + side), "timber_wall")
	var ash := handy("Ash")
	t.ok(drive_until(func(): return ash.has("trip"), 30.0), "off restocking")
	t.eq([order_of(one).state, order_of(one).by, ash.get("unreachable", {}).has(one.id), Bag.count(land.state.builds[fridge].slots, "garden_salad")],
		[MealOrders.READY, "", true, 5], "")


# Review M1: taking an order works the orders out, so it's the step's one slow look.
func test_taking_an_order_is_the_steps_slow_look(t):
	cafe()
	salads()
	var kim := worker("counter", counter, "Kim")
	at_front()
	kim.seen = land.state.builds[counter].ticket.id
	land.staff._planned = true
	land.staff._counter(kim, counter, land.state.builds[counter])
	t.ok(land.state.builds[counter].get("ticket") != null, "not in a step that's had its look")
	land.staff._planned = false
	land.staff._counter(kim, counter, land.state.builds[counter])
	t.eq([land.state.builds[counter].get("ticket"), land.staff._planned], [null, true], "")


# Final review I1: the only salad's in Sam's hands, so nobody tells them it's out.
func test_staff_dont_tell_while_one_of_us_holds_it(t):
	cafe()
	salads(1)
	hold()
	var one := ordered()
	worker("counter", counter, "Kim")
	var ash := handy("Ash")
	drive(10.0)
	t.eq([order_of(one).dish, order_of(one).by, ash.get("telling", false)], ["garden_salad", SAM, false], "")


# Final review M1: a hot plate going cold on the way loses Kim the order, as it would one of us, and goes back.
func test_a_plate_gone_cold_on_the_way_lets_the_order_go(t):
	cafe()
	var hotbox := put("hotbox", Vector2i(22, 10))
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 2, "day": Ages.today, "hot": Ages.now + 600.0}] + Bag.empty(7)})
	var kim := worker("counter", counter, "Kim")
	var one := hungry(["hot_chips"])
	t.ok(drive_until(func(): return kim.carries != "" and kim.has("order") and not kim.way.is_empty(), 300.0), "on the way")
	t.eq(order_of(one).by, "Kim", "")
	Ages.cook_now = kim.plate.cold_at + 1.0
	drive(0.25)
	t.eq([order_of(one).get("by", ""), kim.carries, kim.get("order", 0)], ["", "", 0], "")
	_reset_ages()
