extends "res://tests/helper.gd"

# Land saved before the plot was bigger grows when it's opened, with everything on it moved to the middle.

const BY := Vector2i(22, 0)


# As 0.4.1 would have saved it: 44 by 34, with no plot_size.
func _old_state() -> Dictionary:
	var floor_cell := Vector2i(5, 5)
	return {
		"number": 7, "day": 3, "hour": 9.0, "money": 10, "next_id": 6, "report": {}, "keeps": {},
		"wild": {Vector2i(0, 0): "gum", Vector2i(43, 33): "rock", Vector2i(12, 20): "grass"},
		"dents": {Vector2i(0, 0): 1},
		"floors": {floor_cell: {"what": "timber_floor", "drew": "Sam", "built": "Sam"}, Vector2i(6, 5): {"what": "timber_floor", "drew": "Sam", "built": "Sam"}},
		"roofs": {floor_cell: {"what": "gable", "of": "planks", "turn": 0, "by": "Sam"}},
		"walls": {Edges.between(floor_cell, Vector2i(6, 5)): {"what": "timber_window", "drew": "Sam", "built": "Sam"}},
		"plans": {Edges.of_cell(Vector2i(8, 8)): {"what": "timber_floor", "by": "Sam"}, Edges.between(Vector2i(8, 8), Vector2i(8, 9)): {"what": "timber_wall", "by": "Sam"}},
		"soil": {Vector2i(10, 10): {"what": "", "by": "Sam"}},
		"no_parking": {0: "Sam", 43: "Sam"},
		"builds": {
			1: {"what": "crate", "cell": Vector2i(2, 3), "turn": 0, "left": 0, "slots": []},
			2: {"what": "wireless", "cell": Vector2i(5, 5), "turn": 0, "left": 0, "at": Vector2(5.5, 5.0), "angle": 0, "ledge": Edges.between(floor_cell, Vector2i(6, 5))},
			3: {"what": "bench", "cell": Vector2i(30, 12), "turn": 0, "left": 0, "at": Vector2(30.5, 12.5), "angle": 30},
		},
		"wanted": {4: {"what": "crate", "cell": Vector2i(40, 30), "turn": 1, "by": "Sam"}, 5: {"what": "bench", "cell": Vector2i(1, 1), "turn": 0, "by": "Sam", "at": Vector2(1.5, 1.5), "angle": 10}},
		"people": {"Sam": {"bar": [], "out": {"at": Vector2(20.0, 0.5)}}, "Jo": {"bar": []}},
	}


func test_new_land_is_four_times_as_big(t):
	t.eq(Plot.SIZE, Plot.FIRST_SIZE * 2, "twice as long by the road and twice as deep")
	start()
	t.eq(land.state.plot_size, Plot.SIZE, "and says so")
	t.ok(not OldLand.is_old(land.state), "")
	var corners := {"left": Rect2i(0, 0, 22, 34), "right": Rect2i(66, 0, 22, 34), "back": Rect2i(0, 34, 88, 34)}
	for side in corners:
		t.ok(land.state.wild.keys().filter(func(cell): return corners[side].has_point(cell)).size() > 200, "bush all over, " + side)
	t.ok(Plot.START.x == Plot.SIZE.x / 2.0 + 0.5, "everyone starts by the road in the middle")
	t.ok(Plot.START_SPOTS.all(func(spot): return Plot.is_land(Vector2i(spot.floor()))), "")


func test_the_front_is_as_thick_as_it_was(t):
	# What grows by the road only depends on how far back it is, not on how deep the land is.
	var fresh := Plot.grow(7)
	var front: int = fresh.keys().filter(func(cell): return cell.y < 34 and fresh[cell] in ["gum", "wattle", "sapling", "log"]).size()
	var back: int = fresh.keys().filter(func(cell): return cell.y >= 34 and fresh[cell] in ["gum", "wattle", "sapling", "log"]).size()
	t.ok(back > front, "thickest at the back: %d against %d" % [back, front])


