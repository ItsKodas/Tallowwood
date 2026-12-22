extends "res://tests/helper.gd"

# The stick stockpile: a stockpile for sticks, like the others. It takes the place of the wood rack, and the stone bay goes
# with it.


func test_it_is_a_stockpile_for_sticks(t):
	var sticks: Dictionary = Things.BUILDS.get("sticks_stockpile", {})
	t.eq(sticks.get("name"), "Stick stockpile")
	t.eq(sticks.get("in"), "Storage")
	t.eq(sticks.get("only"), ["sticks"])
	t.ok(Things.is_stockpile("sticks_stockpile"), "it's a stockpile")
	# The same size, cost and room as the other stockpiles.
	var wood: Dictionary = Things.BUILDS.wood_stockpile
	for key in ["cost", "hits", "size", "slots"]:
		t.eq(sticks.get(key), wood[key], key)
	t.eq(Storing.can_set("sticks_stockpile"), false, "it can't be set up for anything else")
	t.ok(Things.sells_from("sticks_stockpile"), "the same kind as the wood and hay stockpiles, for what drivers buy")


func test_the_rack_and_the_bay_leave_the_menu(t):
	var storage := Things.builds_in("Storage")
	t.ok("stockpile" in storage and not "sticks_stockpile" in storage, "there's one stockpile, and what goes in it is chosen after")
	t.ok(not "wood_rack" in storage and not "bay" in storage, "%s" % [storage])
	t.ok(Things.is_retired("wood_rack") and Things.is_retired("bay"), "")
	start([SAM])
	clear_land()
	t.ok(build(SAM, "wood_rack", Vector2i(24, 3)) > 0, "an old rack still builds")
	t.ok(build(SAM, "bay", Vector2i(24, 5)) > 0, "and so does a bay")


func test_sticks_go_in_and_nothing_else(t):
	start([SAM])
	clear_land()
	var pile := build(SAM, "sticks_stockpile", Vector2i(24, 3))
	give(SAM, {"sticks": 50, "wood": 10})
	t.eq(land.request(SAM, "store_matching", {"id": pile}), "", "")
	t.eq(Bag.count(land.state.builds[pile].slots, "sticks"), 50, "all the sticks went in")
	t.eq(Bag.count(land.state.builds[pile].slots, "wood"), 0, "the wood didn't")
	t.eq(Pockets.new(land, SAM).count("wood"), 10, "it's still on me")


func test_a_full_one_holds_600(t):
	start([SAM])
	clear_land()
	var pile := build(SAM, "sticks_stockpile", Vector2i(24, 3))
	for load in 5:
		give(SAM, {"sticks": 120})
		land.request(SAM, "store_matching", {"id": pile})
	t.eq(Bag.count(land.state.builds[pile].slots, "sticks"), 600, "")
	give(SAM, {"sticks": 1})
	land.request(SAM, "store_matching", {"id": pile})
	t.eq(Bag.count(land.state.builds[pile].slots, "sticks"), 600, "and no more")


func test_it_draws_as_bundles_inside_its_footprint(t):
	var some := BuildLook.heap("sticks", 10)
	var full := BuildLook.heap("sticks", GoodsLook.HEAP)
	t.ok(some.get_aabb().size.y > 0.0, "a few bundles draw")
	t.ok(full.get_aabb().size.y > some.get_aabb().size.y, "more sticks stack higher")
	var box := full.get_aabb()
	t.ok(box.position.x >= -1.4 and box.end.x <= 1.4, "inside the posts: %s" % box)
	t.ok(box.position.z >= -1.0 and box.end.z <= 1.0, "inside across: %s" % box)
	t.ok(box.position.y >= 0.09, "sitting on the bearers")
	t.ok(box.end.y < 1.2, "below the tops of the posts: %s" % box.end.y)
	# Not the rounded mound loose goods make by default.
	var mound := Blocks.new()
	GoodsLook.heap(mound, "stone", 10)
	var bundles := Blocks.new()
	GoodsLook.heap(bundles, "sticks", 10)
	t.ok(bundles._points.size() != mound._points.size(), "its own look")


func test_sticks_in_it_never_sell(t):
	start([SAM])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	build(SAM, "sign", Vector2i(20, 1))
	var box := till_selling(["sticks"], Vector2i(22, 3))
	land.stand(SAM, Vector2(25.5, 6.5))
	var pile := build(SAM, "sticks_stockpile", Vector2i(24, 4))
	give(SAM, {"sticks": 30})
	land.request(SAM, "store_matching", {"id": pile})
	t.eq([Zones.zone_of(land.state, pile), Bag.count(land.state.builds[pile].slots, "sticks")], [Zones.zone_of(land.state, box), 30], "in the shop")
	t.eq(Homestead.on_offer(land.state), {}, "but a stockpile never sells, as the other stockpiles don't")
