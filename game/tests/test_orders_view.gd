extends "res://tests/build_main.gd"

# The Orders list bottom left, tags over where to get or make each order, and F on a waiting customer.


func order(dish: String, n: int, state: String, where := "Inside", by := "", plate := 0, station := 0) -> Dictionary:
	return {"dish": dish, "till": 1, "kind": "counter", "at": Vector2(10.5, 10.5), "zone": 1, "n": n, "where": where, "seated": true,
		"state": state, "by": by, "plate": plate, "station": station}


# An empty crate, and its id.
func crate_at(cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": cell, "turn": 0, "left": 0, "by": SAM, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	return id


func test_lines_oldest_first_with_where_and_state(t):
	var state := {"meal_orders": {9: order("fruit_cup", 2, MealOrders.MAKE, "Standing by the counter"),
		7: order("garden_salad", 1, MealOrders.READY, "Table by the fire"), 8: order("garden_salad", 3, MealOrders.OUT, "Inside", "Sam")}}
	t.eq(OrdersList.lines(state), [["Garden salad", "Table by the fire", "Ready"], ["Fruit cup", "Standing by the counter", "Make it"],
		["Garden salad", "Inside", "Sam's bringing it"]], "")
	t.eq(OrdersList.lines({"meal_orders": {7: order("fruit_cup", 1, "")}}), [["Fruit cup", "Inside", ""]], "no error before it's worked out")
	t.eq(OrdersList.lines({"meal_orders": {}}), [], "none")


func test_six_lines_then_more(t):
	var orders := {}
	for n in 9:
		orders[n + 1] = order("garden_salad", n + 1, MealOrders.READY)
	var shown := OrdersList.lines({"meal_orders": orders})
	t.eq([shown.size(), shown[6]], [7, ["+3 more"]], "")
	orders.erase(9)
	orders.erase(8)
	orders.erase(7)
	t.eq(OrdersList.lines({"meal_orders": orders}).size(), 6, "six is all of them, with no more line")


# Player review 1: with more than six, every Out of it order is shown, and the six stay oldest first.
func test_out_of_it_is_never_hidden(t):
	var orders := {}
	for n in 9:
		orders[n + 1] = order("garden_salad", n + 1, MealOrders.READY, "Inside", "Jo")
	orders[8].state = MealOrders.OUT
	orders[8].by = ""
	orders[9].dish = "fruit_cup"
	orders[9].state = MealOrders.OUT
	orders[9].by = ""
	var shown := OrdersList.lines({"meal_orders": orders})
	t.eq(shown.slice(0, 6).map(func(line): return line[2]), ["Jo's bringing it", "Jo's bringing it", "Jo's bringing it",
		"Jo's bringing it", "Out of it", "Out of it"], "the four oldest, then the two out, in order")
	t.eq(shown[6], ["+3 more"], "")


func test_more_out_of_it_than_lines_shows_the_oldest_six_of_them(t):
	var orders := {}
	for n in 8:
		orders[n + 1] = order("garden_salad", n + 1, MealOrders.OUT if n >= 1 else MealOrders.READY)
	var shown := OrdersList.lines({"meal_orders": orders})
	t.eq(shown.slice(0, 6).map(func(line): return line[2]), ["Out of it", "Out of it", "Out of it", "Out of it", "Out of it", "Out of it"], "")
	t.eq(shown[6], ["+2 more"], "")


func test_marks_over_plates_and_stations(t):
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY, "Inside", "", 5), 8: order("garden_salad", 2, MealOrders.READY, "Inside", "", 5),
		9: order("fruit_cup", 3, MealOrders.MAKE, "Inside", "", 0, 6), 10: order("fruit_cup", 4, MealOrders.OUT)}}
	t.eq(Overlay.order_marks_of(state), [{"id": 5, "dish": "garden_salad", "is_make": false}, {"id": 6, "dish": "fruit_cup", "is_make": true}], "once each, nothing for Out of it")
	t.eq(MealOrders.MAKE_TAG % MealOrders.dish_words("garden_salad"), "Make: Garden salad", "")
	state.meal_orders[7].by = "Sam"
	state.meal_orders[8].by = "Jo"
	t.eq(Overlay.order_marks_of(state), [{"id": 6, "dish": "fruit_cup", "is_make": true}], "nothing for one already being brought")


