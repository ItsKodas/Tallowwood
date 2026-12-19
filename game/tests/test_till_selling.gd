extends "res://tests/helper.gd"

# Goods sell from tills' lists: never from the road sign, a stockpile or the back store.


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)


func put(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}})
	if Things.BUILDS[what].has("slots"):
		land.set_build(id, {"slots": Bag.empty(Things.BUILDS[what].slots)})
	return id


# A finished stockpile holding these.
func put_pile(what: String, cell: Vector2i, goods: Dictionary) -> int:
	var id := put(what, cell)
	var slots: Array = land.state.builds[id].slots.duplicate(true)
	for item in goods:
		Bag.put(slots, item, goods[item])
	land.set_build(id, {"slots": slots})
	return id


# A road sign, a crate of wood and stone, and a box that sells only wood.
func a_stall() -> int:
	start()
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic.lively = false
	build(SAM, "sign", Vector2i(20, 1))
	var crate := build(SAM, "crate", Vector2i(24, 3))
	give(SAM, {"wood": 10, "stone": 5})
	land.request(SAM, "store_all", {"id": crate})
	till_selling(["wood"], Vector2i(22, 3))
	return crate


func test_drivers_buy_whats_on_a_tills_list(t):
	var crate := a_stall()
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "stone isn't on the list")
	var car := land.traffic.add(true, "car", ["wood"])
	car.many = 4
	drive(60.0)
	t.eq(land.today.sold, {"wood": {"many": 4, "paid": 16}}, "")
	t.eq(Bag.count(land.state.builds[crate].slots, "wood"), 6, "")


func test_the_sign_has_no_list(t):
	a_stall()
	var sign: Dictionary = land.state.builds.values().filter(func(b): return b.what == "sign")[0]
	t.ok(not sign.has("sells"), "")
	t.eq(land.request(SAM, "paint", {"id": 1, "sells": ["wood"]}), Homestead.NONSENSE, "")


func test_stockpiles_never_sell(t):
	start()
	clear_land()
	till_selling([], Vector2i(22, 3))
	var pile := put_pile("wood_stockpile", Vector2i(24, 3), {"wood": 40})
	t.eq(Homestead.on_offer(land.state), {}, "Everything here never reaches into a stockpile")
	t.eq(Homestead.can_spare(land.state, "wood", pile), 0, "")
	t.eq(land.sell("wood", 1, pile, Vector2(24, 3)), 0, "")


func test_the_back_store_never_sells(t):
	start()
	clear_land()
	till_selling([], Vector2i(22, 3))
	var crate := put_pile("crate", Vector2i(60, 40), {"wood": 10})
	t.eq(Zones.zone_of(land.state, crate), 0, "far from the box")
	t.eq(Homestead.on_offer(land.state), {}, "")
	t.eq(Homestead.can_spare(land.state, "wood", crate), 0, "")


func test_open_and_keep_from_anywhere(t):
	a_stall()
	land._spots[SAM] = Vector2(70.0, 50.0)
	t.eq(land.request(SAM, "open_up", {"is_closed": true}), "", "")
	t.eq([land.state.is_closed, Homestead.on_offer(land.state)], [true, {}], "")
	land.request(SAM, "open_up", {"is_closed": false})
	t.eq(land.request(SAM, "keep", {"item": "wood", "many": 4}), "", "")
	t.eq(land.state.keeps.wood, 4, "")


func test_carried_goods_count_as_gone(t):
	var crate := a_stall()
	var zone := Zones.zone_of(land.state, crate)
	t.eq(Homestead.on_offer(land.state, {zone: {"wood": 10}}), {}, "")
	t.eq(Homestead.can_spare(land.state, "wood", crate, {zone: {"wood": 3}}), 7, "")
	land.request(SAM, "keep", {"item": "wood", "many": 4})
	t.eq(Homestead.can_spare(land.state, "wood", crate, {zone: {"wood": 3}}), 3, "keep and carried both")


func test_a_closed_counter_sells_nothing(t):
	var crate := a_stall()
	var counter := till_selling(["stone"], Vector2i(23, 5), "counter")
	t.eq(Homestead.on_offer(land.state).keys(), ["wood", "stone"], "")
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
	t.eq(Homestead.on_offer(land.state).keys(), ["wood"], "")
	t.eq(Homestead.can_spare(land.state, "stone", crate), 5, "a till switched off still leaves it for sale elsewhere")
	t.eq(land.sell("stone", 1, crate, Vector2(24, 3)), 0, "")


func test_storage_nearest_the_first_till_comes_first(t):
	start()
	clear_land()
	var far := put_pile("crate", Vector2i(28, 3), {"wood": 5})
	var near := put_pile("crate", Vector2i(23, 3), {"wood": 5})
	till_selling(["wood"], Vector2i(22, 3))
	t.eq(Homestead.on_offer(land.state), {"wood": [near, far]}, "")


# Shop storage.
func test_shop_storage_leaves_out_fridges_and_stockpiles(t):
	start()
	clear_land()
	var box := till_selling([], Vector2i(22, 3))
	var crate := put("crate", Vector2i(23, 3))
	put("fridge", Vector2i(21, 3))
	put_pile("wood_stockpile", Vector2i(22, 5), {"wood": 5})
	var zone := Zones.zone_of(land.state, box)
	t.eq(Tills.shop_storage(land.state, zone), [crate], "")


func test_shop_storage_is_nearest_first(t):
	start()
	clear_land()
	var box := till_selling([], Vector2i(22, 3))
	var far := put("crate", Vector2i(25, 3))
	var near := put("crate", Vector2i(21, 3))
	var zone := Zones.zone_of(land.state, box)
	t.eq(Tills.shop_storage(land.state, zone, Plot.middle_of(land.state.builds[box])), [near, far], "")
	t.eq(Tills.shop_storage(land.state, zone), [far, near], "lowest id first without from")


func test_the_back_store_has_no_shop_storage(t):
	start()
	clear_land()
	put("crate", Vector2i(60, 40))
	t.eq(Tills.shop_storage(land.state, 0), [], "")


# With a sign and storage but no till anywhere, the guide asks for one.
func test_the_guide_asks_for_a_till(t):
	a_stall()
	var box: int = land.state.next_id - 1
	t.eq(land.state.builds[box].what, Tills.BOX, "")
	land.state.money = 0
	var says := func(): return " ".join(Guide.next(land.state).filter(func(part): return part.has("words")).map(func(part): return part.words))
	t.ok(not "honesty box" in says.call(), says.call())
	land.change({"do": "build", "id": box, "build": null})
	t.ok("Build an honesty box near your storage" in says.call(), says.call())
