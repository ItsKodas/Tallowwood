extends "res://tests/helper.gd"

# The wheelie bin: rotten food carried goes in it, and rotten food in storage goes out if there's a bin close by.


func stand_by(cell: Vector2i) -> void:
	land._spots[SAM] = Vector2(cell) + Vector2(0.5, 1.5)


func crate_with(cell: Vector2i, slots: Array) -> int:
	stand_by(cell)
	var id := build(SAM, "crate", cell)
	var rows: Array = Bag.empty(Things.BUILDS.crate.slots)
	for i in slots.size():
		rows[i] = slots[i]
	land.set_build(id, {"slots": rows})
	return id


func bin_at(cell: Vector2i) -> int:
	stand_by(cell)
	return build(SAM, "bin", cell)


func test_the_bin_is_a_kitchen_build(t):
	start()
	var kind: Dictionary = Things.BUILDS.bin
	t.eq([kind.name, kind["in"], kind.cost, kind.hits, kind.size], ["Wheelie bin", "Kitchen", {"planks": 3}, 2, Vector2i(1, 1)], "")
	t.ok("bin" in Things.FACES, "it has a front")


func test_throwing_in_a_bin_clears_what_rotten_is_carried(t):
	start()
	clear_land()
	var bin := bin_at(Vector2i(30, 12))
	give(SAM, {"rotten_food": 5, "tomatoes": 2})
	land.set_person(SAM, {"pack": land.state.people[SAM].pack.duplicate(true)})
	var pack: Array = land.state.people[SAM].pack.duplicate(true)
	pack[0] = {"item": "rotten_food", "count": 3}
	land.set_person(SAM, {"pack": pack})
	stand_by(Vector2i(30, 12))
	t.eq(land.request(SAM, "bin", {"id": bin}), "", "")
	t.eq(Carry.count(land.state.people[SAM], "rotten_food"), 0, "all of it, bar and backpack")
	t.eq(bar_count(SAM, "tomatoes"), 2, "the rest stays")
	t.eq(land.today.thrown_out, 8, "counted for the morning")
	t.eq(land.request(SAM, "bin", {"id": bin}), Homestead.NOTHING_ROTTEN, "nothing left to throw")


func test_the_bin_must_be_reached(t):
	start()
	clear_land()
	var bin := bin_at(Vector2i(30, 12))
	give(SAM, {"rotten_food": 2})
	land._spots[SAM] = Vector2(40.5, 12.5)
	t.eq(land.request(SAM, "bin", {"id": bin}), Homestead.TOO_FAR, "")
	t.eq(bar_count(SAM, "rotten_food"), 2, "kept")
	t.eq(land.request(SAM, "bin", {"id": 999999}), Homestead.GONE, "")
	t.eq(land.request(SAM, "bin", {"id": "x"}), Homestead.NONSENSE, "")


func test_only_a_bin_is_a_bin(t):
	start()
	clear_land()
	var crate := crate_with(Vector2i(30, 12), [])
	give(SAM, {"rotten_food": 2})
	stand_by(Vector2i(30, 12))
	t.eq(land.request(SAM, "bin", {"id": crate}), Homestead.NONSENSE, "")


func test_throw_out_empties_rotten_food_from_a_crate_with_a_bin_near(t):
	start()
	clear_land()
	var crate := crate_with(Vector2i(30, 12), [{"item": "rotten_food", "count": 6}, {"item": "bricks", "count": 4}, {"item": "rotten_food", "count": 2}])
	bin_at(Vector2i(33, 12))
	stand_by(Vector2i(30, 12))
	t.eq(land.request(SAM, "throw_out", {"id": crate}), "", "")
	t.eq(Bag.count(land.state.builds[crate].slots, "rotten_food"), 0, "no rotten food left")
	t.eq(Bag.count(land.state.builds[crate].slots, "bricks"), 4, "the bricks stay")
	t.eq(land.today.thrown_out, 8, "")


func test_throw_out_from_a_fridge(t):
	start()
	clear_land()
	stand_by(Vector2i(30, 12))
	var fridge := build(SAM, "fridge", Vector2i(30, 12))
	var slots: Array = Bag.empty(Things.BUILDS.fridge.slots)
	slots[0] = {"item": "rotten_food", "count": 3}
	land.set_build(fridge, {"slots": slots})
	bin_at(Vector2i(32, 12))
	stand_by(Vector2i(30, 12))
	t.eq(land.request(SAM, "throw_out", {"id": fridge}), "", "")
	t.eq(Bag.count(land.state.builds[fridge].slots, "rotten_food"), 0, "")


func test_a_bin_six_tiles_away_is_too_far(t):
	start()
	clear_land()
	var crate := crate_with(Vector2i(30, 12), [{"item": "rotten_food", "count": 6}])
	bin_at(Vector2i(36, 12))
	stand_by(Vector2i(30, 12))
	t.eq(land.request(SAM, "throw_out", {"id": crate}), Homestead.NO_BIN, "")
	t.eq(Bag.count(land.state.builds[crate].slots, "rotten_food"), 6, "kept")
	t.eq(Homestead.NO_BIN, "No bin within 4 tiles.", "")


func test_an_unfinished_bin_does_not_count(t):
	start()
	clear_land()
	var crate := crate_with(Vector2i(30, 12), [{"item": "rotten_food", "count": 6}])
	stand_by(Vector2i(32, 12))
	give(SAM, Things.BUILDS.bin.cost)
	t.eq(land.request(SAM, "place", {"what": "bin", "cell": Vector2i(32, 12), "turn": 0}), "", "")
	stand_by(Vector2i(30, 12))
	t.eq(land.request(SAM, "throw_out", {"id": crate}), Homestead.NO_BIN, "")


func test_the_client_asks_the_same_rule(t):
	start()
	clear_land()
	var crate := crate_with(Vector2i(30, 12), [{"item": "rotten_food", "count": 1}])
	t.eq(Homestead.why_no_bin(land.state, land.state.builds[crate]), Homestead.NO_BIN, "")
	bin_at(Vector2i(32, 12))
	t.eq(Homestead.why_no_bin(land.state, land.state.builds[crate]), "", "")


func test_throwing_out_what_is_not_there(t):
	start()
	clear_land()
	var crate := crate_with(Vector2i(30, 12), [{"item": "bricks", "count": 4}])
	bin_at(Vector2i(32, 12))
	stand_by(Vector2i(30, 12))
	t.eq(land.request(SAM, "throw_out", {"id": crate}), Homestead.NOTHING_ROTTEN_IN, "")
	t.eq(land.request(SAM, "throw_out", {"id": "x"}), Homestead.NONSENSE, "")


func test_old_saves_get_a_thrown_out_count(t):
	start()
	t.eq(land.today.thrown_out, 0, "a new day starts at nothing")
	t.eq(Homestead._blank_day().thrown_out, 0, "")


func test_the_biggest_requests_fit(t):
	for body in [{"action": "bin", "args": {"id": 2147483647}}, {"action": "throw_out", "args": {"id": 2147483647}}]:
		var size := Messages.pack("request", body).size()
		t.ok(Messages.fits("request", body) and size < 2048, "%s is %d bytes" % [body.action, size])
