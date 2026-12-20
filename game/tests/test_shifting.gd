extends "res://tests/helper.gd"

# These keep to the clock, so they run on their own, after the rest (see tests/run.gd).
const RUN_ALONE := ["test_where_planned_moves_land"]

# Planned moves: what a box moves, what rides along, the work, whether it can go, and the changes that make it.
# A 3x3 shed at AT: floors and walls, a door at the front, a window on the left with a bell on its ledge, shelves with
# wood in them along the back, a crate in the front corner with a radio on it, a roof, a string of lights across inside
# between two of its walls, and marks by Sam and Jo. All Sam's.

const AT := Vector2i(30, 20)
const KIM := "Kim"

var shelves: int
var crate: int
var radio: int
var bell: int
var door: Vector2i
var window: Vector2i
var lights: int


func begin() -> void:
	start([SAM, JO])
	land.traffic._until_next = [1e9, 1e9]
	for cell in land.state.wild.keys():
		if Rect2i(AT - Vector2i(10, 10), Vector2i(24, 24)).has_point(cell):
			land.state.wild.erase(cell)
	land.state.wanted.clear()
	land.take_changes()


func put(build: Dictionary) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": build.merged({"left": 0, "by": SAM}, false)})
	land.take_changes()
	return id


func lay(cell: Vector2i, by := SAM) -> void:
	land.state.floors[cell] = {"what": "timber_floor", "drew": by, "built": by}


func wall(edge: Vector2i, what := "timber_wall", by := SAM) -> void:
	land.state.walls[edge] = {"what": what, "drew": by, "built": by}


# A room's floor and walls, not doubling a wall that's there.
func room(tiles: Rect2i, by := SAM) -> void:
	for cell in Plot.cells(tiles):
		lay(cell, by)
		for side in Plot.SIDES:
			var edge := Edges.between(cell, cell + side)
			if not tiles.has_point(cell + side) and not land.state.walls.has(edge):
				wall(edge, "timber_wall", by)


func shed(at := AT) -> void:
	var tiles := Rect2i(at, Vector2i(3, 3))
	room(tiles)
	door = Edges.between(at + Vector2i(1, 2), at + Vector2i(1, 3))
	wall(door, "door")
	window = Edges.between(at + Vector2i(-1, 1), at + Vector2i(0, 1))
	wall(window, "timber_window")
	var slots := Bag.empty(8)
	Bag.put(slots, "wood", 5)
	shelves = put({"what": "shelves", "cell": at, "turn": 0, "slots": slots})
	var box := Bag.empty(4)
	Bag.put(box, "stone", 3)
	crate = put({"what": "crate", "cell": at + Vector2i(2, 2), "turn": 0, "slots": box})
	radio = put(Tops.riding("wireless", {"on": crate, "at": Vector2(at + Vector2i(2, 2)) + Vector2(0.5, 0.5)}, 0))
	bell = put(Tops.riding("bell", {"ledge": window}, 90))
	for cell in Plot.cells(tiles):
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
	lights = land.state.next_id
	land.state.next_id += 1
	land.state.strings[lights] = {"what": "string_lights", "from": Edges.between(at + Vector2i(-1, 0), at), "to": Edges.between(at + Vector2i(2, 1), at + Vector2i(3, 1)), "by": SAM}
	land.state.marks[shelves] = {"by": JO}
	land.state.marks[door] = {"by": SAM}
	land.state.marks[window] = {"by": JO}


func whole_shed(off: Vector2i, at := AT) -> Dictionary:
	var move := Shifting.for_box(land.state, Rect2i(at, Vector2i(3, 3)))
	move.erase("plans")
	move.erase("wants")
	move.off = off
	return move


func lands(move: Dictionary, spots := [], own := 0) -> String:
	return Shifting.why_not_land(land.state, SAM, move, spots, own)


func sorted(list: Array) -> Array:
	var out := list.duplicate()
	out.sort()
	return out


func test_a_box_takes_the_shed_but_not_what_rides(t):
	begin()
	shed()
	var move := Shifting.for_box(land.state, Rect2i(AT, Vector2i(3, 3)))
	t.eq(sorted(move.ids), [shelves, crate], "the radio and the bell come with what they're on")
	t.eq(move.ats.size(), 9 + 12, "every floor and every wall round it")
	t.ok(door in move.ats and window in move.ats, "")
	t.eq([move.plans, move.wants], [[], []], "")


