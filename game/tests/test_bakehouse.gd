extends "res://tests/stocking_land.gd"

# Wheat grown, milled into flour at a hand mill by turning its handle, and baked into loaves in an oven that works like the
# fryer. Every bit of it can be stored and sold, and the loaves go into a salad sandwich like any from town.

const HERE := Vector2i(22, 5)
const MILL_AT := Vector2i(30, 5)
const OVEN_AT := Vector2i(34, 5)


func slot_of(item: String) -> int:
	var bar: Array = land.state.people[SAM].bar
	for i in bar.size():
		if bar[i] != null and bar[i].item == item:
			return i
	return -1


func tend(slot: int) -> String:
	land._time += 1.0
	return land.request(SAM, "tend", {"cell": HERE, "slot": slot})


# Built where nothing's in the way, with Sam stood in front of it after.
func station(what: String, cell: Vector2i) -> int:
	land.stand(SAM, Vector2(cell) + Vector2(0.5, 1.4))
	var id := build(SAM, what, cell)
	stand_by(id)
	return id


func stand_by(id: int) -> void:
	land.stand(SAM, Plot.middle_of(land.state.builds[id]) + Vector2(0.0, 0.9))


func make(id: int, item: String, many := 1) -> String:
	return land.request(SAM, "make", {"id": id, "item": item, "many": many})


func mill(id: int) -> String:
	return land.request(SAM, "mill", {"id": id})


# A click at the oven, with the oven's acts as Sam last saw them.
func bake(id: int, does: String) -> String:
	return land.request(SAM, "bake", {"id": id, "does": does, "slot": 0, "seen": int(land.state.builds[id].get("acts", 0)), "now": NAN})


# On the cook clock, which the oven goes by.
func wait(seconds: float) -> void:
	land.state.cook_clock += seconds
	Ages.cook_now = land.state.cook_clock


func tray_of(id: int) -> Dictionary:
	return land.state.builds[id].get("tray", {})


func stage_of(id: int) -> int:
	return Baking.stage(tray_of(id), land.state.cook_clock)


func begin() -> void:
	start([SAM])
	clear_land()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR), "pack": []})


func test_wheat_grows_and_is_picked(t):
	begin()
	land.stand(SAM, Vector2(22.5, 4.0))
	give(SAM, {"hoe": 1, "wheat_seeds": 1})
	tend(slot_of("hoe"))
	t.eq(tend(slot_of("wheat_seeds")), "", "sown")
	for i in Things.CROPS.wheat.days:
		land.state.day += 1
		land.state.soil[HERE] = Garden.overnight(land.state.soil[HERE], land.state.day, true, true)
	t.eq(tend(slot_of("hoe")), "", "picked")
	t.eq(bar_count(SAM, "wheat"), Things.CROPS.wheat.gives, "a few sheaves a tile")


func test_seed_wheat_is_at_dots_and_flour_is_not_in_town(t):
	t.eq(Pages.BUSINESSES.seeds.sells.get("wheat_seeds", 0), 1, "a dollar a packet")
	for from in Pages.BUSINESSES:
		t.eq(Pages.BUSINESSES[from].sells.has("flour"), from == "veg", "only Kerr's sells flour, on the phone: %s" % from)
	t.eq(Garden.crop_of("wheat_seeds"), "wheat", "")


func test_everything_from_wheat_keeps_and_sells(t):
	for item in ["wheat", "flour", "loaves"]:
		t.ok(item in Things.STORABLE, "%s can be stored" % item)
		t.ok(item in Things.GOODS, "%s can be sold" % item)
		t.ok(Things.ITEMS[item].get("price", 0) > 0, "%s has a price" % item)
		t.ok(Tills.can_list(Tills.BOX, item), "%s can go in an honesty box" % item)
	t.ok(Things.ITEMS.loaves.price < Pages.BUSINESSES.veg.sells.loaves, "a loaf sells for less than town wants for one")


func test_flour_and_loaves_sell_from_the_shop(t):
	shop()
	till_selling(["flour", "loaves"], Vector2i(24, 4))
	fill(crate_in, {"flour": 4, "loaves": 8})
	var before: int = land.state.money
	t.eq(land.sell("loaves", 2, crate_in, Vector2.ZERO), 2, "two loaves")
	t.eq(land.sell("flour", 1, crate_in, Vector2.ZERO), 1, "a bag of flour")
	t.eq(land.state.money - before, 2 * Things.ITEMS.loaves.price + Things.ITEMS.flour.price, "")


