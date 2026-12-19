extends "res://tests/build_main.gd"

# A planned move as everyone's screen hears it: a whole shed's changes drawn again once, and a note when one's off.


func hear_all() -> void:
	for change in land.take_changes():
		main._on_changed(change)


func shed(at: Vector2i) -> Dictionary:
	var tiles := Rect2i(at, Vector2i(3, 3))
	for cell in Plot.cells(tiles):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
		for side in Plot.SIDES:
			var edge := Edges.between(cell, cell + side)
			if not tiles.has_point(cell + side):
				land.state.walls[edge] = {"what": "timber_wall", "drew": SAM, "built": SAM}
	put_build("crate", at + Vector2i(1, 1))
	var move := Shifting.for_box(land.state, tiles)
	move.erase("plans")
	move.erase("wants")
	return move


func test_a_moved_shed_is_drawn_again_once(t):
	await open_main()
	var at := Vector2i(Plot.START) + Vector2i(-6, 4)
	var move := shed(at)
	move.off = Vector2i(0, 4)
	hear_all()
	await frames()
	for change in Shifting.changes(land.state, SAM, move):
		land.change(change)
	var changes := land.take_changes()
	t.ok(changes.size() > 40, "a lot of changes")
	for change in changes:
		main._on_changed(change)
	t.ok(main._walls_are_old, "waiting to be drawn again")
	await frames(1)
	t.ok(not main._walls_are_old, "drawn again the next frame")
	t.ok(land.state.floors.has(at + move.off), "")
	land.change({"do": "move_off", "id": 5, "of": "Crate"})
	hear_all()
	t.ok(main.around.news.showing().has("The move of Crate is off: something in it went"), str(main.around.news.showing()))
	close_main()
