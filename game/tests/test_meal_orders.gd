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


const MAKINGS := {"lettuces": 1, "tomatoes": 1, "radishes": 1}


# What the station reaches through its list is what the game gives it: Kitchen.cooks_from over Homestead.storage_for.
func same_reach(t, station: int) -> void:
	var build: Dictionary = land.state.builds[station]
	var ours: Array = Kitchen.cooks_from(land.state, build, null, MealOrders.near_station(land.state, station))
	var game: Array = Kitchen.cooks_from(land.state, build)
	ours.sort()
	game.sort()
	t.eq(ours, game, "%d reaches what the game gives it" % station)


# Floors over these tiles, from one corner to the other, and walls all round them.
func walled(from: Vector2i, to: Vector2i) -> void:
	var cells := Plot.cells(Rect2i(from, to - from + Vector2i.ONE))
	for cell in cells:
		land.change({"do": "piece", "at": Edges.of_cell(cell), "piece": {"what": "timber_floor", "drew": SAM, "built": SAM}})
	for cell in cells:
		for side in Plot.SIDES:
			if not cell + side in cells:
				land.change({"do": "piece", "at": Edges.between(cell, cell + side), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})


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
		"seated": false, "state": "", "by": "", "plate": 0, "station": 0, "queue_at": Vector2(10.5, 10.5)}, "")
	t.eq(MealOrders.entry("garden_salad", 4, "counter", Vector2(10.5, 10.5), 2, 3, Vector2(10.5, 11.45)).queue_at, Vector2(10.5, 11.45), "")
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


# The grid and the table's list are kept while only other builds change, and built again once the back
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


# Review I1: inside a building a table cooks from that building's storage, out to 30 tiles, and not from a crate outside,
# as prep has it. Walls put up after the list was made count at once.
func test_indoors_a_table_reaches_only_its_building(t):
	shop()
	var inside := out_back(Vector2i(38, 10), MAKINGS)
	var outside := out_back(Vector2i(21, 29), MAKINGS)
	var order := an_order("garden_salad", 1)
	t.eq(states({7: order})[7][0], MealOrders.OUT, "out in the open, both are past 16 tiles")
	walled(Vector2i(19, 9), Vector2i(39, 11))
	assert(not Roofs.building(land.state, Vector2i(20, 9)).is_empty() and Roofs.building(land.state, Vector2i(21, 29)).is_empty(), "close the table in")
	t.eq(states({7: order}), {7: [MealOrders.MAKE, 0, table]}, "the building's crate counts from 17 tiles")
	same_reach(t, table)
	fill(inside, {})
	t.eq(states({7: order})[7][0], MealOrders.OUT, "a crate outside, 20 tiles off, doesn't")
	t.ok(MealOrders.near_station(land.state, table).has(inside) and not MealOrders.near_station(land.state, table).has(outside), "")
	same_reach(t, table)


# Storage with no slots yet isn't in storage_for's list, and goes on it once it's given them, with no build placed.
func test_storage_given_its_slots_counts_at_once(t):
	shop()
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(6, 9), "turn": 0, "left": 0, "by": SAM}})
	assert(Zones.zone_of(land.state, id) == 0, "keep the crate out the back")
	var order := an_order("garden_salad", 1)
	t.eq(states({7: order})[7][0], MealOrders.OUT, "")
	t.ok(not MealOrders.near_station(land.state, table).has(id), "nothing in it yet")
	land.set_build(id, {"slots": [{"item": "lettuces", "count": 1}, {"item": "tomatoes", "count": 1}, {"item": "radishes", "count": 1}, null]})
	t.eq(states({7: order}), {7: [MealOrders.MAKE, 0, table]}, "")
	same_reach(t, table)


# Re-review N1: a crate painted into another shop's zone isn't back store any more, so the table stops counting it, and
# rubbed out again it counts again, with no build on the table's list changed.
func test_a_crate_painted_into_another_shop_stops_counting(t):
	shop()
	var crate := out_back(Vector2i(6, 9), MAKINGS)
	var order := an_order("garden_salad", 1)
	var other := put("counter", Vector2i(6, 22), {"till": only(["garden_salad"])})
	var shop_b := Zones.zone_of(land.state, other)
	assert(shop_b != 0 and shop_b != zone and Zones.zone_of(land.state, crate) == 0, "a second shop, away from the crate")
	t.eq(states({7: order}), {7: [MealOrders.MAKE, 0, table]}, "out the back, it counts")
	land.state.zones[shop_b].cells[Vector2i(6, 9)] = true
	Zones.changed()
	assert(Zones.zone_of(land.state, crate) == shop_b)
	t.eq(states({7: order})[7][0], MealOrders.OUT, "painted into the other shop, it doesn't")
	same_reach(t, table)
	land.state.zones[shop_b].cells.erase(Vector2i(6, 9))
	Zones.changed()
	t.eq(states({7: order}), {7: [MealOrders.MAKE, 0, table]}, "rubbed out again, it does")
	same_reach(t, table)


