extends "res://tests/helper.gd"

# Ordering out of the phone book, and the truck that brings it.


func open_up(money := 500) -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.state.money = money
	land.state.hour = 10.0


func order(goods: Dictionary, way := Pages.STANDARD, from := "seeds") -> String:
	return land.request(SAM, "order", {"from": from, "goods": goods, "way": way})


func wait_for(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.orders.step(0.05)
		land.traffic.step(0.05)


func pallets() -> Array:
	return land.state.builds.values().filter(func(one): return one.what == "pallet")


func test_it_comes_the_next_day(t):
	open_up()
	t.eq(order({"radish_seeds": 30, "tomato_seeds": 5}), "", "")
	t.eq(land.state.money, 500 - 30 - 20 - 8, "paid, with one fee for all of it")
	wait_for(30.0)
	t.eq(pallets().size(), 0, "not today")
	land.state.day += 1
	land.state.hour = 8.1
	wait_for(60.0)
	t.eq(pallets().size(), 1, "a pallet by the road")
	t.eq([Bag.count(pallets()[0].slots, "radish_seeds"), Bag.count(pallets()[0].slots, "tomato_seeds"), land.state.orders], [30, 5, {}], "with all of it on")


func test_what_cant_be_ordered(t):
	open_up(20)
	t.eq(order({"tomato_seeds": 4}), Orders.TOO_DEAR, "the fee counts")
	t.eq(order({}), Homestead.NONSENSE, "")
	t.eq(order({"radish_seeds": -5}), Homestead.NONSENSE, "")
	t.eq(order({"bricks": 1}), Homestead.NONSENSE, "Dot doesn't sell bricks")
	t.eq(order({"radish_seeds": 1}, "yesterday"), Homestead.NONSENSE, "")
	t.eq(land.state.money, 20, "nothing was taken")


func test_calling_it_off(t):
	open_up()
	order({"radish_seeds": 10})
	var id: int = land.state.orders.keys()[0]
	t.eq(land.request(JO, "cancel_order", {"id": id}), "", "")
	t.eq([land.state.money, land.state.orders], [500, {}], "all of it comes back")
	t.eq(land.request(JO, "cancel_order", {"id": id}), Homestead.GONE, "but only once")


func test_a_truck_caught_by_the_night_comes_back(t):
	open_up()
	order({"radish_seeds": 10}, Pages.EXPRESS)
	var id: int = land.state.orders.keys()[0]
	land.state.hour = 13.1
	wait_for(1.5)
	t.ok(land.state.orders[id].is_out, "it's on the road")
	t.eq(land.request(SAM, "cancel_order", {"id": id}), Orders.ON_ITS_WAY, "too late now")
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	land = Homestead.new(save.state, save.today)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.traffic._until_next = [1e9, 1e9]
	t.eq(pallets().size(), 0, "the game was closed before it got here")
	wait_for(60.0)
	t.eq([pallets().size(), land.state.orders], [1, {}], "and it still comes, once")


# Nothing in the phone book can be sold straight on, or made into something that can, for more than it cost.
func test_no_money_for_nothing(t):
	for from in Pages.BUSINESSES:
		for item in Pages.BUSINESSES[from].sells:
			var cost: int = Pages.BUSINESSES[from].sells[item]
			t.ok(cost > Things.ITEMS[item].get("price", 0), "%s for $%d" % [item, cost])
			for made in Things.RECIPES:
				if Things.RECIPES[made].takes.keys() == [item]:
					var recipe: Dictionary = Things.RECIPES[made]
					t.ok(cost * recipe.takes[item] > recipe.gives * Things.ITEMS[made].get("price", 0), "%s made into %s" % [item, made])


func test_a_bigger_backpack_from_cols(t):
	open_up()
	t.eq(order({"day_pack": 1}, Pages.STANDARD, "camping"), "", "")
	t.eq(land.state.money, 500 - 40 - 15, "")
	land.state.day += 1
	land.state.hour = 10.1
	wait_for(60.0)
	var id: int = land.state.builds.keys().filter(func(key): return land.state.builds[key].what == "pallet")[0]
	land.stand(SAM, Plot.middle_of(land.state.builds[id]) + Vector2(0.0, 1.0))
	t.eq(land.request(SAM, "fetch", {"id": id, "slot": 0, "many": 1}), "", "off the pallet")
	var slot: int = land.state.people[SAM].bar.find_custom(func(stack): return stack != null and stack.item == "day_pack")
	t.eq(land.request(SAM, "wear_pack", {"list": "bar", "slot": slot, "item": "day_pack"}), "", "")
	t.eq([land.state.people[SAM].back, land.state.people[SAM].pack.size(), land.state.people[SAM].bar[slot]], ["day_pack", 12, {"item": "small_pack", "count": 1}], "worn, and the old one's in the hotbar")
	t.ok(not "day_pack" in Things.GOODS, "drivers don't buy backpacks")
