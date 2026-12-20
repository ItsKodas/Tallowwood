extends "res://tests/stocking_land.gd"

# Wheat grown, milled into flour at a hand mill, and baked into loaves in an oven. Every bit of it can be stored and sold,
# and the loaves go into a salad sandwich like any from town.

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


func wait(seconds: float) -> void:
	for i in roundi(seconds * 20.0):
		land.making.step(0.05)


func ready_in(id: int) -> Dictionary:
	return land.state.work.get(id, {}).get("ready", {})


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
		t.ok(not Pages.BUSINESSES[from].sells.has("flour"), "%s doesn't sell flour" % from)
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
	var mill := station("hand_mill", MILL_AT)
	t.ok(mill != 0, "built")
	give(SAM, {"wheat": 5})
	t.eq(make(mill, "planks"), Homestead.NONSENSE, "a mill only mills")
	t.eq(make(mill, "flour", 2), "", "")
	t.eq(bar_count(SAM, "wheat"), 1, "two sheaves a bag go in")
	wait(Things.RECIPES.flour.seconds * 2.0 - 0.5)
	t.eq(ready_in(mill).get("flour", 0), 1, "one bag so far")
	wait(1.0)
	t.eq(ready_in(mill), {"flour": 2}, "both")
	t.eq(land.request(SAM, "collect", {"id": mill}), "", "")
	t.eq(bar_count(SAM, "flour"), 2, "in hand")


func test_a_workbench_wont_mill(t):
	begin()
	var bench := station("workbench", MILL_AT)
	give(SAM, {"wheat": 2, "flour": 2})
	t.eq(make(bench, "flour"), Homestead.NONSENSE, "")
	t.eq(make(bench, "loaves"), Homestead.NONSENSE, "")
	t.eq(make(0, "flour"), Making.MADE_AT_BENCH, "not by hand either")


func test_the_oven_bakes_over_an_hour(t):
	begin()
	var oven := station("oven", OVEN_AT)
	t.ok(oven != 0, "built")
	# Storage beside it, which a workbench would fill, but a tray stays in the oven until someone takes it out.
	var shelves := put("shelves", OVEN_AT + Vector2i(1, 0))
	give(SAM, {"flour": 2})
	t.eq(make(oven, "loaves"), "", "")
	t.eq(bar_count(SAM, "flour"), 0, "")
	t.near(Things.RECIPES.loaves.seconds, Day.SECONDS_AN_HOUR, "about a game hour")
	wait(Things.RECIPES.loaves.seconds - 1.0)
	t.eq(ready_in(oven), {}, "not yet")
	wait(1.5)
	t.eq(ready_in(oven), {"loaves": 4}, "a tray of four")
	wait(5.0)
	t.eq(Bag.count(land.state.builds[shelves].slots, "loaves"), 0, "still in the oven")
	t.eq(land.request(SAM, "collect", {"id": oven}), "", "")
	t.eq(bar_count(SAM, "loaves"), 4, "out")
	t.eq(land.state.work.get(oven, {}), {}, "and the oven's empty")


func test_one_tray_at_a_time(t):
	begin()
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 4})
	t.eq(make(oven, "loaves", 2), "", "two trays asked for")
	wait(Things.RECIPES.loaves.seconds + 1.0)
	t.eq(ready_in(oven), {"loaves": 4}, "")
	wait(Making.BURNS_AFTER - 5.0)
	t.eq([ready_in(oven), land.state.work[oven].jobs.size()], [{"loaves": 4}, 1], "the second waits for the first to come out")
	land.request(SAM, "collect", {"id": oven})
	wait(Things.RECIPES.loaves.seconds + 1.0)
	t.eq(ready_in(oven), {"loaves": 4}, "then bakes")


func test_bread_left_in_burns(t):
	begin()
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 2})
	make(oven, "loaves")
	wait(Things.RECIPES.loaves.seconds + Making.BURNS_AFTER - 1.0)
	t.eq(ready_in(oven), {"loaves": 4}, "nearly")
	land.take_changes()
	wait(2.0)
	t.eq(ready_in(oven), {Ages.BURNT: 4}, "burnt")
	t.ok(land.take_changes().any(func(one): return one.do == "burnt_bread" and one.id == oven and one.many == 4), "everyone's told")
	t.eq(land.request(SAM, "collect", {"id": oven}), "", "")
	t.eq(bar_count(SAM, Ages.BURNT), 4, "for the bin")


func test_the_night_doesnt_burn_bread(t):
	begin()
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 2})
	make(oven, "loaves")
	land.making.finish_all()
	t.eq(ready_in(oven), {"loaves": 4}, "baked overnight")
	wait(Making.BURNS_AFTER + 5.0)
	t.eq(ready_in(oven), {"loaves": 4}, "and kept warm, not burnt, in the morning")


func test_an_old_save_with_bad_oven_work_still_opens(t):
	var state := {"people": {}, "builds": {7: {"what": "oven", "left": 0}}, "work": {7: {"jobs": [], "ready": {"loaves": 4}, "left": 0.0, "burns_in": "soon"}}}
	Making.drop_bad_work(state)
	t.eq(state.work[7], {"jobs": [], "ready": {"loaves": 4}, "left": 0.0}, "the bad timer goes, the bread stays")


func test_home_baked_loaves_make_a_salad_sandwich(t):
	kitchen()
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR), "pack": []})
	var oven := station("oven", OVEN_AT)
	give(SAM, {"flour": 2})
	make(oven, "loaves")
	wait(Things.RECIPES.loaves.seconds + 1.0)
	t.eq(land.request(SAM, "collect", {"id": oven}), "", "")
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
		t.ok(Things.BUILDS[what].get("makes", false), "%s makes things" % what)
		t.ok(BuildLook.mesh(what, 0).get_aabb().size != Vector3.ZERO, "%s is drawn" % what)
	for item in ["wheat", "wheat_seeds", "flour"]:
		t.ok(IconPictures.PICTURES.has(item), "%s has an icon" % item)
	for stage in Garden.STAGES:
		t.ok(Fields.mesh("wheat", stage) != null, "wheat at stage %d" % stage)
