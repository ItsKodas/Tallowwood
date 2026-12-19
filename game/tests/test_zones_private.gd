extends "res://tests/helper.gd"

# The end of private storage: storage in no shop is the back store, which drivers leave alone and only we use. Seats can
# still be kept for ourselves.

const BOX_AT := Vector2i(21, 1)
# Beside the honesty box's shop, within 10 of the box, but not on its room.
const BESIDE := Vector2i(28, 3)
# Nowhere near it.
const AWAY := Vector2i(40, 12)


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]


# Built from just above it, and finished. Gives its id.
func put(what: String, cell: Vector2i) -> int:
	land.stand(SAM, Vector2(cell) + Vector2(0.5, -0.5))
	var id := build(SAM, what, cell)
	assert(id != 0 and land.state.builds[id].left == 0, "%s at %s" % [what, cell])
	return id


# The colours of the tiles to stand on to use it, as SideMarks draws them on this land.
func colors(build: Dictionary) -> Array:
	var was := Session.state
	Session.state = land.state
	var out := SideMarks.tiles_for(build, Obstacles.new()).values()
	Session.state = was
	return out


func all_are(values: Array, wanted: Variant) -> bool:
	return not values.is_empty() and values.all(func(one): return one == wanted)


func test_is_private_is_dropped_from_storage_and_kept_on_seats(t):
	begin()
	var crate := put("crate", Vector2i(24, 6))
	var pile := put("wood_stockpile", Vector2i(26, 6))
	var bench := put("bench", Vector2i(24, 9))
	give(SAM, Things.BUILDS.crate.cost)
	land.stand(SAM, Vector2(30.5, 5.5))
	land.request(SAM, "place", {"what": "crate", "cell": Vector2i(30, 6), "turn": 0})
	var unfinished: int = land.state.next_id - 1
	var saved: Dictionary = land.state.duplicate(true)
	for id in [crate, pile, bench, unfinished]:
		saved.builds[id].is_private = true
	var loaded := Homestead.new(saved, land.today)
	t.eq([crate, pile, unfinished].filter(func(id): return loaded.state.builds[id].has("is_private")), [], "gone from storage, finished or not")
	t.eq(loaded.state.builds[bench].get("is_private"), true, "a seat keeps it")


func test_stockpiles_are_no_longer_private(t):
	begin()
	var x := 2
	for what in Things.BUILDS:
		if not Things.is_stockpile(what):
			continue
		land.stand(SAM, Vector2(x + 1.5, 8.5))
		give(SAM, Things.BUILDS[what].cost)
		t.eq(land.request(SAM, "place", {"what": what, "cell": Vector2i(x, 10), "turn": 0}), "", what)
		var id: int = land.state.next_id - 1
		t.ok(not land.state.builds[id].has("is_private"), "placed: " + what)
		for i in Things.BUILDS[what].hits:
			land._time += 1.0
			land.request(SAM, "hammer", {"id": id})
		t.ok(land.state.builds[id].left == 0 and not land.state.builds[id].has("is_private"), "finished: " + what)
		x += 5


func test_the_private_request_refuses_storage(t):
	begin()
	var crate := put("crate", Vector2i(24, 6))
	var pile := put("wood_stockpile", Vector2i(26, 6))
	var bench := put("bench", Vector2i(24, 9))
	for id in [crate, pile]:
		t.eq(land.request(SAM, "private", {"id": id, "is_private": true}), Homestead.NONSENSE, Things.BUILDS[land.state.builds[id].what].name)
		t.ok(not land.state.builds[id].has("is_private"), "")
	t.eq(land.request(SAM, "private", {"id": bench, "is_private": true}), "", "a seat")
	t.eq(land.state.builds[bench].is_private, true, "")
	t.eq(land.request(SAM, "private", {"id": bench, "is_private": false}), "", "")
	t.eq(land.state.builds[bench].is_private, false, "")
	t.eq(land.request(SAM, "private", {"id": 999, "is_private": true}), Homestead.GONE, "")


