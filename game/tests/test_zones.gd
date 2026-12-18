extends RefCounted

# The rules of shop zones, on a bare state: what's in a zone, how a zone grows from a shop, what joins one, and mending a
# broken save. Zones are written straight into the state here; the changes that make them are the host's.


func _land() -> Dictionary:
	return {"builds": {}, "next_id": 1, "soil": {}, "zones": {}, "kept_out": {}, "next_zone": 1}


# Finished, unless more says otherwise.
func _build(state: Dictionary, what: String, cell: Vector2i, turn := 0, more := {}) -> int:
	return _put(state, {"what": what, "cell": cell, "turn": turn, "left": 0}.merged(more, true))


func _put(state: Dictionary, build: Dictionary) -> int:
	var id: int = state.next_id
	Homestead.apply(state, {"do": "build", "id": id, "build": build.merged({"left": 0})})
	return id


func _zone(state: Dictionary, id: int, cells: Array, more := {}) -> void:
	var tiles := {}
	for cell in cells:
		tiles[cell] = true
	state.zones[id] = {"name": "Shop %d" % id, "cells": tiles, "by": "Sam", "is_auto": true, "is_painted": false}.merged(more, true)
	Zones.changed()


# Tiles far from everything in these tests, to fill a zone up.
func _filler(many: int) -> Array:
	var out := []
	for i in many:
		out.append(Vector2i(i % Plot.SIZE.x, 50 + i / Plot.SIZE.x))
	return out


func test_a_build_is_in_the_zone_of_its_middle_tile(t):
	var state := _land()
	var shelves := _build(state, "shelves", Vector2i(20, 10))
	var turned := _build(state, "shelves", Vector2i(30, 10), 1)
	_zone(state, 1, [Vector2i(20, 10), Vector2i(30, 10)])
	t.eq(Zones.zone_of(state, shelves), 0, "only its other tile is painted")
	t.eq(Zones.zone_of(state, turned), 0, "only the turned one's other tile is painted")
	_zone(state, 1, [Vector2i(21, 10), Vector2i(30, 11)])
	t.eq(Zones.zone_of(state, shelves), 1, "its middle tile is painted")
	t.eq(Zones.zone_of(state, turned), 1, "the turned one's middle tile is painted")
	t.eq(Zones.cell_of(state, state.builds[turned]), Vector2i(30, 11))
	t.eq(Zones.zone_of(state, 99), 0, "an id that's gone")


func test_piles_and_pallets_are_never_in_a_zone(t):
	var state := _land()
	var pile := _build(state, "pile", Vector2i(5, 5), 0, {"slots": [{"item": "wood", "count": 3}]})
	var pallet := _build(state, "pallet", Vector2i(6, 5))
	var crate := _build(state, "crate", Vector2i(8, 5))
	_zone(state, 1, [Vector2i(5, 5), Vector2i(6, 5), Vector2i(7, 5), Vector2i(8, 5)])
	t.eq(Zones.zone_of(state, pile), 0, "a pile")
	t.eq(Zones.zone_of(state, pallet), 0, "a pallet")
	t.eq(Zones.zone_of(state, crate), 1, "a crate beside them is")
	t.eq(Zones.storage_in(state, 1), [crate], "a zone's storage leaves them out")


