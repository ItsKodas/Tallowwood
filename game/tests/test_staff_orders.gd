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
