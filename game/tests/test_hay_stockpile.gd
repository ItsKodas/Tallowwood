extends "res://tests/helper.gd"

# The hay stockpile: a stockpile for cut grass, like the others.


func test_it_is_a_stockpile_for_grass(t):
	var hay: Dictionary = Things.BUILDS.get("grass_stockpile", {})
	t.eq(hay.get("name"), "Hay stockpile")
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


func test_it_draws_as_bales(t):
	var some := Blocks.new()
	GoodsLook.heap(some, "grass", 10)
	var more := Blocks.new()
	GoodsLook.heap(more, "grass", GoodsLook.HEAP)
	t.ok(some._points.size() > 0, "a few bales draw")
	t.ok(more._points.size() > some._points.size(), "more grass, more bales")
	# Bales are boxes (36 corners each), not the rounded mound the other loose goods make.
	t.eq(some._points.size() % 36, 0, "made of boxes")