func test_a_shared_wall_stays_with_the_neighbour(t):
	begin()
	room(Rect2i(AT, Vector2i(3, 3)))
	room(Rect2i(AT + Vector2i(3, 0), Vector2i(3, 3)))
	var shared: Array = range(3).map(func(y): return Edges.between(AT + Vector2i(2, y), AT + Vector2i(3, y)))
	var move := Shifting.for_box(land.state, Rect2i(AT, Vector2i(3, 3)))
	t.eq(move.ats.size(), 9 + 9, "the floors and the other nine walls")
	t.ok(shared.all(func(edge): return not edge in move.ats), "the shared wall stays")
	move.off = Vector2i.LEFT
	t.eq(lands(move), "", "and the neighbour keeps it")
	move.off = Vector2i.RIGHT
	t.eq(lands(move), Homestead.NOT_CLEAR, "not into the neighbour")
	var both := Shifting.for_box(land.state, Rect2i(AT, Vector2i(6, 3)))
	t.ok(shared.all(func(edge): return edge in both.ats), "a box over both takes it")
	t.eq(both.ats.size(), 18 + 18 + 3, "the floors, the walls round both and the shared one")


func test_what_rides_along(t):
	begin()
	shed()
	var rode := Shifting.riders(land.state, whole_shed(Vector2i.RIGHT))
	t.eq(sorted(rode.ids), [radio, bell], "the radio on the crate, the bell on the window's ledge")
	t.eq(sorted(rode.roofs), sorted(Plot.cells(Rect2i(AT, Vector2i(3, 3)))), "the roof over its floors")
	t.eq(rode.strings, [lights], "the string with both ends on its walls")
	t.eq(rode.marks, {shelves: JO, door: SAM, window: JO}, "each mark keeps who made it")
	var alone := {"ids": [crate], "ats": [], "to": {"cell": Vector2i(40, 30), "turn": 0}}
	t.eq(Shifting.riders(land.state, alone).ids, [radio], "one table on its own takes its radio")
	t.eq(Shifting.riders(land.state, alone).roofs, [], "")


func test_the_work(t):
	begin()
	shed()
	# 21 pieces and the hits of shelves 5, crate 3, radio 2 and bell 1 make 32, a third is 11, and two slots have goods.
	t.eq(Shifting.work(land.state, whole_shed(Vector2i.RIGHT)), 13, "")
	var empty := put({"what": "shelves", "cell": Vector2i(40, 30), "turn": 0, "slots": Bag.empty(8)})
	t.eq(Shifting.work(land.state, {"ids": [empty], "ats": [], "off": Vector2i.RIGHT}), 2, "an empty shelf is 2 swings")
	var floors := []
	for x in 23:
		floors.append(Edges.of_cell(Vector2i(x, 40)))
	t.eq(Shifting.work(land.state, {"ids": [], "ats": floors, "off": Vector2i.UP}), 8, "23 pieces are 8")
	t.eq([Shifting.halves(13), Shifting.halves(2), Shifting.halves(8)], [Vector2i(7, 6), Vector2i(1, 1), Vector2i(4, 4)], "")


