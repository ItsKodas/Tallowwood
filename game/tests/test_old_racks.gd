extends "res://tests/helper.gd"

# Saves from before the stick stockpile: their wood racks become stick stockpiles where there's room. See OldRacks.

const AT := Vector2i(24, 6)
const WALL := {"what": "timber_wall", "drew": SAM, "built": SAM}


func begin() -> void:
	start([SAM])
	clear_land()


# Put straight in, as an old save would have it.
func put(what: String, cell: Vector2i, turn := 0, goods := {}) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": turn, "left": 0, "by": SAM}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
		for item in goods:
			Bag.put(build.slots, item, goods[item])
	land.state.builds[id] = build
	land.state.next_id = id + 1
	Parking.builds_changed()
	return id


# Opened again as a save from before.
func reopen() -> Homestead:
	var old: Dictionary = land.state.duplicate(true)
	old.erase("racks_to_piles")
	return Homestead.new(old, {})


func on_piles(state: Dictionary, item: String) -> int:
	var out := 0
	for build in state.builds.values():
		if build.what == "pile":
			out += Bag.count(build.slots, item)
	return out


func everywhere(state: Dictionary, item: String) -> int:
	var out := 0
	for build in state.builds.values():
		if build.has("slots"):
			out += Bag.count(build.slots, item)
	return out


func test_a_rack_becomes_a_stick_stockpile_keeping_its_sticks(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 35})
	var state := reopen().state
	var pile: Dictionary = state.builds[rack]
	t.eq([pile.what, pile.turn, pile.left, pile.by], ["sticks_stockpile", 0, 0, SAM], "the same build, now a stockpile")
	t.eq(pile.slots.size(), 30, "with a stockpile's room")
	t.eq(Bag.count(pile.slots, "sticks"), 35, "and the rack's sticks")
	t.ok(Plot.area(pile).encloses(Rect2i(AT, Vector2i(2, 1))), "over where the rack was: %s" % Plot.area(pile))
	t.eq(state.racks_to_piles, true, "")
	t.eq(Homestead.why_not_there(state, pile, [], rack), "", "and it could go there")


func test_its_wood_goes_on_piles_nearby(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"wood": 25, "sticks": 35})
	var state := reopen().state
	t.eq(state.builds[rack].what, "sticks_stockpile", "")
	t.eq([Bag.count(state.builds[rack].slots, "sticks"), Bag.count(state.builds[rack].slots, "wood")], [35, 0], "only sticks in it")
	t.eq(on_piles(state, "wood"), 25, "all the wood's on piles")
	t.eq(everywhere(state, "wood"), 25, "and none's lost")
	for build in state.builds.values():
		if build.what == "pile":
			t.ok(Plot.middle_of(build).distance_to(Plot.middle_of(state.builds[rack])) < 4.0, "nearby: %s" % build.cell)


func test_a_rack_of_mostly_wood_becomes_a_log_stockpile(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"wood": 45, "sticks": 10})
	var state := reopen().state
	t.eq(state.builds[rack].what, "wood_stockpile", "")
	t.eq([Bag.count(state.builds[rack].slots, "wood"), Bag.count(state.builds[rack].slots, "sticks")], [45, 0], "its wood stays in it")
	t.eq(state.builds[rack].slots.size(), 30, "")
	t.eq(on_piles(state, "sticks"), 10, "and the sticks are on piles")
	t.ok(Plot.area(state.builds[rack]).encloses(Rect2i(AT, Vector2i(2, 1))), "")


func test_as_much_of_each_is_a_stick_stockpile(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"wood": 20, "sticks": 20})
	t.eq(reopen().state.builds[rack].what, "sticks_stockpile", "")


# A shop zone beside a rack in the back store, where the only room left would put the stockpile's middle in the shop.
func test_it_never_crosses_into_or_out_of_a_shop(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 4})
	put("crate", AT + Vector2i(2, -1))
	var cells := {}
	for cell in [AT, AT + Vector2i(0, 1), AT + Vector2i(1, 1)]:
		cells[cell] = true
	land.state.zones[1] = {"name": "Shop 1", "cells": cells, "by": SAM, "is_auto": false, "is_painted": true}
	var state := reopen().state
	t.eq(state.builds[rack].what, "wood_rack", "")
	t.eq(Zones.zone_of(state, rack), 0, "still in the back store")
	# Without the crate there's room on the back store's side.
	land.state.builds.erase(land.state.next_id - 1)
	state = reopen().state
	t.eq([state.builds[rack].what, Zones.zone_of(state, rack)], ["sticks_stockpile", 0], "")


func test_a_turned_rack_becomes_a_turned_stockpile(t):
	begin()
	var rack := put("wood_rack", AT, 1, {"sticks": 5})
	var state := reopen().state
	t.eq([state.builds[rack].what, state.builds[rack].turn], ["sticks_stockpile", 1], "")
	t.ok(Plot.area(state.builds[rack]).encloses(Rect2i(AT, Vector2i(1, 2))), "%s" % Plot.area(state.builds[rack]))