func test_a_bell_goes_with_its_counter_and_a_ledge_bell_with_its_queue_side(t):
	var state := _land()
	var counter := _build(state, "counter", Vector2i(30, 20))
	# Off its counter's tile, so only the counter can decide.
	var on_counter := _put(state, Tops.riding("bell", {"on": counter, "at": Vector2(31.5, 20.5)}, 0))
	var ledge := _put(state, Tops.riding("bell", {"ledge": Edges.between(Vector2i(20, 10), Vector2i(20, 11))}, 0))
	var by_road := _put(state, Tops.riding("bell", {"ledge": Edges.between(Vector2i(10, 0), Vector2i(10, -1))}, 0))
	t.eq(Zones.cell_of(state, state.builds[on_counter]), Vector2i(30, 20), "a bell on a counter")
	_zone(state, 1, [Vector2i(30, 20), Vector2i(20, 11)])
	t.eq(Zones.zone_of(state, on_counter), 1, "its counter's tile is painted")
	t.eq(Zones.zone_of(state, ledge), 0, "only the ledge bell's middle tile is painted, inside")
	var queue_side := Zones.cell_of(state, state.builds[ledge])
	t.ok(queue_side.y <= 10, "the ledge bell's tile is on its queue side: %s" % queue_side)
	_zone(state, 1, [queue_side])
	t.eq(Zones.zone_of(state, ledge), 1, "its queue side is painted")
	t.ok(Dishes.queue_spots(state, state.builds[by_road])[0].y < 0.0, "the bell by the road queues on the verge")
	t.eq(Zones.cell_of(state, state.builds[by_road]), Vector2i(10, 0), "kept on the plot")


func test_storage_is_decided_by_kind(t):
	var state := _land()
	var crate := {"what": "crate", "cell": Vector2i(5, 5), "turn": 0, "left": 0}
	t.ok(not crate.has("slots") and Zones.is_storage(crate), "a crate with no slots yet")
	t.ok(not Zones.is_storage(crate.merged({"left": 2}, true)), "an unfinished crate")
	t.ok(Zones.is_storage({"what": "fridge", "cell": Vector2i(5, 5), "turn": 0, "left": 0}), "a fridge")
	t.ok(not Zones.is_storage({"what": "pile", "cell": Vector2i(5, 5), "turn": 0, "left": 0, "slots": []}), "a pile")
	t.ok(not Zones.is_storage({"what": "sign", "cell": Vector2i(5, 0), "turn": 0, "left": 0, "sells": []}), "a sign")
	t.ok(Zones.is_kitchen({"what": "fridge"}) and Zones.is_kitchen({"what": "prep_table"}), "fridges and prep tables")
	t.ok(not Zones.is_kitchen({"what": "crate"}) and not Zones.is_kitchen({"what": "counter"}), "not crates or counters")
	var counter := _build(state, "counter", Vector2i(30, 20))
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	var planned := _build(state, "sign", Vector2i(50, 0), 0, {"sells": [], "left": 4})
	var on_counter := _put(state, Tops.riding("bell", {"on": counter, "at": Vector2(30.5, 20.5)}, 0))
	var alone := _put(state, Tops.riding("bell", {"ledge": Edges.between(Vector2i(20, 10), Vector2i(20, 11))}, 0))
	var shops := [sign, planned, counter, on_counter, alone].map(func(id): return Zones.is_shop(state, state.builds[id]))
	t.eq(shops, [true, false, true, false, true], "a finished sign, counter or bell not on a counter")