func test_what_can_be_planned(t):
	begin()
	shed()
	var move := whole_shed(Vector2i.RIGHT)
	var none := {"ids": {}, "ats": {}, "cells": {}}
	t.eq(Shifting.why_not_plan(land.state, SAM, move, none), "", "")
	t.eq(Shifting.why_not_plan(land.state, SAM, {"ids": [], "ats": [], "off": Vector2i.UP}, none), Homestead.GONE, "")
	t.eq(Shifting.why_not_plan(land.state, SAM, {"ids": [9999], "ats": [], "off": Vector2i.UP}, none), Homestead.GONE, "")
	t.eq(Shifting.why_not_plan(land.state, SAM, {"ids": ["x"], "ats": [], "off": Vector2i.UP}, none), Homestead.NONSENSE, "")
	var lots := []
	for x in 41:
		for y in 10:
			lay(Vector2i(x, 50 + y))
			lots.append(Edges.of_cell(Vector2i(x, 50 + y)))
	t.eq(Shifting.why_not_plan(land.state, SAM, {"ids": [], "ats": lots, "off": Vector2i.UP}, none), "Too much to move at once: 400 at most", "")
	t.eq(Shifting.why_not_plan(land.state, SAM, {"ids": [], "ats": lots.slice(0, 400), "off": Vector2i.UP}, none), "", "400 is fine")
	# Already in a planned move, or riding on something that is.
	land.state.moves = {50: {"by": JO, "ids": [shelves], "ats": [], "off": Vector2i.DOWN}}
	t.eq(Shifting.why_not_plan(land.state, SAM, move, Shifting.moving(land.state)), Shifting.ALREADY, "")
	land.state.moves = {50: {"by": JO, "ids": [], "ats": [door], "off": Vector2i.DOWN}}
	t.eq(Shifting.why_not_plan(land.state, SAM, move, Shifting.moving(land.state)), Shifting.ALREADY, "")
	land.state.moves = {50: {"by": JO, "ids": [crate], "ats": [], "to": {"cell": Vector2i(40, 30), "turn": 0}}}
	t.eq(Shifting.why_not_plan(land.state, SAM, {"ids": [radio], "ats": [], "to": {"cell": Vector2i(41, 30), "turn": 0}}, Shifting.moving(land.state)), Shifting.ALREADY, "its table's moving")
	land.state.moves = {}
	# Plans and anything half built.
	var box := Shifting.for_box(land.state, Rect2i(AT, Vector2i(3, 3)))
	box.off = Vector2i.RIGHT
	t.eq(Shifting.why_not_plan(land.state, SAM, box, none), "", "")
	land.state.plans[Edges.of_cell(AT + Vector2i(1, 1))] = {"what": "stone_floor", "by": JO}
	box = Shifting.for_box(land.state, Rect2i(AT, Vector2i(3, 3)))
	t.eq(Shifting.why_not_plan(land.state, SAM, box, none), Shifting.FINISH_FIRST, "a plan in the box")
	land.state.plans.clear()
	land.state.wanted[77] = {"what": "crate", "cell": AT + Vector2i(1, 1), "turn": 0, "by": JO}
	box = Shifting.for_box(land.state, Rect2i(AT, Vector2i(3, 3)))
	t.eq(Shifting.why_not_plan(land.state, SAM, box, none), Shifting.FINISH_FIRST, "a planned build in the box")
	land.state.wanted.clear()
	land.state.builds[shelves].left = 2
	t.eq(Shifting.why_not_plan(land.state, SAM, move, none), Shifting.FINISH_FIRST, "half built")
	land.state.builds[shelves].left = 0
	# Car parks only on their own.
	var drive := put({"what": "driveway", "cell": Vector2i(40, 0), "turn": 0})
	t.eq(Shifting.why_not_plan(land.state, SAM, {"ids": [drive], "ats": [], "off": Vector2i.RIGHT}, none), "", "")
	t.eq(Shifting.why_not_plan(land.state, SAM, {"ids": [drive, shelves], "ats": [], "off": Vector2i.RIGHT}, none), Shifting.CAR_PARKS, "")
	# A friend's things.
	land.state.builds[shelves].by = JO
	land.state.marks.erase(shelves)
	t.eq(Shifting.why_not_plan(land.state, SAM, move, none), Shifting.NOT_YOURS, "")
	land.state.marks[shelves] = {"by": SAM}
	t.eq(Shifting.why_not_plan(land.state, SAM, move, none), Shifting.NOT_YOURS, "not with my own mark")
	land.state.marks[shelves] = {"by": KIM}
	t.eq(Shifting.why_not_plan(land.state, SAM, move, none), "", "but with someone else's")
	t.eq(Shifting.why_not_plan(land.state, JO, move, none), Shifting.NOT_YOURS, "the rest is Sam's")


