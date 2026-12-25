extends "res://tests/kitchen_land.gd"


func test_making_a_salad(t):
	kitchen()
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "")
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 0, "not till I've packed it")
	t.eq(land.request(SAM, "prep_done", {"id": table, "dish": "garden_salad", "again": false}), "", "")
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
	t.eq(Plates.dishes(land.state.people[SAM]), ["garden_salad", "garden_salad"], "in my hands")
	t.eq(bar_count(SAM, "garden_salad"), 0, "not in my bag")
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "back again")


func test_only_a_fridge_keeps_food(t):
	t.ok(not Homestead.takes("crate", "garden_salad"), "")
	t.ok(Homestead.takes("fridge", "fruit_cup") and not Homestead.takes("fridge", "wood"), "")


func test_someone_hungry_queues_orders_and_eats(t):
	kitchen()
	land.state.people[SAM].plates = Plates.of(["garden_salad"])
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
	land.request(SAM, "till_open", {"id": counter, "is_open": false})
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


# The kitchen, with food's clock set to its day.
func kitchen_today() -> void:
	kitchen()
	Ages.set_clock(land.state)


# The end of the day, then the next one. Gives how many went rotten.
func night() -> int:
	Ages.set_clock(land.state)
	var rotted := land.kitchen.spoil()
	land.state.day += 1
	Ages.set_clock(land.state)
	return rotted


func rotten_in(id: int) -> int:
	return Bag.count(land.state.builds[id].slots, Ages.ROTTEN)


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func test_a_fridge_keeps_food_one_night(t):
	kitchen_today()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	t.eq(night(), 0, "the first night it keeps")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "")
	t.eq(night(), 5, "the second night it goes rotten")
	t.eq([Bag.count(land.state.builds[fridge].slots, "garden_salad"), rotten_in(fridge)], [0, 5], "")
	_reset()


func test_only_yesterdays_goes_off(t):
	kitchen_today()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, {"item": "fruit_cup", "count": 2}, null, null]})
	night()
	# Made today, beside what's left from yesterday.
	var slots: Array = land.state.builds[fridge].slots.duplicate(true)
	Bag.put(slots, "garden_salad", 3)
	land.set_build(fridge, {"slots": slots})
	t.eq(night(), 7, "yesterday's five salads and two fruit cups")
	t.eq([Bag.count(land.state.builds[fridge].slots, "garden_salad"), Bag.count(land.state.builds[fridge].slots, "fruit_cup"), rotten_in(fridge)], [3, 0, 7], "today's three keep")
	t.eq(night(), 3, "then they go too")
	t.eq(rotten_in(fridge), 10, "")
	_reset()


func test_out_of_a_fridge_it_goes_off_the_first_night(t):
	kitchen_today()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	land.state.people[SAM].plates = Plates.of(["fruit_cup", "garden_salad"])
	land.set_build(counter, {"ticket": {"id": 5, "dish": "garden_salad"}})
	var crate := put("crate", Vector2i(18, 12))
	land.state.builds[crate].slots[0] = {"item": "garden_salad", "count": 2}
	t.eq(night(), 4, "the plates in my hands and what's not in a fridge")
	t.eq([land.state.people[SAM].plates, land.state.builds[counter].ticket, Bag.count(land.state.builds[crate].slots, "garden_salad")], [[], null, 0], "")
	t.eq([Carry.count(land.state.people[SAM], Ages.ROTTEN), rotten_in(crate)], [2, 2], "rotten in my bag and in the crate")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "the fridge keeps its own")
	_reset()


# Two salads from yesterday in the fridge, and five made today.
func two_old_five_new() -> void:
	kitchen_today()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 2}, null, null, null]})
	night()
	var slots: Array = land.state.builds[fridge].slots.duplicate(true)
	Bag.put(slots, "garden_salad", 5)
	land.set_build(fridge, {"slots": slots})


func test_the_old_plates_go_first(t):
	two_old_five_new()
	for i in 2:
		t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"}), "", "")
	t.eq(land.state.people[SAM].plates.map(func(plate): return plate.day), [Ages.today - 1, Ages.today - 1], "")
	t.eq(night(), 2, "the two I took, in my hands")
	t.eq(Bag.count(land.state.builds[fridge].slots, "garden_salad"), 5, "today's five are left")
	_reset()


