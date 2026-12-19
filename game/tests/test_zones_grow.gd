extends "res://tests/helper.gd"

# Zones growing by themselves: round a till (a counter, bell or honesty box) when it's finished or moved, taking in
# storage and kitchens built beside them, and going again when their last shop goes. Builds go straight in as changes, as
# the host's own do.

const ZONE_KINDS := ["zone", "zone_name", "zone_cells"]
# Eight boxes, each further than 10 from the others' rooms, so each has a zone of its own, and a ninth that waits.
const APART: Array[Vector2i] = [
	Vector2i(6, 0), Vector2i(26, 0), Vector2i(46, 0), Vector2i(66, 0),
	Vector2i(6, 20), Vector2i(26, 20), Vector2i(46, 20), Vector2i(66, 20),
]
const NINTH := Vector2i(46, 40)


func begin() -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.take_changes()


# Finished, unless it's only planned. Gives its id.
func put(what: String, cell: Vector2i, is_planned := false, more := {}) -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": Things.BUILDS[what].hits if is_planned else 0}
	if Things.BUILDS[what].has("slots"):
		build.slots = Bag.empty(Things.BUILDS[what].slots)
	if what == Tills.BOX:
		build.merge({"till": Tills.fresh(what), "coins": 0, "notes": []})
	land.change({"do": "build", "id": id, "build": build.merged(more, true)})
	return id


# Something that sits anywhere or rides: a bell on a ledge, or a prep table off the grid.
func put_whole(build: Dictionary, is_planned := false) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": build.merged({"left": Things.BUILDS[build.what].hits if is_planned else 0}, true)})
	return id


func finish(id: int) -> void:
	land.set_build(id, {"left": 0})


func move(id: int, cell: Vector2i) -> void:
	land.change({"do": "build", "id": id, "build": land.state.builds[id].merged({"cell": cell}, true)})


func take_down(id: int) -> void:
	land.change({"do": "build", "id": id, "build": null})


func zone_of(id: int) -> int:
	return Zones.zone_of(land.state, id)


func zone_ids() -> Array:
	var out: Array = land.state.zones.keys()
	out.sort()
	return out


func paint(id: int, from: Vector2i, to: Vector2i, is_on := true, name := SAM) -> String:
	return land.request(name, "zone_paint", {"id": id, "from": from, "to": to, "is_on": is_on})


# Fills zone id up to this many tiles, far from everything here.
func fill(id: int, many: int) -> void:
	var cells: Dictionary = land.state.zones[id].cells
	var i := 0
	while cells.size() < many:
		cells[Vector2i(i % Plot.SIZE.x, 55 + i / Plot.SIZE.x)] = true
		i += 1
	Zones.changed()


# A box at each of APART, one zone each. Gives their ids.
func eight_boxes() -> Array:
	var out := []
	for cell in APART:
		out.append(put(Tills.BOX, cell))
	return out


func test_a_finished_box_makes_a_zone_but_a_planned_one_doesnt(t):
	begin()
	var box := put(Tills.BOX, Vector2i(41, 0), true)
	t.eq(land.state.zones, {}, "a planned box")
	finish(box)
	t.eq(zone_ids(), [1], "")
	t.eq(zone_of(box), 1, "")
	var zone: Dictionary = land.state.zones[1]
	t.eq([zone.name, zone.is_auto, zone.is_painted], ["Shop 1", true, false], "a zone that made itself")
	t.ok(Plot.cells(Rect2i(38, 0, 7, 4)).all(func(cell): return zone.cells.has(cell)), "with room round it")
	var counter := put("counter", Vector2i(20, 30), true)
	t.eq(zone_ids(), [1], "a planned counter")
	finish(counter)
	t.eq([zone_ids(), zone_of(counter)], [[1, 2], 2], "a finished counter")
	var bell := put_whole(Tops.riding("bell", {"ledge": Edges.between(Vector2i(70, 30), Vector2i(70, 31))}, 0), true)
	t.eq(zone_ids(), [1, 2], "a planned bell")
	finish(bell)
	t.eq([zone_ids(), zone_of(bell)], [[1, 2, 3], 3], "a finished bell on a ledge")
	var on_counter := put_whole(Tops.riding("bell", {"on": counter, "at": Vector2(20.5, 30.5)}, 0))
	t.eq([zone_ids(), zone_of(on_counter)], [[1, 2, 3], 2], "a bell on a counter goes with it")