func test_what_counts_as_mine(t):
	begin()
	shed()
	var state := land.state
	for for_moving in [false, true]:
		t.ok(Shifting.is_mine(state, SAM, shelves, for_moving), "")
		t.ok(Shifting.is_mine(state, SAM, door, for_moving), "")
		t.ok(not Shifting.is_mine(state, JO, AT * 2 + Vector2i.ONE, for_moving), "Sam's floor, not marked")
		t.ok(not Shifting.is_mine(state, SAM, 9999, for_moving), "nothing there")
	t.ok(Shifting.is_mine(state, JO, door, true), "Sam marked it, so Jo can move it")
	t.ok(Shifting.is_mine(state, JO, shelves, false), "Jo's own mark is enough to take it down")
	t.ok(not Shifting.is_mine(state, JO, shelves, true), "but not to move it")
	state.builds[crate].by = ""
	t.ok(Shifting.is_mine(state, JO, crate, true), "nobody's is everyone's")
	state.builds[crate].erase("by")
	t.ok(Shifting.is_mine(state, JO, crate, true), "from before owners were kept")
	state.plans[Edges.of_cell(Vector2i(40, 40))] = {"what": "timber_floor", "by": JO}
	t.ok(Shifting.is_mine(state, JO, Edges.of_cell(Vector2i(40, 40)), true), "a plan is whoever drew it")
	t.ok(not Shifting.is_mine(state, SAM, Edges.of_cell(Vector2i(40, 40)), false), "")


func test_the_shed_nudges_each_way(t):
	begin()
	shed()
	for off in Plot.SIDES:
		t.eq(lands(whole_shed(off)), "", str(off))
		t.eq(lands(whole_shed(off * 4)), "", "and further: %s" % off)
	t.eq(lands(whole_shed(Vector2i.RIGHT), [Vector2(31.5, 21.5), Vector2(30.05, 20.5)]), "", "people inside, clear of where things land, and where things were")


func test_blocked_by_what_is_there(t):
	begin()
	shed()
	var right := whole_shed(Vector2i.RIGHT)
	grow(Vector2i(33, 21), "gum")
	t.eq(lands(right), Homestead.CLEAR_IT, "a tree")
	grow(Vector2i(33, 21), "")
	land.state.plans[Edges.of_cell(Vector2i(33, 20))] = {"what": "timber_floor", "by": JO}
	t.eq(lands(right), Homestead.PLANNED, "a friend's plan")
	land.state.plans.clear()
	land.state.wanted[77] = {"what": "bench", "cell": Vector2i(33, 22), "turn": 0, "by": JO}
	t.eq(lands(right), Homestead.PLANNED, "a planned build")
	land.state.wanted.clear()
	land.state.soil[Vector2i(33, 22)] = {"what": "radishes"}
	t.eq(lands(right), Farming.GROWING, "planted soil")
	land.state.soil[Vector2i(33, 22)] = Garden.BARE.duplicate()
	t.eq(lands(right), "", "bare soil can be built over")
	land.state.soil.clear()
	var path := put({"what": "gravel_path", "cell": Vector2i(33, 21), "turn": 0})
	t.eq(lands(right), Shifting.PATH, "a path")
	land.change({"do": "build", "id": path, "build": null})
	var stump := put({"what": "stump", "cell": Vector2i(33, 21), "turn": 0})
	t.eq(lands(right), Homestead.NOT_CLEAR, "a build under where a floor lands")
	land.change({"do": "build", "id": stump, "build": null})
	t.eq(lands(right, [Vector2(34.0, 21.5)]), Homestead.SOMEONE_THERE, "someone where a wall lands")
	t.eq(lands(right, [Vector2(32.5, 20.5)]), Homestead.SOMEONE_THERE, "someone where the shelves land")
	var posts := [put(Plot.anywhere("light_post", Vector2(33.5, 18.5), 0)), put(Plot.anywhere("light_post", Vector2(33.5, 24.5), 0))]
	land.state.strings[900] = {"what": "string_lights", "from": posts[0], "to": posts[1], "by": JO}
	t.eq(lands(right), Strings.IN_THE_WAY, "a string over where a wall lands")
	land.state.strings.erase(900)
	lay(Vector2i(34, 21))
	wall(Edges.between(Vector2i(33, 21), Vector2i(34, 21)))
	t.eq(lands(right), Homestead.NOT_CLEAR, "a wall that stays, where one lands")
	t.eq(lands(whole_shed(Vector2i(-40, 0))), Homestead.NOT_CLEAR, "off the land")
	t.eq(lands(whole_shed(Vector2i(0, -21))), Homestead.NOT_CLEAR, "onto the road")
	land.state.people[JO].bed = crate
	t.eq(lands(whole_shed(Vector2i.LEFT)), "", "something in use can still be planned")
	t.eq(Shifting.why_not_land(land.state, SAM, whole_shed(Vector2i.LEFT), [], 0, true), Homestead.TAKEN, "but holds it up when the work's done")
	land.state.people[JO].bed = 0
	land.state.visitors_on = {shelves: true}
	t.eq(lands(whole_shed(Vector2i.LEFT)), "", "a shopper sitting doesn't stop it being planned")
	t.eq(Shifting.why_not_land(land.state, SAM, whole_shed(Vector2i.LEFT), [], 0, true), Homestead.SITTING, "")
	land.state.visitors_on = {}
	land.state.carrying = {JO: crate}
	t.eq(lands(whole_shed(Vector2i.LEFT)), "", "nor something being carried")
	t.eq(Shifting.why_not_land(land.state, SAM, whole_shed(Vector2i.LEFT), [], 0, true), Homestead.CARRIED, "")
	land.state.carrying = {}
	var drive := put({"what": "driveway", "cell": Vector2i(40, 0), "turn": 0})
	put({"what": "car_space", "cell": Vector2i(40, 0), "turn": 0})
	t.eq(lands({"ids": [drive], "ats": [], "off": Vector2i.RIGHT}), Parking.SPACE_ON_IT, "driveway under a car space stays, planned or done")