# Crates on both ends leave no room for anything three tiles long over it.
func test_with_no_room_it_stays_a_rack(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"wood": 20, "sticks": 7})
	put("crate", AT + Vector2i.LEFT)
	put("crate", AT + Vector2i(2, 0))
	var state := reopen().state
	t.eq(state.builds[rack].what, "wood_rack", "")
	t.eq([Bag.count(state.builds[rack].slots, "wood"), Bag.count(state.builds[rack].slots, "sticks")], [20, 7], "with all it had")
	t.eq(on_piles(state, "wood"), 0, "")


# In a room two tiles deep, a stockpile across it would cut it in two.
func test_it_never_shuts_a_way(t):
	begin()
	var room := Rect2i(20, 5, 10, 2)
	for cell in Plot.cells(room):
		for side in Plot.SIDES:
			if not room.has_point(cell + side):
				land.state.walls[Edges.between(cell, cell + side)] = WALL.duplicate()
	var rack := put("wood_rack", Vector2i(24, 5))
	t.eq(reopen().state.builds[rack].what, "wood_rack", "")
	# A row deeper, there's a way past it.
	for x in range(room.position.x, room.end.x):
		land.state.walls.erase(Edges.between(Vector2i(x, 6), Vector2i(x, 7)))
		land.state.walls[Edges.between(Vector2i(x, 7), Vector2i(x, 8))] = WALL.duplicate()
	for y in [7]:
		land.state.walls[Edges.between(Vector2i(room.position.x, y), Vector2i(room.position.x - 1, y))] = WALL.duplicate()
		land.state.walls[Edges.between(Vector2i(room.end.x - 1, y), Vector2i(room.end.x, y))] = WALL.duplicate()
	t.eq(reopen().state.builds[rack].what, "sticks_stockpile", "")


func test_one_in_a_planned_move_stays_a_rack(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 3})
	land.state.moves[land.state.next_id] = {"by": SAM, "ids": [rack], "ats": [], "off": Vector2i(0, 4), "pack": 1, "set_up": 1, "of": "Wood rack"}
	land.state.next_id += 1
	var state := reopen().state
	t.eq(state.moves.size(), 1, "the move's still planned")
	t.eq(state.builds[rack].what, "wood_rack", "")


func test_an_unfinished_rack_is_an_unfinished_stockpile(t):
	begin()
	var rack := put("wood_rack", AT)
	land.state.builds[rack].left = 2
	var pile: Dictionary = reopen().state.builds[rack]
	t.eq([pile.what, pile.left], ["sticks_stockpile", 4], "as far along")


func test_its_setup_goes(t):
	begin()
	var rack := put("wood_rack", AT)
	land.state.builds[rack].takes = {"tags": [], "items": ["sticks"], "by": SAM}
	var pile: Dictionary = reopen().state.builds[rack]
	t.eq(pile.what, "sticks_stockpile", "")
	t.ok(not pile.has("takes"), "a stockpile has none")


func test_a_plan_for_a_rack_becomes_a_plan_for_a_stockpile(t):
	begin()
	var id: int = land.state.next_id
	land.state.wanted[id] = {"what": "wood_rack", "cell": AT, "turn": 0, "by": SAM}
	land.state.next_id += 1
	var want: Dictionary = reopen().state.wanted[id]
	t.eq([want.what, want.turn, want.by], ["sticks_stockpile", 0, SAM], "")
	t.ok(Plot.area(want).encloses(Rect2i(AT, Vector2i(2, 1))), "")


func test_it_happens_once(t):
	begin()
	var land_again := reopen()
	var rack := put("wood_rack", AT, 0, {"sticks": 3})
	var copy: Dictionary = land.state.duplicate(true)
	copy.racks_to_piles = true
	t.eq(Homestead.new(copy, {}).state.builds[rack].what, "wood_rack", "a rack built after stays one")
	t.eq(land_again.state.racks_to_piles, true, "")


func test_new_land_never_converts(t):
	begin()
	t.eq(land.state.racks_to_piles, true, "")
	var rack := build(SAM, "wood_rack", Vector2i(24, 3))
	var copy: Dictionary = land.state.duplicate(true)
	t.eq(Homestead.new(copy, {}).state.builds[rack].what, "wood_rack", "")


func test_a_rack_turned_into_a_stockpile_can_be_used_and_taken_down(t):
	begin()
	var rack := put("wood_rack", Vector2i(24, 3), 0, {"sticks": 15})
	land = reopen()
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START_SPOTS[0] + PLAYS_AT)
	give(SAM, {"sticks": 20})
	t.eq(land.request(SAM, "store_matching", {"id": rack}), "", "")
	t.eq(Bag.count(land.state.builds[rack].slots, "sticks"), 35, "")
	for slot in 2:
		t.eq(land.request(SAM, "fetch", {"id": rack, "slot": slot, "many": Things.STACK}), "", "")
	t.eq(Bag.count(land.state.builds[rack].slots, "sticks"), 0, "all taken out")
	t.eq(land.request(SAM, "take_down", {"id": rack}), "", "")
	t.ok(not land.state.builds.has(rack), "and taken down")


