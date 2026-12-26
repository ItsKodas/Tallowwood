extends "res://tests/helper.gd"

# Making things, by hand while doing something else, and at a workbench with somebody working there.

var bench := 0


func begin(goods: Dictionary) -> void:
	start([SAM, JO])
	clear_land()
	bench = build(SAM, "workbench", Vector2i(23, 5))
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
	give(SAM, goods)


func make(item: String, many := 1, name := SAM) -> String:
	return land.request(name, "make", {"id": 0 if Making.is_by_hand(item) else bench, "item": item, "many": many})


func rack(slots := Bag.empty(8)) -> int:
	var id := build(SAM, "shelves", Vector2i(20, 6))
	land.set_person(SAM, {"bar": land.state.people[SAM].bar})
	land.set_build(id, {"slots": slots})
	return id


# With somebody on staff at the bench, so it goes as fast as its recipes say.
func wait(seconds: float) -> void:
	for i in roundi(seconds * 20.0):
		land.making.benches.staffed(bench, "Pat")
		land.making.step(0.05)


func has(item: String) -> int:
	return bar_count(SAM, item)


func ready() -> Dictionary:
	return land.state.work.get(bench, {}).get("ready", {})


func test_a_bench_with_somebody_at_it(t):
	begin({"wood": 5})
	var shelves := rack()
	t.eq([make("planks", 3), has("wood"), all_of("planks")], ["", 2, 0], "what it takes goes in first")
	land.stand(SAM, Vector2(40.0, 30.0))
	wait(1.0)
	t.eq(all_of("planks"), 0, "not yet")
	wait(0.8)
	t.eq(Bag.count(land.state.builds[shelves].slots, "planks"), 2, "one lot, in storage near it")
	wait(3.1)
	t.eq([all_of("planks"), land.state.work], [6, {}], "and done")


func test_without_storage_it_waits_on_the_bench(t):
	begin({"wood": 30})
	make("planks", 30)
	wait(60.0)
	t.eq(ready(), {"planks": Making.BENCH_PILES_UP}, "it stops when it's piled up")
	t.eq(land.request(SAM, "collect", {"id": bench}), "", "")
	t.eq(has("planks"), 40, "")
	wait(60.0)
	t.eq(ready(), {"planks": 20}, "and carries on")


func test_by_hand_while_walking_about(t):
	begin({"wood": 4, "stone": 4})
	t.eq([make("sticks", 9), has("wood")], ["", 0], "as many as there's wood for")
	t.eq([make("gravel", 9), has("stone")], ["", 0], "")
	land.stand(SAM, Vector2(40.0, 30.0))
	wait(4.2)
	t.eq([has("sticks"), ready(), land.state.work.has(SAM)], [8, {"gravel": 6}, false], "")


func test_full_hands_wait_for_room(t):
	begin({"wood": 1, "flowers": 160})
	make("sticks")
	give(SAM, {"flowers": 20})
	fill_pack(SAM)
	wait(5.0)
	t.eq([has("sticks"), land.state.work[SAM].ready], [0, {"sticks": 2}], "")
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	wait(0.6)
	t.eq([has("sticks"), land.state.work], [2, {}], "")


func test_stopping_gives_back_what_is_not_made(t):
	begin({"wood": 5, "stone": 2})
	make("planks", 5)
	make("bricks", 2)
	wait(1.75)
	t.eq(land.request(JO, "stop_making", {"id": bench, "at": 0, "item": "planks"}), "", "anyone can")
	t.eq([bar_count(JO, "wood"), ready()], [4, {"planks": 2}], "")
	wait(4.3)
	t.eq(ready(), {"planks": 2, "bricks": 6}, "the next one carries on")


func queue() -> Array:
	return land.state.work.get(bench, {}).get("jobs", []).map(func(job): return [job.item, job.many])


func ask(action: String, at: int, item: String, name := SAM) -> String:
	return land.request(name, action, {"id": bench, "at": at, "item": item})


func test_a_queue_in_any_order(t):
	begin({"wood": 20, "stone": 20})
	make("planks", 2)
	make("planks", 1)
	make("bricks", 4)
	make("planks", 5)
	t.eq(queue(), [["planks", 3], ["bricks", 4], ["planks", 5]], "")
	t.eq([ask("make_sooner", 1, "bricks", JO), queue()], ["", [["bricks", 4], ["planks", 8]]], "two lots that meet are one")
	t.near(land.state.work[bench].left, Things.RECIPES.bricks.seconds)
	t.eq([ask("make_sooner", 0, "bricks"), ask("make_sooner", 1, "bricks"), ask("make_sooner", 9, "planks"), ask("stop_making", -1, "planks")], [Homestead.GONE, Homestead.GONE, Homestead.GONE, Homestead.GONE], "it isn't there")
	t.eq([ask("stop_making", 1, "planks"), queue(), has("wood")], ["", [["bricks", 4]], 20], "")


