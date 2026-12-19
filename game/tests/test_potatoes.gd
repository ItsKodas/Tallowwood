extends "res://tests/stocking_land.gd"

# Potatoes, grown and sold, and chopped into cut chips at the prep table. Cut chips keep by the night, like a cold dish.

const HERE := Vector2i(22, 5)


func slot_of(item: String) -> int:
	var bar: Array = land.state.people[SAM].bar
	for i in bar.size():
		if bar[i] != null and bar[i].item == item:
			return i
	return -1


func tend(slot: int) -> String:
	land._time += 1.0
	return land.request(SAM, "tend", {"cell": HERE, "slot": slot})


func chips_in(id: int) -> Array:
	return land.state.builds[id].slots.filter(func(s): return s != null and s.item == "cut_chips")


func _morning() -> Dictionary:
	land.take_changes()
	land.end_day()
	return land.take_changes().filter(func(one): return one.do == "morning").back().report


func _reset() -> void:
	Ages.today = 0
	Ages.now = 0.0


func test_potatoes_grow(t):
	start([SAM, JO])
	clear_land()
	land.stand(SAM, Vector2(22.5, 4.0))
	give(SAM, {"hoe": 1, "seed_potatoes": 1})
	tend(slot_of("hoe"))
	t.eq(tend(slot_of("seed_potatoes")), "", "planted")
	var soil: Dictionary = land.state.soil[HERE]
	for i in 5:
		land.state.day += 1
		soil = Garden.overnight(soil, land.state.day, true, true)
		land.state.soil[HERE] = soil
	t.eq(tend(slot_of("hoe")), "", "picked")
	t.eq(bar_count(SAM, "potatoes"), 4, "four a plant")


func test_potatoes_sell_for_3(t):
	shop()
	var sign := put("sign", Vector2i(24, 4), {"sells": ["potatoes"]})
	fill(crate_in, {"potatoes": 8})
	t.eq(Zones.zone_of(land.state, sign), zone, "the sign is in the shop")
	var before: int = land.state.money
	t.eq(land.sell("potatoes", 2, crate_in, Vector2.ZERO), 2, "two sold")
	t.eq(land.state.money - before, 6, "$3 each")


func test_prep_cuts_chips(t):
	kitchen()
	give(SAM, {"potatoes": 4})
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "cut_chips"}), "", "")
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(land.request(SAM, "prep_done", {"id": table, "dish": "cut_chips", "again": false}), "", "")
	t.eq(chips_in(fridge), [{"item": "cut_chips", "count": 4, "day": Ages.today}], "four cut chips in the fridge, stamped today")
	t.eq(bar_count(SAM, "potatoes"), 0, "the potatoes are used")


func test_cut_chips_count_nights(t):
	kitchen()
	Ages.today = 0
	Ages.now = 0.0
	Ages.set_clock(land.state)
	var crate := put("crate", Vector2i(18, 12))
	var slots: Array = land.state.builds[crate].slots.duplicate(true)
	slots[0] = {"item": "cut_chips", "count": 3}
	land.set_build(crate, {"slots": slots})
	var cold: Array = land.state.builds[fridge].slots.duplicate(true)
	cold[0] = {"item": "cut_chips", "count": 4, "day": Ages.today}
	land.set_build(fridge, {"slots": cold})
	land.set_person(SAM, {"bar": Bag.starting_bar(), "pack": []})
	give(SAM, {"cut_chips": 2})
	t.eq(_morning().rotted, 3 + 2, "the first night: the crate's and the pack's rot, the fridge's keeps")
	t.eq(Bag.count(land.state.builds[crate].slots, "cut_chips"), 0, "none left in the crate")
	t.eq(Bag.count(land.state.builds[crate].slots, Ages.ROTTEN), 3, "rotten in the crate")
	t.eq(Carry.count(land.state.people[SAM], "cut_chips"), 0, "none in Sam's bags")
	t.eq(Carry.count(land.state.people[SAM], Ages.ROTTEN), 2, "rotten in Sam's bags")
	t.eq(Bag.count(land.state.builds[fridge].slots, "cut_chips"), 4, "the fridge's last a night")
	t.eq(land.state.builds[fridge].slots[0].day, 1, "still the day they were made")
	t.eq(_morning().rotted, 4, "the second night the fridge's go too")
	t.eq(Bag.count(land.state.builds[fridge].slots, "cut_chips"), 0, "none left")
	_reset()


func test_cut_chips_go_in_bags(t):
	start([SAM])
	clear_land()
	land.set_person(SAM, {"bar": Bag.starting_bar(), "pack": []})
	give(SAM, {"cut_chips": 6})
	t.eq(Carry.count(land.state.people[SAM], "cut_chips"), 6, "carried")
	t.eq(land.state.people[SAM].get("plates", []), [], "not on plates")
	t.ok(not Dishes.is_dish("cut_chips"), "not a dish")


func test_stocker_leaves_cut_chips(t):
	shop()
	var cold := put("fridge", Vector2i(62, 40))
	if Zones.zone_of(land.state, cold) != 0:
		land.request(SAM, "zone_paint", {"id": Zones.zone_of(land.state, cold), "from": Vector2i(62, 40), "to": Vector2i(62, 40), "is_on": false})
	var slots: Array = Bag.empty(Things.BUILDS.fridge.slots)
	slots[0] = {"item": "cut_chips", "count": 4, "day": 0}
	land.set_build(cold, {"slots": slots})
	t.eq(Zones.zone_of(land.state, cold), 0, "the fridge is in the back store")
	var trip := Stocking.plan(land.state, Vector2(30.5, 5.5), Stocking.no_holds())
	for drop in trip.get("drops", []):
		t.ok(drop.get("item", "") != "cut_chips", "no cut chips carried")
	t.ok(not trip.get("loads", []).any(func(l): return l.item == "cut_chips"), "none in the loads")


func test_prep_steps_cut_chips(t):
	var h = load("res://tests/test_prep_steps.gd").new()
	var steps := PrepSteps.new("cut_chips", 4)
	t.eq(steps.foods, ["potatoes"], "one food")
	h.chop_all(steps)
	t.eq(steps.step, PrepSteps.TOGETHER, "chopped")
	for i in 4:
		h.build_one(steps)
		h.stack(steps)
	t.ok(steps.is_done(), "four servings stacked, and it's done")


func test_pictures_exist(t):
	t.ok(PrepPictures.PICTURES.has(PrepPictures.piece_of("potatoes")), "a potato piece")
	t.ok(PrepPictures.PICTURES.has(PrepPictures.pieces_of("potatoes")) or PrepPictures.pieces_of("potatoes") == "", "pieces")
	t.ok(PrepPictures.texture("piece_potato") != null, "the potato to chop")
	t.ok(PrepPictures.texture("tray_chips") != null, "the tray of cut chips")
	for stage in Garden.STAGES:
		t.ok(Fields.mesh("potatoes", stage) != null, "a potato plant at stage %d" % stage)
		t.ok(Fields.mesh("potatoes", stage, true) != null, "a wilted one at stage %d" % stage)
	t.ok(Fields.dead_mesh("potatoes") != null, "a dead one")
