extends "res://tests/stocking_land.gd"

# The one question each dish answers: where its ready plates are, and which station makes it.


func order_at(dish: String, n: int, till: int) -> Dictionary:
	var build: Dictionary = land.state.builds[till]
	return MealOrders.entry(dish, till, build.what, Plot.middle_of(build), Zones.zone_of(land.state, till), n)


func an_order(dish: String, n: int, by := "", till := 0) -> Dictionary:
	var order := order_at(dish, n, till if till != 0 else counter)
	order.by = by
	return order


func states(orders: Dictionary) -> Dictionary:
	var out := {}
	var worked: Dictionary = MealOrders.work_out(land.state, orders).orders
	for id in worked:
		out[id] = [worked[id].state, worked[id].plate, worked[id].station]
	return out


# Whether any build already stands on one of these tiles.
func is_taken(cells: Array) -> bool:
	return land.state.builds.values().any(func(build): return Plot.cells_of(build).any(func(cell): return cell in cells))


func test_every_dish_answers_the_question(t):
	for dish in Dishes.ALL:
		t.ok(Dishes.made_at(dish) in Dishes.makers(), dish)
	t.eq(Dishes.made_from("garden_salad"), Dishes.RECIPES.garden_salad.takes, "")
	t.eq([Dishes.made_from("hot_chips"), Dishes.made_from("chicken_wings")], [{"cut_chips": 1}, {"wings": 1}], "")
	t.eq(Dishes.made_from("wood"), {}, "")
	t.eq(Dishes.makers(), ["prep_table", "fryer"], "")


func test_an_order_is_made_by_one_constructor(t):
	var order := MealOrders.entry("garden_salad", 4, "counter", Vector2(10.5, 10.5), 2, 3)
	t.eq(order, {"dish": "garden_salad", "till": 4, "kind": "counter", "at": Vector2(10.5, 10.5), "zone": 2, "n": 3, "where": "",
		"seated": false, "state": "", "by": "", "plate": 0, "station": 0}, "")
	t.eq(MealOrders.in_order({5: order.merged({"n": 2}, true), 9: order.merged({"n": 1}, true), 2: order.merged({"n": 3}, true)}), [9, 5, 2], "oldest first")


func test_ready_when_a_plate_is_in_the_fridge(t):
	shop()
	fill(fridge, {"garden_salad": 1})
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.READY, fridge, 0]}, "")


func test_an_earlier_order_has_the_plate(t):
	shop()
	fill(fridge, {"garden_salad": 1})
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	var got := states({9: an_order("garden_salad", 2), 7: an_order("garden_salad", 1)})
	t.eq(got, {7: [MealOrders.READY, fridge, 0], 9: [MealOrders.MAKE, 0, table]}, "the oldest has it, whatever the key order")
	t.eq(states({7: an_order("garden_salad", 1, "Sam"), 9: an_order("garden_salad", 2)}), {9: [MealOrders.READY, fridge, 0]},
		"one being brought takes no plate from the fridge")


# Builder review I1: one fridge, one salad, an order at the counter and an older one at a bell beside it.
func test_two_tills_never_share_one_plate(t):
	shop()
	var bell := put("bell", Vector2i(25, 8))
	assert(Zones.zone_of(land.state, bell) == zone, "move the bell into the zone")
	fill(fridge, {"garden_salad": 1})
	var got := states({7: an_order("garden_salad", 2), 8: an_order("garden_salad", 1, "", bell)})
	t.eq([got[8][0], got[7][0]], [MealOrders.READY, MealOrders.OUT], "")


func test_make_it_only_with_what_it_takes(t):
	shop()
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.MAKE, 0, table]}, "")
	fill(crate_in, {"lettuces": 1})
	give(SAM, {"tomatoes": 5, "radishes": 5})
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.OUT, 0, 0]}, "what's in our bags doesn't count")