func test_cancelling_puts_it_back_by_the_bench(t):
	begin({"wood": 30, "stone": 30})
	var shelves := rack()
	make("planks", 30)
	t.eq(ask("stop_making", 0, "planks", JO), "", "")
	t.eq([Bag.count(land.state.builds[shelves].slots, "wood"), bar_count(JO, "wood")], [30, 0], "not in whoever's hands")
	make("planks")
	make("bricks")
	make("planks", 2)
	t.eq([ask("stop_making", 1, "bricks"), queue()], ["", [["planks", 3]]], "what's left joins up")


func test_cancelling_as_many_as_there_is_room_for(t):
	begin({"stone": 100})
	make("bricks", 100)
	land.set_person(SAM, {"bar": range(Things.BAR).map(func(i): return null if i == 0 else {"item": "flowers", "count": Things.STACK})})
	fill_pack(SAM)
	t.eq([ask("stop_making", 0, "bricks"), queue(), has("stone")], ["", [["bricks", 100 - Things.STACK]], Things.STACK], "")
	t.eq(ask("stop_making", 0, "bricks"), Homestead.NO_ROOM_YET, "no storage yet")


func test_what_the_absent_were_making_is_for_everyone(t):
	begin({"wood": 20})
	make("sticks", 20)
	for x in [30, 33, 36]:
		land.change({"do": "build", "id": land.state.next_id, "build": {"what": "shelves", "cell": Vector2i(x, 12), "turn": 0, "left": 0, "slots": Bag.empty(8)}})
	land.set_person(SAM, {"bar": range(Things.BAR).map(func(_i): return {"item": "flowers", "count": Things.STACK})})
	fill_pack(SAM)
	land.go_away(SAM)
	t.ok(land.state.work.has(SAM), "they'd no room to take it with them")
	land.end_day()
	t.eq([land.state.work.has(SAM), all_of("wood")], [false, 20], "")
	t.eq(land.state.report.stored_for, [SAM], "")


func test_a_full_queue(t):
	begin({"wood": 60, "stone": 60, "planks": 20})
	for i in Making.BENCH_JOBS:
		make("planks" if i % 2 == 0 else "bricks")
	t.eq(queue().size(), Making.BENCH_JOBS, "")
	t.eq([make("planks"), queue().size(), queue()[-2]], ["", Making.BENCH_JOBS, ["planks", 2]], "more of the same still fits")
	t.eq([make("wood"), has("planks")], [Making.FULL_QUEUE, 20], "and nothing's taken")


func test_taking_a_bench_down_gives_back_everything(t):
	begin({"wood": 6, "stone": 1})
	make("planks", 5)
	make("bricks")
	wait(1.75)
	t.eq(land.request(SAM, "take_down", {"id": bench}), "", "")
	var cost: Dictionary = Things.BUILDS.workbench.cost
	t.eq([has("wood"), has("stone"), has("planks"), land.state.work], [5 + cost.wood, 1 + cost.stone, 2, {}], "")


func test_leaving_and_the_night(t):
	begin({"wood": 8})
	make("sticks", 3)
	make("planks", 5)
	land.go_away(SAM)
	t.eq([has("wood"), land.state.work.has(SAM)], [3, false], "they take theirs back")
	t.ok(Making.has_work(land.state, bench), "the bench doesn't mind")
	var before: Dictionary = land.state.work[bench].duplicate(true)
	land.end_day()
	t.eq([land.state.work[bench].jobs, ready()], [before.jobs, {}], "and it's all still there in the morning")


func test_no_hiding_goods_in_a_queue(t):
	begin({"wood": 180})
	t.eq([make("sticks", 50), has("wood")], ["", 180 - Making.HANDS_HOLD], "")
	t.eq(make("sticks"), Making.ENOUGH, "")
	t.eq([make("planks", 1000), has("wood")], ["", 60], "")
	t.eq(make("planks"), Making.ENOUGH, "")


