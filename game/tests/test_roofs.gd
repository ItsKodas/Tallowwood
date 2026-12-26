extends "res://tests/helper.gd"

# Windows, which buildings are closed in, and the roofs over them.

const INSIDE := Vector2i(23, 5)


func begin(planks := 0) -> void:
	start([SAM, JO])
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	for name in [SAM, JO]:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
		land.stand(name, Vector2(22.5, 4.5))
	if planks > 0:
		give(SAM, {"planks": planks})


func lay(tiles: Rect2i) -> void:
	for cell in Plot.cells(tiles):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}


func wall(at: Vector2i, what := "timber_wall") -> void:
	land.state.walls[at] = {"what": what, "drew": SAM, "built": SAM}


# A room with its floor and walls.
func room(tiles: Rect2i) -> void:
	lay(tiles)
	for cell in Plot.cells(tiles):
		for side in Plot.SIDES:
			if not tiles.has_point(cell + side):
				wall(Edges.between(cell, cell + side))


func put_on(what := "gable", of := "planks", turn := 0, at := INSIDE) -> String:
	return land.request(SAM, "roof", {"at": at, "what": what, "of": of, "turn": turn})


func test_what_counts_as_closed_in(t):
	begin()
	room(Rect2i(22, 4, 3, 2))
	t.eq(Roofs.building(land.state, INSIDE).size(), 6, "")
	var gap := Edges.between(Vector2i(24, 4), Vector2i(25, 4))
	land.state.walls.erase(gap)
	t.eq(Roofs.building(land.state, INSIDE), {}, "a gap lets the weather in")
	for what in ["door", "timber_window", "stone_wall"]:
		wall(gap, what)
		t.eq(Roofs.building(land.state, INSIDE).size(), 6, what)
	lay(Rect2i(25, 4, 2, 2))
	t.eq([Roofs.building(land.state, INSIDE).size(), Roofs.building(land.state, Vector2i(25, 4))], [6, {}], "a verandah isn't part of it")
	room(Rect2i(25, 4, 2, 2))
	t.eq(Roofs.building(land.state, INSIDE).size(), 10, "but another room is")
	t.eq(Roofs.building(land.state, Vector2i(10, 10)), {}, "")


func test_putting_one_on(t):
	begin(10)
	lay(Rect2i(22, 4, 3, 2))
	t.eq(put_on(), Roofs.NOT_CLOSED, "")
	room(Rect2i(22, 4, 3, 2))
	for bad in [["dome", "planks", 0], ["gable", "wood", 0], ["gable", "planks", 2], ["hip", "planks", -1]]:
		t.eq(put_on(bad[0], bad[1], bad[2]), Homestead.NONSENSE, "")
	t.eq([put_on(), bar_count(SAM, "planks"), land.state.roofs.size()], ["", 4, 6], "one for each tile")
	t.eq([put_on("skillion", "planks", 3), bar_count(SAM, "planks"), land.state.roofs[INSIDE].what], ["", 4, "skillion"], "another shape costs nothing")
	t.eq(put_on("hip", "bricks"), "Needs 6 more bricks.", "")
	give(SAM, {"bricks": 6})
	t.eq([put_on("hip", "bricks"), bar_count(SAM, "planks"), bar_count(SAM, "bricks")], ["", 10, 0], "the old ones come back")
	t.ok(Carpentry.is_sound(land.state), "it's fine in a save")
	room(Rect2i(25, 4, 1, 2))
	t.eq([Roofs.cost(land.state, Roofs.building(land.state, INSIDE), "bricks").needs], [{"bricks": 2}], "only the new room has to be paid for")
	land.stand(SAM, Vector2(40, 25))
	t.eq([put_on(), land.request(SAM, "unroof", {"at": INSIDE})], [Homestead.TOO_FAR, Homestead.TOO_FAR], "")


