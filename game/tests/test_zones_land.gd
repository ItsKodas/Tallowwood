extends "res://tests/helper.gd"

# Shop zones on the host: making, naming, painting and deleting them, "Not for sale" and "Put in", what a request can
# carry, and zones reaching a joiner and a save. There are no signs here, so no zone grows by itself.

const ZONE_KINDS := ["zone", "zone_name", "zone_cells"]


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.take_changes()


# A finished build put straight down. Gives its id.
func put(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	land.change({"do": "build", "id": id, "build": build})
	return id


# Makes a zone. Gives its id, or 0 if it was refused.
func make(name := SAM) -> int:
	var id: int = land.state.next_zone
	return id if land.request(name, "zone", {"do": "make", "id": 0, "name": ""}) == "" else 0


func rename(id: int, to: String, name := SAM) -> String:
	return land.request(name, "zone", {"do": "rename", "id": id, "name": to})


func delete(id: int, name := SAM) -> String:
	return land.request(name, "zone", {"do": "delete", "id": id, "name": ""})


func paint(id: int, from: Vector2i, to: Vector2i, is_on := true, name := SAM) -> String:
	return land.request(name, "zone_paint", {"id": id, "from": from, "to": to, "is_on": is_on})


# A zone's tiles, in order.
func tiles(id: int, state := {}) -> Array:
	var zones: Dictionary = (land.state if state.is_empty() else state).zones
	var out: Array = zones[id].cells.keys() if zones.has(id) else []
	out.sort()
	return out


func rect(from: Vector2i, to: Vector2i) -> Array:
	var out: Array = Plot.cells(Rect2i(from, to - from + Vector2i.ONE))
	out.sort()
	return out


func kept() -> Array:
	var out: Array = land.state.kept_out.keys()
	out.sort()
	return out


# Zone changes only, without anything else the land sent.
func zone_changes() -> Array:
	return land.take_changes().filter(func(one): return one.do in ZONE_KINDS)


# A zone of this many tiles, put straight in, as an old save or growing could leave it.
func big_zone(id: int, name: String, many: int, from := Vector2i(0, 30)) -> void:
	var cells := {}
	for i in many:
		cells[from + Vector2i(i % 40, i / 40)] = true
	land.change({"do": "zone", "by": "", "id": id, "zone": {"name": name, "cells": cells, "by": "", "is_auto": false, "is_painted": false}})
	land.take_changes()


func zone_state() -> Array:
	return [land.state.zones.duplicate(true), land.state.kept_out.duplicate(), land.state.next_zone]


func test_a_new_land_has_no_zones(t):
	begin()
	t.eq(zone_state(), [{}, {}, 1], "")


func test_make_rename_and_delete_a_zone(t):
	begin()
	var id := make()
	t.eq(id, 1, "")
	t.eq(land.state.zones[1], {"name": "Shop 1", "cells": {}, "by": SAM, "is_auto": false, "is_painted": false}, "")
	var changes := zone_changes()
	t.eq(changes.size(), 1, "one change")
	t.eq([changes[0].do, changes[0].id, changes[0].zone.name, changes[0].name], ["zone", 1, "Shop 1", "Shop 1"], "the whole zone")
	t.eq(rename(1, "Cafe"), "", "")
	t.eq([land.state.zones[1].name, land.state.zones[1].is_painted], ["Cafe", true], "a named zone is kept")
	changes = zone_changes()
	t.eq([changes.size(), changes[0].do, changes[0].name, changes[0].has("cells")], [1, "zone_name", "Cafe", false], "without the cells")
	t.eq(rename(1, "Twentyletternamehere"), "", "")
	t.eq(land.state.zones[1].name, "Twentyletter", "cut to 12")
	zone_changes()
	t.eq(delete(1), "", "")
	t.ok(not land.state.zones.has(1), "deleted")
	changes = zone_changes()
	t.eq([changes.size(), changes[0].do, changes[0].zone, changes[0].name], [1, "zone", null, "Twentyletter"], "the delete still has the name")
	t.eq(make(), 2, "the id isn't used again")
	t.eq(land.state.zones[2].name, "Shop 1", "the lowest number not in use")
	t.eq(make(JO), 3, "")
	t.eq([land.state.zones[3].name, land.state.zones[3].by, land.state.next_zone], ["Shop 2", JO, 4], "")


func test_renaming_to_a_name_in_use_or_unchanged(t):
	begin()
	make()
	make()
	zone_changes()
	t.eq(rename(2, "shop 1"), Zones.NAME_TAKEN, "whatever its capitals")
	t.eq(rename(2, "  Shop 2 "), "", "unchanged")
	t.eq(rename(2, "Shop 2"), "", "unchanged")
	t.eq(zone_changes(), [], "an unchanged name sends nothing")
	t.eq(land.state.zones[2].is_painted, false, "and doesn't keep it")
	t.eq(rename(1, "SHOP 1"), "", "its own name in other capitals")
	t.eq(land.state.zones[1].name, "SHOP 1", "")
	t.eq(rename(2, "Shop 1"), Zones.NAME_TAKEN, "")
	t.eq(rename(2, "   "), Homestead.NONSENSE, "a name of nothing")
	t.eq([land.state.zones[2].name, zone_changes().size()], ["Shop 2", 1], "only the one rename went")


func test_painting_a_rectangle_takes_tiles_from_another_zone(t):
	begin()
	make()
	make()
	t.eq(paint(1, Vector2i(10, 10), Vector2i(12, 11)), "", "")
	t.eq(tiles(1), rect(Vector2i(10, 10), Vector2i(12, 11)), "six tiles")
	t.eq(land.state.zones[1].is_painted, true, "a painted zone is kept")
	zone_changes()
	# Dragged up and to the left.
	t.eq(paint(2, Vector2i(13, 11), Vector2i(12, 10), true, JO), "", "")
	t.eq(tiles(2), rect(Vector2i(12, 10), Vector2i(13, 11)), "")
	t.eq(tiles(1), rect(Vector2i(10, 10), Vector2i(11, 11)), "zone 1 lost its column")
	var changes := zone_changes()
	t.eq(changes.size(), 2, "")
	var lost: Array = changes[0].cells.duplicate()
	lost.sort()
	t.eq([changes[0].do, changes[0].id, changes[0].is_on, changes[0].by_hand, lost], ["zone_cells", 1, false, false, rect(Vector2i(12, 10), Vector2i(12, 11))], "zone 1's column leaves it first, without being kept out")
	var cells: Array = changes[1].cells.duplicate()
	cells.sort()
	t.eq([changes[1].do, changes[1].id, changes[1].is_on, changes[1].by_hand, cells], ["zone_cells", 2, true, true, rect(Vector2i(12, 10), Vector2i(13, 11))], "")


# A paint that takes another zone's tiles is heard for that zone too, so a friend's shop never loses tiles, or goes,
# without a word: "Jo changed Shop 1", or "Jo deleted Shop 3" when it took the zone's last sign.
func test_a_zone_losing_tiles_to_a_paint_is_heard(t):
	begin()
	make()
	make()
	t.eq(paint(1, Vector2i(10, 10), Vector2i(12, 11)), "", "")
	zone_changes()
	t.eq(paint(2, Vector2i(12, 10), Vector2i(13, 11), true, JO), "", "")
	var changes := zone_changes()
	t.eq(changes.map(func(one): return Main.zone_line(one, SAM)), ["Jo changed Shop 1", "Jo changed Shop 2"], "both zones are heard")
	t.eq([tiles(1), tiles(2), kept()], [rect(Vector2i(10, 10), Vector2i(11, 11)), rect(Vector2i(12, 10), Vector2i(13, 11)), []], "")
	var sign := put("sign", Vector2i(40, 0))
	t.eq(Zones.zone_of(land.state, sign), 3, "a shop of its own")
	var own := Zones.cell_of(land.state, land.state.builds[sign])
	zone_changes()
	t.eq(paint(2, own, own, true, JO), "", "")
	changes = zone_changes()
	t.eq(changes.map(func(one): return Main.zone_line(one, SAM)), ["Jo changed Shop 2", "Jo deleted Shop 3"], "a zone that went with its last sign")
	t.eq([land.state.zones.has(3), Zones.zone_of(land.state, sign)], [false, 2], "")
	# Another PC, given the changes, ends up where the host is.
	var other := land.state.duplicate(true)
	t.eq(paint(1, Vector2i(11, 10), Vector2i(12, 11), true, SAM), "", "")
	for change in land.take_changes():
		Homestead.apply(other, change)
	Zones.changed()
	t.eq(zone_state_of_state(other), zone_state(), "")


func zone_state_of_state(state: Dictionary) -> Array:
	return [state.zones.duplicate(true), state.kept_out.duplicate(), state.next_zone]


func test_rubbing_out_keeps_tiles_out_and_painting_clears_that(t):
	begin()
	make()
	paint(1, Vector2i(10, 10), Vector2i(12, 12))
	zone_changes()
	t.eq(paint(1, Vector2i(11, 11), Vector2i(14, 14), false), "", "")
	var out := rect(Vector2i(11, 11), Vector2i(12, 12))
	t.eq(kept(), out, "only the zone's own tiles are kept out")
	t.eq(tiles(1).size(), 5, "")
	t.ok(out.all(func(cell): return Zones.zone_at(land.state, cell) == 0), "")
	var changes := zone_changes()
	var cells: Array = changes[0].cells.duplicate()
	cells.sort()
	t.eq([changes.size(), changes[0].is_on, changes[0].by_hand, cells], [1, false, true, out], "")
	make()
	t.eq(paint(2, Vector2i(12, 12), Vector2i(12, 12)), "", "")
	t.eq(Zones.zone_at(land.state, Vector2i(12, 12)), 2, "painted in again, into another zone")
	t.eq(kept(), rect(Vector2i(11, 11), Vector2i(11, 12)) + [Vector2i(12, 11)], "and not kept out any more")


func test_painting_past_600_is_refused(t):
	begin()
	make()
	t.eq(paint(1, Vector2i(0, 30), Vector2i(30, 49)), Zones.FULL % "Shop 1", "620 at once")
	t.eq(paint(1, Vector2i(0, 30), Vector2i(29, 49)), "", "600")
	zone_changes()
	var before := zone_state()
	t.eq(paint(1, Vector2i(30, 30), Vector2i(30, 30)), "Shop 1 is full (600 tiles)", "one more")
	t.eq([zone_state(), zone_changes()], [before, []], "nothing changed")
	t.eq(paint(1, Vector2i(0, 30), Vector2i(5, 35)), "", "tiles it has already change nothing")
	big_zone(2, "Big", 700, Vector2i(0, 0))
	t.eq(paint(2, Vector2i(40, 0), Vector2i(40, 0)), Zones.FULL % "Big", "a zone over 600 can't grow")
	t.eq(paint(2, Vector2i(0, 0), Vector2i(9, 0), false), "", "but it can shrink")
	t.eq(land.state.zones[2].cells.size(), 690, "")


func test_a_paint_that_changes_nothing_sends_nothing(t):
	begin()
	make()
	make()
	paint(1, Vector2i(10, 10), Vector2i(11, 11))
	zone_changes()
	var before := zone_state()
	t.eq(paint(1, Vector2i(10, 10), Vector2i(11, 11)), "", "painted again")
	t.eq(paint(1, Vector2i(30, 30), Vector2i(31, 31), false), "", "rubbed out where it has nothing")
	t.eq(paint(2, Vector2i(10, 10), Vector2i(11, 11), false), "", "another zone's tiles aren't rubbed out")
	t.eq([zone_state(), land.take_changes()], [before, []], "")


func test_a_ninth_zone_is_refused(t):
	begin()
	for i in Zones.MOST:
		t.eq(make(), i + 1, "")
	zone_changes()
	t.eq(land.request(JO, "zone", {"do": "make", "id": 0, "name": ""}), Zones.TOO_MANY, "")
	t.eq([land.state.zones.size(), zone_changes()], [8, []], "")
	delete(3)
	t.eq(make(), 9, "room again")
	t.eq(land.state.zones[9].name, "Shop 3", "")


func test_not_for_sale_and_put_in_zone(t):
	begin()
	var shelves := put("shelves", Vector2i(20, 10))
	var wall := put("wall", Vector2i(30, 10))
	make()
	paint(1, Vector2i(18, 8), Vector2i(24, 12))
	zone_changes()
	t.eq(Zones.zone_of(land.state, shelves), 1, "")
	t.eq(land.request(JO, "not_for_sale", {"id": shelves}), "", "")
	var own := [Vector2i(20, 10), Vector2i(21, 10)]
	t.eq(kept(), own, "both its tiles are kept out")
	t.ok(own.all(func(cell): return Zones.zone_at(land.state, cell) == 0), "")
	t.eq(Zones.zone_of(land.state, shelves), 0, "back store")
	var changes := zone_changes()
	t.eq([changes.size(), changes[0].do, changes[0].is_on, changes[0].by_hand, changes[0].by], [1, "zone_cells", false, true, JO], "")
	t.eq(land.request(JO, "not_for_sale", {"id": shelves}), Homestead.NONSENSE, "it isn't in a zone now")
	t.eq(Zones.beside(land.state, land.state.builds[shelves]), 1, "")
	t.eq(land.request(SAM, "put_in_zone", {"id": shelves, "zone": 1}), "", "")
	t.eq([Zones.zone_of(land.state, shelves), kept()], [1, []], "in again, and not kept out")
	t.ok(own.all(func(cell): return Zones.zone_at(land.state, cell) == 1), "both its tiles")
	t.eq(land.request(SAM, "put_in_zone", {"id": shelves, "zone": 1}), Homestead.NONSENSE, "it's in a zone already")
	# A crate outside both, beside a full zone.
	big_zone(2, "Big", 600, Vector2i(40, 30))
	var crate := put("crate", Vector2i(55, 47))
	t.eq(Zones.beside(land.state, land.state.builds[crate]), 2, "")
	zone_changes()
	var before := zone_state()
	t.eq(land.request(SAM, "put_in_zone", {"id": crate, "zone": 2}), Zones.FULL % "Big", "")
	t.eq(land.request(SAM, "put_in_zone", {"id": crate, "zone": 1}), Zones.GONE, "zone 1 isn't the one beside it")
	t.eq(land.request(SAM, "put_in_zone", {"id": crate, "zone": 7}), Zones.GONE, "no such zone")
	t.eq(land.request(SAM, "put_in_zone", {"id": 999, "zone": 2}), Homestead.GONE, "no such crate")
	t.eq(land.request(SAM, "put_in_zone", {"id": wall, "zone": 1}), Homestead.NONSENSE, "a wall isn't storage")
	t.eq(land.request(SAM, "not_for_sale", {"id": wall}), Homestead.NONSENSE, "")
	t.eq(land.request(SAM, "not_for_sale", {"id": 999}), Homestead.GONE, "")
	t.eq([zone_state(), zone_changes()], [before, []], "nothing changed")
	# Zone 1 rubbed out round the shelves and another painted nearer, after the panel offered zone 1.
	land.request(SAM, "not_for_sale", {"id": shelves})
	paint(1, Vector2i(18, 8), Vector2i(24, 12), false)
	paint(1, Vector2i(21, 14), Vector2i(21, 14))
	var near := make()
	paint(near, Vector2i(21, 12), Vector2i(21, 12))
	t.eq(Zones.beside(land.state, land.state.builds[shelves]), near, "")
	t.eq(land.request(SAM, "put_in_zone", {"id": shelves, "zone": 1}), Zones.GONE, "zone 1 isn't beside it any more")
	t.eq(land.request(SAM, "put_in_zone", {"id": shelves, "zone": near}), "", "")


func test_bad_zone_requests_are_refused(t):
	begin()
	make()
	paint(1, Vector2i(10, 10), Vector2i(12, 12))
	var crate := put("crate", Vector2i(11, 11))
	zone_changes()
	var before := zone_state()
	var bad := {
		"rectangle off the plot": ["zone_paint", {"id": 1, "from": Vector2i(-10, -10), "to": Vector2i(-5, -5), "is_on": true}, Homestead.NONSENSE],
		"rectangle off the far side": ["zone_paint", {"id": 1, "from": Vector2i(100, 70), "to": Vector2i(120, 90), "is_on": false}, Homestead.NONSENSE],
		"paint a zone that doesn't exist": ["zone_paint", {"id": 5, "from": Vector2i(0, 0), "to": Vector2i(1, 1), "is_on": true}, Zones.GONE],
		"corners that would overflow": ["zone_paint", {"id": 1, "from": Vector2i(-2147483648, -2147483648), "to": Vector2i(2147483647, 2147483647), "is_on": true}, Zones.FULL % "Shop 1"],
		"is_on a string": ["zone_paint", {"id": 1, "from": Vector2i(0, 0), "to": Vector2i(1, 1), "is_on": "yes"}, Homestead.NONSENSE],
		"from a Vector2": ["zone_paint", {"id": 1, "from": Vector2(0, 0), "to": Vector2i(1, 1), "is_on": true}, Homestead.NONSENSE],
		"no id": ["zone_paint", {"from": Vector2i(0, 0), "to": Vector2i(1, 1), "is_on": true}, Homestead.NONSENSE],
		"rename one that doesn't exist": ["zone", {"do": "rename", "id": 5, "name": "Cafe"}, Zones.GONE],
		"a name of nothing": ["zone", {"do": "rename", "id": 1, "name": " ​ "}, Homestead.NONSENSE],
		"a name that isn't words": ["zone", {"do": "rename", "id": 1, "name": 12}, Homestead.NONSENSE],
		"delete one that doesn't exist": ["zone", {"do": "delete", "id": 5, "name": ""}, Zones.GONE],
		"an id that isn't a number": ["zone", {"do": "delete", "id": "1", "name": ""}, Homestead.NONSENSE],
		"no do": ["zone", {"id": 1, "name": ""}, Homestead.NONSENSE],
		"a do that isn't one": ["zone", {"do": "explode", "id": 1, "name": ""}, Homestead.NONSENSE],
		"not for sale, no id": ["not_for_sale", {"id": "x"}, Homestead.NONSENSE],
		"put in, a zone that isn't a number": ["put_in_zone", {"id": crate, "zone": "1"}, Homestead.NONSENSE],
		"put in, a zone that doesn't exist": ["put_in_zone", {"id": crate, "zone": 5}, Zones.GONE],
	}
	for what in bad:
		t.eq(land.request(SAM, bad[what][0], bad[what][1]), bad[what][2], what)
	t.eq([zone_state(), zone_changes()], [before, []], "nothing reached the state")
	t.eq(delete(1), "", "")
	t.eq(delete(1), Zones.GONE, "deleting twice")
	make()
	t.eq(rename(2, "A name far too long for it"), "", "")
	t.eq(land.state.zones[2].name, "A name far t", "cut to 12")
	# A plot-sized rectangle is clipped: too much to paint, but it rubs out.
	paint(2, Vector2i(10, 10), Vector2i(12, 12))
	t.eq(paint(2, Vector2i(-50, -50), Vector2i(500, 500)), Zones.FULL % "A name far t", "")
	t.eq(paint(2, Vector2i(-50, -50), Vector2i(500, 500), false), "", "")
	t.eq([tiles(2), kept()], [[], rect(Vector2i(10, 10), Vector2i(12, 12))], "")


func test_two_friends_paint_the_same_zone_at_once(t):
	begin()
	make()
	zone_changes()
	t.eq(paint(1, Vector2i(10, 10), Vector2i(12, 12), true, SAM), "", "")
	t.eq(paint(1, Vector2i(12, 12), Vector2i(14, 14), true, JO), "", "")
	t.eq(paint(1, Vector2i(14, 10), Vector2i(14, 14), false, SAM), "", "")
	var changes := zone_changes()
	t.eq(changes.map(func(one): return [one.by, one.is_on, one.cells.size()]), [[SAM, true, 9], [JO, true, 8], [SAM, false, 3]], "in the order asked")
	t.eq(tiles(1).size(), 14, "")
	t.ok(not land.state.zones[1].cells.has(Vector2i(14, 12)), "rubbed out last")


func test_the_lookup_follows_applied_changes(t):
	begin()
	var client: Dictionary = land.state.duplicate(true)
	var crate := put("crate", Vector2i(20, 20))
	make()
	make()
	paint(1, Vector2i(10, 10), Vector2i(11, 11))
	paint(2, Vector2i(11, 11), Vector2i(12, 12))
	paint(2, Vector2i(12, 12), Vector2i(12, 12), false)
	rename(2, "Cafe")
	paint(1, Vector2i(18, 18), Vector2i(19, 19))
	land.request(SAM, "put_in_zone", {"id": crate, "zone": 1})
	land.request(SAM, "not_for_sale", {"id": crate})
	delete(1)
	var changes := land.take_changes()
	# Only the client's lookup is used from here, so it's the changes that tell it to look again.
	var at := func(x, y): return Zones.zone_at(client, Vector2i(x, y))
	var seen := []
	for change in changes:
		Homestead.apply(client, change)
		seen.append([at.call(10, 10), at.call(11, 11), at.call(12, 12), at.call(20, 20)])
	t.eq(seen, [
		[0, 0, 0, 0], # the crate
		[0, 0, 0, 0], # made 1
		[0, 0, 0, 0], # made 2
		[1, 1, 0, 0], # painted 1
		[1, 0, 0, 0], # 1 lost a tile to 2
		[1, 2, 2, 0], # painted 2 over it
		[1, 2, 0, 0], # rubbed out
		[1, 2, 0, 0], # renamed
		[1, 2, 0, 0], # painted 1 near the crate
		[1, 2, 0, 1], # put in
		[1, 2, 0, 0], # not for sale
		[0, 2, 0, 0], # deleted
	], "")
	t.eq(client.kept_out.keys().has(Vector2i(20, 20)), true, "")


func test_zone_changes_say_who_did_it(t):
	begin()
	var crate := put("crate", Vector2i(20, 20))
	land.take_changes()
	var asks := [
		[SAM, "zone", {"do": "make", "id": 0, "name": ""}, "Shop 1"],
		[JO, "zone", {"do": "rename", "id": 1, "name": "Cafe"}, "Cafe"],
		[SAM, "zone_paint", {"id": 1, "from": Vector2i(18, 18), "to": Vector2i(19, 19), "is_on": true}, "Cafe"],
		[JO, "zone_paint", {"id": 1, "from": Vector2i(18, 18), "to": Vector2i(18, 18), "is_on": false}, "Cafe"],
		[SAM, "put_in_zone", {"id": crate, "zone": 1}, "Cafe"],
		[JO, "not_for_sale", {"id": crate}, "Cafe"],
		[SAM, "zone", {"do": "delete", "id": 1, "name": ""}, "Cafe"],
	]
	for ask in asks:
		t.eq(land.request(ask[0], ask[1], ask[2]), "", ask[1])
		var changes := land.take_changes()
		t.eq(changes.size(), 1, ask[1])
		t.eq([changes[0].do in ZONE_KINDS, changes[0].by, changes[0].says, changes[0].name], [true, ask[0], true, ask[3]], str(ask[2]))


func test_zones_reach_a_joiner_and_a_save(t):
	begin()
	var client: Dictionary = bytes_to_var(var_to_bytes(land.state))
	var crate := put("crate", Vector2i(15, 15))
	make()
	make()
	paint(1, Vector2i(10, 10), Vector2i(19, 20))
	paint(2, Vector2i(30, 10), Vector2i(31, 11))
	rename(2, "Cafe")
	land.request(SAM, "not_for_sale", {"id": crate})
	delete(1)
	make()
	paint(3, Vector2i(10, 10), Vector2i(11, 11))
	for change in bytes_to_var(var_to_bytes(land.take_changes())):
		Homestead.apply(client, change)
	t.eq([client.zones, client.kept_out, client.next_zone], [land.state.zones, land.state.kept_out, land.state.next_zone], "the joiner's zones")
	t.eq(Zones.lookup(client), Zones.lookup(land.state), "and lookup")
	t.eq(Session.SAVE_FORMAT, 4, "")
	t.ok(4 in Session.OPENS, "")
	var save: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	var found := {"format": Session.SAVE_FORMAT, "saved_at": 0.0, "state": save.state, "today": save.today, "places": {SAM: {}, JO: {}}, "tokens": {SAM: "a", JO: "b"}}
	t.ok(Session._is_usable(found), "the save opens")
	var again := Homestead.new(save.state, save.today)
	t.eq([again.state.zones, again.state.kept_out, again.state.next_zone], [land.state.zones, land.state.kept_out, 4], "the same zones")
	t.eq(Zones.zone_at(again.state, Vector2i(10, 10)), 3, "")
	for field in ["zones", "kept_out"]:
		var broken: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
		broken.state[field] = []
		t.ok(not Session._is_usable({"format": 4, "saved_at": 0.0, "state": broken.state, "today": broken.today, "places": {SAM: {}, JO: {}}, "tokens": {SAM: "a", JO: "b"}}), "%s that isn't a dictionary" % field)
	var old: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	for field in ["zones", "kept_out", "next_zone"]:
		old.state.erase(field)
	t.ok(Session._is_usable({"format": 3, "saved_at": 0.0, "state": old.state, "today": old.today, "places": {SAM: {}, JO: {}}, "tokens": {SAM: "a", JO: "b"}}), "an older save with none opens")
	t.eq(zone_state_of(Homestead.new(old.state, old.today)), [{}, {}, 1], "and starts with none")
	# A broken zone is mended, not refused.
	var mended: Dictionary = bytes_to_var(var_to_bytes(land.saved()))
	mended.state.zones[2].cells[Vector2i(-1, -1)] = true
	mended.state.zones["x"] = 3
	t.ok(Session._is_usable({"format": 4, "saved_at": 0.0, "state": mended.state, "today": mended.today, "places": {SAM: {}, JO: {}}, "tokens": {SAM: "a", JO: "b"}}), "")
	t.eq(Homestead.new(mended.state, mended.today).state.zones, land.state.zones, "")


func zone_state_of(home: Homestead) -> Array:
	return [home.state.zones, home.state.kept_out, home.state.next_zone]


func test_the_lines_to_everyone(t):
	var made := {"do": "zone", "by": JO, "id": 1, "zone": {"name": "Shop 1"}, "says": true, "name": "Shop 1"}
	t.eq(Main.zone_line(made, SAM), "Jo made Shop 1", "")
	t.eq(Main.zone_line(made, JO), "", "not to whoever did it")
	t.eq(Main.zone_line(made.merged({"says": false}, true), SAM), "", "nor for growing")
	t.eq(Main.zone_line({"do": "zone", "by": JO, "id": 1, "zone": null, "says": true, "name": "Cafe"}, SAM), "Jo deleted Cafe", "")
	t.eq(Main.zone_line({"do": "zone_name", "by": JO, "id": 1, "name": "Cafe", "says": true}, SAM), "Jo changed Cafe", "")
	t.eq(Main.zone_line({"do": "zone_cells", "by": JO, "id": 1, "cells": [], "is_on": true, "by_hand": true, "says": true, "name": "Cafe"}, SAM), "Jo changed Cafe", "")
	t.eq(Main.zone_line({"do": "zone_cells", "by": "", "id": 1, "cells": [], "is_on": true, "by_hand": false}, SAM), "", "")
