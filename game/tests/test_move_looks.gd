extends "res://tests/build_main.gd"

# Planned moves on everyone's screen: the ghosts of the builds where they're going, in the planner's colour, outlines of the
# pieces, and a line back to where it all is now. Drawn from the changes every PC hears, and from the land on joining.

const AT := Vector2i(30, 20)
const FAR := Vector2i(0, 6)
const BOX := Rect2i(AT, Vector2i(3, 3))


func clear_round(rect: Rect2i) -> void:
	for cell in land.state.wild.keys():
		if rect.grow(4).has_point(cell):
			land.state.wild.erase(cell)


# A 3x3 room of Sam's with a crate in it, put straight into the land.
func shed() -> int:
	clear_round(Rect2i(AT, Vector2i(3, 3 + FAR.y)))
	for cell in Plot.cells(BOX):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
		for side in Plot.SIDES:
			var edge := Edges.between(cell, cell + side)
			if not BOX.has_point(cell + side) and not land.state.walls.has(edge):
				land.state.walls[edge] = {"what": "timber_wall", "drew": SAM, "built": SAM}
	return put_build("crate", AT + Vector2i.ONE)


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
	t.eq(shown.ghosts, [Plot.middle_of(Shifting.shifted(land.state.builds[crate], FAR))], "the crate's ghost where it's going")
	t.eq([shown.floors, shown.walls], [9, 12], "every piece outlined")
	t.eq(shown.line, [Plot.middle(BOX), Plot.middle(Rect2i(AT + FAR, Vector2i(3, 3)))], "a line from where it is to where it's going")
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
	t.eq(looks.shown(id).turns, [1], "drawn again when what's in it changes")
	# On my jobs, a diamond on it, as on a plan.
	press(KEY_B)
	await frames()
	main.worker.jobs.add_batch(land.state, [{"kind": Jobs.SHIFT, "place": {"move": id}}], main.folks.spot)
	await frames()
	t.eq(main._wishes.job_marks(), [Plot.middle(Rect2i(AT + FAR, Vector2i(3, 3)))], "a mark on my job, where it's going")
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
	land.stand(SAM, main.folks.spot)
	var id: int = land.state.next_id
	var to := {"cell": spot + Vector2i(2, 2), "turn": 1}
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "to": to}), "", "planned")
	hear_all()
	await frames()
	var shown: Dictionary = main._move_looks.shown(id)
	t.eq(shown.ghosts, [Plot.middle_of(Shifting.placed(land.state.builds[crate], to))], "its ghost where it's going")
	t.eq(shown.turns, [1], "turned as it'll go")
	t.eq([shown.floors, shown.walls], [0, 0], "no pieces")
	t.eq(shown.line.size(), 2, "and a line")
	# Packed up and set up, it's moved, and its ghost goes.
	for end in 2:
		land._time += 1.0
		t.eq(land.request(SAM, "work_move", {"id": id}), "", "a swing")
	t.ok(not land.state.moves.has(id), "moved")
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