func test_everything_moves_to_the_middle(t):
	var state := _old_state()
	var places := {"Sam": {"position": Vector2(22.5, 4.5), "facing": 0.0}, "Jo": {"position": Vector2(1.0, -3.0), "facing": 1.0}}
	t.ok(OldLand.is_old(state), "")
	t.eq(OldLand.moves_by(state), BY, "half the new width along the road, none back from it")
	OldLand.grow(state, places)
	t.eq(state.plot_size, Plot.SIZE, "")
	for cell in [Vector2i(0, 0), Vector2i(43, 33), Vector2i(12, 20)]:
		t.eq(state.wild.get(cell + BY), {Vector2i(0, 0): "gum", Vector2i(43, 33): "rock", Vector2i(12, 20): "grass"}[cell], "the old bush is where it was on the land: %s" % cell)
	t.eq(state.dents, {Vector2i(22, 0): 1}, "")
	t.eq(state.floors.keys(), [Vector2i(27, 5), Vector2i(28, 5)], "")
	t.eq(state.roofs.keys(), [Vector2i(27, 5)], "")
	t.eq(state.walls.keys(), [Edges.between(Vector2i(27, 5), Vector2i(28, 5))], "walls are in half tiles")
	t.eq(state.plans.keys(), [Edges.of_cell(Vector2i(30, 8)), Edges.between(Vector2i(30, 8), Vector2i(30, 9))], "")
	t.eq(state.soil.keys(), [Vector2i(32, 10)], "")
	t.eq(state.no_parking, {22: "Sam", 65: "Sam"}, "")
	t.eq(state.builds[1].cell, Vector2i(24, 3), "")
	t.eq([state.builds[2].cell, state.builds[2].at, state.builds[2].ledge], [Vector2i(27, 5), Vector2(27.5, 5.0), Edges.between(Vector2i(27, 5), Vector2i(28, 5))], "on a window ledge")
	t.eq([state.builds[3].cell, state.builds[3].at, state.builds[3].angle], [Vector2i(52, 12), Vector2(52.5, 12.5), 30], "")
	t.eq([state.wanted[4].cell, state.wanted[5].cell, state.wanted[5].at], [Vector2i(62, 30), Vector2i(23, 1), Vector2(23.5, 1.5)], "")
	t.eq(state.people.Sam.out.at, Vector2(42.0, 0.5), "")
	t.eq([places.Sam.position, places.Jo.position], [Vector2(44.5, 4.5), Vector2(23.0, -3.0)], "and everyone in it")


# A string of lights hooked on a wall stays on that wall, and one between posts keeps its posts.
func test_strings_move_with_their_walls(t):
	var state := _old_state()
	var window := Edges.between(Vector2i(5, 5), Vector2i(6, 5))
	state.strings = {7: {"what": "string_lights", "from": 3, "to": window, "by": "Sam"}, 8: {"what": "string_lights", "from": 3, "to": 1, "by": "Sam"}}
	OldLand.grow(state)
	t.eq(state.strings[7].to, Edges.between(Vector2i(27, 5), Vector2i(28, 5)), "on the window where it is now")
	t.eq([state.strings[7].from, state.strings[8].from, state.strings[8].to], [3, 3, 1], "posts are ids, so they don't move")


func test_the_new_land_gets_fresh_bush(t):
	var state := _old_state()
	OldLand.grow(state)
	var was := Rect2i(BY, Plot.FIRST_SIZE)
	var old_cells: Array = state.wild.keys().filter(func(cell): return was.has_point(cell))
	t.eq(old_cells.size(), 3, "nothing new grows on the old land, even where it was cleared")
	var fresh := Plot.grow(7, BY)
	var new_cells: Array = state.wild.keys().filter(func(cell): return not was.has_point(cell))
	t.ok(new_cells.size() > 2000, "lots around it: %d" % new_cells.size())
	t.ok(new_cells.all(func(cell): return fresh.get(cell) == state.wild[cell] and Plot.is_land(cell)), "grown from its number, with the patches lined up with the old land's")
	for side in [Rect2i(0, 0, 22, 34), Rect2i(66, 0, 22, 34), Rect2i(0, 34, 88, 34)]:
		t.ok(new_cells.any(func(cell): return side.has_point(cell)), "both ends and the back: %s" % side)


func test_growing_twice_does_nothing(t):
	var state := _old_state()
	OldLand.grow(state)
	var once := state.duplicate(true)
	var places := {"Sam": {"position": Vector2(44.5, 4.5)}}
	OldLand.grow(state, places)
	t.eq(state, once, "")
	t.eq(places.Sam.position, Vector2(44.5, 4.5), "")


func test_an_old_save_opens_moved(t):
	start([SAM])
	var save := land.saved()
	# Put back as it was before, all 22 tiles to the left on the smaller land.
	var old := _old_state()
	var state: Dictionary = save.state
	for field in old:
		if not field in ["people", "report", "keeps", "day", "hour", "money"]:
			state[field] = old[field]
	state.erase("plot_size")
	state.erase("gave_tank")
	land = Homestead.new(state, save.today)
	t.eq(land.state.plot_size, Plot.SIZE, "")
	t.eq(land.state.builds[1].cell, Vector2i(24, 3), "")
	t.ok(Carpentry.is_sound(land.state), "buildings are still whole")
	t.eq(land.state.no_parking, {22: "Sam", 65: "Sam"}, "marks stay on the land")
	var tank: Array = land.state.builds.values().filter(func(one): return one.what == "tank")
	t.eq(tank.size(), 1, "the starter tank is given in the middle too")
	t.ok(tank[0].cell.distance_to(Water.STARTER_CELL) < 6.0, "near where new land has it: %s" % tank[0].cell)
