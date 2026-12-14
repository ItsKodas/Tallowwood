extends "res://tests/helper.gd"

# The workbench: planks, bricks and hammers.

var bench := 0


func begin(goods: Dictionary) -> void:
	start([SAM, JO])
	clear_land()
	bench = build(SAM, "workbench", Vector2i(23, 5))
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
	give(SAM, goods)


func make(item: String, many := 1, name := SAM) -> String:
	return land.request(name, "make", {"id": bench, "item": item, "many": many})


func has(item: String) -> int:
	return bar_count(SAM, item)


func test_what_the_bench_makes(t):
	begin({"wood": 5, "stone": 2})
	t.eq([make("planks"), has("wood"), has("planks")], ["", 4, 2], "")
	t.eq([make("planks", 3), has("wood"), has("planks")], ["", 1, 8], "")
	t.eq([make("wood", 2), has("wood"), has("planks")], ["", 3, 4], "and back again")
	t.eq([make("bricks", 100), has("stone"), has("bricks")], ["", 0, 6], "as many as there's stone for")
	t.eq(make("bricks"), "Needs 1 more stone.", "")


func test_it_only_makes_what_fits(t):
	begin({"wood": 40})
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	for i in range(2, 8):
		bar[i] = {"item": "flowers", "count": 20}
	land.set_person(SAM, {"bar": bar})
	t.eq([make("planks", 40), has("planks"), has("wood")], ["", 40, 20], "two slots' worth, with one wood made room for")
	t.eq([make("planks"), has("wood")], [Homestead.NO_ROOM, 20], "")


func test_one_hammer_each(t):
	begin({"wood": 8, "stone": 4})
	t.eq([make("hammer", 5), land.state.people[SAM].has_hammer, has("wood"), has("stone")], ["", true, 6, 3], "only ever one")
	t.eq(make("hammer"), Carpentry.HAS_HAMMER, "")
	t.eq(make("hammer", 1, JO), "Needs 2 more wood.", "Jo has nothing")
	land.go_away(SAM)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	t.ok(land.state.people[SAM].has_hammer, "still there after coming back")


func test_making_uses_storage_nearby(t):
	begin({})
	var rack := build(SAM, "wood_rack", Vector2i(21, 6))
	land.set_build(rack, {"slots": [{"item": "wood", "count": 20}, {"item": "wood", "count": 5}, null, null]})
	t.eq([make("planks", 25), has("planks"), all_of("wood")], ["", 50, 0], "")


# The panel counts from the bench, so the bench has to as well.
func test_storage_on_the_far_side_of_the_bench(t):
	begin({})
	land.stand(SAM, Vector2(30.0, 5.5))
	var crate := build(SAM, "crate", Vector2i(31, 5))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	land.stand(SAM, Vector2(22.4, 5.5))
	t.eq(Homestead.has_of(land.state, SAM, Plot.middle(Plot.area(land.state.builds[bench])), "wood"), 20, "")
	t.eq([make("planks"), all_of("wood")], ["", 19], "")


func test_shelves_hold_planks_and_racks_do_not(t):
	t.ok(Homestead.takes("shelves", "planks") and Homestead.takes("crate", "bricks"), "")
	t.ok(not Homestead.takes("wood_rack", "planks") and not Homestead.takes("bay", "bricks"), "")


func test_drivers_never_buy_planks(t):
	begin({"planks": 20})
	var crate := build(SAM, "crate", Vector2i(21, 6))
	var sign := build(SAM, "sign", Vector2i(22, 1))
	land.request(SAM, "store_all", {"id": crate})
	land.request(SAM, "paint", {"id": sign, "sells": ["planks", "wood"]})
	t.eq([land.state.builds[sign].sells, Homestead.on_offer(land.state)], [["wood"], {}], "")


func test_bench_nonsense(t):
	begin({"wood": 5})
	for ask in [["igloo", 1], ["wood", 0], ["planks", -4], ["planks", 1000]]:
		t.eq(make(ask[0], ask[1]), Homestead.NONSENSE, str(ask))
	var crate := build(SAM, "crate", Vector2i(21, 6))
	t.eq(land.request(SAM, "make", {"id": crate, "item": "planks", "many": 1}), Homestead.GONE, "a crate makes nothing")
	land.stand(SAM, Vector2(40.0, 30.0))
	t.eq(make("planks"), Homestead.TOO_FAR, "")
	t.eq(has("wood"), 5, "")