func test_put_back_they_stay_yesterdays(t):
	two_old_five_new()
	for i in 2:
		land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"})
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "")
	t.eq(night(), 2, "")
	t.eq([Bag.count(land.state.builds[fridge].slots, "garden_salad"), rotten_in(fridge)], [5, 2], "")
	_reset()


func test_put_back_into_a_full_fridge(t):
	kitchen_today()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 1}, null, null, null]})
	night()
	var slots: Array = land.state.builds[fridge].slots.duplicate(true)
	Bag.put(slots, "garden_salad", 1)
	land.set_build(fridge, {"slots": slots})
	for i in 2:
		land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"})
	# Filled up meanwhile with what was made today, but for room for one plate. Yesterday's goes on today's stack, as yesterday's.
	var fruit := {"item": "fruit_cup", "count": 20}
	var most := Bag.stack_of("garden_salad")
	land.set_build(fridge, {"slots": [fruit, fruit, fruit, {"item": "garden_salad", "count": most - 1, "day": Ages.today}, fruit, fruit, fruit, fruit]})
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "")
	t.eq(land.state.people[SAM].plates, [{"dish": "garden_salad", "day": Ages.today}], "yesterday's went back")
	t.eq(Bag.lots_of(land.state.builds[fridge].slots[3]), [{"day": Ages.today - 1, "count": 1}, {"day": Ages.today, "count": most - 1}], "one of yesterday's in the stack")
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "and today's has nowhere to go")
	t.eq(Plates.dishes(land.state.people[SAM]), ["garden_salad"], "")
	t.eq(night(), 2, "yesterday's, back in the fridge, and today's in my hands")
	t.eq([Bag.count(land.state.builds[fridge].slots, "garden_salad"), Bag.count(land.state.builds[fridge].slots, "fruit_cup")], [most - 1, 140], "all of today's in the fridge keep")
	_reset()


func test_a_moved_fridge_keeps_yesterdays(t):
	kitchen_today()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	night()
	t.eq(land.request(SAM, "move", {"id": fridge, "cell": Vector2i(18, 11), "turn": 0}), "", "")
	t.eq(land.state.builds[fridge].cell, Vector2i(18, 11), "")
	t.eq(night(), 5, "still yesterday's")
	_reset()


func test_a_served_plate_is_the_old_one(t):
	kitchen_today()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 1}, null, null, null]})
	night()
	var slots: Array = land.state.builds[fridge].slots.duplicate(true)
	Bag.put(slots, "garden_salad", 1)
	land.set_build(fridge, {"slots": slots})
	for i in 2:
		t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"}), "", "")
	land.set_build(counter, {"ticket": {"id": 5, "dish": "garden_salad"}})
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	land._spots[SAM] = Vector2(21.0, 8.6)
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "")
	t.eq(night(), 0, "the one left was today's")
	_reset()


func test_a_fridge_from_an_old_save(t):
	kitchen_today()
	# Saved before fridges kept anything: nothing in it is from yesterday.
	land.state.builds[fridge] = {"what": "fridge", "cell": Vector2i(20, 10), "turn": 0, "left": 0, "by": SAM, "slots": [{"item": "garden_salad", "count": 5}, null, null, null]}
	t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "garden_salad"}), "", "")
	t.eq(land.request(SAM, "put_plates", {"id": fridge}), "", "")
	t.eq(night(), 0, "")
	t.eq(night(), 5, "")
	_reset()


func test_the_morning_card_counts_what_went_rotten(t):
	kitchen()
	land.set_build(fridge, {"slots": [{"item": "garden_salad", "count": 5}, null, null, null]})
	land.state.people[SAM].plates = Plates.of(["fruit_cup"])
	land.take_changes()
	land.end_day()
	var reports: Array = land.take_changes().filter(func(one): return one.do == "morning")
	t.eq(reports.back().report.rotted, 1, "only the plate in my hands")
	land.end_day()
	reports = land.take_changes().filter(func(one): return one.do == "morning")
	t.eq(reports.back().report.rotted, 5, "then the salads")
	_reset()


