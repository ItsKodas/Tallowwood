extends "res://tests/kitchen_land.gd"


func test_making_a_salad(t):
	kitchen()
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "")
	drive(7.0)
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 0, "not yet")
	drive(1.5)
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "five in the fridge")
	t.eq(bar_count(SAM, "lettuces"), 3, "from what I had")


func test_walking_away_stops_it(t):
	kitchen()
	land.request(SAM, "prep", {"id": table, "dish": "garden_salad"})
	drive(3.0)
	land._spots[SAM] = Vector2(30.0, 8.0)
	drive(6.0)
	t.eq([land.state.prepping, Bag.count(land.state.builds[fridge].slots, "garden_salad"), bar_count(SAM, "lettuces")], [{}, 0, 4], "nothing used")


func test_no_fridge_no_start(t):
	kitchen()
	land.change({"do": "build", "id": fridge, "build": null})
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), Dishes.NO_FRIDGE, "")
	t.ok(land.request(SAM, "prep", {"id": table, "dish": "fruit_cup"}) != "", "nor without the fruit")


func test_two_plates_at_most(t):
	kitchen()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	for i in 2:
		t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"}), "", "")
	t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"}), Dishes.HANDS_FULL, "")
	t.eq(land.state.people[SAM].plates, ["garden_salad", "garden_salad"], "in my hands")
	t.eq(bar_count(SAM, "garden_salad"), 0, "not in my bag")
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "back again")


func test_only_a_fridge_keeps_food(t):
	t.ok(not Homestead.takes("crate", "garden_salad"), "")
	t.ok(Homestead.takes("fridge", "fruit_cup") and not Homestead.takes("fridge", "wood"), "")


func test_someone_hungry_queues_orders_and_eats(t):
	kitchen()
	land.state.people[SAM].plates = ["garden_salad"]
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive(60.0)
	var ticket: Variant = land.state.builds[counter].get("ticket")
	t.ok(ticket != null and ticket.dish == "garden_salad", "a ticket at the counter: %s" % [ticket])
	t.eq(land.request(SAM, "serve", {"id": counter}), Dishes.NOT_BEHIND, "")
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	var money: int = land.state.money
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.eq(land.state.money, money + 8, "paid")
	t.eq(land.state.people[SAM].plates, [], "")
	t.eq(land.request(SAM, "serve", {"id": counter}), Dishes.NOTHING_WAITING, "")
	drive(150.0)
	t.eq(land.traffic.shoppers.size(), 0, "ate and went")


func test_nobody_stops_while_closed(t):
	kitchen()
	land.set_build(board, {"is_open": false})
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive(40.0)
	t.eq(land.traffic.shoppers.size(), 0, "")


func test_nobody_waits_forever(t):
	kitchen()
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive(40.0)
	t.ok(land.state.builds[counter].get("ticket") != null, "")
	drive(Dishes.PATIENCE + Dishes.PATIENCE_SEAT + 10.0)
	t.eq(land.state.builds[counter].get("ticket"), null, "gave up")
	t.eq(land.today.get("gave_up", 0), 1, "")


func test_everything_goes_off_overnight(t):
	kitchen()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	land.state.people[SAM].plates = ["fruit_cup"]
	t.eq(land.kitchen.spoil(), 6, "")
	t.eq([Bag.count(land.state.builds[fridge].slots, "garden_salad"), land.state.people[SAM].plates], [0, []], "")


func test_a_menu_board_belongs_to_the_nearest_counter(t):
	kitchen()
	t.eq(Dishes.counter_for(land.state, land.state.builds[board]), counter, "")
	var far := put("menu_board", Vector2i(35, 7), {"menu": ["fruit_cup"], "is_open": true})
	t.eq(Dishes.counter_for(land.state, land.state.builds[far]), 0, "too far from any")
	t.eq(Dishes.menu_at(land.state, counter), ["garden_salad"], "")


func test_no_customers_through_a_wall(t):
	kitchen()
	var edge := Edges.between(Vector2i(23, 8), Vector2i(23, 7))
	t.eq(Dishes.queue_spots(land.state, land.state.builds[counter])[0].floor(), Vector2(23, 7), "the queue starts just in front")
	land.change({"do": "piece", "at": edge, "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	t.ok(not Dishes.has_open_front(land.state, land.state.builds[counter]), "a wall's in the way")
	land.change({"do": "piece", "at": edge, "piece": {"what": "serving_window", "drew": SAM, "built": SAM}})
	t.ok(Dishes.has_open_front(land.state, land.state.builds[counter]), "a serving window isn't")


func test_why_a_board_is_closed(t):
	var state := {"walls": {}, "builds": {1: {"what": "menu_board", "left": 0, "cell": Vector2i(10, 10), "turn": 0, "menu": [], "is_open": false}}}
	t.eq(Dishes.why_closed(state, state.builds[1]), "Closed: switched off", "")
	state.builds[1].is_open = true
	t.eq(Dishes.why_closed(state, state.builds[1]), "Closed: nothing's on the menu", "")
	state.builds[1].menu = ["garden_salad"]
	t.eq(Dishes.why_closed(state, state.builds[1]), "Closed: no counter or bell near it", "")
	state.builds[2] = {"what": "counter", "left": 0, "cell": Vector2i(10, 12), "turn": 0}
	t.eq(Dishes.why_closed(state, state.builds[1]), "", "open")
	t.eq(Dishes.why_counter_closed(state, 2), "", "the counter's open too")
	state.builds[1].is_open = false
	t.eq(Dishes.why_counter_closed(state, 2), "Closed. Open up at a menu board", "")
	state.builds[1].is_open = true
	var inside := Vector2i(Plot.middle_of(state.builds[2]).floor())
	var outside := Vector2i(Dishes.queue_spots(state, state.builds[2])[0].floor())
	state.walls[Edges.between(inside, outside)] = {"what": "timber_wall"}
	t.eq(Dishes.why_counter_closed(state, 2), Dishes.FRONT_SHUT, "walled in")
	t.eq(Dishes.why_closed(state, state.builds[1]), Dishes.FRONT_SHUT, "the board says so too")