# Builder review I3: a fridge put down after the index was built gets its slots on its first fill, and counts at once.
func test_a_new_fridge_counts_once_filled(t):
	shop()
	var order := an_order("garden_salad", 1)
	t.eq(states({7: order})[7][0], MealOrders.OUT, "")
	assert(not is_taken([Vector2i(20, 12), Vector2i(21, 12)]), "put the second fridge on free tiles")
	var second := put("fridge", Vector2i(20, 12))
	assert(Zones.zone_of(land.state, second) == zone, "move the second fridge into the zone")
	states({7: order})
	fill(second, {"garden_salad": 1})
	t.eq(states({7: order}), {7: [MealOrders.READY, second, 0]}, "")


# The back store's grid and the table's list are kept while only other builds change, and built again once the back
# store's storage moves: a crate carried within the table's 16 tiles counts at once, and one carried off stops counting.
func test_a_back_store_crate_moved_counts_where_it_is(t):
	shop()
	fill(back, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	var order := an_order("garden_salad", 1)
	t.eq(states({7: order})[7][0], MealOrders.OUT, "too far off")
	put("fence", Vector2i(40, 30))
	t.eq(states({7: order})[7][0], MealOrders.OUT, "a fence changes nothing")
	land.change({"do": "build", "id": back, "build": land.state.builds[back].merged({"cell": Vector2i(6, 9)}, true)})
	assert(Zones.zone_of(land.state, back) == 0, "keep the crate out the back")
	t.eq(states({7: order}), {7: [MealOrders.MAKE, 0, table]}, "carried near the table")
	land.change({"do": "build", "id": back, "build": land.state.builds[back].merged({"cell": Vector2i(60, 40)}, true)})
	t.eq(states({7: order})[7][0], MealOrders.OUT, "and carried off again")


func test_a_hot_dish_reads_the_same_question(t):
	shop()
	var hotbox := put("hotbox", Vector2i(22, 10))
	var fryer := put("fryer", Vector2i(21, 11))
	assert(Zones.zone_of(land.state, hotbox) == zone and Zones.zone_of(land.state, fryer) == zone, "move them into the zone")
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.OUT, 0, 0]}, "nothing to fry")
	fill(fridge, {"cut_chips": 4})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.MAKE, 0, fryer]}, "cut chips by the fryer")
	fill(fridge, {})
	fill(crate_in, {"potatoes": 4})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.MAKE, 0, fryer]}, "or potatoes for a batch")
	# A hot stack, as test_hotbox's chips(count, hot) makes one, still hot by Ages.now; then one that has dried.
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 1, "day": Ages.today, "hot": Ages.now + 5.0}] + Bag.empty(7)})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.READY, hotbox, 0]}, "")
	land.set_build(hotbox, {"slots": [{"item": "hot_chips", "count": 1, "day": Ages.today, "hot": Ages.now - 1.0}] + Bag.empty(7)})
	t.eq(states({7: an_order("hot_chips", 1)})[7][0], MealOrders.MAKE, "a dried one isn't Ready")


# Player review 3: with nothing that fries in reach, a fried dish is Out of it, makings or not.
func test_a_fried_dish_with_no_fryer_is_out_of_it(t):
	shop()
	var hotbox := put("hotbox", Vector2i(22, 10))
	assert(Zones.zone_of(land.state, hotbox) == zone)
	fill(fridge, {"cut_chips": 4})
	fill(crate_in, {"potatoes": 4})
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.OUT, 0, 0]}, "")
	var far := put("fryer", Vector2i(60, 30))
	assert(Zones.zone_of(land.state, far) == 0)
	t.eq(states({7: an_order("hot_chips", 1)}), {7: [MealOrders.OUT, 0, 0]}, "one out of reach doesn't count")


# No new code names a station.
func test_no_station_is_named(t):
	var code := FileAccess.get_file_as_string("res://rules/meal_orders.gd") + FileAccess.get_file_as_string("res://sim/service.gd")
	for station in ["fryer", "oven", "microwave"]:
		t.ok(not code.contains("\"%s\"" % station) and not code.contains("'%s'" % station), station)