func test_taking_it_off(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	put_on()
	t.eq(land.request(SAM, "take_piece", {"at": Edges.of_cell(INSIDE)}), Roofs.ROOF_FIRST, "")
	land.request(SAM, "take_piece", {"at": Edges.between(Vector2i(24, 4), Vector2i(25, 4))})
	t.eq(land.state.roofs.size(), 6, "it stays up without a wall")
	t.eq([land.request(JO, "unroof", {"at": INSIDE}), land.state.roofs, bar_count(JO, "planks")], ["", {}, 6], "")
	t.eq(land.request(JO, "unroof", {"at": INSIDE}), Homestead.GONE, "")


func test_bad_ones_in_a_save(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	put_on()
	for bad in [{"what": "dome"}, {"of": 3}, {"turn": 9}, {"by": null}]:
		var state: Dictionary = land.state.duplicate(true)
		state.roofs[INSIDE].merge(bad, true)
		t.ok(not Carpentry.is_sound(state), str(bad))
	var floating: Dictionary = land.state.duplicate(true)
	floating.roofs[Vector2i(40, 20)] = floating.roofs[INSIDE]
	t.ok(not Carpentry.is_sound(floating), "nothing under it")


func test_every_shape_of_floor(t):
	var of := func(rows: Array) -> Dictionary:
		var out := {}
		for y in rows.size():
			for x in rows[y].length():
				if rows[y][x] == "#":
					out[Vector2i(x, y)] = true
		return out
	t.eq(Roofs.rects(of.call(["#"])), [Rect2i(0, 0, 1, 1)], "")
	t.eq(Roofs.rects(of.call(["####", "####"])), [Rect2i(0, 0, 4, 2)], "")
	t.eq(Roofs.rects(of.call(["#..", "#..", "###"])).size(), 2, "one for each arm of an L")
	t.eq(Roofs.rects(of.call([".#.", "###", ".#."])).size(), 2, "")
	for rows in [["#"], ["######"], ["##..", "##..", "####"], ["###", "#.#", "###"], ["##.", ".##"]]:
		var cells: Dictionary = of.call(rows)
		var covered := {}
		for rect in Roofs.rects(cells):
			for cell in Plot.cells(rect):
				covered[cell] = true
		t.eq(covered.size(), cells.size(), "all of %s and nothing else" % [rows])


# An L has two gable ends, one on each wing, and none round the outside of its corner.
func test_ridges_turn_the_corner(t):
	var cells := {}
	for rect in [Rect2i(0, 0, 9, 4), Rect2i(0, 0, 3, 8)]:
		for cell in Plot.cells(rect):
			cells[cell] = true
	var shape := RoofLook._shape(cells, {"what": "gable", "of": "planks", "turn": 0})
	var high := func(at: Vector2, off: Vector2) -> float: return shape.call(at, at + off)
	for i in range(1, 8):
		t.near(high.call(Vector2(0.0, i), Vector2(0.1, 0.1)), 0.0, "down the far side")
		t.near(high.call(Vector2(i, 0.0), Vector2(0.1, 0.1)), 0.0, "along the back")
	t.ok(high.call(Vector2(9.0, 2.0), Vector2(-0.1, 0.1)) > 0.5, "a gable on the end of one wing")
	t.ok(high.call(Vector2(1.5, 8.0), Vector2(0.1, -0.1)) > 0.5, "and the other")
	# A cross still has all four.
	cells.clear()
	for rect in [Rect2i(0, 3, 9, 3), Rect2i(3, 0, 3, 9)]:
		for cell in Plot.cells(rect):
			cells[cell] = true
	shape = RoofLook._shape(cells, {"what": "gable", "of": "planks", "turn": 0})
	for at in [Vector2(0.0, 4.5), Vector2(9.0, 4.5), Vector2(4.5, 0.0), Vector2(4.5, 9.0)]:
		t.ok(shape.call(at, at + (Vector2(4.5, 4.5) - at) * 0.1) > 0.5, str(at))


func test_windows_stop_people(t):
	begin()
	lay(Rect2i(22, 4, 3, 2))
	var at := Edges.between(INSIDE, INSIDE + Vector2i.DOWN)
	wall(at, "timber_window")
	t.ok(not land.in_the_way().is_open(INSIDE, INSIDE + Vector2i.DOWN) or Plot.blocked(land.state).edges.has(at), "nobody climbs through")


func test_going_in_and_out(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	wall(Edges.between(Vector2i(23, 3), Vector2i(23, 4)), "door")
	t.eq(put_on(), "", "")
	var houses := Houses.new()
	houses.show_all(land.state)
	var stand := func(spot: Vector2) -> Array:
		for i in 20:
			houses.step(0.05, spot, [spot])
		return [houses.inside.size(), houses.shut]
	t.eq(stand.call(Vector2(23.5, 2.5)), [0, 0.0], "outside")
	t.eq(stand.call(Vector2(23.5, 4.5)), [6, 1.0], "in through the door")
	t.eq(stand.call(Vector2(24.5, 5.5)), [6, 1.0], "")
	t.eq([houses.can_point_at(Vector2i(23, 2)), houses.can_point_at(Vector2i(28, 5)), houses.can_point_at(INSIDE)], [true, true, true], "outside's all still there, even with the door shut")
	houses.step(0.05, Vector2(24.5, 5.5), [])
	houses.change()
	houses.step(0.05, Vector2(24.5, 5.5), [])
	t.eq(houses.shut, 1.0, "it doesn't go dark because someone built something")
	t.eq(stand.call(Vector2(23.5, 2.5)), [0, 0.0], "and out again")
	# A window, seen from straight across the room.
	wall(Edges.between(Vector2i(24, 4), Vector2i(25, 4)), "timber_window")
	houses.change()
	t.eq(stand.call(Vector2(22.5, 4.5)), [6, 1.0], "")
	stand.call(Vector2(23.5, 2.5))
	var roof: Node3D = houses._roofs[0].node
	wall(Vector2i(60, 41))
	houses.change()
	stand.call(Vector2(23.5, 2.5))
	t.ok(houses._roofs[0].node == roof, "a wall somewhere else doesn't make the roof again")
	houses.free()


# Indoors, a wall or a window between the camera and the room drops to a low one that's drawn as it always is, and the whole one
# goes. A serving window there goes see-through instead, and a door stays.
func test_walls_in_front_drop(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	t.eq(put_on(), "", "")
	var houses := Houses.new()
	houses.show_all(land.state)
	var in_front: Array = land.state.walls.keys().filter(func(edge): return Houses.hides(edge, Houses.building_of(land.state, INSIDE)))
	t.ok(in_front.size() >= 4, "a room has walls in front of it")
	wall(in_front[0], "timber_glass_window")
	wall(in_front[1], "door")
	wall(in_front[2], "serving_window")
	houses.change()
	for i in 20:
		houses.step(0.05, Vector2(23.5, 4.5), [])
	var count := func(fits: Callable) -> int:
		return houses._drawn.keys().filter(fits).reduce(func(sum, look): return sum + houses._drawn[look].multimesh.instance_count, 0)
	t.eq(count.call(func(look): return look.size() > 4 and look[3] == PieceLook.BY_ROOM), in_front.size() - 2, "a low one for each wall and window in front")
	t.eq(count.call(func(look): return look.size() > 4 and look[0] == "timber_glass_window"), 1, "the window drops too")
	t.ok(is_equal_approx(houses.ledge_drop(in_front[0]), PieceLook.LEDGE - PieceLook.LOW) and houses.ledge_drop(in_front[2]) == 0.0, "a ledge goes down with its window, and not a serving window's")
	t.eq(count.call(func(look): return look.size() > 4 and look[0] in ["door", "serving_window"]), 0, "and none for a door or a serving window")
	t.eq(houses._seen_through.values().reduce(func(sum, many): return sum + many.multimesh.instance_count, 0), 1, "the serving window goes see-through")
	t.ok(not houses.is_clear(in_front[1]), "the door stays")
	t.ok(houses._drawn.keys().filter(func(look): return look.size() > 4).all(func(look): return houses._drawn[look].cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "the whole one still keeps the sun out")
	var low := PieceLook.mesh("timber_wall", 0, PieceLook.BY_ROOM, true)
	t.ok(low.get_aabb().end.y < PieceLook.LOW + 0.1, "it's low")
	t.ok(low.surface_get_material(0) == Blocks.rising(), "and comes as the whole one goes")
	t.eq(PieceLook.mesh("timber_window", 0, PieceLook.BY_ROOM).surface_get_material(0), Blocks.falling(), "")
	var low_glass := PieceLook.mesh("timber_glass_window", 0, PieceLook.BY_ROOM, true)
	t.eq([low_glass.get_surface_count(), low_glass.get_aabb().end.y < PieceLook.LOW + 0.1], [1, true], "a low window has no glass")
	# Outside, they all stand again.
	for i in 30:
		houses.step(0.05, Vector2(23.5, 1.5), [])
	t.eq(count.call(func(look): return look.size() > 4), 0, "outside, nothing's low")
	houses.free()


# The same in a building with no roof, as soon as I'm on its floor. A plan for a wall in front is low too, and whatever's on a
# window's ledge goes down with it.
func test_walls_drop_without_a_roof(t):
	begin()
	room(Rect2i(22, 4, 3, 2))
	var in_front: Array = land.state.walls.keys().filter(func(edge): return Houses.hides(edge, Houses.building_of(land.state, INSIDE)))
	wall(in_front[0], "timber_window")
	wall(in_front[1], "serving_window")
	land.state.walls.erase(in_front[2])
	land.state.plans[in_front[2]] = {"what": "timber_wall", "drew": SAM}
	var houses := Houses.new()
	houses.show_all(land.state)
	for i in 20:
		houses.step(0.05, Vector2(23.5, 4.5), [])
	t.ok(houses.inside.is_empty(), "no roof, so not inside")
	var count := func(fits: Callable) -> int:
		return houses._drawn.keys().filter(fits).reduce(func(sum, look): return sum + houses._drawn[look].multimesh.instance_count, 0)
	t.eq(count.call(func(look): return look.size() > 4 and look[3] == PieceLook.BY_YARD), in_front.size() - 2, "a low one for each wall and window")
	t.eq(count.call(func(look): return look.size() > 4 and look[1]), 1, "and for the plan")
	t.ok(PieceLook.mesh("timber_wall", 0, PieceLook.BY_YARD, true).surface_get_material(0) == Blocks.rising(true), "the low one comes as the yard's walls go")
	t.ok(houses.is_low_plan(in_front[2]) and not houses.is_low_plan(in_front[0]), "the plan's low, and a wall isn't a plan")
	# A radio on the dropped window's ledge is drawn on the low one, and that's where it's found and put down.
	var radio := Tops.riding("wireless", {"ledge": in_front[0]}, 0)
	var drop := houses.ledge_drop
	var low := Tops.LEDGES.timber_window - (PieceLook.LEDGE - PieceLook.LOW)
	t.ok(is_equal_approx(Tops.high_of(land.state, radio, drop), low) and Tops.high_of(land.state, radio) == Tops.LEDGES.timber_window, "drawn low, and still high in the rules")
	var middle := Edges.middle(in_front[0])
	var towards := Iso.camera_basis_at(Iso.turn).z * -1.0
	var from := Vector3(middle.x, low, middle.y) - towards * 20.0
	t.eq(Tops.top_at(land.state, from, towards, drop).get("ledge"), in_front[0], "pointing at the low ledge finds it")
	t.ok(is_equal_approx(houses.ledge_drop(in_front[0]), PieceLook.LEDGE - PieceLook.LOW), "a radio on the window's ledge sits on the low one")
	t.eq(houses.ledge_drop(in_front[1]), 0.0, "and stays put on a serving window")
	for i in 30:
		houses.step(0.05, Vector2(23.5, 1.5), [])
	t.eq([count.call(func(look): return look.size() > 4), houses.ledge_drop(in_front[0])], [0, 0.0], "outside, it's all back up")
	houses.free()


# A roof that isn't over the room I'm in can still hide me, so it goes thin. The one over me has gone.
func test_other_roofs_still_hide_me(t):
	begin(40)
	room(Rect2i(22, 4, 3, 2))
	t.eq(put_on(), "", "")
	# Another, between me and the camera.
	var other := Vector2i(22, 4) + Iso.nearer() * 4
	room(Rect2i(other, Vector2i(3, 2)))
	t.eq(put_on("gable", "planks", 0, other), "", "")
	var houses := Houses.new()
	houses.show_all(land.state)
	for i in 20:
		houses.step(0.05, Vector2(23.5, 4.5), [])
	t.eq(houses.inside.size(), 6, "in")
	var mine: Array = houses._roofs.filter(func(roof): return roof.cells.has(INSIDE))
	var theirs: Array = houses._roofs.filter(func(roof): return roof.cells.has(other))
	t.eq([mine.size(), theirs.size()], [1, 1], "")
	var tops := houses.before(Vector2(23.5, 4.5)).map(func(one): return one[0])
	t.ok(tops.has(theirs[0].sheet) and not tops.has(mine[0].sheet), "the other one, and not the one over me")
	houses.free()


func test_everyone_gets_the_same_roof(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	var friend: Dictionary = land.state.duplicate(true)
	t.eq(put_on(), "", "")
	var change: Dictionary = land.take_changes().filter(func(one): return one.do == "roof")[0]
	# Someone who's just joined already has the room that was built onto it after.
	for cell in [Vector2i(25, 4), Vector2i(25, 5)]:
		friend.floors[cell] = land.state.floors[INSIDE]
	Homestead.apply(friend, change)
	t.eq(friend.roofs, land.state.roofs, "")


# A crate with this many planks in it.
func crate(at: Vector2i, planks: int) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": at, "turn": 0, "left": 0, "by": SAM, "slots": [{"item": "planks", "count": planks}, null, null, null]}})
	return id


# What a bench here could use.
func planks_from(spot: Vector2) -> int:
	return Homestead.has_of(land.state, SAM, spot, "planks", true)


func test_storage_goes_by_the_building(t):
	begin()
	room(Rect2i(4, 4, 20, 4))
	crate(Vector2i(23, 5), 1)
	crate(Vector2i(4, 9), 2)
	t.eq(planks_from(Vector2(4.5, 6.5)), 1, "right across the building, and not what's just outside")
	t.eq(Homestead.has_of(land.state, SAM, Vector2(4.5, 6.5), "planks"), 3, "but someone standing there can reach out for it")
	t.eq(planks_from(Vector2(4.5, 10.5)), 2, "outside it's how far it is")
	t.eq(planks_from(Vector2(14.5, 9.5)), 3, "through a wall too")
	for x in 10:
		wall(Edges.between(Vector2i(x + 4, 5), Vector2i(x + 4, 6)))
	land.change({"do": "piece", "at": Edges.between(Vector2i(12, 4), Vector2i(13, 4)), "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	t.eq(planks_from(Vector2(4.5, 6.5)), 1, "another room's in the same building")
	land.change({"do": "piece", "at": Edges.between(Vector2i(4, 6), Vector2i(3, 6)), "piece": null})
	t.eq(planks_from(Vector2(4.5, 6.5)), 2, "not closed in any more, so it's how far it is again")


func test_an_enormous_building_has_a_limit(t):
	begin()
	room(Rect2i(1, 4, 40, 4))
	crate(Vector2i(40, 5), 1)
	crate(Vector2i(25, 5), 2)
	t.eq(planks_from(Vector2(1.5, 5.5)), 2, "")


func test_a_bench_uses_its_building(t):
	begin()
	room(Rect2i(4, 4, 20, 4))
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "workbench", "cell": Vector2i(6, 4), "turn": 0, "left": 0, "by": SAM}})
	var bench: int = land.state.next_id - 1
	var inside := crate(Vector2i(23, 5), 0)
	var outside := crate(Vector2i(6, 9), 0)
	for one in [[inside, "wood"], [outside, "wood"]]:
		land.set_build(one[0], {"slots": [{"item": one[1], "count": 3}, null, null, null]})
	land.stand(SAM, Vector2(6.5, 6.0))
	t.eq(land.request(SAM, "make", {"id": bench, "item": "planks", "many": 99}), "", "")
	for i in 200:
		land.making.benches.staffed(bench, "Pat")
		land.making.step(0.05)
	t.eq([Bag.count(land.state.builds[inside].slots, "wood"), Bag.count(land.state.builds[outside].slots, "wood")], [0, 3], "")
	t.eq([Bag.count(land.state.builds[inside].slots, "planks"), Bag.count(land.state.builds[outside].slots, "planks")], [6, 0], "and what's made goes back there")


func stockpile(at: Vector2i, many: int) -> int:
	var id: int = land.state.next_id
	var slots := Bag.empty(Things.BUILDS.planks_stockpile.slots)
	Bag.put(slots, "planks", many)
	land.change({"do": "build", "id": id, "build": {"what": "planks_stockpile", "cell": at, "turn": 0, "left": 0, "by": SAM, "slots": slots}})
	return id


func test_a_stockpile_goes_with_the_building_beside_it(t):
	begin()
	room(Rect2i(2, 4, 22, 4))
	room(Rect2i(34, 4, 3, 3))
	crate(Vector2i(24, 9), 1)
	stockpile(Vector2i(24, 4), 500)
	t.eq(planks_from(Vector2(2.5, 5.5)), 500, "touching, so it's used from the far end")
	t.eq(planks_from(Vector2(35.5, 5.5)), 500, "nearby")
	stockpile(Vector2i(31, 4), 600)
	t.eq(planks_from(Vector2(2.5, 5.5)), 500, "that one goes with the other building")
	t.eq([planks_from(Vector2(35.5, 5.5)), planks_from(Vector2(30.5, 12.5))], [1100, 1101], "")
	t.eq(Homestead.buildings_beside(land.state, Rect2i(10, 20, 3, 2)), [], "too far from any")
	t.eq(Homestead.buildings_beside(land.state, Rect2i(10, 13, 3, 2)).map(func(one): return one.size()), [88], "not touching, but the closest")


func test_filling_a_stockpile(t):
	begin(40)
	give(SAM, {"stone": 5})
	land.stand(SAM, Vector2(22.5, 4.5))
	var id := stockpile(Vector2i(21, 6), 0)
	t.eq(land.request(SAM, "store_matching", {"id": id}), "", "even when it's empty")
	t.eq([Bag.count(land.state.builds[id].slots, "planks"), bar_count(SAM, "stone")], [40, 5], "")
	t.eq(land.request(SAM, "store", {"id": id, "slot": land.state.people[SAM].bar.find_custom(func(one): return one != null and one.item == "stone"), "many": 5}), Homestead.WONT_TAKE, "only planks")
	stockpile(Vector2i(21, 8), 0)
	t.eq(land.request(SAM, "fetch", {"id": id, "slot": 29, "many": 180}), "", "any stack will do")
	t.eq(bar_count(SAM, "planks"), 40, "as much as there is")


func test_what_a_bench_makes_goes_to_its_stockpile(t):
	begin()
	room(Rect2i(4, 4, 6, 4))
	var inside := crate(Vector2i(8, 6), 1)
	var pile := stockpile(Vector2i(10, 4), 0)
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "workbench", "cell": Vector2i(6, 4), "turn": 0, "left": 0, "by": SAM}})
	give(SAM, {"wood": 3})
	land.stand(SAM, Vector2(6.5, 6.0))
	t.eq(land.request(SAM, "make", {"id": land.state.next_id - 1, "item": "planks", "many": 3}), "", "")
	for i in 100:
		land.making.benches.staffed(land.state.next_id - 1, "Pat")
		land.making.step(0.05)
	t.eq([Bag.count(land.state.builds[inside].slots, "planks"), Bag.count(land.state.builds[pile].slots, "planks")], [1, 6], "")


func test_a_stockpile_goes_through_no_wall(t):
	begin()
	room(Rect2i(20, 4, 4, 4))
	for turn in 4:
		var size := Plot.size_of("wood_stockpile", turn)
		for cell in [Vector2i(23, 5), Vector2i(20 - size.x + 1, 5), Vector2i(21, 3), Vector2i(21, 7)]:
			t.eq(Homestead.why_not_there(land.state, {"what": "wood_stockpile", "cell": cell, "turn": turn}, []), Homestead.NOT_CLEAR, "turned %d at %s" % [turn, cell])


func test_shared_by_two_buildings_and_shut_in_one(t):
	begin()
	room(Rect2i(2, 4, 5, 4))
	room(Rect2i(10, 4, 5, 4))
	room(Rect2i(2, 12, 5, 4))
	stockpile(Vector2i(7, 4), 7)
	t.eq([planks_from(Vector2(2.5, 5.5)), planks_from(Vector2(14.5, 5.5))], [7, 7], "halfway between, so it's for both")
	stockpile(Vector2i(3, 13), 100)
	t.eq([planks_from(Vector2(2.5, 5.5)), planks_from(Vector2(3.5, 14.5))], [7, 107], "one shut inside a building is only for that one, and the one outside is near enough")
	t.eq(planks_from(Vector2(4.5, 10.5)), 7, "and not for anyone outside it")


func test_walking_along_the_middle_of_a_double_door(t):
	begin(10)
	room(Rect2i(22, 4, 3, 2))
	for x in [22, 23]:
		wall(Edges.between(Vector2i(x, 3), Vector2i(x, 4)), "door")
	t.eq(put_on(), "", "")
	var houses := Houses.new()
	houses.show_all(land.state)
	for spot in [Vector2(23.0, 2.0), Vector2(23.0, 3.4), Vector2(23.0, 4.1), Vector2(23.0, 4.6)]:
		for i in 10:
			houses.step(0.05, spot, [spot])
	t.eq(houses.inside.size(), 6, "in")
	for spot in [Vector2(23.0, 4.1), Vector2(23.0, 3.9), Vector2(23.0, 2.5)]:
		for i in 10:
			houses.step(0.05, spot, [spot])
	t.eq(houses.inside.size(), 0, "and out")
	houses.free()


func test_a_bench_outside_fills_its_stockpile_first(t):
	begin()
	var shelves := crate(Vector2i(23, 7), 0)
	stockpile(Vector2i(27, 4), 0)
	var order := Homestead.storage_for(land.state, Vector2(23.5, 5.5), true)
	t.eq(Things.is_stockpile(land.state.builds[order[0]].what), true, "the stockpile, though the crate is nearer: %s" % [order])
	t.ok(order.has(shelves), "and the crate after it")