# Task 10's window: tags over a fridge, the prep table beside it and the fryer covered each other. One that would cover a
# tag already drawn goes up over it, as far as it takes, and one clear of them all stays put.
func test_tags_side_by_side_never_cover_each_other(t):
	var fridge := Rect2(100.0, 100.0, 120.0, 20.0)
	var drawn: Array[Rect2] = [fridge]
	t.eq(Overlay.clear_of(Rect2(300.0, 100.0, 120.0, 20.0), drawn, 2.0), Rect2(300.0, 100.0, 120.0, 20.0), "clear: stays put")
	var table := Overlay.clear_of(Rect2(150.0, 108.0, 160.0, 20.0), drawn, 2.0)
	t.eq(table, Rect2(150.0, 78.0, 160.0, 20.0), "over the fridge's, a gap between")
	drawn.append(table)
	var fryer := Overlay.clear_of(Rect2(60.0, 104.0, 200.0, 20.0), drawn, 2.0)
	t.eq(fryer, Rect2(60.0, 56.0, 200.0, 20.0), "over both")
	drawn.append(fryer)
	for i in drawn.size():
		for j in range(i + 1, drawn.size()):
			t.ok(not drawn[i].intersects(drawn[j]), "%s and %s" % [drawn[i], drawn[j]])


func test_the_ticket_says_out_of_that(t):
	var parts := Overlay.ticket_parts({"id": 7, "dish": "garden_salad", "order": true, "out": true})
	t.ok(parts.any(func(part): return part.get("words", "") == "Out of that"), "")
	# Task 10's window: "fruit cup Out of that" read as one line, so it's in red, apart from the dish's name.
	t.eq(parts[-1].get("ink"), Overlay.BOARD_CLOSED, "in red")
	t.ok(not parts[1].has("ink"), "the dish's name in the ticket's own ink")
	t.ok(not Overlay.ticket_parts({"id": 7, "dish": "garden_salad", "order": true}).any(func(part): return part.get("words", "") == "Out of that"), "")
	t.eq(Overlay.ticket_parts({"id": 7, "item": "wood", "many": 3}), [{"icon": "wood"}, {"words": Things.some("wood", 3)}], "goods as before")


func test_hints(t):
	t.eq(Main.taking_hint({"id": 7, "dish": "garden_salad", "order": true})[1].words, "Take the order", "")
	t.eq(Main.taking_hint({"id": 7, "dish": "garden_salad", "order": true, "out": true})[0].words, "Out of that.", "")
	t.eq(Main.taking_hint({"id": 7, "dish": "garden_salad", "order": true, "out": true})[2].words, "Say we're out of it", "")
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY)}, "people": {"Sam": {"plates": Plates.of(["garden_salad"])}}}
	t.eq(Main.order_hint(state, "Sam", 7)[1].words, "Hand over the garden salad", "")
	state.people.Sam.plates = []
	t.eq(Main.order_hint(state, "Sam", 7)[0].words, "Waiting for the garden salad", "")
	state.meal_orders[7].state = MealOrders.OUT
	t.eq(Main.order_hint(state, "Sam", 7)[1].words, "Say we're out of it", "")
	# A hot dish gone cold can't be handed over.
	state.meal_orders[7] = order("hot_chips", 1, MealOrders.READY)
	state.people.Sam.plates = Plates.of(["hot_chips"])
	t.eq(Main.order_hint(state, "Sam", 7), [{"words": Kitchen.COLD_PLATE}], "")


# Pre-flight P11: dishes in hints are lower case, whatever their name.
func test_dish_names_in_hints_are_lower_case(t):
	t.eq(Main.dish_name("hot_chips"), "bag of hot chips", "")
	var state := {"meal_orders": {7: order("hot_chips", 1, MealOrders.MAKE)}, "people": {"Sam": {"plates": []}}}
	t.eq(Main.order_hint(state, "Sam", 7)[0].words, "Waiting for the bag of hot chips", "")