func test_the_mill_makes_flour(t):
	begin()
	var mill_id := station("hand_mill", MILL_AT)
	t.ok(mill_id != 0, "built")
	give(SAM, {"wheat": 5})
	t.eq(make(mill_id, "planks"), Homestead.GONE, "a mill isn't a workbench")
	t.eq(mill(mill_id), "", "")
	t.eq([bar_count(SAM, "wheat"), bar_count(SAM, "flour")], [3, 1], "two sheaves a bag")
	t.eq(mill(mill_id), Baking.TOO_FAST, "not twice at once")
	wait(Baking.LEAST)
	t.eq(mill(mill_id), "", "")
	wait(Baking.LEAST)
	t.eq(mill(mill_id), Baking.NO_WHEAT, "one sheaf isn't enough")
	t.eq([bar_count(SAM, "wheat"), bar_count(SAM, "flour")], [1, 2], "")


func test_a_workbench_wont_mill(t):
	begin()
	var bench := station("workbench", MILL_AT)
	give(SAM, {"wheat": 2, "flour": 2})
	t.eq(make(bench, "flour"), Homestead.NONSENSE, "")
	t.eq(make(bench, "loaves"), Homestead.NONSENSE, "")
	t.eq(make(0, "flour"), Homestead.NONSENSE, "not by hand either")
	t.eq(mill(bench), Homestead.NONSENSE, "")


func test_the_oven_bakes_over_an_hour(t):
	begin()
	var oven := station("oven", OVEN_AT)
	t.ok(oven != 0, "built")
	give(SAM, {"flour": 2})
	t.eq(bake(oven, "put_in"), "", "")
	t.eq(bar_count(SAM, "flour"), 0, "")
	t.near(Baking.BAKES.flour.bakes, Day.SECONDS_AN_HOUR, "about a game hour")
	wait(Baking.BAKES.flour.bakes - 1.0)
	t.eq(stage_of(oven), Baking.BAKING, "not yet")
	t.ok(bake(oven, "take") != "", "can't take it out yet")
	wait(1.5)
	t.eq(stage_of(oven), Baking.DONE, "")
	t.eq(bake(oven, "take"), "", "")
	t.eq(bar_count(SAM, "loaves"), 4, "a tray of four, out")
	t.eq(tray_of(oven), {}, "and the oven's empty")


func test_one_tray_at_a_time(t):
	begin()
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 4})
	t.eq(bake(oven, "put_in"), "", "")
	t.ok(bake(oven, "put_in") != "", "a second tray waits")
	t.eq(bar_count(SAM, "flour"), 2, "")
	wait(Baking.BAKES.flour.bakes + 1.0)
	t.eq(bake(oven, "take"), "", "")
	t.eq(bake(oven, "put_in"), "", "then goes in")


func test_bread_left_in_burns(t):
	begin()
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 2})
	bake(oven, "put_in")
	t.near(Baking.BAKES.flour.burns, 3.0 * Day.SECONDS_AN_HOUR, "three game hours")
	var was: float = land.state.cook_clock
	wait(Baking.BAKES.flour.bakes + Baking.BAKES.flour.burns - Baking.SMELLS_BEFORE + 0.5)
	t.eq(stage_of(oven), Baking.SMELLS, "a warning first")
	t.eq(Baking.crossed(land.state, [oven], was, land.state.cook_clock), [[oven, Baking.SMELLS]], "which every PC tells once")
	wait(Baking.SMELLS_BEFORE)
	t.eq(stage_of(oven), Baking.BURNT, "burnt")
	t.eq(bake(oven, "take"), "", "")
	t.eq(bar_count(SAM, Ages.BURNT), 4, "for the bin")


func test_the_night_bakes_one_tray_and_it_burns_from_dawn(t):
	begin()
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 2})
	bake(oven, "put_in")
	land.ovens.end_of_day()
	t.eq(stage_of(oven), Baking.DONE, "baked overnight")
	t.near(Baking.burns_at(tray_of(oven)), land.state.cook_clock + Baking.BAKES.flour.burns, "its time starts at dawn")
	wait(Baking.BAKES.flour.burns - 5.0)
	t.ok(stage_of(oven) != Baking.BURNT, "fine through the morning")
	wait(10.0)
	t.eq(stage_of(oven), Baking.BURNT, "but not safe forever")