# Any dish made at any station goes through the same question: a prep-table dish and a fried one alike find their station
# by Dishes.made_at, and are Make it once that station reaches what it takes.
func test_any_station_works_through_made_at(t):
	shop()
	var fryer := put("fryer", Vector2i(21, 11))
	assert(Zones.zone_of(land.state, fryer) == zone, "move the fryer into the zone")
	t.eq(Zones.makers_in(land.state, zone), [table, fryer], "both are makers")
	var at_station := {}
	for dish in Dishes.ALL:
		var found := MealOrders.makers_for(land.state, an_order(dish, 1), dish)
		t.ok(not found.is_empty() and found.all(func(id): return land.state.builds[id].what == Dishes.made_at(dish)), dish)
		at_station[Dishes.made_at(dish)] = found
	t.eq(at_station, {"prep_table": [table], "fryer": [fryer]}, "")
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1, "wings": 1})
	t.eq(states({7: an_order("garden_salad", 1), 8: an_order("chicken_wings", 2)}),
		{7: [MealOrders.MAKE, 0, table], 8: [MealOrders.MAKE, 0, fryer]}, "")


# Builder review C1: kitchen() makes an auto zone, which goes with its last till.
func test_the_till_and_its_zone_gone_go_by_where_it_stood(t):
	shop()
	fill(fridge, {"garden_salad": 1})
	var order := an_order("garden_salad", 1)
	land.request(SAM, "take_down", {"id": counter})
	t.eq(land.state.zones.has(zone), false, "the auto zone went with it")
	t.eq(states({7: order}), {7: [MealOrders.READY, fridge, 0]}, "the fridge by where it stood")
	fill(fridge, {})
	fill(crate_in, {"lettuces": 1, "tomatoes": 1, "radishes": 1})
	t.eq(states({7: order}), {7: [MealOrders.MAKE, 0, table]}, "and the table there")


func test_a_painted_zone_outlives_its_till(t):
	shop()
	land.state.zones[zone].is_painted = true
	fill(fridge, {"garden_salad": 1})
	var order := an_order("garden_salad", 1)
	land.request(SAM, "take_down", {"id": counter})
	t.eq(land.state.zones.has(zone), true, "")
	t.eq(states({7: order}), {7: [MealOrders.READY, fridge, 0]}, "")


func test_tickets_go_after_every_order(t):
	shop()
	fill(fridge, {"garden_salad": 1})
	var worked := MealOrders.work_out(land.state, {7: an_order("garden_salad", 5)}, {counter: "garden_salad"})
	t.eq([worked.orders[7].state, worked.tickets], [MealOrders.READY, {counter: MealOrders.OUT}], "")
	worked = MealOrders.work_out(land.state, {}, {counter: "garden_salad"})
	t.eq(worked.tickets, {counter: MealOrders.READY}, "")


func test_where_words(t):
	shop()
	t.eq(MealOrders.where_words(land.state, {}, "counter"), "Standing by the counter", "")
	t.eq(MealOrders.where_words(land.state, {}, "bell"), "Standing by the bell", "")
	var bench := put("picnic_table", Vector2i(27, 12))
	var seat: Dictionary = Rest.seats(land.state).filter(func(s): return s.id == bench)[0]
	t.eq(MealOrders.where_words(land.state, seat, "counter"), "Table outside", "")
	put("campfire", Vector2i(27, 15))
	t.eq(MealOrders.where_words(land.state, seat, "counter"), "Table by the fire", "")
	t.eq(MealOrders.dish_words("garden_salad"), "Garden salad", "")
	t.eq(MealOrders.dish_words("hot_chips"), "Bag of hot chips", "")


func test_where_words_inside(t):
	shop()
	var stump := put("stump", Vector2i(30, 20))
	var seat: Dictionary = Rest.seats(land.state).filter(func(s): return s.id == stump)[0]
	t.eq(MealOrders.where_words(land.state, seat, "counter"), "Stump outside", "")
	land.state.floors[Vector2i(30, 20)] = {"what": "timber_floor", "drew": SAM, "built": SAM}
	t.eq(MealOrders.where_words(land.state, seat, "counter"), "Inside", "")