# Shelves are only used from the front. With crates behind the rack, the only room left would cover the shelves' front.
func test_it_never_covers_where_something_is_used_from(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 4})
	for x in range(23, 27):
		put("crate", Vector2i(x, 5))
	var shelves := put("shelves", Vector2i(24, 8))
	t.eq(reopen().state.builds[rack].what, "wood_rack", "")
	# Turned round, they're used from the far side, so it can go.
	land.state.builds[shelves].turn = 2
	t.eq(reopen().state.builds[rack].what, "sticks_stockpile", "")


func test_it_never_covers_a_counters_queue(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 4})
	for x in range(23, 27):
		put("crate", Vector2i(x, 5))
	# A counter below, facing up: its queue runs up across where the stockpile would go.
	var counter := put("counter", Vector2i(24, 9))
	t.ok(Dishes.queue_spots(land.state, land.state.builds[counter]).any(func(spot): return Vector2i(spot.floor()).y == 7), "the queue's under it")
	t.eq(reopen().state.builds[rack].what, "wood_rack", "")
	# Turned to face away, its queue's clear and so is where its server stands.
	land.state.builds[counter].cell = Vector2i(24, 10)
	land.state.builds[counter].turn = 2
	t.eq(reopen().state.builds[rack].what, "sticks_stockpile", "")


func test_it_never_goes_across_a_planned_wall(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 4})
	for x in range(23, 27):
		land.change({"do": "plans", "list": [Edges.between(Vector2i(x, 6), Vector2i(x, 7)), Edges.between(Vector2i(x, 5), Vector2i(x, 6))], "what": "timber_wall", "by": SAM})
	t.eq(land.state.plans.size(), 8, "")
	var state := reopen().state
	t.eq(state.builds[rack].what, "wood_rack", "")
	t.eq(state.plans.size(), 8, "the plans are all still there")


# Trees all round leave nowhere near for its wood, so it stays a rack with everything in it.
func test_with_nowhere_near_for_the_rest_it_stays_a_rack(t):
	begin()
	var room := Rect2i(24, 5, 3, 2)
	for cell in Plot.cells(room.grow(8)):
		if not room.has_point(cell) and Plot.is_land(cell):
			grow(cell, "gum")
	var rack := put("wood_rack", AT, 0, {"sticks": 30, "wood": 25})
	var state := reopen().state
	t.eq(state.builds[rack].what, "wood_rack", "")
	t.eq([Bag.count(state.builds[rack].slots, "sticks"), Bag.count(state.builds[rack].slots, "wood")], [30, 25], "")
	t.eq(on_piles(state, "wood"), 0, "")


# A rack on a tile rubbed out of a shop, to keep it out, never ends up with its middle on a tile that isn't.
func test_kept_out_stays_kept_out(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 4})
	var own := Zones.cell_of(land.state, land.state.builds[rack])
	land.state.kept_out[own] = true
	var state := reopen().state
	t.eq([state.builds[rack].what, Zones.cell_of(state, state.builds[rack])], ["sticks_stockpile", own], "the one place whose middle is kept out too")
	# With that place taken, every other place's middle isn't kept out.
	put("crate", AT + Vector2i(2, -1))
	t.eq(reopen().state.builds[rack].what, "wood_rack", "")


# The shelves face the rack's end, so they're used from the tile beside the rack and the rack's own end tile. The stockpile
# would cover both, so it doesn't go there, and with the other places taken it stays a rack.
func test_the_racks_own_tiles_are_no_way_in(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 4})
	var shelves := put("shelves", Vector2i(26, 5), 3)
	t.eq(Plot.access(land.state.builds[shelves]).keys().filter(func(cell): return cell.x == 25).size(), 2, "used from (25, 5) and (25, 6)")
	for x in range(23, 26):
		put("crate", Vector2i(x, 7))
	t.eq(reopen().state.builds[rack].what, "wood_rack", "")
	# Turned to face up, they're used from above, and it can go.
	land.state.builds[shelves].merge({"cell": Vector2i(26, 3), "turn": 0}, true)
	t.eq(reopen().state.builds[rack].what, "sticks_stockpile", "")


# A crate in the corner of a room, used only from the tile the stockpile would cover. The tiles past its walls are no way in.
func test_a_tile_past_a_wall_is_no_way_in(t):
	begin()
	var rack := put("wood_rack", AT, 0, {"sticks": 4})
	for x in range(23, 27):
		put("crate", Vector2i(x, 5))
	put("crate", Vector2i(26, 6))
	var corner := Vector2i(26, 7)
	put("crate", corner)
	for side in [Vector2i.RIGHT, Vector2i.DOWN]:
		land.state.walls[Edges.between(corner, corner + side)] = WALL.duplicate()
	t.eq(reopen().state.builds[rack].what, "wood_rack", "")
	# Without the walls, it can be used from past them.
	for side in [Vector2i.RIGHT, Vector2i.DOWN]:
		land.state.walls.erase(Edges.between(corner, corner + side))
	t.eq(reopen().state.builds[rack].what, "sticks_stockpile", "")