func test_an_old_save_with_bad_oven_work_still_opens(t):
	var state := {"people": {}, "cook_clock": 50.0, "builds": {7: {"what": "oven", "left": 0}, 8: {"what": "hand_mill", "left": 0}},
		"work": {7: {"jobs": [{"item": "loaves", "many": 2, "by": SAM}], "ready": {"loaves": 4}, "left": 30.0, "burns_in": "soon"},
		8: {"jobs": [{"item": "flour", "many": 3, "by": SAM}], "ready": {"flour": 1}, "left": 2.0}}}
	Making.drop_bad_work(state)
	t.eq(state.builds[7].tray.count, 4, "the waiting bread is in the oven")
	t.eq(Baking.stage(state.builds[7].tray, 50.0), Baking.DONE, "just done")
	t.eq(state.work[7], {"jobs": [], "ready": {"flour": 4}, "left": 0.0}, "the flour for the trays still to bake comes back")
	t.eq(state.work[8], {"jobs": [], "ready": {"flour": 1, "wheat": 6}, "left": 0.0}, "and the wheat at the mill")


func test_home_baked_loaves_make_a_salad_sandwich(t):
	kitchen()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR), "pack": []})
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 2})
	bake(oven, "put_in")
	wait(Baking.BAKES.flour.bakes + 1.0)
	t.eq(bake(oven, "take"), "", "")
	t.eq(bar_count(SAM, "loaves"), 4, "")
	land._spots[SAM] = Vector2(21.0, 8.6)
	give(SAM, {"lettuces": 1, "tomatoes": 2})
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "salad_sandwich"}), "", "")
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(land.request(SAM, "prep_done", {"id": table, "dish": "salad_sandwich", "again": false}), "", "")
	t.eq(Bag.count(land.state.builds[fridge].slots, "salad_sandwich"), Dishes.RECIPES.salad_sandwich.gives, "sandwiches in the fridge")
	t.eq(bar_count(SAM, "loaves"), 3, "one loaf used")


func test_builds_are_in_the_menu(t):
	t.eq(Things.BUILDS.hand_mill.in, "Making", "")
	t.eq(Things.BUILDS.oven.in, "Kitchen", "")
	t.ok(Things.BUILDS.oven.cost.has("bricks"), "a brick oven")
	for what in ["hand_mill", "oven"]:
		t.ok(not Things.BUILDS[what].get("makes", false), "%s isn't a workbench" % what)
		t.ok(BuildLook.mesh(what, 0).get_aabb().size != Vector3.ZERO, "%s is drawn" % what)
	for item in ["wheat", "wheat_seeds", "flour"]:
		t.ok(IconPictures.PICTURES.has(item), "%s has an icon" % item)
	for stage in Garden.STAGES:
		t.ok(Fields.mesh("wheat", stage) != null, "wheat at stage %d" % stage)


func home_loaves(many: int) -> Dictionary:
	return {"item": "loaves", "count": many, Ages.HOME: true}


func test_home_baked_loaves_are_marked_and_keep_it(t):
	begin()
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 2})
	bake(oven, "put_in")
	wait(Baking.BAKES.flour.bakes + 1.0)
	bake(oven, "take")
	var slot := slot_of("loaves")
	t.ok(Ages.is_home(land.state.people[SAM].bar[slot]), "out of our oven, marked")
	give(SAM, {"loaves": 2})
	t.eq(land.state.people[SAM].bar.filter(func(one): return one != null and one.item == "loaves").size(), 2, "town loaves stack apart")
	var crate := put("crate", OVEN_AT + Vector2i(1, 0))
	t.eq(land.request(SAM, "store", {"id": crate, "slot": slot, "many": 4}), "", "")
	var kept: Array = land.state.builds[crate].slots.filter(func(one): return one != null)
	t.eq(kept.size(), 1, "")
	t.ok(Ages.is_home(kept[0]) and kept[0].count == 4, "still marked in storage")
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	land = Homestead.new(save.state, save.today)
	t.ok(Ages.is_home(land.state.builds[crate].slots.filter(func(one): return one != null)[0]), "and after a save")
	t.ok(not Ages.is_home(Ages.older({"day": 1, Ages.HOME: true}, {"day": 1})), "mixed with bought, it isn't")


func test_drivers_tip_for_home_baked_loaves(t):
	shop()
	var box := till_selling(["loaves"], Vector2i(24, 4))
	land.set_build(crate_in, {"slots": [home_loaves(4), null, null, null]})
	var before: int = land.state.money
	t.eq(land.sell("loaves", 2, crate_in, Vector2.ZERO), 2, "")
	t.eq(land.state.money - before, 2 * (Things.ITEMS.loaves.price + Ages.HOME_TIP), "a dollar a loaf on top")
	t.eq(land.box_sale("loaves", 1, box, 1.0), 1, "")
	t.eq(land.state.builds[box].coins, Things.ITEMS.loaves.price + Ages.HOME_TIP, "and in the honesty box")
	fill(crate_in, {"loaves": 4})
	before = land.state.money
	t.eq(land.sell("loaves", 2, crate_in, Vector2.ZERO), 2, "")
	t.eq(land.state.money - before, 2 * Things.ITEMS.loaves.price, "town bread, no tip")


