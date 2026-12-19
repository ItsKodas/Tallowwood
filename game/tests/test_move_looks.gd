extends "res://tests/build_main.gd"

# Planned moves on everyone's screen: the ghosts of the builds where they're going, in the planner's colour, outlines of the
# pieces, and a line back to where it all is now. Drawn from the changes every PC hears, and from the land on joining.

const AT := Vector2i(30, 20)
const FAR := Vector2i(0, 6)
const BOX := Rect2i(AT, Vector2i(3, 3))
const LANDS := Rect2i(AT + FAR, Vector2i(3, 3))

var radio: int


func clear_round(rect: Rect2i) -> void:
	for cell in land.state.wild.keys():
		if rect.grow(4).has_point(cell):
			land.state.wild.erase(cell)


# A 3x3 room of Sam's with a crate in it and a wireless on the crate, put straight into the land.
func shed() -> int:
	clear_round(Rect2i(AT, Vector2i(3, 3 + FAR.y)))
	for cell in Plot.cells(BOX):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
		for side in Plot.SIDES:
			var edge := Edges.between(cell, cell + side)
			if not BOX.has_point(cell + side) and not land.state.walls.has(edge):
				land.state.walls[edge] = {"what": "timber_wall", "drew": SAM, "built": SAM}
	var crate := put_build("crate", AT + Vector2i.ONE)
	radio = on_top("wireless", crate)
	return crate


func on_top(what: String, table: int) -> int:
	var id: int = land.state.next_id
	var at := Vector2(land.state.builds[table].cell) + Vector2(0.5, 0.5)
	land.change({"do": "build", "id": id, "build": Tops.riding(what, {"on": table, "at": at}, 0).merged({"left": 0, "by": SAM})})
	return id


func hear_all() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func test_a_planned_move_shows_to_everyone(t):
	await open_main()
	var crate := shed()
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", Shifts.box_request(land.state, BOX, FAR)), "", "planned")
	hear_all()
	var looks: MoveLooks = main._move_looks
	t.ok(not looks.has(id), "drawn once a frame, not as each change comes in")
	await frames()
	t.ok(looks.has(id), "drawn")
	var shown := looks.shown(id)
	t.eq(shown.colour, Folks.colour_of(land.state.people[SAM]), "in the planner's colour")
	t.eq(shown.ghosts, [Plot.middle_of(Shifting.shifted(land.state.builds[crate], FAR)), Plot.middle_of(Shifting.shifted(land.state.builds[radio], FAR))], "the crate's ghost where it's going, and the wireless on it")
	t.eq([shown.floors, shown.walls], [9, 12], "every piece outlined")
	# Its outline runs round where it lands, the walls half their thickness over the edge.
	var round: Rect2 = shown.bounds.grow(-MoveLooks.WALL_THICK / 2.0)
	t.near(round.position.distance_to(Vector2(LANDS.position)) + round.end.distance_to(Vector2(LANDS.end)), 0.0, "outlined where it lands")
	t.eq(shown.line, [Plot.middle(BOX), Plot.middle(LANDS)], "a line from where it is to where it's going")
	t.ok(looks.get_child_count() > 0, "")
	var drawn := looks.get_child(0)
	put_build("crate", AT + Vector2i(-6, 0))
	hear_all()
	await frames()
	t.eq(looks.get_child(0), drawn, "something else built isn't a reason to draw it again")
	land.stand(SAM, Vector2(AT) + Vector2(1.5, 4.0))
	land._time += 1.0
	t.eq(land.request(SAM, "work_move", {"id": id}), "", "a swing")
	hear_all()
	await frames()
	t.eq(looks.get_child(0), drawn, "nor is a swing at it")
	# Turned where it is, its ghost turns too.
	land.change({"do": "build", "id": crate, "build": land.state.builds[crate].merged({"turn": 1}, true)})
	hear_all()
	await frames()
	t.eq(looks.shown(id).turns[0], 1, "drawn again when what's in it changes")
	drawn = looks.get_child(0)
	# As a move is made, the host sends its builds a chunk at a time, before the news it's made: none of them draws it again
	# halfway.
	var there: Dictionary = Shifting.shifted(land.state.builds[crate], FAR)
	looks.heard({"do": "build", "id": crate, "build": there, "moved": true}, land.state)
	looks.heard({"do": "piece", "at": Edges.of_cell(AT), "moved": true}, land.state)
	await frames()
	t.eq(looks.get_child(0), drawn, "nor are the builds of a move as it's made")
	# Its paint is cut away indoors, as everything else is.
	Blocks.cut_away(null, 0.7)
	t.near(MoveLooks.ghost_paint(shown.colour).get_shader_parameter("shut"), 0.7, "its ghosts cut away indoors")
	t.near(MoveLooks.outline_paint(shown.colour).get_shader_parameter("shut"), 0.7, "and its outline")
	# Sam picks another colour, and it's drawn in that.
	var look: Dictionary = land.state.people[SAM].get("look", {})
	var colour := "purple" if look.get("color") != "purple" else "red"
	land.change({"do": "person", "name": SAM, "person": land.state.people[SAM].merged({"look": look.merged({"color": colour}, true)}, true)})
	hear_all()
	await frames()
	t.eq(looks.shown(id).colour, PlainLook.PEOPLE[colour], "drawn again in the planner's new colour")
	# On my jobs, a diamond on it, as on a plan.
	press(KEY_B)
	await frames()
	main.worker.jobs.add_batch(land.state, [{"kind": Jobs.SHIFT, "place": {"move": id}}], main.folks.spot)
	await frames()
	t.eq(main._wishes.job_marks(), [Plot.middle(BOX)], "a mark on my job, at the end I work first, packing it up")
	main.worker.jobs.clear()
	await frames()
	t.eq(main._wishes.job_marks(), [], "")
	# Called off, it goes.
	t.eq(land.request(SAM, "call_off_move", {"id": id}), "", "")
	hear_all()
	await frames()
	t.ok(not looks.has(id), "gone when it's called off")
	t.eq(looks.get_child_count(), 0, "with nothing left behind")
	press(KEY_B)
	close_main()


