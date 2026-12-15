extends "res://tests/helper.gd"


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)


func put(what: String, cell: Vector2i, extra := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}.merged(extra)})
	if Things.BUILDS[what].has("slots"):
		land.set_build(id, {"slots": Bag.empty(Things.BUILDS[what].slots)})
	return id


# A prep table with a fridge beside it, a counter in front with an open menu board, and a crate of produce.
var table := 0
var fridge := 0
var counter := 0
var board := 0


func kitchen(names := [SAM]) -> void:
	start(names)
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.state.hour = 12.0
	table = put("prep_table", Vector2i(20, 9))
	fridge = put("fridge", Vector2i(20, 10))
	counter = put("counter", Vector2i(23, 8))
	board = put("menu_board", Vector2i(25, 7), {"menu": ["garden_salad"], "is_open": true})
	give(SAM, {"lettuces": 4, "tomatoes": 4, "radishes": 4})
	land._spots[SAM] = Vector2(21.0, 8.6)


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
	land._spots[SAM] = Dishes.behind(land.state.builds[counter])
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