func test_a_box_built_on_a_kept_out_tile_clears_it(t):
	begin()
	land.state.kept_out = {Vector2i(40, 0): true, Vector2i(41, 0): true, Vector2i(42, 0): true}
	var box := put(Tills.BOX, Vector2i(41, 0))
	t.eq(zone_of(box), 1, "its own tile")
	t.ok(not land.state.kept_out.has(Vector2i(41, 0)), "is no longer kept out")
	t.ok(land.state.kept_out.has(Vector2i(40, 0)) and land.state.kept_out.has(Vector2i(42, 0)), "the tiles beside it still are")
	t.ok(not land.state.zones[1].cells.has(Vector2i(40, 0)), "and aren't grown over")


func test_a_counter_12_from_a_box_grows_its_zone_and_takes_its_kitchen(t):
	begin()
	var box := put(Tills.BOX, Vector2i(41, 0))
	var fridge := put("fridge", Vector2i(41, 24))
	var middle := Vector2(41.5, 12.5)
	var near := put_whole(Plot.anywhere("prep_table", middle + Vector2(13.9, 0.0), 0))
	var far := put_whole(Plot.anywhere("prep_table", middle - Vector2(14.0, 0.0), 0))
	t.eq([zone_of(fridge), zone_of(near), zone_of(far)], [0, 0, 0], "no counter yet, and a box never takes a kitchen")
	var counter := put("counter", Vector2i(41, 12))
	t.eq(zone_ids(), [1], "no second zone")
	t.eq(zone_of(counter), zone_of(box), "the box's zone grows")
	t.eq([zone_of(fridge), zone_of(near), zone_of(far)], [1, 1, 0], "a fridge 12 away and a prep table 13.9, not 14")


func test_a_crate_built_beside_a_shop_joins_it(t):
	begin()
	put(Tills.BOX, Vector2i(41, 0))
	var crate := put("crate", Vector2i(48, 6), true)
	var too_far := put("crate", Vector2i(52, 6))
	t.eq(zone_of(crate), 0, "a planned crate")
	finish(crate)
	t.eq(zone_of(crate), 1, "a finished crate 9 from the box")
	t.eq(zone_of(too_far), 0, "not one 12 away")
	t.eq(land.state.zones[1].is_painted, false, "joining doesn't keep a zone")


func test_a_fridge_or_prep_table_built_later_within_14_of_a_counter_joins_its_zone(t):
	begin()
	var counter := put("counter", Vector2i(20, 30))
	t.eq(zone_of(counter), 1, "")
	var fridge := put("fridge", Vector2i(20, 40), true)
	t.eq(zone_of(fridge), 0, "a planned fridge")
	finish(fridge)
	t.eq(zone_of(fridge), 1, "a fridge 10 away")
	var prep := put("prep_table", Vector2i(32, 30))
	t.eq(zone_of(prep), 1, "a prep table 12.5 away")
	var far := put("prep_table", Vector2i(35, 30))
	t.eq(zone_of(far), 0, "not one 15.5 away")
	var crate := put("crate", Vector2i(32, 32))
	t.eq(zone_of(crate), 0, "a crate needs to be within 10")


func test_a_build_near_two_zones_joins_the_nearer(t):
	begin()
	put(Tills.BOX, Vector2i(31, 0))
	put(Tills.BOX, Vector2i(50, 0))
	t.eq(zone_ids(), [1, 2], "two shops")
	t.eq(zone_of(put("crate", Vector2i(40, 0))), 1, "8.5 from the first and 9.5 from the second")
	t.eq(zone_of(put("crate", Vector2i(41, 0))), 2, "9.5 from the first and 8.5 from the second")


