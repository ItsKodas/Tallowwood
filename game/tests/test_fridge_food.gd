extends "res://tests/stocking_land.gd"

# A fridge takes any food, not only dishes. It's filled by hand: the Stocker never drops into one, but a set-up fridge in the
# back store is somewhere it picks up from, like a crate.


func _clock() -> void:
	Ages.today = 5
	Ages.now = 5 * 24.0 + 12.0


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func hold_slots(id: int, given: Array) -> void:
	var slots: Array = Bag.empty(Things.BUILDS[land.state.builds[id].what].slots)
	for i in given.size():
		slots[i] = given[i]
	land.set_build(id, {"slots": slots})


# What a fridge should hold: every cold dish, and every food that keeps (hot dishes go in a hotbox).
func food_and_dishes() -> Array:
	var out: Array = Dishes.COLD.duplicate()
	for item in Things.STORABLE:
		if Ages.is_food(item) and not out.has(item):
			out.append(item)
	return out


func store(item: String) -> String:
	var bar: Array = land.state.people[SAM].bar
	var slot := bar.find_custom(func(s): return s != null and s.item == item)
	assert(slot >= 0, "%s isn't carried" % item)
	return land.request(SAM, "store", {"id": fridge, "slot": slot, "many": bar[slot].count})


func test_a_fridge_takes_produce(t):
	_clock()
	kitchen()
	land.set_person(SAM, {"bar": Bag.starting_bar()})
	give(SAM, {"tomatoes": 3})
	t.eq(store("tomatoes"), "", "tomatoes go in")
	t.eq(Bag.count(land.state.builds[fridge].slots, "tomatoes"), 3, "three in the fridge")
	land.ageing.run()
	var slot: Variant = land.state.builds[fridge].slots.filter(func(s): return s != null and s.item == "tomatoes")[0]
	t.eq(slot.get("at"), "fridge", "kept cold")
	_reset()


func test_a_fridge_turns_tools_and_rotten_away(t):
	kitchen()
	land.set_person(SAM, {"bar": Bag.starting_bar()})
	give(SAM, {"planks": 2, Things.HOE: 1, Ages.ROTTEN: 2})
	for item in ["planks", Things.HOE, Ages.ROTTEN]:
		var bar: Array = land.state.people[SAM].bar
		var slot := bar.find_custom(func(s): return s != null and s.item == item)
		t.ok(slot >= 0, "%s is carried" % item)
		t.eq(land.request(SAM, "store", {"id": fridge, "slot": slot, "many": 1}), Homestead.WONT_TAKE, "%s refused" % item)


func test_fridge_only_is_all_food_and_dishes(t):
	var only: Array = Storing.items_for("fridge")
	var have := {}
	for item in only:
		have[item] = true
	var want := {}
	for item in food_and_dishes():
		want[item] = true
	t.eq(have.keys().size(), only.size(), "no item listed twice")
	t.eq(have.keys().filter(func(i): return not want.has(i)), [], "nothing extra")
	t.eq(want.keys().filter(func(i): return not have.has(i)), [], "nothing missing")
	t.ok(not have.has(Ages.ROTTEN), "rotten food can't go in")


func test_fridge_chips(t):
	var carried := {}
	for item in Storing.items_for("fridge"):
		for tag in Storing.tags_of(item):
			carried[tag] = true
	var want: Array = Storing.TAGS.filter(func(tag): return carried.has(tag))
	t.eq(Storing.tags_for("fridge"), want, "the tags its items carry, in TAGS order")
	t.ok(want.has("Meal") and want.has("Produce") and want.has("Food"), "meals, produce and food")


# The kitchen's own fridge only ever gets what it cooks with, never what's there to sell.
func test_a_set_fridge_by_the_kitchen_is_only_for_what_it_cooks(t):
	shop()
	land.set_build(fridge, {"takes": {"tags": ["Meal", "Produce"], "items": []}})
	hold_slots(fridge, [{"item": "garden_salad", "count": 5}, {"item": "garden_salad", "count": 5}])
	t.eq(Zones.zone_of(land.state, fridge), zone, "in the shop's zone")
	var free: int = land.state.builds[fridge].slots.filter(func(s): return s == null).size()
	t.eq(free, 6, "six free slots")
	land.set_build(counter, {"till": only(["pumpkins"])})
	fill(back, {"pumpkins": 20})
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.ok(not trip.is_empty(), "something is carried")
	t.eq(trip.get("drops", []).filter(func(d): return d.id == fridge), [], "none into the fridge")
	# A menu need (lettuces on the menu, the back store holding some) goes there before any crate.
	land.set_build(counter, {"till": only(["garden_salad"])})
	land.set_build(board, {"menu": ["garden_salad"], "is_open": true})
	fill(back, {"tomatoes": 40, "lettuces": 40})
	var needs := Stocking.needs(land.state)
	t.ok(needs.any(func(n): return n.kind == "menu" and n.item == "lettuces"), "the menu needs lettuces")
	var again := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.ok(not again.is_empty() and again.drops.all(func(d): return d.id == fridge and d.kind == "menu"), "what's on the menu goes in it: %s" % [again])