func test_one_build_moved_by_its_ghost(t):
	await open_main()
	var spot := Vector2i(main.folks.spot.floor())
	clear_round(Rect2i(spot, Vector2i.ONE))
	var crate := put_build("crate", spot + Vector2i(2, 0))
	var wireless := on_top("wireless", crate)
	land.stand(SAM, main.folks.spot)
	var id: int = land.state.next_id
	var to := {"cell": spot + Vector2i(2, 2), "turn": 1}
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "to": to}), "", "planned")
	hear_all()
	await frames()
	var shown: Dictionary = main._move_looks.shown(id)
	t.eq(shown.ghosts.size(), 2, "its ghost, and the wireless riding on it")
	t.eq(shown.ghosts[0], Plot.middle_of(Shifting.placed(land.state.builds[crate], to)), "its ghost where it's going")
	t.eq(shown.turns[0], 1, "turned as it'll go")
	t.eq([shown.floors, shown.walls], [0, 0], "no pieces")
	t.eq(shown.line.size(), 2, "and a line")
	# Packed up and set up, it's moved, and its ghost goes.
	for end in 2:
		land._time += 1.0
		t.eq(land.request(SAM, "work_move", {"id": id}), "", "a swing")
	t.ok(not land.state.moves.has(id), "moved")
	t.eq(shown.ghosts, [Plot.middle_of(land.state.builds[crate]), Plot.middle_of(land.state.builds[wireless])], "the ghosts were where they went")
	hear_all()
	await frames()
	t.ok(not main._move_looks.has(id), "gone when it's made")
	t.eq(main._move_looks.get_child_count(), 0, "")
	close_main()


func test_a_joiner_sees_the_moves_already_planned(t):
	await open_main()
	shed()
	var id: int = land.state.next_id
	t.eq(land.request(SAM, "plan_move", Shifts.box_request(land.state, BOX, FAR)), "", "planned")
	# Nobody heard it: it's in the land as I join.
	land.take_changes()
	main._on_joined(Plot.START, 0.0)
	await frames()
	t.ok(main._move_looks.has(id), "drawn from the land")
	t.eq(main._move_looks.shown(id).floors, 9, "")
	close_main()
