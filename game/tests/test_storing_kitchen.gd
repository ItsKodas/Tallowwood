extends "res://tests/kitchen_land.gd"

# Setups and the fridge: what goes back in by hand.


func test_a_salad_fridge_refuses_a_wrap_plate(t):
	kitchen()
	land.request(SAM, "paste_takes", {"ids": [fridge], "takes": {"tags": [], "items": ["garden_salad"]}})
	t.eq(land.state.builds[fridge].takes.items, ["garden_salad"], "set up for salad")
	land.set_person(SAM, {"plates": Plates.of(["garden_salad", "pumpkin_wrap"])})
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "the salad goes in")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 1, "salad in")
	t.eq(Bag.count(land.state.builds[fridge].slots, "pumpkin_wrap"), 0, "wrap not")
	t.eq(Plates.dishes(land.state.people[SAM]), ["pumpkin_wrap"], "wrap still in hand")
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), Homestead.WONT_TAKE, "only the wrap left")


func test_dishes_go_to_the_fridge_that_wants_them(t):
	kitchen()
	var other := put("fridge", Vector2i(21, 10))
	land.request(SAM, "paste_takes", {"ids": [fridge], "takes": {"tags": [], "items": ["fruit_cup"]}})
	var order := Kitchen.fridges(land.state, land.state.builds[table])
	t.ok(order.find(fridge) < order.find(other), "the fruit cup fridge is the nearer")
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "started")
	# Players make a lot by hand, so finish it the way the strip does.
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(land.request(SAM, "prep_done", {"id": table, "dish": "garden_salad", "again": false}), "", "made by hand")
	t.eq([Bag.count(land.state.builds[fridge].slots, "garden_salad"), Bag.count(land.state.builds[other].slots, "garden_salad")], [0, Dishes.RECIPES.garden_salad.gives], "salad in the other")
