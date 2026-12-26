extends "res://tests/stocking_land.gd"

# Who wants what, wired into traffic: hungry drivers draw half of all the dishes, by the hour.


func _drivers(many: int, hour: float) -> Array:
	land.state.hour = hour
	var out := []
	for i in many:
		out.append(land.traffic.add_hungry().hungry)
	return out


func _share(drivers: Array, dish: String) -> float:
	return float(drivers.filter(func(wants): return dish in wants).size()) / drivers.size()


func test_hungry_drivers_want_half(t):
	kitchen()
	for wants in _drivers(50, 12.0):
		t.eq(wants.size(), Wanting.how_many(Dishes.ALL.size()), "half of the dishes")
		t.eq(wants.size(), 6, "six")
		for dish in wants:
			t.ok(dish in Dishes.ALL, "%s is a dish" % dish)
		var seen := {}
		for dish in wants:
			seen[dish] = true
		t.eq(seen.size(), wants.size(), "all different")


func test_tea_leans_hot(t):
	kitchen()
	land.traffic._luck.seed = 1234
	var want := Wanting.catches(["hot_chips"], Dishes.ALL, 18.0)
	t.ok(absf(want - 0.825) < 0.01, "the exact chance is %s" % want)
	var share := _share(_drivers(600, 18.0), "hot_chips")
	t.ok(share > 0.75 and share < 0.9, "about %s want hot chips at tea, got %s" % [want, share])


func test_lunch_leans_cold(t):
	kitchen()
	land.traffic._luck.seed = 99
	var want := Wanting.catches(["hot_chips"], Dishes.ALL, 13.0)
	var share := _share(_drivers(600, 13.0), "hot_chips")
	t.ok(absf(share - want) < 0.07, "about %s want hot chips at lunch, got %s" % [want, share])
	var cold := Wanting.catches(["garden_salad"], Dishes.ALL, 13.0)
	var salad := _share(_drivers(600, 13.0), "garden_salad")
	t.ok(absf(salad - cold) < 0.07, "about %s want a salad at lunch, got %s" % [cold, salad])
	t.ok(salad > share, "a salad is likelier than chips at lunch")


func test_four_cold_catch_everyone(t):
	kitchen()
	land.traffic._luck.seed = 7
	for hour in [8.0, 13.0, 18.0]:
		for wants in _drivers(200, hour):
			t.ok(wants.any(func(dish): return dish in Dishes.COLD), "wants a cold dish at %s: %s" % [hour, wants])


func test_given_wants_are_kept(t):
	kitchen()
	t.eq(land.traffic.add_hungry(["fruit_cup"]).hungry, ["fruit_cup"], "as given")


# A till that lists hot chips by name, with no hotbox in its zone, can't fetch them: nobody orders them.
func test_no_hotbox_no_hot_order(t):
	kitchen()
	land.state.hour = 18.0
	sell(counter, [])
	t.eq(land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true}), "", "listed by name")
	t.ok(Tills.list_of(land.state, counter).items.has("hot_chips"), "the till lists it")
	t.ok(not land.traffic._open_counters().has(counter), "but nobody can order it here")
	var driver := land.traffic.add_hungry(["hot_chips"])
	drive(20.0)
	t.ok(not driver.has("hungry_for"), "they drive on")
	t.ok(land.state.builds[counter].get("ticket") == null, "no ticket is made")
	# With a hotbox in the zone holding hot chips it's on.
	_clocks(18.0, 100.0)
	hot_chips_in(put("hotbox", Vector2i(24, 10)), 2, Ages.now + 8.0)
	t.ok(land.traffic._open_counters().get(counter, []).has("hot_chips"), "a hotbox of hot chips makes it orderable")
	_reset()


# Only hot chips listed by name, no hotbox: it's not on the menu, nobody cuts or brings for it, and the counter says so.
# There's a fryer by the table and potatoes in the zone, so only the missing hotbox stops it.
func test_hot_dish_with_no_hotbox_is_not_on_the_menu(t):
	shop()
	land.state.hour = 12.0
	sell(counter, [])
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	put("fryer", Vector2i(20, 15))
	fill(fridge, {"cut_chips": 1})
	fill(crate_in, {"potatoes": 4})
	t.eq(Tills.list_of(land.state, counter).items, ["hot_chips"], "the list keeps what was ticked")
	t.ok(Tills.menu(land.state, counter).is_empty(), "nothing on the menu")
	t.ok(not Tills.sells(land.state, counter).has("hot_chips"), "not sold")
	t.eq(Tills.why_shown_closed(land.state, counter), Tills.SELLS_NOTHING, "sells nothing yet")
	t.ok(not land.traffic._open_counters().has(counter), "no one orders")
	t.eq(Staff.wanted_dish(land, "Kim", land.state.builds[table]), "", "no chips cut for it")
	t.ok(not Stocking.menus(land.state).has(zone), "no menu to stock for")
	t.ok(not Stocking._cooks_with(land.state, Stocking._places(land.state)).get(zone, {}).has("potatoes"), "no potatoes brought")
	put("hotbox", Vector2i(24, 10))
	t.eq(Tills.menu(land.state, counter), ["hot_chips"], "with a hotbox it's on the menu")
	t.eq(Tills.why_shown_closed(land.state, counter), "", "and open")
	t.eq(Staff.wanted_dish(land, "Kim", land.state.builds[table]), "cut_chips", "chips are cut for it")
	t.ok(Stocking.menus(land.state).has(zone), "a menu to stock for")
	t.ok(Stocking._cooks_with(land.state, Stocking._places(land.state)).get(zone, {}).has("potatoes"), "potatoes brought")