# Sixteen orders at eight tills, none with a plate, so all eight prep tables are looked at on every call: the worst case.
# The bars are 4 ms warm (eight cooks_from looks over each table's list, about 0.2 ms each outdoors, plus slot counts) and
# 4 ms cold (just after builds changed: the zones index is new, which other code rebuilds anyway, so it is built before
# timing; where plates are and which stations make each dish are worked out again, and the back store's grid and each
# table's list are checked against it and kept). Never loosen them: see Task 2's Step 0. Building the grid and the lists
# again, after the back store's storage itself changes, is timed and printed too, with no bar of its own (Task 2's report).
func test_working_out_orders_is_cheap(t):
	full_land()
	var orders := {}
	var n := 0
	for spot in Dishes.serving_spots(land.state):
		for dish in ["pumpkin_wrap", "fruit_cup"]:
			n += 1
			orders[n] = order_at(dish, n, spot)
	var warm := 1 << 30
	var cold := 1 << 30
	var rebuilt := 1 << 30
	for i in 5:
		Zones.builds_changed()
		Zones.index(land.state)
		var began := Time.get_ticks_usec()
		MealOrders.work_out(land.state, orders)
		cold = mini(cold, Time.get_ticks_usec() - began)
		began = Time.get_ticks_usec()
		var worked: Dictionary = MealOrders.work_out(land.state, orders)
		warm = mini(warm, Time.get_ticks_usec() - began)
		t.ok(worked.orders.values().all(func(one): return one.state != MealOrders.READY), "nothing Ready: every table is looked at")
		# As if a back-store crate had been put down or moved.
		Zones.builds_changed()
		Zones.index(land.state)
		MealOrders._back_ids = []
		began = Time.get_ticks_usec()
		MealOrders.work_out(land.state, orders)
		rebuilt = mini(rebuilt, Time.get_ticks_usec() - began)
	print("  working out took %d us warm, %d us cold (bars 4 ms each); %d us with the grid and lists built again" % [warm, cold, rebuilt])
	t.ok(warm < 4000, "warm under 4 ms: %d us" % warm)
	t.ok(cold < 4000, "cold under 4 ms: %d us" % cold)


# Each list holds only storage the station could reach: its zone's within COOKS_WITHIN, the back store's within 16 tiles
# outdoors or 30 inside, and nothing else.
func test_a_station_list_holds_only_what_it_reaches(t):
	full_land()
	for spot in Dishes.serving_spots(land.state):
		for table in Zones.prep_tables_in(land.state, Zones.zone_of(land.state, spot)):
			var build: Dictionary = land.state.builds[table]
			var middle := Plot.middle_of(build)
			var reach := Homestead.USES_INDOORS_WITHIN if not Roofs.building(land.state, Vector2i(middle.floor())).is_empty() else Homestead.USES_STORAGE_WITHIN
			var near := MealOrders.near_station(land.state, table)
			t.ok(not near.is_empty(), "%d has a list" % table)
			var all_near := Zones.storage_in(land.state, 0).filter(func(id): return Plot.far_from(middle, Plot.area(land.state.builds[id])) <= reach)
			t.ok(all_near.all(func(id): return id in near), "%d: every back-store crate in reach is on it" % table)
			for id in near:
				var of_zone := Zones.zone_of(land.state, id)
				var far := Plot.middle_of(land.state.builds[id]).distance_to(middle)
				t.ok(Zones.is_storage(land.state.builds[id]), "%d: storage" % id)
				t.ok(of_zone == Zones.zone_of(land.state, table) and far <= Kitchen.COOKS_WITHIN or of_zone == 0 and Plot.far_from(middle, Plot.area(land.state.builds[id])) <= reach,
					"%d near %d: within reach" % [id, table])