func test_blocked_by_what_is_left(t):
	begin()
	shed()
	var left := whole_shed(Vector2i.LEFT)
	var side := Edges.between(AT + Vector2i(2, 0), AT + Vector2i(3, 0))
	var less := left.duplicate(true)
	less.ats.erase(side)
	t.eq(lands(less), Shifting.NO_FLOOR, "a wall left without a floor")
	var bed := put({"what": "bed", "cell": AT + Vector2i(0, 1), "turn": 0})
	t.eq(lands(left), Shifting.WHATS_ON, "a bed on a floor that's moving")
	t.eq(lands(whole_shed(Vector2i.LEFT)), "", "a box takes it")
	land.change({"do": "build", "id": bed, "build": null})
	var post := put(Plot.anywhere("light_post", Vector2(36.5, 21.5), 0))
	land.state.strings[900] = {"what": "string_lights", "from": post, "to": Edges.between(AT + Vector2i(2, 1), AT + Vector2i(3, 1)), "by": SAM}
	t.eq(lands(left), Shifting.STRINGS, "a string to a post that stays")
	var with_post := left.duplicate(true)
	with_post.ids.append(post)
	t.eq(lands(with_post), "", "unless the post moves too")
	land.state.strings.erase(900)
	lay(Vector2i(33, 21))
	land.state.roofs[Vector2i(33, 21)] = land.state.roofs[AT]
	t.eq(lands(left), Shifting.ROOF, "a roof over a floor that stays")


func test_one_build_by_its_ghost(t):
	begin()
	shed()
	var to := {"cell": Vector2i(40, 30), "turn": 1}
	var move := {"ids": [crate], "ats": [], "to": to}
	t.eq(lands(move), "", "")
	grow(Vector2i(40, 30), "gum")
	t.eq(lands(move), Homestead.CLEAR_IT, "")
	t.eq(lands(move), Homestead.why_not_move(land.state, crate, Shifting.placed(land.state.builds[crate], to), []), "as Move was")
	grow(Vector2i(40, 30), "")
	var far := put({"what": "crate", "cell": Vector2i(44, 30), "turn": 0})
	land.state.moves = {60: {"by": JO, "ids": [far], "ats": [], "off": Vector2i(-4, 0)}}
	t.eq(lands(move), Homestead.PLANNED, "onto another move's landing")
	t.eq(lands(move, [], 60), "", "its own landing doesn't count")
	land.state.moves = {60: whole_shed(Vector2i(0, 5)).merged({"by": SAM})}
	t.eq(lands({"ids": [far], "ats": [], "to": {"cell": AT + Vector2i(1, 1), "turn": 0}}), Shifting.MOVE_HERE, "onto a floor that's moving")
	land.state.moves = {}
	t.eq(lands({"ids": [shelves], "ats": [], "to": {"cell": AT + Vector2i(1, 2), "turn": 0}}), Homestead.NOT_CLEAR, "")