# What a counter sells is its own list: a board near it or far from it changes nothing.
func test_a_counter_sells_its_own_list(t):
	kitchen()
	put("menu_board", Vector2i(35, 7), {"menu": ["fruit_cup"], "is_open": true})
	t.eq(Tills.menu(land.state, counter), ["garden_salad"], "")


func test_no_customers_through_a_wall(t):
	kitchen()
	var edge := Edges.between(Vector2i(23, 8), Vector2i(23, 7))
	t.eq(Dishes.queue_spots(land.state, land.state.builds[counter])[0].floor(), Vector2(23, 7), "the queue starts just in front")
	land.change({"do": "piece", "at": edge, "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	t.ok(not Dishes.has_open_front(land.state, land.state.builds[counter]), "a wall's in the way")
	land.change({"do": "piece", "at": edge, "piece": {"what": "serving_window", "drew": SAM, "built": SAM}})
	t.ok(Dishes.has_open_front(land.state, land.state.builds[counter]), "a serving window isn't")


func test_why_a_counter_is_closed(t):
	var state := {"walls": {}, "builds": {1: {"what": "menu_board", "left": 0, "cell": Vector2i(10, 10), "turn": 0, "menu": ["garden_salad"], "is_open": true}}}
	state.builds[2] = {"what": "counter", "left": 0, "cell": Vector2i(10, 12), "turn": 0}
	t.eq(Dishes.why_counter_closed(state, 2), "", "the counter's open")
	state.builds[1].is_open = false
	t.eq(Dishes.why_counter_closed(state, 2), "", "a closed board doesn't close the counter")
	state.builds[2].till = Tills.fresh("counter").merged({"is_open": false}, true)
	t.eq(Dishes.why_counter_closed(state, 2), Dishes.SWITCHED_OFF, "switched off at the counter")
	state.builds[2].till.is_open = true
	state.builds[1].is_open = true
	var inside := Vector2i(Plot.middle_of(state.builds[2]).floor())
	var outside := Vector2i(Dishes.queue_spots(state, state.builds[2])[0].floor())
	state.walls[Edges.between(inside, outside)] = {"what": "timber_wall"}
	t.eq(Dishes.why_counter_closed(state, 2), Dishes.FRONT_SHUT, "walled in")


# A player serves from near behind the counter, not only its one tile: the tiles either side and the row behind do, the
# counter's front never does.
func test_a_player_serves_from_near_behind(t):
	kitchen()
	var build: Dictionary = land.state.builds[counter]
	var back := Dishes.behind(land.state, build)
	var middle := Plot.middle_of(build)
	var out := (middle - back).normalized()
	var aside := Vector2(-out.y, out.x)
	for spot in [back, back + aside, back - aside, back - out, back - out + aside * 0.9]:
		t.ok(Dishes.can_serve_from(land.state, build, spot), "from %s" % [spot - back])
	for spot in [middle + out * 0.9, middle + out * 0.9 + aside, back + aside * 1.6, back - out * 1.6, middle + aside]:
		t.ok(not Dishes.can_serve_from(land.state, build, spot), "not from %s" % [spot - back])
	# A wall behind the server's tile, or beside it, shuts off what's past it.
	var walls: Dictionary = land.state.get_or_add("walls", {})
	var here := Vector2i(back.floor())
	walls[Edges.between(here, Vector2i((back - out).floor()))] = {"what": "timber_wall"}
	walls[Edges.between(here, Vector2i((back + aside).floor()))] = {"what": "timber_wall"}
	t.ok(not Dishes.can_serve_from(land.state, build, back - out), "not through the wall behind")
	t.ok(not Dishes.can_serve_from(land.state, build, back + aside), "nor the one beside")
	t.ok(Dishes.can_serve_from(land.state, build, back - aside) and Dishes.can_serve_from(land.state, build, back), "the open side still does")
	walls.clear()
	land.state.people[SAM].plates = Plates.of(["garden_salad"])
	land.traffic.add_hungry(["garden_salad", "fruit_cup"])
	drive(60.0)
	land._spots[SAM] = middle + out * 0.9
	t.eq(land.request(SAM, "serve", {"id": counter}), Dishes.NOT_BEHIND, "not from the front")
	land._spots[SAM] = back + aside
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "from the tile beside")

