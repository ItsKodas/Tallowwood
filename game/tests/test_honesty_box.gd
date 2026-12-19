extends "res://tests/helper.gd"

# Goods buyers pick up a look-alike at the crate, walk to the honesty box and drop the cash in. The goods leave the crate
# when they pay.

var box := 0


# A sign, a crate holding these and an honesty box on Everything here between them. Nobody drives past unless they're
# added, and everyone walks at one speed. Gives the crate's id.
func a_box_stall(goods: Dictionary) -> int:
	start()
	clear_land()
	land.traffic.lively = false
	land.traffic._until_next = [1e9, 1e9]
	var crate := build(SAM, "crate", Vector2i(24, 3))
	if not goods.is_empty():
		give(SAM, goods)
		land.request(SAM, "store_all", {"id": crate})
	build(SAM, "sign", Vector2i(20, 1))
	box = till_selling([], Vector2i(22, 3))
	land.take_changes()
	return crate


func box_coins() -> int:
	return land.state.builds[box].get("coins", 0) if land.state.builds.has(box) else 0


func buyer_is(doing: String) -> Callable:
	return func(): return land.traffic.shoppers.any(func(s): return s.doing == doing)


func test_box_share_is_80_15_5(t):
	t.eq([Traffic.box_share(0.0), Traffic.box_share(0.79)], [1.0, 1.0], "80% pay in full")
	t.eq([Traffic.box_share(0.80), Traffic.box_share(0.94)], [0.5, 0.5], "15% pay half")
	t.eq([Traffic.box_share(0.95), Traffic.box_share(0.999)], [0.0, 0.0], "5% pay nothing")


func test_a_buyer_pays_at_the_box(t):
	var crate := a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive(60.0)
	t.eq([box_coins(), land.state.money], [16, 0], "in the box, not the wallet")
	t.eq(land.today.sold, {"wood": {"many": 4, "paid": 16}}, "counted when the cash goes in")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 6, "")


func test_half_pay_rounds_down(t):
	a_box_stall({"wood": 10})
	land.traffic.box_roll = 0.9
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 3
	drive(60.0)
	t.eq(box_coins(), 6, "3 wood at $4, half")


func test_nobody_paying_still_counts_the_sale(t):
	a_box_stall({"wood": 10})
	land.traffic.box_roll = 0.99
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive(60.0)
	t.eq([box_coins(), land.today.sold.wood.many], [0, 4], "")


func test_a_box_sale_changes_no_money(t):
	a_box_stall({"wood": 10})
	land.take_changes()
	land.traffic.add(true, "car", ["wood"])
	drive(60.0)
	var changes := land.take_changes()
	t.eq(changes.filter(func(c): return c.do == "money"), [], "")
	var sales := changes.filter(func(c): return c.do == "sale")
	t.eq([sales.size(), sales[0].get("in_box", false) if not sales.is_empty() else false], [1, true], "one sale, at the box")


func test_goods_leave_at_payment_not_pickup(t):
	var crate := a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(buyer_is("to_box"))
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 10, "a look-alike in their hands")
	t.eq(land.traffic.shoppers[0].carries, "wood", "carried where everyone can see")


func test_two_buyers_never_buy_the_last_stack_twice(t):
	a_box_stall({"wood": 4})
	for i in 2:
		var car := land.traffic.add(true, "car", ["wood"])
		car.many = 4
	drive(120.0)
	t.eq(land.today.sold.wood.many, 4, "")


func test_a_friend_taking_the_last_means_oh_youre_out(t):
	var crate := a_box_stall({"wood": 4})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(buyer_is("to_box"))
	land.set_build(crate, {"slots": Bag.empty(4)})
	land.take_changes()
	drive(30.0)
	t.ok(land.take_changes().any(func(c): return c.do == "says" and c.words == Traffic.OUT), "")
	t.eq([land.today.get("gave_up", 0), land.today.sold.get("wood")], [0, null], "not giving up, nothing sold")


func test_a_box_taken_down_sends_them_home_with_nothing(t):
	var crate := a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(buyer_is("to_box"))
	land.change({"do": "build", "id": box, "build": null})
	drive_until(func(): return land.traffic.shoppers.all(func(s): return s.doing == "back" and s.carries == ""))
	t.eq([land.today.get("gave_up", 0), Bag.count(land.state.builds[crate].slots, "wood"), land.today.sold], [0, 10, {}], "")
	t.eq(land.traffic.carried_goods(), {}, "nothing counted as carried any more")


func test_a_box_taken_down_while_they_stand_at_it(t):
	var crate := a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(buyer_is("at_box"))
	land.change({"do": "build", "id": box, "build": null})
	drive_until(func(): return land.traffic.shoppers.all(func(s): return s.doing == "back" and s.carries == ""))
	t.eq([land.today.get("gave_up", 0), Bag.count(land.state.builds[crate].slots, "wood"), land.today.sold], [0, 10, {}], "")
	t.eq(land.traffic.carried_goods(), {}, "")


func test_a_box_moved_while_they_walk_to_it(t):
	a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(buyer_is("to_box"))
	land.change({"do": "build", "id": box, "build": land.state.builds[box].merged({"cell": Vector2i(22, 6)}, true)})
	land.traffic.has_moved(box)
	drive_until(func(): return box_coins() > 0)
	t.ok(land.traffic.shopper(car.id).at.distance_to(Vector2(22.5, 6.5)) < 1.2, "paid where it is now")


