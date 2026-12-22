extends "res://tests/helper.gd"

# The hay stockpile: a stockpile for cut grass, like the others.


func test_it_is_a_stockpile_for_grass(t):
	var hay: Dictionary = Things.BUILDS.get("grass_stockpile", {})
	t.eq(hay.get("name"), "Grass stockpile")
	t.eq(hay.get("in"), "Storage")
	t.eq(hay.get("only"), ["grass"])
	t.ok(Things.is_stockpile("grass_stockpile"), "it's a stockpile")
	# The same size, cost and room as the other stockpiles.
	var wood: Dictionary = Things.BUILDS.wood_stockpile
	for key in ["cost", "hits", "size", "slots"]:
		t.eq(hay.get(key), wood[key], key)
	t.eq(Storing.can_set("grass_stockpile"), false, "it can't be set up for anything else")


func test_grass_goes_in_and_nothing_else(t):
	start([SAM])
	clear_land()
	var pile := build(SAM, "grass_stockpile", Vector2i(24, 3))
	give(SAM, {"grass": 50, "wood": 10})
	t.eq(land.request(SAM, "store_matching", {"id": pile}), "", "")
	t.eq(Bag.count(land.state.builds[pile].slots, "grass"), 50, "all the grass went in")
	t.eq(Bag.count(land.state.builds[pile].slots, "wood"), 0, "the wood didn't")
	t.eq(Pockets.new(land, SAM).count("wood"), 10, "it's still on me")


func test_a_full_one_holds_600(t):
	start([SAM])
	clear_land()
	var pile := build(SAM, "grass_stockpile", Vector2i(24, 3))
	# A bag holds only so much, so it goes in a load at a time.
	for load in 5:
		give(SAM, {"grass": 120})
		land.request(SAM, "store_matching", {"id": pile})
	t.eq(Bag.count(land.state.builds[pile].slots, "grass"), 600, "")
	give(SAM, {"grass": 1})
	land.request(SAM, "store_matching", {"id": pile})
	t.eq(Bag.count(land.state.builds[pile].slots, "grass"), 600, "and no more")


func test_it_draws_as_bales_inside_its_footprint(t):
	var some := BuildLook.heap("grass", 10)
	var full := BuildLook.heap("grass", GoodsLook.HEAP)
	t.ok(some.get_aabb().size.y > 0.0, "a few bales draw")
	t.ok(full.get_aabb().size.y > some.get_aabb().size.y, "more grass stacks higher")
	# Inside the 3 by 2 tiles, and on the bearers.
	var box := full.get_aabb()
	t.ok(box.position.x >= -1.5 and box.end.x <= 1.5, "inside along: %s" % box)
	t.ok(box.position.z >= -1.0 and box.end.z <= 1.0, "inside across: %s" % box)
	t.ok(box.position.y >= 0.09, "sitting on the bearers")
	# A full one has even layers: three of ten bales, flat on top.
	t.ok(absf(box.end.y - (0.1 + 3 * 0.4)) < 0.02, "three bales high: %s" % box.end.y)


func test_grass_in_it_never_sells(t):
	start([SAM])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	build(SAM, "sign", Vector2i(20, 1))
	var box := till_selling(["grass"], Vector2i(22, 3))
	land.stand(SAM, Vector2(25.5, 6.5))
	var pile := build(SAM, "grass_stockpile", Vector2i(24, 4))
	give(SAM, {"grass": 30})
	land.request(SAM, "store_matching", {"id": pile})
	t.eq([Zones.zone_of(land.state, pile), Bag.count(land.state.builds[pile].slots, "grass")], [Zones.zone_of(land.state, box), 30], "in the shop")
	t.eq(Homestead.on_offer(land.state), {}, "but a stockpile never sells")