func test_an_emptied_auto_zone_removes_itself_but_a_painted_or_named_one_stays(t):
	begin()
	var one := put(Tills.BOX, Vector2i(21, 0))
	var also := put(Tills.BOX, Vector2i(24, 0))
	var crate := put("crate", Vector2i(21, 3))
	var painted := put(Tills.BOX, Vector2i(41, 0))
	var named := put(Tills.BOX, Vector2i(61, 0))
	t.eq(zone_ids(), [1, 2, 3], "")
	t.eq([zone_of(also), zone_of(crate)], [1, 1], "the second box grows the first's zone")
	t.eq(paint(2, Vector2i(40, 20), Vector2i(40, 20)), "", "")
	t.eq(land.request(SAM, "zone", {"do": "rename", "id": 3, "name": "Cafe"}), "", "")
	take_down(one)
	t.eq(zone_ids(), [1, 2, 3], "a zone with a box left")
	take_down(also)
	t.eq(zone_ids(), [2, 3], "its last box gone")
	t.eq(zone_of(crate), 0, "its crate's back store")
	take_down(painted)
	take_down(named)
	t.eq(zone_ids(), [2, 3], "a painted zone and a named one stay")


func test_painting_over_a_zones_last_box_removes_it(t):
	begin()
	var box := put(Tills.BOX, Vector2i(21, 0))
	t.eq(land.request(SAM, "zone", {"do": "make", "id": 0, "name": ""}), "", "")
	land.take_changes()
	t.eq(paint(2, Vector2i(18, 2), Vector2i(18, 2)), "", "")
	t.eq(zone_ids(), [1, 2], "a tile that isn't the box's")
	land.take_changes()
	t.eq(paint(2, Vector2i(21, 0), Vector2i(21, 0)), "", "")
	t.eq(zone_ids(), [2], "its last box's painted into another zone")
	t.eq(zone_of(box), 2, "")
	var changes := land.take_changes().filter(func(one): return one.do in ZONE_KINDS)
	t.eq(changes.map(func(one): return [one.do, one.id]), [["zone_cells", 2], ["zone", 1]], "the paint, then the delete")
	t.eq([changes[1].zone, changes[1].by, changes[1].get("says"), changes[1].get("name")], [null, SAM, true, "Shop 1"], "everyone hears it went")


func test_moving_a_box_about_doesnt_use_up_zones(t):
	begin()
	var box := put(Tills.BOX, Vector2i(41, 0))
	var crate := put("crate", Vector2i(43, 2))
	t.eq(zone_of(crate), 1, "")
	t.eq(land.request(SAM, "not_for_sale", {"id": crate}), "", "")
	t.eq(zone_of(crate), 0, "not for sale")
	for i in 5:
		move(box, Vector2i(61, 0))
		t.eq(land.state.zones.size(), 1, "moved away")
		move(box, Vector2i(41, 0))
		t.eq(land.state.zones.size(), 1, "moved back")
	take_down(box)
	t.eq(land.state.zones, {}, "taken down")
	var again := put(Tills.BOX, Vector2i(41, 0))
	t.eq(land.state.zones.size(), 1, "one zone at the end")
	t.ok(zone_of(again) != 0, "")
	t.eq(zone_of(crate), 0, "the crate's still not for sale")
	t.ok(land.state.kept_out.has(Vector2i(43, 2)), "and kept out")


# A named, painted or "Put in" shop's box nudged a few tiles, out of its tinted tiles, goes back to its own shop rather
# than making a new one, so the shop goes on selling. Moved far away, it's a new shop, as before.
func test_a_kept_shops_box_nudged_out_of_it_stays_its_shop(t):
	for how in ["named", "painted", "put in"]:
		begin()
		var box := put(Tills.BOX, Vector2i(21, 1), false, {"till": Tills.only(["wood"])})
		var crate := put("crate", Vector2i(18, 4), false, {"slots": [{"item": "wood", "count": 20}, null, null, null]})
		t.eq(zone_of(crate), 1, how)
		if how == "named":
			t.eq(land.request(SAM, "zone", {"do": "rename", "id": 1, "name": "Cafe"}), "", how)
		elif how == "painted":
			t.eq(paint(1, Vector2i(10, 10), Vector2i(10, 10)), "", how)
		else:
			var other := put("crate", Vector2i(26, 8))
			t.eq(land.request(SAM, "not_for_sale", {"id": other}), "", how)
			t.eq(land.request(SAM, "put_in_zone", {"id": other, "zone": 1}), "", how)
		t.ok(not land.state.zones[1].cells.has(Vector2i(26, 1)), "%s: where it's going is out of the shop" % how)
		move(box, Vector2i(26, 1))
		t.eq(zone_ids(), [1], "%s: no new zone" % how)
		t.eq(zone_of(box), 1, "%s: the box's still in its shop" % how)
		t.eq(Homestead.on_offer(land.state), {"wood": [crate]}, "%s: and the crate still sells" % how)
	begin()
	var cafe := put(Tills.BOX, Vector2i(21, 1))
	t.eq(land.request(SAM, "zone", {"do": "rename", "id": 1, "name": "Cafe"}), "", "")
	var far := put(Tills.BOX, Vector2i(71, 1))
	t.eq(zone_ids(), [1, 2], "")
	move(far, Vector2i(30, 30))
	t.eq([zone_ids(), zone_of(far)], [[1, 3], 3], "a box moved far from its shop makes a new one")
	move(cafe, Vector2i(45, 20))
	t.eq([zone_ids(), zone_of(cafe)], [[1, 3, 4], 4], "and a kept one's box too")