func test_a_new_sign_makes_a_zone_with_room_round_it(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	var grown := Zones.growth(state, state.builds[sign])
	t.eq(grown.zone, 0, "a new zone")
	t.eq(grown.cells[0], Vector2i(41, 0), "its own tile first")
	var room := Rect2i(37, 0, 8, 4)
	t.eq(grown.cells.size(), room.get_area(), "every tile of its room on the plot")
	t.ok(Plot.cells(room).all(func(cell): return cell in grown.cells), "its room")
	t.ok(grown.cells.all(func(cell): return Plot.is_land(cell)), "none off the plot")


func test_a_signs_growth_leaves_kitchen_builds_out(t):
	var state := _land()
	var fridge := _build(state, "fridge", Vector2i(40, 3))
	var prep := _build(state, "prep_table", Vector2i(36, 0))
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	var grown := Zones.growth(state, state.builds[sign])
	t.ok(not Zones.cell_of(state, state.builds[fridge]) in grown.cells, "the fridge's middle tile")
	t.ok(not Zones.cell_of(state, state.builds[prep]) in grown.cells, "the prep table's middle tile")
	t.ok(Vector2i(40, 3) in grown.cells, "the fridge's other tile is only room")


func test_a_counter_12_from_a_sign_grows_its_zone_and_takes_its_kitchen(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	_zone(state, 1, Zones.growth(state, state.builds[sign]).cells)
	var counter := _build(state, "counter", Vector2i(41, 12))
	var middle := Plot.middle_of(state.builds[counter])
	t.near(snappedf(middle.distance_to(Plot.middle_of(state.builds[sign])), 0.1), 12.0, "12 from the sign")
	var fridge := _build(state, "fridge", Vector2i(41, 24))
	var near := _put(state, Plot.anywhere("prep_table", middle + Vector2(13.9, 0.0), 0))
	var far := _put(state, Plot.anywhere("prep_table", middle - Vector2(14.0, 0.0), 0))
	var grown := Zones.growth(state, state.builds[counter])
	t.eq(grown.zone, 1, "the sign's zone grows")
	t.eq(grown.cells[0], Vector2i(41, 12), "its own tile first")
	t.ok(Vector2i(42, 24) in grown.cells, "a fridge 12 away")
	t.ok(Zones.cell_of(state, state.builds[near]) in grown.cells, "a prep table 13.9 away")
	t.ok(not Zones.cell_of(state, state.builds[far]) in grown.cells, "not one 14 away")
	t.eq(Zones.cell_of(state, state.builds[fridge]), Vector2i(42, 24))


func test_zones_dont_chain_through_crates(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	var crate := _build(state, "crate", Vector2i(41, 6))
	_zone(state, 1, Zones.growth(state, state.builds[sign]).cells + [Vector2i(41, 6)])
	t.eq(Zones.zone_of(state, crate), 1, "the crate's in the sign's zone")
	var counter := _build(state, "counter", Vector2i(41, 15))
	var middle := Plot.middle_of(state.builds[counter])
	t.ok(Plot.far_from(middle, Plot.area(state.builds[crate])) <= 10.0, "9 from the crate")
	t.ok(middle.distance_to(Plot.middle_of(state.builds[sign])) >= 15.0, "15 from the sign")
	var grown := Zones.growth(state, state.builds[counter])
	t.eq(grown.zone, 0, "its own zone")
	t.ok(not Vector2i(41, 6) in grown.cells, "the other zone's crate stays there")


func test_growth_skips_kept_out_and_other_zones_but_not_its_own_tile(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	state.kept_out = {Vector2i(41, 0): true, Vector2i(38, 1): true}
	_zone(state, 2, [Vector2i(43, 2)])
	var grown := Zones.growth(state, state.builds[sign])
	t.eq(grown.zone, 0, "a new zone: zone 2 has no shop")
	t.ok(Vector2i(41, 0) in grown.cells, "its own tile, kept out or not")
	t.ok(not Vector2i(38, 1) in grown.cells, "a kept-out tile")
	t.ok(not Vector2i(43, 2) in grown.cells, "another zone's tile")
	t.ok(Vector2i(39, 1) in grown.cells, "the room beside them")
	_zone(state, 3, [Vector2i(41, 0), Vector2i(40, 1)])
	grown = Zones.growth(state, state.builds[sign])
	t.eq(grown.zone, 3, "its own tile's zone")
	t.ok(not Vector2i(41, 0) in grown.cells and not Vector2i(40, 1) in grown.cells, "tiles already in the zone")
	t.ok(Vector2i(42, 1) in grown.cells, "the rest of the room")


func test_growth_stops_at_600_and_a_full_zone_makes_a_new_one(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	_zone(state, 1, [Vector2i(41, 0)] + _filler(597))
	var counter := _build(state, "counter", Vector2i(41, 8))
	var grown := Zones.growth(state, state.builds[counter])
	t.eq(grown.zone, 1, "the sign's zone grows")
	t.eq(grown.cells.size(), 2, "to 600 and no more")
	t.eq(grown.cells[0], Vector2i(41, 8), "its own tile first")
	_zone(state, 1, [Vector2i(41, 0)] + _filler(599))
	t.eq(Zones.zone_of(state, sign), 1)
	grown = Zones.growth(state, state.builds[counter])
	t.eq(grown.zone, 0, "a full zone: a new one")
	t.eq(grown.cells[0], Vector2i(41, 8), "with its own tile")
	t.ok(grown.cells.size() > 1, "and room round it")
	t.ok(not Zones.fits(state, 1, 1) and Zones.fits(state, 1, 0) and Zones.fits(state, 1, -5), "a full zone can only shrink")


func test_growth_is_minus_one_with_8_zones(t):
	var state := _land()
	for id in range(1, 9):
		_zone(state, id, [Vector2i(id, 60)])
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	var grown := Zones.growth(state, state.builds[sign])
	t.eq(grown.zone, -1, "no zone can be made")
	t.eq(grown.cells.size(), 0, "and nothing taken")


func test_storage_joins_the_nearer_of_two_zones(t):
	var state := _land()
	var west := _build(state, "sign", Vector2i(24, 0), 0, {"sells": []})
	var east := _build(state, "sign", Vector2i(35, 0), 0, {"sells": []})
	_zone(state, 2, [Zones.cell_of(state, state.builds[west])])
	_zone(state, 1, [Zones.cell_of(state, state.builds[east])])
	t.eq(Zones.joins(state, state.builds[_build(state, "crate", Vector2i(28, 3))]), 2, "nearer the west sign")
	var halfway := _build(state, "crate", Vector2i(30, 3))
	t.eq(Zones.joins(state, state.builds[halfway], halfway), 1, "a tie goes to the lower id")
	t.eq(Zones.joins(state, state.builds[_build(state, "crate", Vector2i(30, 14))]), 0, "too far from both")
	var kept := _build(state, "crate", Vector2i(29, 3))
	state.kept_out[Vector2i(29, 3)] = true
	t.eq(Zones.joins(state, state.builds[kept], kept), 0, "its tile is kept out")
	_zone(state, 1, [Zones.cell_of(state, state.builds[east]), Vector2i(30, 3)])
	t.eq(Zones.joins(state, state.builds[halfway], halfway), 0, "its tile is in a zone already")


func test_a_fridge_joins_a_counter_within_14_but_never_a_sign(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	_zone(state, 1, Zones.growth(state, state.builds[sign]).cells)
	var fridge := _build(state, "fridge", Vector2i(40, 5))
	t.near(Plot.middle_of(state.builds[fridge]).distance_to(Plot.middle_of(state.builds[sign])), 5.0, "5 from the sign")
	t.eq(Zones.zone_at(state, Zones.cell_of(state, state.builds[fridge])), 0, "outside its room")
	t.eq(Zones.joins(state, state.builds[fridge]), 0, "a fridge never joins for a sign")
	t.eq(Zones.joins(state, {"what": "crate", "cell": Vector2i(41, 5), "turn": 0}), 1, "a crate there would")
	var counter := _build(state, "counter", Vector2i(60, 20))
	_zone(state, 2, [Vector2i(60, 20)])
	var prep := _put(state, Plot.anywhere("prep_table", Vector2(60.5, 33.5), 0))
	t.eq(Zones.joins(state, state.builds[prep], prep), 2, "a prep table 13 from a counter")
	t.eq(Zones.joins(state, {"what": "crate", "cell": Vector2i(60, 33), "turn": 0, "left": 0}), 0, "a crate there wouldn't")
	t.eq(Zones.joins(state, {"what": "crate", "cell": Vector2i(60, 30), "turn": 0, "left": 0}), 2, "a crate 9.5 from it would")
	t.eq(counter, Zones.shops_in(state, 2)[0])


func test_a_fridge_on_a_signs_room_works_for_no_zone(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	_zone(state, 1, Zones.growth(state, state.builds[sign]).cells)
	var fridge := _build(state, "fridge", Vector2i(40, 3))
	t.eq(Zones.zone_of(state, fridge), 1, "in the sign's zone")
	t.eq(Zones.kitchen_zone(state, state.builds[fridge]), 0, "but back store for the kitchen")
	_build(state, "counter", Vector2i(38, 2))
	t.eq(Zones.kitchen_zone(state, state.builds[fridge]), 1, "until a counter's in the zone")


func test_a_build_being_placed_can_ask_what_it_joins(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	_zone(state, 1, [Vector2i(41, 0)])
	t.eq(Zones.joins(state, {"what": "crate", "cell": Vector2i(41, 6), "turn": 0}), 1, "a crate being placed")
	t.eq(Zones.joins(state, {"what": "shelves", "cell": Vector2i(41, 20), "turn": 0}), 0, "too far")
	t.eq(Zones.joins(state, {"what": "workbench", "cell": Vector2i(41, 4), "turn": 0}), 0, "not storage")
	t.eq(Zones.shops_in(state, 1), [sign])


func test_nothing_joins_a_full_zone(t):
	var state := _land()
	_build(state, "sign", Vector2i(40, 0), 0, {"sells": []})
	var crate := {"what": "crate", "cell": Vector2i(41, 4), "turn": 0}
	_zone(state, 1, [Vector2i(41, 0)] + _filler(598))
	t.eq(Zones.joins(state, crate), 1, "599 tiles")
	_zone(state, 1, [Vector2i(41, 0)] + _filler(599))
	t.eq(Zones.joins(state, crate), 0, "600 tiles")


func test_next_name_takes_the_lowest_free_number(t):
	var state := _land()
	t.eq(Zones.next_name(state), "Shop 1")
	_zone(state, 4, [], {"name": "Shop 1"})
	_zone(state, 7, [], {"name": "Shop 3"})
	t.eq(Zones.next_name(state), "Shop 2")
	_zone(state, 8, [], {"name": "shop 2"})
	t.eq(Zones.next_name(state), "Shop 4", "whatever its capitals")
	t.eq(Zones.next_name({"builds": {}}), "Shop 1", "a state with no zones yet")


func test_the_lookup_follows_changes(t):
	var state := _land()
	var cell := Vector2i(12, 12)
	t.eq(Zones.zone_at(state, cell), 0, "no zones")
	_zone(state, 1, [cell])
	t.eq(Zones.zone_at(state, cell), 1, "painted")
	t.eq(Zones.lookup(state), {cell: 1})
	state.zones[1].cells.erase(cell)
	state.zones[2] = {"name": "Shop 2", "cells": {cell: true}, "by": "", "is_auto": false, "is_painted": true}
	Zones.changed()
	t.eq(Zones.zone_at(state, cell), 2, "moved to another zone")
	state.zones = {5: {"name": "Shop 5", "cells": {cell: true}, "by": "", "is_auto": false, "is_painted": true}}
	t.eq(Zones.zone_at(state, cell), 5, "a new dictionary of zones")
	t.eq(Zones.zone_at({"builds": {}}, cell), 0, "a state with no zones")


func test_a_zone_says_what_it_has(t):
	var state := _land()
	var sign := _build(state, "sign", Vector2i(40, 0), 0, {"sells": ["tomatoes"]})
	var crate := _build(state, "crate", Vector2i(42, 2))
	var fridge := _build(state, "fridge", Vector2i(38, 2))
	_zone(state, 1, [Vector2i(41, 0), Vector2i(42, 2), Vector2i(39, 2)])
	t.eq(Zones.shops_in(state, 1), [sign])
	t.eq(Zones.storage_in(state, 1), [crate, fridge])
	t.ok(Zones.sells(state, 1) and Zones.sells(state, 1, "tomatoes"), "a sign for tomatoes")
	t.ok(not Zones.sells(state, 1, "pumpkins"), "not pumpkins")
	t.ok(not Zones.serves(state, 1), "no counter")
	var counter := _build(state, "counter", Vector2i(44, 3), 0, {"left": 2})
	_zone(state, 1, [Vector2i(41, 0), Vector2i(42, 2), Vector2i(39, 2), Vector2i(44, 3)])
	t.ok(not Zones.serves(state, 1), "the counter isn't finished")
	state.builds[counter].left = 0
	t.ok(Zones.serves(state, 1), "it is now")
	t.ok(not Zones.sells(state, 0) and not Zones.serves(state, 0), "the back store")
	t.ok(Zones.fits(state, 1, 596) and not Zones.fits(state, 1, 597), "596 more")


func test_put_in_offers_the_nearest_zone(t):
	var state := _land()
	_zone(state, 2, [Vector2i(20, 20)])
	_zone(state, 1, [Vector2i(30, 20)])
	t.eq(Zones.beside(state, {"what": "crate", "cell": Vector2i(23, 20), "turn": 0}), 2, "the nearer")
	t.eq(Zones.beside(state, {"what": "crate", "cell": Vector2i(25, 20), "turn": 0}), 1, "a tie to the lower id")
	t.eq(Zones.beside(state, {"what": "crate", "cell": Vector2i(30, 30), "turn": 0}), 1, "10 away")
	t.eq(Zones.beside(state, {"what": "crate", "cell": Vector2i(30, 31), "turn": 0}), 0, "11 away")


func test_drop_bad_mends_a_broken_save(t):
	var state := _land()
	_zone(state, 1, [Vector2i(1, 1), Vector2i(5, 5)])
	_zone(state, 2, [Vector2i(6, 6)], {"is_painted": true})
	state.kept_out = {Vector2i(7, 7): true}
	state.next_zone = 3
	var sound := state.duplicate(true)
	Zones.drop_bad(state)
	t.eq(state, sound, "a sound state is left as it was")

	state.zones[1].name = "WWWWWWWWWWWWWWW"
	state.zones[2].merge({"by": 7, "is_auto": "yes"}, true)
	state.zones[2].erase("is_painted")
	state.zones[1].cells.merge({"x": true, Vector2(2, 2): true, Vector2i(-1, 0): true, Plot.SIZE: true})
	state.zones[2].cells.merge({Vector2i(1, 1): true, Vector2i(5, 5): true})
	state.zones["3"] = {"name": "Shop 3", "cells": {}, "by": "", "is_auto": true, "is_painted": false}
	state.zones[4] = "junk"
	state.zones[5] = {"name": 5, "cells": {}}
	state.kept_out.merge({Vector2i(6, 6): true, Vector2i(100, 100): true, "q": true})
	state.next_zone = "9"
	Zones.drop_bad(state)
	t.eq(state.zones.keys(), [1, 2], "zones that aren't sound go")
	t.eq(state.zones[1].name, "WWWWWWWWWWWW", "a long name is cut")
	t.eq(state.zones[1].cells, {Vector2i(1, 1): true, Vector2i(5, 5): true}, "cells that aren't tiles on the plot go")
	t.eq(state.zones[2].cells, {Vector2i(6, 6): true}, "a cell in two zones stays in the lower id")
	t.eq([state.zones[2].by, state.zones[2].is_auto, state.zones[2].is_painted], ["", false, false], "who made it and its flags")
	t.eq(state.kept_out, {Vector2i(7, 7): true}, "a kept-out tile in a zone stays in the zone")
	t.eq(state.next_zone, 3, "next_zone from a string")
	t.eq(Zones.zone_at(state, Vector2i(1, 1)), 1, "the lookup follows")
	for next in [null, 2.5, 1, -4]:
		if next == null:
			state.erase("next_zone")
		else:
			state.next_zone = next
		Zones.drop_bad(state)
		t.eq(state.next_zone, 3, "next_zone from %s" % [next])
	state.next_zone = 10
	Zones.drop_bad(state)
	t.eq(state.next_zone, 10, "a next_zone above them all stays, so ids aren't used twice")
	state.zones = "junk"
	state.kept_out = []
	Zones.drop_bad(state)
	t.eq([state.zones, state.kept_out, state.next_zone], [{}, {}, 10], "zones and kept_out that aren't dictionaries")