# Builder review I13: close and in front only, so a stander beside the counter never takes F from it.
func test_f_finds_the_customer_in_front(t):
	var state := {"meal_orders": {7: order("garden_salad", 1, MealOrders.READY), 9: order("garden_salad", 2, MealOrders.READY)}}
	var spots := {7: {"at": Vector2(11.0, 10.0)}, 8: {"at": Vector2(10.6, 10.0)}, 9: {"at": Vector2(10.0, 11.2)}}
	t.eq(Main.customer_ahead(state, Vector2(10.0, 10.0), 0.0, spots), 7, "8 isn't waiting for food; 9 is off to the side")
	t.eq(Main.customer_ahead(state, Vector2(10.0, 10.0), PI, spots), 0, "behind me")
	t.eq(Main.customer_ahead(state, Vector2(8.0, 10.0), 0.0, spots), 0, "too far")
	spots[9] = {"at": Vector2(10.5, 10.3)}
	t.eq(Main.customer_ahead(state, Vector2(10.0, 10.0), 0.0, spots), 9, "the nearer of two in front")
	t.eq(Main.customer_ahead({"meal_orders": {}}, Vector2(10.0, 10.0), 0.0, spots), 0, "nobody waiting")


# Every new word for players, and none says they, them, their or theirs, or "a" before a dish.
func test_no_word_says_they(t):
	var words := [MealOrders.ORDERS, MealOrders.MORE, MealOrders.BRINGING, MealOrders.INSIDE, MealOrders.STANDING, MealOrders.BY,
		MealOrders.OUTSIDE, MealOrders.MAKE_TAG, MealOrders.OUT_OF_THAT, MealOrders.WRONG_DISH, MealOrders.NO_WORRIES, MealOrders.SEAT,
		TillCard.TAKE_AND_SERVE, TillCard.TAKE_ORDERS, TillCard.PAYS_LATER,
		Main.TAKE_ORDER, Main.OUT_HERE, Main.SAY_OUT, Main.HAND_OVER, Main.WAITING_FOR] + MealOrders.STATE_WORDS.values() \
		+ MealOrders.SEAT_WORDS.values() + MealOrders.NEAR_WORDS.values()
	for line in words:
		t.ok(not RegEx.create_from_string("(?i)\\bthe(y|m|ir|irs)\\b").search(line), line)
		t.ok(not RegEx.create_from_string("(?i)\\ban? %s").search(line), line + ": no a/an before a name")


func test_the_list_fits_beside_the_hotbar(t):
	await open_main()
	var window := main.get_window()
	var was := window.size
	t.ok(main.orders_list.get_index() < main.hud.get_index(), "drawn under the hint line, which can be wider than the hotbar")
	# The longest lines there are: the longest dish, a long name and the longest where (final review M4).
	for n in 7:
		land.change({"do": "meal_order", "id": 100 + n, "order": order("pumpkin_wrap", n + 1, MealOrders.READY, "Standing by the counter", "Christopher")})
	for change in land.take_changes():
		Session.changed.emit(change)
	for size in [Vector2i(UiSize.LEAST_ROOM), Vector2i(1600, 900)]:
		window.size = size
		await frames(3)
		var rect: Rect2 = main.orders_list.get_global_rect()
		var bar: Rect2 = main.hud.bar_room()
		var at := "%dx%d: %s, %s" % [size.x, size.y, rect, bar]
		var lines: Array = main.orders_list.drawn_lines()
		print("%dx%d: list %s, bar room %s, middle less two gaps %.0f, lines %s" % [size.x, size.y, rect, bar,
			bar.get_center().x - Hud.GAP * 2.0, lines[0]])
		t.ok(main.orders_list.visible, at)
		t.ok(not rect.intersects(bar), "clear of the hotbar and the lines over it: " + at)
		t.ok(rect.end.x <= bar.get_center().x - Hud.GAP * 2.0, "left of the middle, clear of me there: " + at)
		t.ok(Rect2(Vector2.ZERO, main.get_viewport_rect().size).encloses(rect), "on the screen: " + at)
		t.eq(rect.position.x, Hud.MARGIN, "at the left: " + at)
		t.eq(lines.size(), 7, "six lines and more: " + at)
		t.ok(lines[0][2].ends_with("'s bringing it"), "the name's cut, not the words: " + at)
		t.ok(lines[0][2].begins_with("Chri"), "at least four letters of it: " + at)
		t.ok(OrdersList._wide(lines[0][1]) >= OrdersList._wide(OrdersList.WHERE_LEAST) - 0.5, "where still says where: " + at)
		t.eq(lines[0][0], "Pumpkin and tomato wrap", "the dish whole: " + at)
	# Shorter lines sit beside the hotbar at 1600x900, not lifted.
	for n in 7:
		land.change({"do": "meal_order", "id": 100 + n, "order": order("hot_chips", n + 1, MealOrders.READY, "Table by the fire", "Jo")})
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames(3)
	print("1600x900, shorter lines: list %s, bar room %s, lines %s" % [main.orders_list.get_global_rect(), main.hud.bar_room(),
		main.orders_list.drawn_lines()[0]])
	t.ok(main.orders_list.get_global_rect().end.x <= main.hud.bar_room().position.x, "beside the hotbar at the usual size")
	t.ok(main.orders_list.get_global_rect().end.y > main.hud.bar_room().position.y, "down beside it, not lifted")
	main.build_mode.open()
	await frames(2)
	t.ok(not main.orders_list.visible, "hidden in build mode")
	main.build_mode.close()
	await frames(2)
	t.ok(main.orders_list.visible, "back after build mode")
	main.toggle_map()
	await frames(2)
	t.ok(not main.orders_list.visible, "hidden on the map")
	main.map.close()
	await frames(2)
	land.change({"do": "meal_orders"})
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames(2)
	t.ok(not main.orders_list.visible, "hidden with no orders")
	window.size = was
	await close_main()