func test_only_unpaid_look_alikes_count_as_carried(t):
	var crate := a_box_stall({"wood": 10})
	var zone := Zones.zone_of(land.state, crate)
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(buyer_is("to_box"))
	t.eq(land.traffic.carried_goods(), {zone: {"wood": 4}}, "")
	t.eq(land.traffic.carried_goods(car.id), {}, "not their own")
	drive_until(func(): return box_coins() > 0)
	t.eq(land.traffic.carried_goods(), {}, "paid for: in the crate count no longer")


func test_the_box_is_swept_into_the_wallet_before_wages(t):
	a_box_stall({})
	land.set_build(box, {"coins": 50, "notes": ["Ta."]})
	land.state.staff = {"Mick": {"look": 1, "start": 9.0, "end": 17.0, "job": "stocker", "post": 0, "worked": 8.0}}
	land.end_day()
	t.eq([land.state.money, land.state.staff.has("Mick")], [2, true], "$50 in, $48 wages out, nobody left")
	t.eq([box_coins(), land.state.builds[box].notes], [0, ["Ta."]], "the notes stay in the box")


func test_box_notes_have_no_pronouns(t):
	t.ok(Traffic.BOX_NOTES.size() >= 5 and Traffic.BOX_NOTES.size() <= 8, "five to eight")
	for line: String in Traffic.BOX_NOTES:
		for word in [" he ", " she ", " they ", " his ", " her ", " their "]:
			t.ok(not word in " %s " % line.to_lower(), line)


# Served at a counter (Task 6): the same taking, and the money goes straight into the wallet.
func test_sell_goods_takes_nearest_the_till_and_pays_the_wallet(t):
	var crate := a_box_stall({"wood": 10})
	land.take_changes()
	t.eq(land.sell_goods("wood", 4, box, SAM), 4, "")
	var changes := land.take_changes()
	var sale: Array = changes.filter(func(c): return c.do == "sale")
	t.eq([land.state.money, Bag.count(land.state.builds[crate].slots, "wood")], [16, 6], "")
	t.eq([sale.size(), sale[0].by, sale[0].paid, sale[0].has("in_box")], [1, SAM, 16, false], "")
	t.eq(land.today.sold, {"wood": {"many": 4, "paid": 16}}, "")


func test_box_sale_keeps_back_what_is_kept(t):
	var crate := a_box_stall({"wood": 10})
	land.state.keeps["wood"] = 8
	t.eq(land.box_sale("wood", 4, box, 1.0), 2, "only the spare two")
	t.eq([box_coins(), Bag.count(land.state.builds[crate].slots, "wood")], [8, 8], "")


func test_stock_in_adds_up_the_zone_shop_storage(t):
	var crate := a_box_stall({"wood": 10})
	var zone := Zones.zone_of(land.state, crate)
	t.eq([Tills.stock_in(land.state, zone, "wood"), Tills.stock_in(land.state, zone, "stone"), Tills.stock_in(land.state, 0, "wood")], [10, 0, 0], "")


# A zone with no honesty box pays at its counter: nothing leaves the shelf until it's handed over there.
func test_with_no_box_they_pay_at_the_counter(t):
	var crate := a_box_stall({"wood": 10})
	land.change({"do": "build", "id": box, "build": null})
	var counter := till_selling([], Vector2i(22, 3), "counter")
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "the counter sells it")
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(func(): return land.state.builds[counter].get("ticket") != null)
	t.eq([land.state.money, Bag.count(land.state.builds[crate].slots, "wood")], [0, 10], "a look-alike to the counter")
	t.eq(land.kitchen.serve(SAM, counter), "", "")
	t.eq([land.state.money, Bag.count(land.state.builds[crate].slots, "wood")], [16, 6], "")


# What's in a box when it's taken down goes into the wallet, in one money change.
func test_coins_in_a_box_taken_down_go_into_the_wallet(t):
	a_box_stall({})
	land.set_build(box, {"coins": 12, "notes": ["Ta."]})
	land.take_changes()
	land.change({"do": "build", "id": box, "build": null})
	var money := land.take_changes().filter(func(c): return c.do == "money")
	t.eq([land.state.money, money.size()], [12, 1], "")


func test_a_box_moved_while_they_stand_at_it(t):
	a_box_stall({"wood": 10})
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive_until(buyer_is("at_box"))
	land.change({"do": "build", "id": box, "build": land.state.builds[box].merged({"cell": Vector2i(22, 6)}, true)})
	land.traffic.has_moved(box)
	t.eq(land.traffic.shopper(car.id).doing, "to_box", "they walk over to it")
	drive_until(func(): return box_coins() > 0)
	t.ok(land.traffic.shopper(car.id).at.distance_to(Vector2(22.5, 6.5)) < 1.2, "paid where it is now")


# Once a driver's paid into the box, the guide moves on, though the wallet's still empty.
func test_the_guide_moves_on_once_the_box_has_money(t):
	a_box_stall({"wood": 10})
	t.eq(Guide.next(land.state).back().get("words", ""), "Keep gathering. Drivers will stop.", "nobody's paid yet")
	land.set_build(box, {"coins": 4})
	t.ok(Guide.next(land.state).back().get("words", "") != "Keep gathering. Drivers will stop.", "a driver's paid")