func test_rubbing_out_a_boxes_tile_leaves_the_zone_and_its_storage(t):
	begin()
	var box := put(Tills.BOX, Vector2i(41, 0))
	var crate := put("crate", Vector2i(43, 2))
	t.eq(paint(1, Vector2i(41, 0), Vector2i(41, 0), false), "", "")
	t.eq(zone_ids(), [1], "the zone stays")
	t.eq([zone_of(box), zone_of(crate)], [0, 1], "with its crate")
	t.eq(Zones.shops_in(land.state, 1), [], "and no box")
	put(Tills.BOX, Vector2i(21, 0))
	take_down(land.state.next_id - 1)
	t.eq(zone_ids(), [1], "taking another shop down leaves it too")


func test_joining_and_growing_are_refused_at_600(t):
	begin()
	put(Tills.BOX, Vector2i(41, 0))
	fill(1, 599)
	var counter := put("counter", Vector2i(41, 8))
	t.eq([zone_of(counter), land.state.zones[1].cells.size()], [1, 600], "only its own tile fits")
	var crate := put("crate", Vector2i(48, 6))
	t.eq(zone_of(crate), 0, "a crate doesn't join a full zone")
	var other := put("counter", Vector2i(36, 8))
	t.eq(zone_of(other), 2, "a counter beside a full zone makes its own")
	t.eq(land.state.zones[1].cells.size(), 600, "")


func test_deleting_a_zone_lets_a_waiting_box_make_one_but_not_its_own(t):
	begin()
	var boxes := eight_boxes()
	var crates := [put("crate", Vector2i(8, 2)), put("crate", Vector2i(3, 2))]
	t.eq(zone_ids(), [1, 2, 3, 4, 5, 6, 7, 8], "")
	t.eq(crates.map(zone_of), [1, 1], "")
	var waiting := put(Tills.BOX, NINTH)
	t.eq([land.state.zones.size(), zone_of(waiting)], [8, 0], "a ninth box waits")
	t.eq(land.request(SAM, "zone", {"do": "delete", "id": 1, "name": ""}), "", "")
	t.ok(zone_of(waiting) != 0, "the waiting box gets a zone")
	t.eq(zone_of(boxes[0]), 0, "the deleted zone's box doesn't")
	t.eq(crates.map(zone_of), [0, 0], "its crates are back store")
	t.eq(land.state.zones.size(), 8, "")
	take_down(boxes[1])
	t.eq(zone_of(boxes[0]), 0, "still no zone after another shop's taken down")
	t.eq(land.state.zones.size(), 7, "")


# A shop finished or moved onto a kept-out tile stops its own tile being kept out, even with eight zones already and none
# for it, so it gets one once there's room.
func test_a_shop_on_a_kept_out_tile_at_eight_zones_has_it_back(t):
	begin()
	eight_boxes()
	var own := Zones.cell_of(land.state, {"what": Tills.BOX, "cell": NINTH, "turn": 0})
	var there := Zones.cell_of(land.state, {"what": Tills.BOX, "cell": NINTH + Vector2i(0, 10), "turn": 0})
	land.state.kept_out[own] = true
	land.state.kept_out[there] = true
	land.take_changes()
	var client: Dictionary = land.state.duplicate(true)
	var waiting := put(Tills.BOX, NINTH)
	t.eq([land.state.zones.size(), zone_of(waiting)], [8, 0], "no zone for it")
	t.ok(not land.state.kept_out.has(own), "its own tile isn't kept out")
	t.eq(Zones.not_in_a_shop(land.state, land.state.builds[waiting]), Zones.MAKE_ROOM, "so it says there are 8 shops")
	var later := put(Tills.BOX, NINTH + Vector2i(20, 0))
	move(later, NINTH + Vector2i(0, 10))
	t.eq(zone_of(later), 0, "")
	t.ok(not land.state.kept_out.has(there), "a box moved onto a kept-out tile has it back too")
	for change in land.take_changes():
		Homestead.apply(client, change)
	t.eq(client.kept_out, land.state.kept_out, "on every PC")
	Zones.changed()
	t.eq(land.request(SAM, "zone", {"do": "delete", "id": 3, "name": ""}), "", "")
	t.ok(zone_of(waiting) != 0, "it gets a zone once there's room")