# Review I2: it never moves as the hint line comes and goes.
func test_the_list_stays_put_as_the_hint_comes_and_goes(t):
	await open_main()
	for n in 7:
		land.change({"do": "meal_order", "id": 100 + n, "order": order("hot_chips", n + 1, MealOrders.READY, "Standing by the counter", "Christopher")})
	for change in land.take_changes():
		Session.changed.emit(change)
	main.folks.facing = 0.0
	await frames(3)
	t.eq(main.hud.line, [], "no hint yet")
	var rect: Rect2 = main.orders_list.get_global_rect()
	crate_at(Vector2i((main.folks.spot + Vector2(0.6, 0.0)).floor()))
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames(3)
	t.ok(not main.hud.line.is_empty(), "a hint now")
	t.eq(main.orders_list.get_global_rect(), rect, "")
	await close_main()


# Review I1: the hint says what F does. A waiting customer F does nothing for gives way to a crate, and is only said with
# nothing else for F to do.
func test_the_hint_goes_with_what_f_does(t):
	await open_main()
	main.folks.facing = 0.0
	var spot: Vector2 = main.folks.spot
	land.change({"do": "meal_order", "id": 9301, "order": order("garden_salad", 1, MealOrders.READY)})
	for change in land.take_changes():
		Session.changed.emit(change)
	main._highway.hear({"vehicles": PackedFloat32Array(), "people": PackedFloat32Array([9301, spot.x + 1.0, spot.y, PI, -1, -1.0])})
	for frame in 30:
		if main._highway._shoppers.has(9301):
			break
		await frames(1)
	await frames(2)
	t.eq(main._customer_ahead(), 9301, "found where the road has them")
	t.eq(main._what_now(), [{"words": "Waiting for the garden salad"}], "nothing else for F to do")
	var crate := crate_at(Vector2i((spot + Vector2(0.6, 0.0)).floor()))
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames(2)
	t.eq(main.hands.usable(), crate, "")
	t.eq(main._what_now()[1].words, "Open", "the crate's line")
	t.eq(main._customer_to_serve(), 0, "and F opens the crate")
	land.state.people[SAM].plates = Plates.of(["garden_salad"])
	t.eq(main._what_now()[1].words, "Hand over the garden salad", "")
	t.eq(main._customer_to_serve(), 9301, "")
	land.state.people[SAM].plates = []
	await close_main()


