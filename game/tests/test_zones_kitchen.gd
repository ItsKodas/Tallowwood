extends "res://tests/kitchen_land.gd"

# Kitchens and benches by zone. A prep table in a zone with a counter or bell cooks from all that zone's storage and the
# back store near it, never another zone's, and puts what it makes where a counter of its zone can fetch it. Counter staff
# fetch from their zone's fridges and the back store's within 14. Anything that pays takes from the back store first.
# Outside every zone, or in one with nowhere to serve from, a kitchen works as it always has.


# Cleared land with nothing built, and Sam with nothing in hand.
func begin() -> void:
	start([SAM])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.state.hour = 12.0
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})


func zone_of(id: int) -> int:
	return Zones.zone_of(land.state, id)


func stock(id: int, goods: Dictionary) -> void:
	var slots := Bag.empty(Things.BUILDS[land.state.builds[id].what].slots)
	var i := 0
	for item in goods:
		slots[i] = {"item": item, "count": goods[item]}
		i += 1
	land.set_build(id, {"slots": slots})


func count(id: int, item: String) -> int:
	return Bag.count(land.state.builds[id].slots, item)


const SALAD := {"lettuces": 4, "tomatoes": 4, "radishes": 4}


# Sam at the front of a prep table, starting a salad.
func prep_at(id: int) -> String:
	var middle := Plot.middle_of(land.state.builds[id])
	land._spots[SAM] = Vector2(middle.x, land.state.builds[id].cell.y - 0.4)
	return land.request(SAM, "prep", {"id": id, "dish": "garden_salad"})


# Sam says the lot at this table is packed, and the host's floor passes, so it's made. With no lot open, time just passes.
func prepped(id: int) -> void:
	land.request(SAM, "prep_done", {"id": id, "dish": "garden_salad", "again": false})
	drive(Dishes.HAND_SECONDS + 0.5)


# Counter staff with someone waiting for this at a serving spot: the walker, as they set off.
func fetch_for(spot: int, dish := "garden_salad") -> Dictionary:
	var walker := {"name": "Kim", "id": 7, "at": Dishes.behind(land.state, land.state.builds[spot]), "facing": 0.0, "way": [],
		"doing": "at_post", "carries": "", "wait": 0.0, "seen": 5}
	land.set_build(spot, {"ticket": {"id": 5, "dish": dish}, "served_by": ""})
	land.staff._counter(walker, spot, land.state.builds[spot])
	return walker


# The fridge they go to for a salad, or 0.
func fetches_from(spot: int) -> int:
	var walker := fetch_for(spot)
	land.set_build(spot, {"ticket": null})
	return walker.get("fridge", 0) if walker.doing == "fetching" else 0