func sign_selling(item: String, cell := Vector2i(24, 4)) -> int:
	return put("sign", cell, {"sells": [item]})


# A fridge out in the back store, in no zone.
func back_fridge(cell: Vector2i, takes: Variant = null) -> int:
	var id := put("fridge", cell)
	if Zones.zone_of(land.state, id) != 0:
		var was := Zones.zone_of(land.state, id)
		land.request(SAM, "zone_paint", {"id": was, "from": cell, "to": cell, "is_on": false})
	assert(Zones.zone_of(land.state, id) == 0)
	if takes != null:
		land.set_build(id, {"takes": takes})
	return id


func test_stocker_fetches_from_a_back_store_fridge(t):
	shop()
	land.set_build(board, {"is_open": false})
	sign_selling("lettuces")
	var cold := back_fridge(Vector2i(60, 40), {"tags": ["Produce"], "items": []})
	fill(cold, {"lettuces": 40})
	fill(back, {})
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	t.ok(trip.get("pickups", []).any(func(p): return p.id == cold and p.item == "lettuces"), "picks up from the fridge: %s" % [trip])
	t.ok(trip.get("drops", []).all(func(d): return d.id != cold), "never drops into it")


func test_an_unset_fridge_out_back_stocks_a_shop(t):
	shop()
	land.set_build(board, {"is_open": false})
	sign_selling("lettuces")
	var cold := back_fridge(Vector2i(60, 40))
	fill(cold, {"lettuces": 40})
	var held := Stocking.no_holds()
	t.eq(Stocking.sources(land.state, held), {"lettuces": [[cold, 40]]}, "a source, as a set one is")
	t.ok(Stocking.plan(land.state, Vector2(30.5, 5.5), held).get("pickups", []).all(func(p): return p.id == cold), "")


func test_a_set_fridge_of_strays_is_tidied(t):
	shop()
	land.set_build(board, {"is_open": false})
	var cold := back_fridge(Vector2i(60, 40), {"tags": ["Meal"], "items": []})
	fill(cold, {"lettuces": 6})
	var held := Stocking.no_holds()
	var trip := Stocking.tidy(land.state, Vector2(30.5, 5.5), held)
	t.ok(trip.get("pickups", []).any(func(p): return p.id == cold and p.item == "lettuces"), "lettuces wandered into a Meal fridge: %s" % [trip])
	t.ok(trip.get("drops", []).all(func(d): return d.id != cold), "never dropped into it")


func test_plates_still_fit(t):
	kitchen()
	hold_slots(fridge, range(6).map(func(_i): return {"item": "tomatoes", "count": 1}))
	t.eq(Kitchen.fridge_room(land.state, land.state.builds[table], "garden_salad"), Bag.stack_of("garden_salad") * 2, "two free slots of room")
	t.ok(not Kitchen.plate_in(land.state.builds[fridge], Plates.of(["garden_salad"])[0]).is_empty(), "a plate goes in a free slot")


func test_prep_cooks_from_a_fridge(t):
	kitchen()
	land.set_person(SAM, {"bar": Bag.starting_bar()})
	hold_slots(fridge, [{"item": "lettuces", "count": 4}, {"item": "tomatoes", "count": 4}, {"item": "radishes", "count": 4}])
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "garden_salad"}), "", "made from what's in the fridge")


func test_an_unset_fridge_out_the_back_still_counts_for_the_kitchen(t):
	shop()
	# The kitchen's own fridge out of its zone, in the prep table's reach, holding lettuces.
	t.eq(land.request(SAM, "zone_paint", {"id": zone, "from": Vector2i(20, 10), "to": Vector2i(21, 10), "is_on": false}), "", "")
	t.eq(Zones.zone_of(land.state, fridge), 0, "the fridge is in the back store")
	hold_slots(fridge, [{"item": "lettuces", "count": 7}])
	var survey := Stocking.survey(land.state, Stocking.no_holds())
	t.eq(survey.counts[zone].get("lettuces", 0), 7, "counted for the kitchen")
	t.eq(survey.sources.has("lettuces"), false, "though not a source")
	var need := Stocking.needs(land.state).filter(func(n): return n.kind == "menu" and n.item == "lettuces")
	t.ok(need.is_empty() or need[0].have >= 7, "the kitchen doesn't look short of what it has: %s" % [need])