func test_where_planned_moves_land(t):
	begin()
	shed()
	t.eq(Shifting.landing(land.state), {"cells": {}, "edges": {}}, "none yet")
	t.eq(Shifting.moving(land.state), {"ids": {}, "ats": {}, "cells": {}}, "")
	var far := put({"what": "crate", "cell": Vector2i(44, 30), "turn": 0})
	land.state.moves = {
		60: whole_shed(Vector2i(0, 5)).merged({"by": SAM}),
		61: {"by": JO, "ids": [far], "ats": [], "to": {"cell": Vector2i(48, 31), "turn": 0}},
	}
	var landed := Shifting.landing(land.state)
	t.eq(landed.cells.get(AT + Vector2i(1, 6)), 60, "the shed's floor")
	t.eq(landed.edges.get(door + Vector2i(0, 10)), 60, "and its walls")
	t.eq(landed.cells.get(Vector2i(48, 31)), 61, "the crate's new place")
	t.ok(not landed.cells.has(Vector2i(44, 30)), "not where it is")
	t.eq(landed.cells.size(), 9 + 1, "")
	t.eq(landed.edges.size(), 12, "")
	t.ok(not Shifting.landing(land.state, 60).cells.has(AT + Vector2i(1, 6)), "all but one")
	var busy := Shifting.moving(land.state)
	t.eq([busy.ids.get(shelves), busy.ids.get(radio), busy.ids.get(bell), busy.ids.get(far)], [60, 60, 60, 61], "riders too")
	t.eq([busy.ats.get(door), busy.cells.get(AT), busy.cells.size()], [60, 60, 9], "")
	# Twenty moves of a hundred-odd pieces each, worked out again each time it's asked.
	var many := {}
	for i in 20:
		var ats := []
		for x in 10:
			for y in 12:
				ats.append(Edges.of_cell(Vector2i(x * 4 % 80, y + i * 3)))
		many[100 + i] = {"by": SAM, "ids": [], "ats": ats, "off": Vector2i.RIGHT}
	land.state.moves = many
	var started := Time.get_ticks_usec()
	Shifting.landing(land.state)
	Shifting.moving(land.state)
	var took := (Time.get_ticks_usec() - started) / 1000.0
	print("landing and moving, 20 moves of 120 places: %.2f ms" % took)
	t.ok(took < 50.0, "quick enough to work out again: %.2f ms" % took)


func test_leaving_a_named_zone(t):
	begin()
	shed()
	var cells := {}
	for cell in Plot.cells(Rect2i(AT - Vector2i(2, 2), Vector2i(8, 8))):
		cells[cell] = true
	land.state.zones = {1: {"name": "Kim's Cafe", "cells": cells, "by": JO, "is_auto": false, "is_painted": true}}
	Zones.changed()
	t.eq(Shifting.zone_note(land.state, whole_shed(Vector2i.RIGHT)), "", "still in it")
	t.eq(Shifting.zone_note(land.state, whole_shed(Vector2i(8, 0))), "Leaves Kim's Cafe", "")
	t.eq(Shifting.zone_note(land.state, {"ids": [crate], "ats": [], "to": {"cell": Vector2i(50, 40), "turn": 0}}), "Leaves Kim's Cafe", "")
	land.state.zones[1].is_painted = false
	Zones.changed()
	t.eq(Shifting.zone_note(land.state, whole_shed(Vector2i(8, 0))), "", "a zone that made itself isn't named")
	land.state.zones = {}
	Zones.changed()