func test_a_sandwich_with_home_bread_gets_a_tip(t):
	kitchen()
	sell(counter, ["salad_sandwich"])
	land.set_build(board, {"menu": ["salad_sandwich"]})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR), "pack": []})
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[0] = home_loaves(1)
	bar[1] = {"item": "lettuces", "count": 1}
	bar[2] = {"item": "tomatoes", "count": 2}
	land.set_person(SAM, {"bar": bar})
	t.eq(land.request(SAM, "prep", {"id": table, "dish": "salad_sandwich"}), "", "")
	drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(land.request(SAM, "prep_done", {"id": table, "dish": "salad_sandwich", "again": false}), "", "")
	var made: Array = land.state.builds[fridge].slots.filter(func(one): return one != null and one.item == "salad_sandwich")
	t.ok(made.size() == 1 and Ages.is_home(made[0]), "made here")
	t.eq(land.request(SAM, "take_plate", {"id": fridge, "dish": "salad_sandwich"}), "", "")
	t.eq(land.state.people[SAM].plates.map(func(plate): return [plate.dish, Ages.is_home(plate)]), [["salad_sandwich", true]], "the plate keeps it")
	land.traffic.add_hungry(["salad_sandwich"])
	drive(60.0)
	var ticket: Variant = land.state.builds[counter].get("ticket")
	t.ok(ticket != null and ticket.get("dish", "") == "salad_sandwich", "a ticket: %s" % [ticket])
	land._spots[SAM] = Dishes.behind(land.state, land.state.builds[counter])
	var money: int = land.state.money
	t.eq(land.request(SAM, "serve", {"id": counter}), "", "")
	t.eq(land.state.money, money + Dishes.price("salad_sandwich") + Ages.HOME_TIP, "paid, and a dollar on top")
	t.eq(land.state.people[SAM].plates, [], "")


func test_about_one_driver_in_three_wants_something_from_the_pantry(t):
	start([SAM])
	land.traffic._luck.seed = 7
	var runs := 3000
	var any := 0
	var counts := {"loaves": 0, "flour": 0, "wheat": 0}
	for i in runs:
		var wants: Array = land.traffic._pick_wants()
		t.eq(wants.filter(func(one): return one in Things.PRODUCE).size(), Traffic.WANTS, "") if i < 3 else null
		var from_pantry: Array = wants.filter(func(one): return one in Things.PANTRY)
		if not from_pantry.is_empty():
			any += 1
			counts[from_pantry[0]] += 1
	var share := float(any) / runs
	t.ok(share > 0.28 and share < 0.38, "%.2f of drivers" % share)
	t.ok(counts.loaves > counts.flour and counts.flour > counts.wheat, str(counts))
	t.ok(float(counts.wheat) / any < 0.2, "wheat sheaves are rare: %s" % [counts])


func test_a_tray_left_overnight_gets_its_full_time_at_dawn(t):
	begin()
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 2})
	bake(oven, "put_in")
	wait(Baking.BAKES.flour.bakes + Baking.BAKES.flour.burns - 5.0)
	t.eq(stage_of(oven), Baking.SMELLS, "5 s from burning at bedtime")
	land.ovens.end_of_day()
	wait(10.0)
	t.eq(stage_of(oven), Baking.DONE, "not burnt just after dawn")


func test_a_batch_is_home_made_only_if_all_of_it_was(t):
	var home := {Ages.HOME: true}
	t.ok(Kitchen.is_home_batch({"loaves": [{"count": 2}.merged(home)], "lettuces": [{"count": 1}]}), "home bread, any lettuce")
	t.ok(not Kitchen.is_home_batch({"loaves": [{"count": 1}.merged(home), {"count": 1}]}), "one home loaf and one bought")
	t.ok(not Kitchen.is_home_batch({"lettuces": [{"count": 1}]}), "nothing that could be made here")
	t.ok(not Kitchen.is_home_batch({}), "")


func test_hot_plates_keep_the_mark(t):
	var hotbox := {"what": "hotbox", "slots": Bag.empty(8)}
	var plate := {"dish": "hot_chips", "day": Ages.today}.merged(Hot.out_of_hotbox(Hot.in_hotbox(), 0.0))
	var into := Kitchen.plate_in(hotbox, plate.merged({Ages.HOME: true}))
	t.ok(Ages.is_home(into.slots[0]), "back in a hotbox, still made here")
	t.ok(not Ages.is_home(Kitchen.plate_in(hotbox, plate).slots[0]), "")
