extends "res://tests/kitchen_land.gd"

# Players make a lot by hand on their own PC, and tell the host when it's packed. Staff keep the bar (see test_staff).


func salads() -> int:
	return Bag.count(land.state.builds[fridge].slots, "garden_salad")


func done(dish := "garden_salad", again := false, id := -1) -> String:
	return land.request(SAM, "prep_done", {"id": table if id == -1 else id, "dish": dish, "again": again})


func test_a_players_lot_waits_for_them(t):
	kitchen()
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "")
	drive(20.0)
	t.eq(salads(), 0, "no bar runs out")
	t.eq(land.state.prepping[SAM].get("by_hand", false), true, "by hand")
	t.ok(absf(land.state.prepping[SAM].took - 20.0) < 0.2, "counting how long it's taken")


func test_finishing_makes_it(t):
	kitchen()
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(done(), "", "")
	t.eq(salads(), 5, "five in the fridge")
	t.eq(land.state.prepping, {}, "and the table's free")
	t.eq(bar_count(SAM, "lettuces"), 3, "from what I had")


func test_an_early_finish_waits_for_the_floor(t):
	kitchen()
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(1.0)
	t.eq(done(), "", "never refused for being quick")
	t.eq(salads(), 0, "held for now")
	drive(Dishes.HAND_SECONDS - 0.4)
	t.eq(salads(), 5, "made once the floor's passed")
	t.eq(land.state.prepping, {}, "")


func test_a_stale_finish_does_nothing(t):
	kitchen()
	t.eq(done(), Homestead.NONSENSE, "nothing being made")
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(done("fruit_cup"), Homestead.NONSENSE, "another dish")
	t.eq(done("garden_salad", false, fridge), Homestead.NONSENSE, "another table")
	t.eq(salads(), 0, "")
	t.eq(bar_count(SAM, "lettuces"), 4, "")


func test_a_forgotten_lot_ends(t):
	kitchen()
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(Dishes.HAND_LONGEST + 1.0)
	t.eq(land.state.prepping, {}, "the table's free again")
	t.eq([salads(), bar_count(SAM, "lettuces")], [0, 4], "nothing made or used")


func test_walking_away_loses_nothing(t):
	kitchen()
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(2.0)
	land._spots[SAM] = Vector2(30.0, 20.0)
	drive(1.0)
	t.eq([land.state.prepping, salads(), bar_count(SAM, "lettuces")], [{}, 0, 4], "")


func test_again_starts_the_next_lot(t):
	kitchen()
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(done("garden_salad", true), "", "")
	t.eq(salads(), 5, "")
	t.eq(land.state.prepping.get(SAM, {}).get("lot", 0), 2, "straight into the next")
	t.ok(land.state.prepping[SAM].took < 0.1, "from the start")


func test_again_after_an_early_finish(t):
	kitchen()
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(1.0)
	done("garden_salad", true)
	drive(Dishes.HAND_SECONDS)
	t.eq(salads(), 5, "")
	t.eq(land.state.prepping.get(SAM, {}).get("lot", 0), 2, "")


func test_again_stops_quietly_when_short(t):
	kitchen()
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	for item in ["lettuces", "tomatoes", "radishes"]:
		Bag.take(bar, item, 3)
	land.set_person(SAM, {"bar": bar})
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(done("garden_salad", true), "", "")
	t.eq(salads(), 5, "")
	t.eq(land.state.prepping, {}, "not enough for another")


func test_asking_twice_is_harmless(t):
	kitchen()
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "")
	drive(1.0)
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "")
	t.eq(land.state.prepping[SAM].lot, 1, "")
	t.ok(land.state.prepping[SAM].took > 0.9, "the same lot")