func test_back_store_storage_gets_the_us_sides(t):
	var crate := {"what": "crate", "cell": Vector2i(10, 10), "turn": 0}
	t.ok(all_are(Plot.access(crate, true).values(), Things.US) and Plot.access(crate, true).size() == 4, "only ours, all round")
	t.ok(all_are(Plot.access(crate).values(), Things.ANYONE), "anyone's otherwise")
	var shelves := {"what": "shelves", "cell": Vector2i(10, 10), "turn": 0}
	t.eq(Plot.access(shelves, true), {Vector2i(10, 9): Things.US, Vector2i(11, 9): Things.US}, "still only from the front")
	t.eq(Things.sides_of({"what": "workbench", "cell": Vector2i(10, 10), "turn": 0}, true), Things.sides_of({"what": "workbench", "cell": Vector2i(10, 10), "turn": 0}), "only storage changes")
	t.eq(Things.sides_of({"what": "pile", "cell": Vector2i(10, 10), "turn": 0}, true), {}, "a pile's still used from nowhere")
	begin()
	var id := put("crate", AWAY)
	t.eq(Zones.zone_of(land.state, id), 0, "in the back store")
	t.ok(all_are(colors(land.state.builds[id]), SideMarks.COLORS[Things.US]), "blue all round")
	t.eq(SideMarks.words(land.state.builds[id], land.state), "You can use it from any side. The pale arrow points out the front" if Things.has_front("crate") else "You can use it from any side", "")
	land.change({"do": "zone", "id": 1, "zone": {"name": "Shop 1", "cells": {}, "by": SAM, "is_auto": false, "is_painted": true}})
	land.change({"do": "zone_cells", "id": 1, "cells": [AWAY], "is_on": true, "by_hand": true})
	t.eq(Zones.zone_of(land.state, id), 1, "painted into a shop")
	t.ok(all_are(colors(land.state.builds[id]), SideMarks.COLORS[Things.ANYONE]), "green all round")


func test_a_crate_placed_beside_a_shop_shows_the_shops_sides(t):
	begin()
	var box := put(Tills.BOX, BOX_AT)
	t.ok(Zones.zone_of(land.state, box) != 0, "the box has a shop")
	var beside := {"what": "crate", "cell": BESIDE, "turn": 0}
	t.eq(Zones.zone_at(land.state, BESIDE), 0, "not in it yet")
	t.ok(all_are(colors(beside), SideMarks.COLORS[Things.ANYONE]), "it'll join, so green")
	t.ok(SideMarks.words(beside, land.state).begins_with("Anyone can use it"), SideMarks.words(beside, land.state))
	var away := {"what": "crate", "cell": AWAY, "turn": 0}
	t.ok(all_are(colors(away), SideMarks.COLORS[Things.US]), "too far to join, so blue")
	t.ok(SideMarks.words(away, land.state).begins_with("You can use it"), SideMarks.words(away, land.state))
	land.state.kept_out[BESIDE] = true
	Zones.changed()
	t.ok(all_are(colors(beside), SideMarks.COLORS[Things.US]), "not for sale there, so blue")


# A build that's finished, where it is, goes by its own zone: a crate beside a shop that was painted round it, with no
# growing, is still the back store's until it's put in, and a fridge in a zone with nowhere to serve from works as back
# store. Only one being placed or moved goes by the shop it would join.
func test_a_finished_build_goes_by_its_own_zone(t):
	begin()
	var state := land.state
	var box := 100
	var crate := 101
	var fridge := 102
	var fridge_at := BOX_AT + Vector2i(-5, 3)
	Homestead.apply(state, {"do": "build", "id": box, "build": {"what": Tills.BOX, "cell": BOX_AT, "turn": 0, "left": 0, "till": Tills.only([])}})
	Homestead.apply(state, {"do": "build", "id": crate, "build": {"what": "crate", "cell": BESIDE, "turn": 0, "left": 0, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	Homestead.apply(state, {"do": "build", "id": fridge, "build": {"what": "fridge", "cell": fridge_at, "turn": 0, "left": 0}})
	t.eq(land.request(SAM, "zone", {"do": "make", "id": 0, "name": ""}), "", "")
	for build in [box, fridge]:
		var cell := Zones.cell_of(state, state.builds[build])
		t.eq(land.request(SAM, "zone_paint", {"id": 1, "from": cell, "to": cell, "is_on": true}), "", "")
	t.eq([Zones.zone_of(state, box), Zones.zone_of(state, crate), Zones.zone_of(state, fridge)], [1, 0, 1], "the box and fridge are painted in")
	t.ok(Zones.joins(state, state.builds[crate]) == 1, "it would join if it were placed now")
	t.ok(SideMarks.is_back(state.builds[crate], state), "but finished, it's the back store's")
	t.ok(all_are(colors(state.builds[crate]), SideMarks.COLORS[Things.US]), "so blue")
	t.ok(SideMarks.is_back(state.builds[fridge], state), "a fridge in a shop with nowhere to serve from works as back store")
	var placing := {"what": "crate", "cell": BESIDE + Vector2i(0, 1), "turn": 0}
	t.ok(not SideMarks.is_back(placing, state), "one being placed beside the shop will join it")
	var half: Dictionary = state.builds[crate].merged({"left": 2}, true)
	t.ok(not SideMarks.is_back(half, state), "and so will one still being built, once it's finished")
