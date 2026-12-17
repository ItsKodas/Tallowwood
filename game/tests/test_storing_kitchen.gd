extends "res://tests/kitchen_land.gd"

# Setups and the fridge: what goes back in by hand.


func test_a_salad_fridge_refuses_a_wrap_plate(t):
	kitchen()
	land.request(SAM, "paste_takes", {"ids": [fridge], "takes": {"tags": [], "items": ["garden_salad"]}})
	t.eq(land.state.builds[fridge].takes.items, ["garden_salad"], "set up for salad")
	land.set_person(SAM, {"plates": ["garden_salad", "pumpkin_wrap"]})
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "the salad goes in")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 1, "salad in")
	t.eq(Bag.count(land.state.builds[fridge].slots, "pumpkin_wrap"), 0, "wrap not")
	t.eq(land.state.people[SAM].plates, ["pumpkin_wrap"], "wrap still in hand")
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), Homestead.WONT_TAKE, "only the wrap left")