func test_making_uses_storage_near_the_bench(t):
	begin({})
	land.stand(SAM, Vector2(30.0, 5.5))
	var crate := build(SAM, "crate", Vector2i(31, 5))
	land.set_build(crate, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
	land.stand(SAM, Vector2(22.4, 5.5))
	t.eq(Homestead.has_of(land.state, SAM, Plot.middle(Plot.area(land.state.builds[bench])), "wood"), 20, "")
	t.eq([make("planks"), all_of("wood")], ["", 19], "")


# Nobody gets richer by turning one thing into another and selling it.
func test_nothing_is_worth_more_once_it_is_made(t):
	for item in Things.RECIPES:
		var recipe: Dictionary = Things.RECIPES[item]
		if not recipe.takes.keys().all(func(one): return one in Things.GOODS) or not item in Things.GOODS:
			continue
		var before: int = recipe.takes.keys().reduce(func(sum, one): return sum + recipe.takes[one] * Things.ITEMS[one].price, 0)
		t.ok(recipe.gives * Things.ITEMS[item].price <= before, item)


func test_everyone_sees_the_same(t):
	begin({"wood": 20, "stone": 10})
	land.take_changes()
	var copy := land.state.duplicate(true)
	make("planks", 6)
	make("sticks", 4)
	make("bricks", 3)
	for i in 200:
		land.making.step(0.05)
		Making.run_down(copy, 0.05)
		for one in land.take_changes():
			Homestead.apply(copy, one)
	t.eq(copy, land.state, "")


func test_a_save_keeps_it(t):
	begin({"wood": 5})
	make("planks", 5)
	var sound: Dictionary = land.state.duplicate(true)
	Making.drop_bad_work(sound)
	t.eq(sound, land.state, "")
	var again := Homestead.new(land.saved().state, land.saved().today)
	again.making.benches.staffed(bench, "Pat")
	again.making.step(1.6)
	t.eq(again.state.work[bench].ready, {"planks": 2}, "")
	for bad in [3, {SAM: 1}, {"Nobody": {"jobs": [], "ready": {}, "left": 0.0}}, {bench: {"jobs": [{"item": "igloo", "many": 1, "by": SAM}], "ready": {}, "left": 1.0}}]:
		var broken: Dictionary = land.state.duplicate(true)
		broken.work = bad
		t.eq(Homestead.new(broken, land.saved().today).state.work, {}, str(bad))
	var mixed: Dictionary = land.state.duplicate(true)
	mixed.work[bench].jobs.push_front({"item": "igloo", "many": 1, "by": SAM})
	t.eq(Homestead.new(mixed, land.saved().today).state.work[bench].jobs, land.state.work[bench].jobs, "only what can't be made goes")
	var old: Dictionary = land.state.duplicate(true)
	old.erase("work")
	t.ok(Homestead.new(old, land.saved().today).state.work == {}, "older saves")


func test_shelves_hold_planks_and_racks_do_not(t):
	t.ok(Homestead.takes("shelves", "planks") and Homestead.takes("crate", "bricks"), "")
	t.ok(not Homestead.takes("wood_rack", "planks") and not Homestead.takes("bay", "bricks"), "")


func test_drivers_never_buy_planks(t):
	begin({"planks": 20})
	var crate := build(SAM, "crate", Vector2i(21, 6))
	build(SAM, "sign", Vector2i(22, 1))
	land.request(SAM, "store_all", {"id": crate})
	till_selling(["planks", "wood"], Vector2i(22, 6))
	t.eq([Bag.count(land.state.builds[crate].slots, "planks"), Homestead.on_offer(land.state)], [20, {}], "")


func test_making_nonsense(t):
	begin({"wood": 5})
	for ask in [["igloo", 1], ["wood", 0], ["planks", -4], ["planks", 1001]] + ([Things.HAMMER] + Things.TOOLS).map(func(tool): return [tool, 1]):
		t.eq(land.request(SAM, "make", {"id": bench, "item": ask[0], "many": ask[1]}), Homestead.NONSENSE, str(ask))
	t.eq(land.request(SAM, "make", {"id": 0, "item": "planks", "many": 1}), Making.MADE_AT_BENCH, "")
	t.eq(make("bricks"), "Needs 1 more stone.", "")
	var crate := build(SAM, "crate", Vector2i(21, 6))
	t.eq(land.request(SAM, "make", {"id": crate, "item": "planks", "many": 1}), Homestead.GONE, "a crate makes nothing")
	t.eq(land.request(SAM, "stop_making", {"id": bench, "at": 0, "item": "planks"}), Homestead.GONE, "")
	land.stand(SAM, Vector2(40.0, 30.0))
	t.eq(make("planks"), Homestead.TOO_FAR, "")
	t.eq(has("wood"), 5, "")