func test_a_table_cooks_from_a_crate_across_its_zone(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var table := put("prep_table", Vector2i(17, 20))
	var fridge := put("fridge", Vector2i(18, 22))
	# 9.5 from the counter, and 22 from the table.
	var crate := put("crate", Vector2i(40, 20))
	stock(crate, SALAD)
	t.eq([zone_of(table), zone_of(fridge), zone_of(crate)], [zone_of(counter), zone_of(counter), zone_of(counter)], "all in the counter's zone")
	t.eq(Plot.far_from(Plot.middle_of(land.state.builds[table]), Plot.area(land.state.builds[crate])), 22.0, "22 away")
	t.eq(prep_at(table), "", "")
	prepped(table)
	t.eq([count(fridge, "garden_salad"), count(crate, "lettuces")], [5, 3], "made from the crate across the zone")


# A zone's 600 tiles can be painted anywhere, but a table only cooks from its zone's storage within 34 of it, about a
# compact zone's corner to corner, so a single painted tile can't reach a crate across the land.
func test_a_table_cooks_from_its_zone_only_within_34(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var table := put("prep_table", Vector2i(17, 20))
	var fridge := put("fridge", Vector2i(18, 22))
	var middle := Plot.middle_of(land.state.builds[table])
	var far := put("crate", Vector2i(roundi(middle.x + 54.5), 20))
	var near := put("crate", Vector2i(roundi(middle.x + 29.5), 22))
	var zone := zone_of(counter)
	for crate in [far, near]:
		var cell := Zones.cell_of(land.state, land.state.builds[crate])
		t.eq(land.request(SAM, "zone_paint", {"id": zone, "from": cell, "to": cell, "is_on": true}), "", "painted in")
		t.eq(zone_of(crate), zone, "in the counter's zone")
	var away := [Plot.middle_of(land.state.builds[far]).distance_to(middle), Plot.middle_of(land.state.builds[near]).distance_to(middle)]
	t.ok(away[0] >= 55.0 and away[1] > 30.0 and away[1] < 31.0, "55 and 30 away: %s" % [away])
	stock(far, SALAD)
	var why := prep_at(table)
	t.ok(why.begins_with("Needs"), "the crate 55 away isn't in reach: %s" % why)
	prepped(table)
	t.eq([count(fridge, "garden_salad"), count(far, "lettuces")], [0, 4], "nothing's made from it")
	stock(near, SALAD)
	t.eq(prep_at(table), "", "")
	prepped(table)
	t.eq([count(fridge, "garden_salad"), count(near, "lettuces"), count(far, "lettuces")], [5, 3, 4], "made from the one 30 away")


func test_a_table_never_cooks_from_another_zone(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var other := put("counter", Vector2i(44, 20))
	var table := put("prep_table", Vector2i(24, 20))
	put("fridge", Vector2i(24, 22))
	# 13 from the table: 7.5 from its counter, and 5.5 from the other.
	var crate := put("crate", Vector2i(38, 20))
	stock(crate, SALAD)
	t.ok(zone_of(counter) != zone_of(other), "two zones")
	t.eq([zone_of(table), zone_of(crate)], [zone_of(counter), zone_of(other)], "")
	t.ok(prep_at(table) != "", "the crate's in another shop")
	t.eq(count(crate, "lettuces"), 4, "")


func test_a_table_uses_nearby_back_store(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var table := put("prep_table", Vector2i(24, 20))
	var fridge := put("fridge", Vector2i(24, 22))
	# 10 from the table and 15.5 from the counter.
	var crate := put("crate", Vector2i(14, 20))
	stock(crate, SALAD)
	t.eq([zone_of(table), zone_of(crate)], [zone_of(counter), 0], "")
	t.eq(prep_at(table), "", "")
	prepped(table)
	t.eq([count(fridge, "garden_salad"), count(crate, "lettuces")], [5, 3], "")


func test_prep_puts_dishes_only_where_a_counter_can_fetch_them(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var table := put("prep_table", Vector2i(18, 20))
	var fridge := put("fridge", Vector2i(26, 22))
	# 3 from the table, but 15.5 from the counter.
	var back := put("fridge", Vector2i(14, 20))
	t.eq([zone_of(table), zone_of(fridge), zone_of(back)], [zone_of(counter), zone_of(counter), 0], "")
	give(SAM, SALAD)
	t.eq(prep_at(table), "", "")
	prepped(table)
	t.eq([count(fridge, "garden_salad"), count(back, "garden_salad")], [5, 0], "in the zone's fridge, not the nearer one")
	# Every slot full.
	var full := Bag.empty(Things.BUILDS.fridge.slots)
	for i in full.size():
		var dish: String = Dishes.COLD[i % Dishes.COLD.size()]
		full[i] = {"item": dish, "count": Bag.stack_of(dish)}
	land.set_build(fridge, {"slots": full})
	t.eq(Kitchen.fridge_room(land.state, land.state.builds[table], "garden_salad"), 0, "no room it can use")
	t.eq(prep_at(table), Dishes.NO_FRIDGE, "")


func test_counter_staff_fetch_from_zone_and_nearby_back_store_fridges(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var other := put("counter", Vector2i(44, 20))
	# 9.7 from the counter, in the other's zone.
	var theirs := put("fridge", Vector2i(39, 22))
	# 5.3 from the counter, and not for sale.
	var near := put("fridge", Vector2i(26, 24))
	t.eq(land.request(SAM, "not_for_sale", {"id": near}), "", "")
	# 16 from the counter, in no zone.
	var far := put("fridge", Vector2i(30, 36))
	# 20 from the counter, painted into its zone.
	var painted := put("fridge", Vector2i(30, 40))
	t.eq(land.request(SAM, "zone_paint", {"id": zone_of(counter), "from": Vector2i(30, 40), "to": Vector2i(31, 40), "is_on": true}), "", "")
	t.eq([zone_of(theirs), zone_of(near), zone_of(far), zone_of(painted)], [zone_of(other), 0, 0, zone_of(counter)], "")
	var fridges := [theirs, near, far, painted]
	for fridge in fridges:
		for each in fridges:
			stock(each, {"garden_salad": 3} if each == fridge else {})
		var can: bool = fridge == near or fridge == painted
		t.eq(fetches_from(counter), fridge if can else 0, "fridge %d" % fridge)
		t.eq(land.traffic._has_nearby(land.state.builds[counter], "garden_salad"), can, "Traffic agrees on fridge %d" % fridge)
	stock(theirs, {"garden_salad": 3})
	t.eq(fetches_from(other), theirs, "their own counter does")


# Task 5's two-sign kitchen, from a save before zones: sign A's middle at (1, 0.5), sign B's at (19, 0.5), a counter's
# at (19, 6.5), and a fridge's at (9, 3.5), 9 from sign A and 10 from the counter. That test has the fridge off the grid at
# (9.5, 3.4), but a fridge only goes on the grid, and staff can't walk round one that isn't.
# A fridge with no slots yet holds nothing, so counter staff never look in it, in the zone or the back store.
func test_counter_staff_skip_a_fridge_with_no_slots(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var fridge := put("fridge", Vector2i(32, 22))
	var bare := []
	for cell in [Vector2i(28, 22), Vector2i(30, 30)]:
		bare.append(land.state.next_id)
		land.change({"do": "build", "id": bare.back(), "build": {"what": "fridge", "cell": cell, "turn": 0, "left": 0, "by": SAM}})
	land.request(SAM, "not_for_sale", {"id": bare[1]})
	t.eq(bare.map(zone_of), [zone_of(counter), 0], "one in the zone, one in the back store within 14")
	t.ok(bare.all(func(id): return not land.state.builds[id].has("slots")), "")
	t.eq(Kitchen.fridges_for_counter(land.state, land.state.builds[counter]), [fridge], "only the one that holds something")


func test_an_old_counter_still_fetches_from_its_fridge(t):
	var state: Dictionary = Homestead.start(7).state
	for field in ["zones", "kept_out", "next_zone"]:
		state.erase(field)
	state.wild = {}
	state.builds = {
		1: {"what": "sign", "cell": Vector2i(0, 0), "turn": 0, "left": 0, "sells": ["wood"]},
		2: {"what": "sign", "cell": Vector2i(18, 0), "turn": 0, "left": 0, "sells": ["wood"]},
		3: Plot.anywhere("counter", Vector2(19.0, 6.5), 0).merged({"left": 0}),
		4: {"what": "fridge", "cell": Vector2i(8, 3), "turn": 0, "left": 0, "slots": [{"item": "garden_salad", "count": 3}, null, null, null]},
	}
	state.next_id = 5
	var a: Dictionary = state.builds[1]
	var fridge_at := Plot.middle_of(state.builds[4])
	t.eq([snappedf(fridge_at.distance_to(Plot.middle_of(a)), 1.0), snappedf(fridge_at.distance_to(Plot.middle_of(state.builds[3])), 1.0)], [9.0, 10.0], "the layout")
	t.ok(Plot.far_from(Plot.middle_of(a), Plot.area(state.builds[4])) <= Homestead.SELLS_WITHIN, "within 10 of sign A")
	land = Homestead.new(state, {})
	var counter := 3
	var fridge := 4
	t.eq([zone_of(fridge), zone_of(counter)], [zone_of(2), zone_of(2)], "the fridge went with its counter")
	t.ok(zone_of(1) != zone_of(2), "")
	var walker := fetch_for(counter)
	t.eq([walker.doing, walker.get("fridge", 0)], ["fetching", fridge], "staff set off for it")
	land.staff._take_plate(walker)
	t.eq([walker.carries, count(fridge, "garden_salad")], ["garden_salad", 2], "and fetch a plate")
	t.ok(land.traffic._has_nearby(land.state.builds[counter], "garden_salad"), "")


func test_a_fridge_on_a_signs_room_still_serves_a_counter_13_away(t):
	begin()
	var sign := put("sign", Vector2i(40, 0))
	# On a tile of the sign's room, so in its zone.
	var fridge := put("fridge", Vector2i(40, 2))
	# 15 from the sign, straight back from the road.
	var counter := put("counter", Vector2i(41, 15))
	var table := put("prep_table", Vector2i(40, 10))
	t.eq(snappedf(Plot.middle_of(land.state.builds[fridge]).distance_to(Plot.middle_of(land.state.builds[counter])), 1.0), 13.0, "13 away")
	t.ok(zone_of(counter) != zone_of(sign), "the counter starts its own zone")
	t.eq([zone_of(fridge), zone_of(table)], [zone_of(sign), zone_of(counter)], "the fridge stays in the sign's")
	give(SAM, SALAD)
	t.eq(prep_at(table), "", "")
	prepped(table)
	t.eq(count(fridge, "garden_salad"), 5, "prep puts dishes in it")
	t.eq(fetches_from(counter), fridge, "staff fetch from it")
	t.ok(land.traffic._has_nearby(land.state.builds[counter], "garden_salad"), "")


func test_prep_staff_make_only_their_zones_menu(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var other := put("counter", Vector2i(44, 20))
	put("menu_board", Vector2i(32, 19), {"menu": ["garden_salad"], "is_open": true})
	put("menu_board", Vector2i(46, 19), {"menu": ["fruit_cup"], "is_open": true})
	t.eq([Dishes.menu_at(land.state, counter), Dishes.menu_at(land.state, other)], [["garden_salad"], ["fruit_cup"]], "")
	var table := put("prep_table", Vector2i(24, 20))
	var fridge := put("fridge", Vector2i(24, 22))
	var shelves := put("shelves", Vector2i(26, 17))
	stock(shelves, SALAD.merged({"strawberries": 8, "pineapples": 2}))
	t.eq([zone_of(table), zone_of(fridge), zone_of(shelves)], [zone_of(counter), zone_of(counter), zone_of(counter)], "")
	# Running low on salad, and out of fruit cups, which only the other counter sells.
	stock(fridge, {"garden_salad": 2})
	t.eq(Staff.wanted_dish(land, "Kim", land.state.builds[table]), "garden_salad", "")
	stock(fridge, {"garden_salad": 5})
	t.eq(Staff.wanted_dish(land, "Kim", land.state.builds[table]), "", "")


func test_a_table_in_a_zone_with_no_counter_works_as_today(t):
	begin()
	var sign := put("sign", Vector2i(40, 0))
	# On a tile of the sign's room.
	var table := put("prep_table", Vector2i(40, 3))
	var crate := put("crate", Vector2i(44, 5))
	stock(crate, SALAD)
	var counter := put("counter", Vector2i(41, 15))
	put("menu_board", Vector2i(43, 14), {"menu": ["garden_salad"], "is_open": true})
	# 9.5 from the table, in the counter's zone.
	var fridge := put("fridge", Vector2i(40, 13))
	t.eq([zone_of(table), zone_of(crate)], [zone_of(sign), zone_of(sign)], "")
	t.eq(zone_of(fridge), zone_of(counter), "")
	t.ok(zone_of(counter) != zone_of(sign), "")
	t.eq(Staff.wanted_dish(land, "Kim", land.state.builds[table]), "garden_salad", "every menu")
	t.eq(prep_at(table), "", "")
	prepped(table)
	t.eq([count(fridge, "garden_salad"), count(crate, "lettuces")], [5, 3], "from the storage near it, into the fridge near it")


func test_outside_every_zone_the_kitchen_works_as_today(t):
	begin()
	var counter := put("counter", Vector2i(30, 20))
	var fridge := put("fridge", Vector2i(26, 22))
	# 15.5 from the counter.
	var table := put("prep_table", Vector2i(14, 20))
	var crate := put("crate", Vector2i(27, 19))
	stock(crate, SALAD)
	t.eq([zone_of(fridge), zone_of(crate), zone_of(table)], [zone_of(counter), zone_of(counter), 0], "")
	t.eq(prep_at(table), "", "")
	prepped(table)
	t.eq([count(fridge, "garden_salad"), count(crate, "lettuces")], [5, 3], "from a zone's crate, into a zone's fridge")
	# A counter rubbed out of its zone, 8.9 from that fridge.
	var alone := put("counter", Vector2i(20, 28))
	t.eq(land.request(SAM, "zone_paint", {"id": zone_of(alone), "from": Vector2i(20, 28), "to": Vector2i(20, 28), "is_on": false}), "", "")
	t.eq(zone_of(alone), 0, "")
	t.eq(fetches_from(alone), fridge, "staff fetch from any fridge within 14")
	t.ok(land.traffic._has_nearby(land.state.builds[alone], "garden_salad"), "")


func test_building_takes_from_the_back_store_first(t):
	begin()
	var sign := put("sign", Vector2i(40, 0))
	var shop := put("crate", Vector2i(43, 5))
	# 12 from the sign.
	var back := put("crate", Vector2i(53, 5))
	stock(shop, {"wood": 10})
	stock(back, {"wood": 10})
	t.eq([zone_of(shop), zone_of(back)], [zone_of(sign), 0], "")
	land._spots[SAM] = Vector2(47.5, 5.5)
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": Vector2i(47, 7), "turn": 0}), "", "")
	t.eq([count(back, "wood"), count(shop, "wood")], [4, 10], "the back store pays, though it's further")
	t.eq(land.request(SAM, "place", {"what": "crate", "cell": Vector2i(49, 7), "turn": 0}), "", "")
	t.eq([count(back, "wood"), count(shop, "wood")], [0, 8], "then the shop")


func test_a_bench_still_fills_its_own_stockpile_in_a_zone(t):
	begin()
	var sign := put("sign", Vector2i(40, 0))
	# On a tile of the sign's room.
	var bench := put("workbench", Vector2i(40, 3))
	var pile := put("planks_stockpile", Vector2i(42, 3))
	var shelves := put("shelves", Vector2i(40, 4))
	var shop := put("crate", Vector2i(38, 2))
	# 11.5 from the sign and 11 from the bench.
	var back := put("crate", Vector2i(52, 4))
	stock(shop, {"wood": 10})
	stock(back, {"wood": 10})
	t.eq([zone_of(bench), zone_of(pile), zone_of(shelves), zone_of(shop), zone_of(back)], [zone_of(sign), zone_of(sign), zone_of(sign), zone_of(sign), 0], "")
	land._spots[SAM] = Vector2(39.4, 3.5)
	t.eq(land.request(SAM, "make", {"id": bench, "item": "planks", "many": 2}), "", "")
	t.eq([count(back, "wood"), count(shop, "wood")], [8, 10], "paid from the back store")
	for i in 100:
		land.making.step(0.05)
	t.eq([count(pile, "planks"), count(shelves, "planks")], [4, 0], "made into its own stockpile, not the nearer shelves")