# Fix round 2: a wall that closes the table in changes its list at once (as the room test above shows for a crate).
func test_the_wall_that_closes_a_table_in_changes_its_list(t):
	shop()
	var inside := out_back(Vector2i(38, 10), MAKINGS)
	var order := an_order("garden_salad", 1)
	walled(Vector2i(19, 9), Vector2i(39, 11))
	var last := Edges.between(Vector2i(19, 9), Vector2i(18, 9))
	land.change({"do": "piece", "at": last, "piece": null})
	assert(Roofs.building(land.state, Vector2i(20, 9)).is_empty(), "leave the room open")
	t.eq(states({7: order})[7][0], MealOrders.OUT, "open, the crate's 17 tiles off")
	var before := MealOrders.near_station(land.state, table)
	land.change({"do": "piece", "at": last, "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	t.eq(states({7: order}), {7: [MealOrders.MAKE, 0, table]}, "closed in, it's the building's")
	t.ok(inside in MealOrders.near_station(land.state, table) and not inside in before, "")
	same_reach(t, table)


# Review I2 (a): a table in no zone cooks from whatever storage_for gives it, the shop's crates within 16 tiles too.
func test_a_back_store_table_reaches_the_shop_crates(t):
	shop()
	fill(crate_in, MAKINGS)
	land.change({"do": "build", "id": table, "build": null})
	var out_table := put("prep_table", Vector2i(22, 18))
	var was := Zones.zone_of(land.state, out_table)
	if was != 0:
		land.request(SAM, "zone_paint", {"id": was, "from": Vector2i(22, 18), "to": Vector2i(23, 18), "is_on": false})
	assert(Zones.zone_of(land.state, out_table) == 0, "keep the table out the back")
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.MAKE, 0, out_table]}, "")
	same_reach(t, out_table)


# Review I2 (b): a fridge in a painted zone with no till is back store, and the counter's staff fetch from it.
func test_a_fridge_in_a_zone_with_no_till_is_fetched_from(t):
	shop()
	var cells := [Vector2i(27, 13), Vector2i(28, 13)]
	assert(not is_taken(cells), "put the fridge on free tiles")
	var cold := put("fridge", cells[0])
	for one in land.state.zones.values():
		for cell in cells:
			one.cells.erase(cell)
	var cold_room: int = land.state.next_zone
	land.state.zones[cold_room] = {"name": "Cold room", "cells": {cells[0]: true, cells[1]: true}, "by": SAM, "is_auto": false, "is_painted": true}
	land.state.next_zone += 1
	Zones.changed()
	assert(Zones.zone_of(land.state, cold) == cold_room)
	fill(cold, {"garden_salad": 1})
	t.ok(cold in Kitchen.stores_for_counter(land.state, land.state.builds[counter], Kitchen.PLATES_FROM), "staff fetch from it")
	t.eq(states({7: an_order("garden_salad", 1)}), {7: [MealOrders.READY, cold, 0]}, "")


# Review M5: storage that becomes something else is seen as what it is now.
func test_a_crate_made_a_fridge_is_fetched_from(t):
	shop()
	var box := out_back(Vector2i(30, 15), {"garden_salad": 1})
	var order := an_order("garden_salad", 1)
	t.eq(states({7: order})[7][0], MealOrders.OUT, "plates aren't fetched from a crate")
	assert(not is_taken([Vector2i(31, 15)]))
	land.change({"do": "build", "id": box, "build": land.state.builds[box].merged({"what": "fridge"}, true)})
	assert(Zones.zone_of(land.state, box) == 0, "keep the fridge out the back")
	t.eq(states({7: order}), {7: [MealOrders.READY, box, 0]}, "")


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
# Three bars of 4 ms, never loosened (Task 2's Step 0 and review I3):
# - warm: what each table reaches is counted again only where a build on its list has changed;
# - cold, just after builds changed (the zones index is new, which other code rebuilds anyway, so it's built before
#   timing): where plates are and which stations make each dish are worked out again, and the grid and lists are
#   checked against it;
# - rebuilt, as after storage was put down or moved: the grid is built again and each table's storage in reach found
#   again.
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
		MealOrders._grid_ids = []
		began = Time.get_ticks_usec()
		MealOrders.work_out(land.state, orders)
		rebuilt = mini(rebuilt, Time.get_ticks_usec() - began)
	print("  working out took %d us warm, %d us cold, %d us rebuilt (bars 4 ms each)" % [warm, cold, rebuilt])
	t.ok(warm < 4000, "warm under 4 ms: %d us" % warm)
	t.ok(cold < 4000, "cold under 4 ms: %d us" % cold)
	t.ok(rebuilt < 4000, "rebuilt under 4 ms: %d us" % rebuilt)


