extends "res://tests/kitchen_land.gd"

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
		t.eq(wants.size(), 3, "three")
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
	t.ok(absf(want - 0.764) < 0.01, "the exact chance is %s" % want)
	var share := _share(_drivers(600, 18.0), "hot_chips")
	t.ok(share > 0.68 and share < 0.84, "about %s want hot chips at tea, got %s" % [want, share])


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
	# With a hotbox in the zone it's on.
	put("hotbox", Vector2i(24, 10))
	t.ok(land.traffic._open_counters().get(counter, []).has("hot_chips"), "a hotbox makes it orderable")


# Only hot chips listed by name, no hotbox: it's not on the menu, nobody cuts or brings for it, and the counter says so.
func test_hot_dish_with_no_hotbox_is_not_on_the_menu(t):
	kitchen()
	land.state.hour = 12.0
	sell(counter, [])
	land.request(SAM, "till_sells", {"id": counter, "what": "hot_chips", "is_on": true})
	t.eq(Tills.list_of(land.state, counter).items, ["hot_chips"], "the list keeps what was ticked")
	t.ok(Tills.menu(land.state, counter).is_empty(), "nothing on the menu")
	t.ok(not Tills.sells(land.state, counter).has("hot_chips"), "not sold")
	t.eq(Tills.why_shown_closed(land.state, counter), Tills.SELLS_NOTHING, "sells nothing yet")
	t.ok(not land.traffic._open_counters().has(counter), "no one orders")
	t.ok(Staff.wanted_dish(land, "Kim", land.state.builds[table]) != "hot_chips", "no chips cut for it")
	var zone := Zones.zone_of(land.state, counter)
	t.ok(not Stocking.menus(land.state).has(zone), "no menu to stock for")
	t.ok(not Stocking._cooks_with(land.state, Stocking._places(land.state)).get(zone, {}).has("potatoes"), "no potatoes brought")
	put("hotbox", Vector2i(24, 10))
	t.eq(Tills.menu(land.state, counter), ["hot_chips"], "with a hotbox it's on the menu")
	t.eq(Tills.why_shown_closed(land.state, counter), "", "and open")