func test_the_changes_make_the_move(t):
	begin()
	shed()
	var state := land.state
	var off := Vector2i.RIGHT
	var half := off * 2
	var list := Shifting.changes(state, JO, whole_shed(off))
	t.ok(list.all(func(change): return change.get("moved") == true), "every one is part of a move")
	var kinds := []
	for change in list:
		if kinds.is_empty() or kinds.back() != change.do:
			kinds.append(change.do)
	t.eq(kinds, ["unroof", "piece", "build", "roof", "string", "marks", "moved"], "in order")
	t.eq(list.filter(func(change): return change.do == "piece").size(), 42, "each piece off, then on")
	t.eq(list.filter(func(change): return change.do == "piece").slice(0, 21).all(func(change): return change.piece == null), true, "")
	t.eq(list.filter(func(change): return change.do == "marks").size(), 2, "one for each who marked")
	var copy: Dictionary = state.duplicate(true)
	for change in list:
		Homestead.apply(copy, change)
	var floors := {}
	for cell in state.floors:
		floors[cell + off] = state.floors[cell]
	var walls := {}
	for edge in state.walls:
		walls[edge + half] = state.walls[edge]
	var roofs := {}
	for cell in state.roofs:
		roofs[cell + off] = state.roofs[cell]
	t.eq(copy.floors, floors, "")
	t.eq(copy.walls, walls, "doors and windows as they were")
	t.eq(copy.roofs, roofs, "")
	t.eq([copy.builds[shelves].cell, copy.builds[crate].cell], [AT + off, AT + Vector2i(2, 2) + off], "")
	t.eq([copy.builds[radio].on, copy.builds[radio].at, copy.builds[radio].cell], [crate, state.builds[radio].at + Vector2(off), state.builds[radio].cell + off], "the radio stays on the crate")
	t.eq([copy.builds[bell].ledge, copy.builds[bell].at], [window + half, state.builds[bell].at + Vector2(off)], "the bell stays on the window")
	t.eq([copy.strings[lights].from, copy.strings[lights].to], [state.strings[lights].from + half, state.strings[lights].to + half], "")
	t.eq(copy.marks, {shelves: {"by": JO}, door + half: {"by": SAM}, window + half: {"by": JO}}, "marks follow, still by whoever made them")
	t.eq(copy.people, state.people, "nobody's goods change")
	t.eq([copy.builds[shelves].slots, copy.builds[crate].slots], [state.builds[shelves].slots, state.builds[crate].slots], "nor what's stored")
	t.eq(copy.next_id, state.next_id, "")
	var news: Dictionary = list.back()
	t.eq([news.by, sorted(news.ids), news.ats.size(), news.off], [JO, sorted([shelves, crate, radio, bell]), 21, off], "")
	var back := {"ids": [shelves, crate], "ats": whole_shed(off).ats.map(func(at): return at + half), "off": -off}
	t.eq(Shifting.why_not_land(copy, SAM, back, []), "", "and it can go back")


func test_the_changes_for_one_build(t):
	begin()
	shed()
	var state := land.state
	land.state.marks[crate] = {"by": JO}
	land.state.marks[radio] = {"by": KIM}
	var to := {"cell": Vector2i(40, 30), "turn": 1}
	var list := Shifting.changes(state, SAM, {"ids": [crate], "ats": [], "to": to})
	t.eq(list.map(func(change): return change.do), ["build", "build", "marks", "marks", "moved"], "")
	var copy: Dictionary = state.duplicate(true)
	for change in list:
		Homestead.apply(copy, change)
	t.eq([copy.builds[crate].cell, copy.builds[crate].turn, copy.builds[crate].slots], [Vector2i(40, 30), 1, state.builds[crate].slots], "")
	var carried := Tops.carried(state.builds[radio], state.builds[crate], copy.builds[crate])
	t.eq([copy.builds[radio].at, copy.builds[radio].angle, copy.builds[radio].on], [carried.at, carried.angle, crate], "the radio rides, turning with it")
	t.eq([copy.marks[crate], copy.marks[radio]], [{"by": JO}, {"by": KIM}], "")
	t.eq(list.back().to, to, "")


# A pub on a busy plot is checked quickly enough to show while dragging.
func test_a_pub_is_quick_to_check(t):
	begin()
	var tiles := Rect2i(Vector2i(25, 15), Vector2i(10, 12))
	room(tiles)
	for i in 30:
		put({"what": "crate", "cell": Vector2i(25 + i % 10, 15 + 2 * (i / 10)), "turn": 0})
	for i in 300:
		put({"what": "stump", "cell": Vector2i(i % 80, 40 + i / 80), "turn": 0})
	var move := Shifting.for_box(land.state, tiles)
	move.off = Vector2i.RIGHT
	var started := Time.get_ticks_usec()
	t.eq(lands(move), "", "")
	var took := (Time.get_ticks_usec() - started) / 1000.0
	print("a pub of %d things, among %d builds: %.1f ms" % [move.ids.size() + move.ats.size(), land.state.builds.size(), took])
	t.ok(took < 60.0, "%.1f ms" % took)
	t.eq(Shifting.work(land.state, move), maxi(2, ceili((move.ats.size() + 30 * 3) / 3.0)), "")