func _clocks(hour: float, cook: float) -> void:
	land.state.hour = hour
	land.state.cook_clock = cook
	Ages.set_clock(land.state)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0
	Ages.cook_now = 0.0


# This hotbox holds this many hot chips, drying at this game hour, and nothing else.
func hot_chips_in(box: int, many: int, hot: float) -> void:
	var slots: Array = Bag.empty(Things.BUILDS.hotbox.slots)
	slots[0] = {"item": "hot_chips", "count": many, "day": Ages.today, "hot": hot}
	land.set_build(box, {"slots": slots})


# Every dish on, and an empty hotbox in the zone: the menu has the hot dishes, but nobody orders one until there's a hot plate
# to hand over, in the hotbox or in someone's hands. The cold dishes are ordered all along.
func test_hot_orders_only_with_hot_food_to_hand_over(t):
	kitchen()
	# Every season's dishes at once, with a second fridge to have the room for them.
	land.state.seasons_from = Seasons.NEVER
	put("fridge", Vector2i(27, 10))
	_clocks(18.0, 100.0)
	t.eq(land.request(SAM, "till_sells", {"id": counter, "what": Tills.EVERY_DISH, "is_on": true}), "", "Every dish on")
	fill(fridge, {"garden_salad": 2, "fruit_cup": 2})
	var box := put("hotbox", Vector2i(24, 10))
	t.eq(Tills.menu(land.state, counter), Dishes.ALL, "the menu has every dish")
	t.eq(land.traffic._open_counters()[counter], Dishes.COLD, "an empty hotbox: only the cold dishes are ordered")
	hot_chips_in(box, 2, Ages.now + 8.0)
	t.ok(land.traffic._open_counters()[counter].has("hot_chips"), "hot chips in the hotbox: ordered")
	t.ok(not land.traffic._open_counters()[counter].has("chicken_wings"), "but not wings")
	hot_chips_in(box, 2, Ages.now - 1.0)
	t.ok(not land.traffic._open_counters()[counter].has("hot_chips"), "dried out: not ordered")
	t.eq(land.traffic._open_counters()[counter], Dishes.COLD, "the cold ones still are")
	# A hot plate in a player's hands counts, the hotbox empty.
	land.set_build(box, {"slots": Bag.empty(Things.BUILDS.hotbox.slots)})
	land.set_person(SAM, {"plates": [{"dish": "chicken_wings", "cold_at": Ages.cook_now + 30.0}]})
	t.ok(land.traffic._open_counters()[counter].has("chicken_wings"), "wings in hand: ordered")
	t.ok(not land.traffic._open_counters()[counter].has("hot_chips"), "chips aren't")
	# Gone cold in their hands, it doesn't.
	land.set_person(SAM, {"plates": Plates.of(["chicken_wings"], {"cold_at": Ages.cook_now - 1.0})})
	t.ok(not land.traffic._open_counters()[counter].has("chicken_wings"), "cold wings: not ordered")
	_reset()


# A hot plate in a staff member's hands counts too, while it's hot.
func test_staff_hot_plate_makes_it_orderable(t):
	shop()
	_clocks(18.0, 100.0)
	land.request(SAM, "till_sells", {"id": counter, "what": Tills.EVERY_DISH, "is_on": true})
	put("hotbox", Vector2i(24, 10))
	var walker := worker("counter", counter)
	t.ok(not land.traffic._open_counters()[counter].has("hot_chips"), "nothing hot yet")
	walker.carries = "hot_chips"
	walker.plate = {"dish": "hot_chips", "day": Ages.today, "cold_at": Ages.cook_now + 30.0, "dries": Ages.now + 5.0}
	t.ok(land.traffic._open_counters()[counter].has("hot_chips"), "chips in their hands: ordered")
	walker.plate = {"dish": "hot_chips", "day": Ages.today, "cold_at": Ages.cook_now - 1.0, "dries": Ages.now + 5.0}
	t.ok(not land.traffic._open_counters()[counter].has("hot_chips"), "gone cold: not ordered")
	_reset()