func test_taking_a_shop_down_lets_a_waiting_box_make_one(t):
	begin()
	var boxes := eight_boxes()
	var waiting := put(Tills.BOX, NINTH)
	var later := put(Tills.BOX, NINTH + Vector2i(20, 0))
	t.eq([zone_of(waiting), zone_of(later)], [0, 0], "")
	take_down(boxes[2])
	t.ok(zone_of(waiting) != 0, "the lowest id waiting gets a zone")
	t.eq([zone_of(later), land.state.zones.size()], [0, 8], "while there's room")
	move(boxes[3], NINTH + Vector2i(20, 20))
	t.ok(zone_of(boxes[3]) != 0, "a shop moved away keeps a zone")
	t.eq(zone_of(later), 0, "and doesn't hand its slot to one waiting")
	t.eq(land.state.zones.size(), 8, "")


func test_painting_over_a_zones_last_box_lets_a_waiting_box_make_one(t):
	begin()
	var boxes := eight_boxes()
	var waiting := put(Tills.BOX, NINTH)
	t.eq([land.state.zones.size(), zone_of(waiting)], [8, 0], "a ninth box waits")
	t.eq(paint(2, Vector2i(6, 0), Vector2i(6, 0)), "", "the first box's tile painted into the second's zone")
	t.eq([zone_of(boxes[0]), land.state.zones.has(1)], [2, false], "the first zone went")
	t.ok(zone_of(waiting) != 0, "the waiting box gets a zone")
	t.eq(land.state.zones.size(), 8, "")


func test_growth_says_who_finished_it(t):
	begin()
	give(SAM, Things.BUILDS.honesty_box.cost)
	t.eq(land.request(SAM, "place", {"what": Tills.BOX, "cell": Vector2i(20, 3), "turn": 0}), "", "Sam places it")
	var box: int = land.state.next_id - 1
	for i in Things.BUILDS.honesty_box.hits:
		land._time += 1.0
		t.eq(land.request(JO, "hammer", {"id": box}), "", "Jo hammers it")
	t.eq(zone_of(box), 1, "")
	t.eq(land.state.zones[1].by, JO, "")
	var changes := land.take_changes().filter(func(one): return one.do in ZONE_KINDS)
	t.ok(not changes.is_empty() and changes.all(func(one): return one.by == JO and not one.has("says")), "every change is Jo's, and says nothing")
	t.eq(land.asker, "", "only while asking")
	put(Tills.BOX, Vector2i(61, 0), false, {"by": SAM})
	t.eq(land.state.zones[2].by, SAM, "with nobody asking, whoever's build it is")


func test_zone_changes_come_after_the_build_that_caused_them(t):
	begin()
	put(Tills.BOX, Vector2i(41, 0))
	var crate := put("crate", Vector2i(48, 6), true)
	land.take_changes()
	finish(crate)
	var changes := land.take_changes()
	t.eq(changes.map(func(one): return one.do), ["build", "zone_cells"], "the crate, then its joining")
	t.eq([changes[1].by_hand, changes[1].is_on, changes[1].has("says")], [false, true, false], "")
	var box := put(Tills.BOX, Vector2i(21, 0), true)
	land.take_changes()
	finish(box)
	changes = land.take_changes()
	t.eq(changes.map(func(one): return one.do), ["build", "zone", "zone_cells"], "the box, then its new zone, then its tiles")
	t.eq(changes[1].zone.is_auto, true, "")
