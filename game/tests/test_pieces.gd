extends "res://tests/helper.gd"

# How the places in a building are named, and what a drag lays out.


func test_edges_have_one_name(t):
	for cell in [Vector2i(3, 4), Vector2i(0, 0), Vector2i(-2, 5)]:
		t.eq(Edges.cell_of(Edges.of_cell(cell)), cell, "")
		for side in Plot.SIDES:
			var edge := Edges.between(cell, cell + side)
			t.eq(edge, Edges.between(cell + side, cell), "the same from both sides")
			t.ok(Edges.is_edge(edge) and not Edges.is_cell(edge), "")
			t.ok(edge in Edges.around(cell) and edge in Edges.around(cell + side), "")
			var both := Edges.sides(edge)
			t.ok(cell in both and cell + side in both and both[0] < both[1], "%s has %s" % [edge, both])


func test_nearest_edge(t):
	var cell := Vector2i(3, 4)
	for side in Plot.SIDES:
		t.eq(Edges.nearest(Vector2(cell) + Vector2.ONE * 0.5 + Vector2(side) * 0.4), Edges.between(cell, cell + side), str(side))


func test_a_room(t):
	var from := Edges.of_cell(Vector2i(10, 10))
	var to := Edges.of_cell(Vector2i(15, 14))
	var floors := Pieces.laid("timber_floor", from, to, true)
	var walls := Pieces.laid("timber_wall", to, from, true)
	t.eq([floors.size(), walls.size()], [30, 22], "six by five")
	var once := {}
	for at in walls:
		once[at] = true
		t.eq(Edges.sides(at).filter(func(cell): return Edges.of_cell(cell) in floors).size(), 1, "on the outside")
	t.eq(once.size(), 22, "none twice")


func test_a_line_stays_straight(t):
	var from := Edges.between(Vector2i(10, 10), Vector2i(11, 10))
	var line := Pieces.laid("stone_wall", from, from + Vector2i(7, 8), false)
	t.eq(line.size(), 5, "")
	t.ok(line.all(func(at): return at.x == from.x and Edges.is_edge(at)), "all in one row")
	t.eq(Pieces.laid("stone_wall", from, from - Vector2i(3, 4), false).size(), 3, "the other way")
	t.eq(Pieces.laid("door", from, from + Vector2i(0, 8), true), [from], "one door at a time")


func test_clear_lines(t):
	var walls := {Edges.between(Vector2i(4, 4), Vector2i(5, 4)): true}
	t.ok(not Edges.is_clear(Vector2(4.5, 4.5), Vector2(5.5, 4.5), walls), "through it")
	t.ok(not Edges.is_clear(Vector2(5.5, 4.2), Vector2(4.5, 4.8), walls), "slanting, from the other side")
	t.ok(not Edges.is_clear(Vector2(4.5, 4.97), Vector2(5.5, 5.07), walls), "past its very end")
	t.ok(Edges.is_clear(Vector2(4.5, 5.5), Vector2(5.5, 5.5), walls), "beside it")
	t.ok(Edges.is_clear(Vector2(4.8, 3.5), Vector2(4.8, 6.5), walls), "along it")
	t.ok(Edges.is_clear(Vector2(4.5, 4.5), Vector2(4.5, 4.5), walls), "nowhere")


# An L: the camera looks from high x and low y, so walls on those sides come down, and only round this building.
func test_which_walls_drop(t):
	var floors := {}
	for cell in [Vector2i(5, 5), Vector2i(6, 5), Vector2i(5, 6), Vector2i(20, 20)]:
		floors[cell] = {"what": "timber_floor"}
	var building := Houses.building_of({"floors": floors}, Vector2i(6, 5))
	t.eq(building.size(), 3, "not the one over there")
	t.eq(Houses.building_of({"floors": floors}, Vector2i(0, 0)), {}, "")
	for wall in [[Vector2i(6, 5), Vector2i.RIGHT, true], [Vector2i(5, 5), Vector2i.UP, true], [Vector2i(5, 6), Vector2i.RIGHT, true],
		[Vector2i(5, 5), Vector2i.LEFT, false], [Vector2i(5, 6), Vector2i.DOWN, false], [Vector2i(6, 5), Vector2i.DOWN, false],
		[Vector2i(5, 5), Vector2i.RIGHT, true], [Vector2i(20, 20), Vector2i.UP, false]]:
		t.eq(Houses.hides(Edges.between(wall[0], wall[0] + wall[1]), building), wall[2], str(wall))


func test_nonsense_lays_nothing(t):
	var corner := Vector2i(20, 20)
	for what in Things.PIECES:
		for from in [corner, Vector2i(-40, 3), Vector2i(9999, 1), Vector2i(-2147483648, 2147483647)]:
			t.eq(Pieces.laid(what, from, corner, true).size(), 0, "%s from %s" % [what, from])
		t.ok(Pieces.laid(what, Edges.of_cell(Vector2i(2, 2)), Vector2i(2147483647, 2147483647), true).size() <= Plot.SIZE.x * Plot.SIZE.y, "never off the land")
	t.eq(Pieces.laid("timber_floor", Vector2i(21, 20), corner, true).size(), 0, "no floor on an edge")
	t.eq(Pieces.laid("timber_wall", Vector2i(21, 21), corner, false).size(), 0, "nor a wall in the middle of a tile")