# Re-review: plates in our hands claim orders on each pass (Service._claim_held). The worst of it: ten of us holding
# plates of ordered dishes, 22 tiles or more from all 16 orders, so every order's looked at for every one, with 200
# shoppers about. Best of five, against a 0.5 ms budget (bar 1 ms), well inside a pass's 4 ms.
func test_claiming_held_plates_is_cheap(t):
	full_land()
	for i in range(1, 10):
		land.arrive("Mate%d" % i, Looks.clean({"name": "Mate%d" % i}))
	var names: Array = land.state.people.keys()
	for i in names.size():
		land._spots[names[i]] = Vector2(10.5 + i * 7.0, 62.5)
		land.set_person(names[i], {"plates": Plates.of(["pumpkin_wrap", "pumpkin_wrap", "fruit_cup"])})
	var n := 0
	for spot in Dishes.serving_spots(land.state):
		for dish in ["pumpkin_wrap", "fruit_cup"]:
			n += 1
			land.change({"do": "meal_order", "id": n, "order": order_at(dish, n, spot)})
	for i in 200:
		land.traffic.shoppers.append({"id": 1000 + i, "at": Vector2(30.5, 30.5)})
	for id: int in land.state.meal_orders:
		land.traffic.shoppers.append({"id": id, "at": land.state.meal_orders[id].at})
	land.take_changes()
	var best := 1 << 30
	for i in 5:
		var began := Time.get_ticks_usec()
		land.service._claim_held(land.state.meal_orders)
		best = mini(best, Time.get_ticks_usec() - began)
	print("  claiming held plates took %d us (10 of us, 16 orders, %d shoppers; budget 0.5 ms, bar 1 ms)" % [best, land.traffic.shoppers.size()])
	t.eq([names.size(), n], [10, 16], "")
	t.ok(land.state.meal_orders.values().all(func(order): return order.by == ""), "too far off to claim any")
	t.ok(best < 1000, "under 1 ms: %d us" % best)


# Fix round 2: a building made or broken far from every table leaves every list as it was. One wall closes a small building
# far off, and one pass after it is timed (Homestead._buildings_in, which other code pays anyway, included), with a bar of
# 4 ms. Never loosen it.
func test_a_wall_far_off_is_cheap(t):
	full_land()
	var orders := {}
	var n := 0
	for spot in Dishes.serving_spots(land.state):
		for dish in ["pumpkin_wrap", "fruit_cup"]:
			n += 1
			orders[n] = order_at(dish, n, spot)
	var tables := []
	for spot in Dishes.serving_spots(land.state):
		tables.append_array(Zones.prep_tables_in(land.state, Zones.zone_of(land.state, spot)))
	var room := Vector2i(86, 26)
	land.change({"do": "piece", "at": Edges.of_cell(room), "piece": {"what": "timber_floor", "drew": SAM, "built": SAM}})
	for side in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT]:
		land.change({"do": "piece", "at": Edges.between(room, room + side), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	var last := Edges.between(room, room + Vector2i.RIGHT)
	MealOrders.work_out(land.state, orders)
	var lists := tables.map(func(id): return MealOrders.near_station(land.state, id))
	var took := 1 << 30
	for i in 5:
		land.change({"do": "piece", "at": last, "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
		var began := Time.get_ticks_usec()
		MealOrders.work_out(land.state, orders)
		took = mini(took, Time.get_ticks_usec() - began)
		t.ok(not Roofs.building(land.state, room).is_empty(), "a building far off")
		land.change({"do": "piece", "at": last, "piece": null})
		MealOrders.work_out(land.state, orders)
	t.ok(tables.all(func(id): return is_same(MealOrders.near_station(land.state, id), lists[tables.find(id)])), "every list kept")
	print("  a pass after a wall far off took %d us (bar 4 ms)" % took)
	t.ok(took < 4000, "under 4 ms: %d us" % took)


# Each list is what the game gives the table and nothing else: Homestead.storage_for from its middle (16 tiles out in the
# open, its building's inside one), and its zone's storage within COOKS_WITHIN when its zone has a till.
func test_a_station_list_holds_only_what_it_reaches(t):
	full_land()
	for spot in Dishes.serving_spots(land.state):
		for table in Zones.prep_tables_in(land.state, Zones.zone_of(land.state, spot)):
			var build: Dictionary = land.state.builds[table]
			var middle := Plot.middle_of(build)
			var near := MealOrders.near_station(land.state, table)
			t.ok(not near.is_empty(), "%d has a list" % table)
			var of_zone := Zones.kitchen_zone(land.state, build)
			var expected := {}
			for id in Zones.storage_in(land.state, of_zone) if of_zone != 0 else []:
				if Plot.middle_of(land.state.builds[id]).distance_to(middle) <= Kitchen.COOKS_WITHIN:
					expected[id] = true
			for id in Homestead.storage_for(land.state, middle, true):
				expected[id] = true
			var got := near.duplicate()
			got.sort()
			var want := expected.keys()
			want.sort()
			t.eq(got, want, "%d's list" % table)
			same_reach(t, table)