# The list draws again only when what it says changes.
func test_the_list_redraws_only_on_a_change(t):
	await open_main()
	land.change({"do": "meal_order", "id": 100, "order": order("hot_chips", 1, MealOrders.READY)})
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames(2)
	var drawn := main.orders_list.draws
	await frames(3)
	t.eq(main.orders_list.draws, drawn, "nothing changed")
	land.change({"do": "meal_order", "id": 100, "order": order("hot_chips", 1, MealOrders.READY, "Inside", "Jo")})
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames(2)
	t.eq(main.orders_list.shown(), [["Bag of hot chips", "Inside", "Jo's bringing it"]], "")
	t.eq(main.orders_list.draws, drawn + 1, "once for the change")
	await close_main()


# F on a waiting customer: tell them it's out, or hand over their dish. Behind a till with a ticket, the till wins.
func test_f_on_a_customer(t):
	await open_main()
	var asked := []
	var spot: Vector2 = main.folks.spot
	land.change({"do": "meal_order", "id": 100, "order": order("garden_salad", 1, MealOrders.OUT)})
	for change in land.take_changes():
		Session.changed.emit(change)
	main.folks.facing = 0.0
	t.eq(main._customer_to_serve({100: {"at": spot + Vector2(1.0, 0.0)}}), 100, "out of it: F says so")
	t.eq(main._customer_to_serve({100: {"at": spot + Vector2(-1.0, 0.0)}}), 0, "behind me")
	t.eq(Main.order_ask(land.state, SAM, 100), "tell", "")
	land.change({"do": "meal_order", "id": 100, "order": order("garden_salad", 1, MealOrders.READY)})
	land.take_changes()
	t.eq(main._customer_to_serve({100: {"at": spot + Vector2(1.0, 0.0)}}), 0, "ready, with nothing in my hands")
	land.state.people[SAM].plates = Plates.of(["garden_salad"])
	t.eq(main._customer_to_serve({100: {"at": spot + Vector2(1.0, 0.0)}}), 100, "the dish in my hands")
	t.eq(Main.order_ask(land.state, SAM, 100), "bring", "")
	land.state.people[SAM].plates = []
	await close_main()


# Drawn over the land, and gone in build mode.
func test_marks_show_in_the_game(t):
	await open_main()
	var cell := Vector2i(main.folks.spot.floor()) + Vector2i(2, 0)
	var fridge := put_build("fridge", cell)
	var station := put_build("prep_table", cell + Vector2i(0, 3))
	land.change({"do": "meal_order", "id": 100, "order": order("garden_salad", 1, MealOrders.READY, "Inside", "", fridge)})
	land.change({"do": "meal_order", "id": 101, "order": order("fruit_cup", 2, MealOrders.MAKE, "Inside", "", 0, station)})
	land.change({"do": "meal_order", "id": 102, "order": order("garden_salad", 3, MealOrders.MAKE, "Inside", "", 0, station)})
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames(3)
	t.eq(main._overlay.order_marks(), [{"id": fridge, "dish": "garden_salad", "is_make": false}, {"id": station, "dish": "fruit_cup", "is_make": true},
		{"id": station, "dish": "garden_salad", "is_make": true}], "")
	main.build_mode.open()
	await frames(2)
	t.eq(main._overlay.order_marks(), [], "none in build mode")
	await close_main()


# Behind a till with a ticket, F is the till's, even with a customer who's out of it just past it.
func test_the_till_wins(t):
	await open_main()
	var counter := put_build("counter", Vector2i(main.folks.spot.floor()) + Vector2i(0, 3))
	land.change({"do": "meal_order", "id": 100, "order": order("garden_salad", 1, MealOrders.OUT)})
	for change in land.take_changes():
		Session.changed.emit(change)
	var middle := Plot.middle_of(land.state.builds[counter])
	main.folks.spot = Dishes.behind(land.state, land.state.builds[counter])
	main.folks.facing = (middle - main.folks.spot).angle()
	var spots := {100: {"at": main.folks.spot + Vector2.from_angle(main.folks.facing) * 1.2}}
	t.eq(main._customer_to_serve(spots), 100, "no ticket: the customer")
	land.change({"do": "build", "id": counter, "build": land.state.builds[counter].merged({"ticket": {"id": 7, "dish": "garden_salad", "order": true}})})
	for change in land.take_changes():
		Session.changed.emit(change)
	t.eq(main.hands.usable(), counter, "the counter's what I'd use")
	t.eq(main._customer_to_serve(spots), 0, "the ticket: the till")
	await close_main()
