extends "res://tests/build_main.gd"

# In Build, what you mark becomes your character's jobs: plans you put down, plans already there, and what you take down.
# In Plan, nothing does. Sam has nothing to build with here, so jobs that cost something wait on the list.

# Where the pointer is on the ground. Walls are found on the screen, so the pointer goes there too.
var _under := [Vector2.ZERO]
var _was_size := Vector2i.ZERO


func begin() -> void:
	var window := (Engine.get_main_loop() as SceneTree).root
	_was_size = window.size
	await open_main()
	# Set after the game opens, which puts the window back as it was saved the first time.
	window.size = Vector2i(1280, 720)
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, main.folks.spot + Vector2(0.0, 3.0))
	for cell in land.state.wild.keys():
		land.change({"do": "wild", "cell": cell, "what": ""})
	tell()
	main.hands.ground_under = func(_pointer: Vector2) -> Vector2: return _under[0]
	main.hands.line_of = func(_pointer: Vector2) -> Array: return []
	press(KEY_B)
	main.build_mode.set_side(true)
	# Till the window's its new size and the camera's settled, so where things are on screen stays put.
	for i in 30:
		if main.get_viewport().get_visible_rect().size == Vector2(1280, 720):
			break
		await frames()
	await frames(10)


func finish() -> void:
	_mouse(false)
	close_main()
	(Engine.get_main_loop() as SceneTree).root.size = _was_size


func tell() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


# A tile near Sam, by how far across and down from where Sam stands.
func near(across: int, down: int) -> Vector2i:
	return Vector2i(main.folks.spot.floor()) + Vector2i(across, down)


func point_at(ground: Vector2, high := 0.0) -> void:
	_under[0] = ground
	main._pointer = main.screen.on_screen(Vector3(ground.x, high, ground.y))
	assert(not main.tray.covers(main._pointer), "the pointer's on the land: %s" % ground)


# Whether a tile's middle is on the land on screen, clear of the tray.
func is_seen(cell: Vector2i) -> bool:
	var at := main.screen.on_screen(Vector3(cell.x + 0.5, 0.0, cell.y + 0.5))
	return main.get_viewport().get_visible_rect().grow(-20.0).has_point(at) and not main.tray.covers(at) and not main.job_sheet.covers(at)


# A tile further than my character's reach whose neighbours by these steps are all on screen too.
func far_seen(steps: Array) -> Vector2i:
	for far in range(9, 16):
		for x in range(-far, far + 1):
			for y in range(-far, far + 1):
				var cell := near(x, y)
				var on_land := Rect2i(Vector2i(1, 1), Plot.SIZE - Vector2i(2, 2)).has_point(cell)
				if on_land and Vector2(x, y).length() >= far and steps.all(func(step): return is_seen(cell + step)) and is_seen(cell):
					return cell
	assert(false, "nowhere far is on screen")
	return near(0, 0)


func point_at_cell(cell: Vector2i) -> void:
	point_at(Vector2(cell) + Vector2.ONE * 0.5)


func point_at_wall(at: Vector2i) -> void:
	point_at(Edges.middle(at), 0.3)


func _mouse(is_down: bool) -> void:
	var button := InputEventMouseButton.new()
	button.button_index = MOUSE_BUTTON_LEFT
	button.pressed = is_down
	# Where the pointer is, or main would take it to the corner.
	button.position = main._pointer
	button.global_position = main._pointer
	Input.parse_input_event(button)
	Input.flush_buffered_events()
	main.hands.press(is_down)


func click() -> void:
	_mouse(true)
	await frames(1)
	_mouse(false)
	await frames(1)
	tell()
	await frames(1)
	tell()


func drag_to(ground: Vector2) -> void:
	_mouse(true)
	await frames(1)
	point_at(ground)
	await frames(2)
	_mouse(false)
	await frames(1)
	tell()
	await frames(1)
	tell()
	await frames(1)


func kinds() -> Array:
	return main.worker.jobs.list.map(func(job): return job.kind)


func places() -> Array:
	return main.worker.jobs.list.map(func(job): return job.place.get("at", job.place.get("cell")))


func plan_floor(cell: Vector2i, by := JO) -> Vector2i:
	land.change({"do": "plans", "what": "timber_floor", "by": by, "list": [Edges.of_cell(cell)]})
	return Edges.of_cell(cell)


func test_plan_never_adds_a_job(t):
	await begin()
	main.build_mode.set_side(false)
	main.tray.picked.emit("crate")
	point_at_cell(near(4, 3))
	await click()
	t.eq(land.state.wanted.size(), 1, "the crate is planned")
	main.tray.piece_picked.emit("timber_floor")
	point_at_cell(near(4, 5))
	await click()
	t.ok(land.state.plans.has(Edges.of_cell(near(4, 5))), "and the floor")
	var friends := plan_floor(near(-4, 4))
	tell()
	main.build_mode.pick_tool(BuildMode.PLACE)
	point_at_cell(near(-4, 4))
	await click()
	main.build_mode.pick_tool(BuildMode.TAKE_DOWN)
	var id := put_build("crate", near(-6, -1))
	tell()
	point_at_cell(near(-6, -1))
	await click()
	t.eq(main.worker.jobs.list, [], "never a job")
	t.ok(land.state.plans.has(friends) and land.state.builds.has(id), "")
	finish()


func test_build_click_on_a_friends_plan_adds_it(t):
	await begin()
	var at := plan_floor(near(4, 3))
	land.request(JO, "want", {"what": "crate", "cell": near(-4, 3), "turn": 0})
	tell()
	point_at_cell(near(4, 3))
	await click()
	t.eq(kinds(), [Jobs.PIECE], "")
	t.eq(places(), [at], "")
	point_at_cell(near(-4, 3))
	await click()
	t.eq(kinds(), [Jobs.PIECE, Jobs.WANT], "the planned crate too")
	finish()


func test_build_drag_over_plans_adds_one_batch(t):
	await begin()
	var far := plan_floor(near(6, 3))
	var middle := plan_floor(near(4, 3))
	var close := plan_floor(near(2, 3))
	tell()
	main.tray.piece_picked.emit("timber_floor")
	main.hands.pick_shape(Drafting.LINE)
	point_at_cell(near(6, 3))
	await drag_to(Vector2(near(2, 3)) + Vector2.ONE * 0.5)
	var between := [Edges.of_cell(near(3, 3)), Edges.of_cell(near(5, 3))]
	t.eq(places(), [close, between[0], middle, between[1], far], "the three there and the two new between, nearest first")
	finish()


func test_line_drag_becomes_jobs(t):
	await begin()
	main.tray.piece_picked.emit("timber_wall")
	main.hands.pick_shape(Drafting.LINE)
	var from := Edges.between(near(2, 3), near(2, 4))
	var to := Edges.between(near(5, 3), near(5, 4))
	point_at_wall(from)
	await drag_to(Edges.middle(to))
	var laid := Pieces.laid("timber_wall", from, to, false)
	t.eq(land.state.plans.size(), laid.size(), "planned")
	t.eq(kinds().size(), laid.size(), "and every one's a job")
	t.ok(kinds().all(func(kind): return kind == Jobs.PIECE), "")
	t.eq(places().size(), laid.size(), "")
	finish()


# C swaps the kind part-way through a line, and the whole line is the new kind.
func test_c_mid_drag_keeps_the_line(t):
	PieceKinds.forget()
	await begin()
	main.build_mode.pick("timber_wall", true)
	main.hands.pick_shape(Drafting.LINE)
	var from := Edges.between(near(2, 3), near(2, 4))
	var to := Edges.between(near(5, 3), near(5, 4))
	point_at_wall(from)
	_mouse(true)
	await frames(1)
	point_at(Edges.middle(to), 0.3)
	await frames(2)
	press(KEY_C)
	await frames(2)
	t.eq(main.hands.what, "stone_wall", "swapped part-way")
	t.ok(main.hands.drafting.is_dragging(), "and the drag goes on")
	_mouse(false)
	await frames(1)
	tell()
	await frames(2)
	tell()
	var laid := Pieces.laid("stone_wall", from, to, false)
	t.eq(land.state.plans.size(), laid.size(), "as many planned as without the C")
	t.ok(land.state.plans.values().all(func(plan): return plan.what == "stone_wall"), "and all stone")
	finish()


# Paint is the default drag: the places before C are timber, the ones after are stone, and none is lost or doubled.
func test_c_mid_paint_drag_changes_only_the_rest(t):
	PieceKinds.forget()
	await begin()
	main.build_mode.pick("timber_wall", true)
	main.hands.pick_shape(Drafting.PAINT)
	var edges := [2, 3, 4, 5, 6, 7].map(func(x): return Edges.between(near(x, 3), near(x, 4)))
	point_at_wall(edges[0])
	_mouse(true)
	await frames(2)
	for i in range(1, 3):
		point_at_wall(edges[i])
		await frames(3)
	press(KEY_C)
	await frames(2)
	t.eq(main.hands.what, "stone_wall", "swapped part-way")
	t.ok(main.hands.drafting.is_dragging(), "and the drag goes on")
	for i in range(3, edges.size()):
		point_at_wall(edges[i])
		await frames(3)
	_mouse(false)
	await frames(1)
	tell()
	await frames(2)
	tell()
	var made := {}
	for at in land.state.plans:
		made[at] = made.get(at, []) + [land.state.plans[at].what]
	t.eq(made.size(), edges.size(), "a plan on every place, none doubled: %s" % [made])
	for i in edges.size():
		t.eq(made.get(edges[i], []), ["timber_wall" if i < 3 else "stone_wall"], "place %d" % i)
	finish()


# A click on a chip of the shape in my hand changes what I draw, as C does, and the holding card follows.
func test_a_chip_click_changes_what_i_am_drawing(t):
	PieceKinds.forget()
	await begin()
	main.tray.open_category(BuildTray.BUILDINGS)
	await frames(3)
	var wall: Variant = main.tray.tiles().filter(func(tile): return tile.title() == "Wall")[0]
	var floor_card: Variant = main.tray.tiles().filter(func(tile): return tile.title() == "Floor")[0]
	# With nothing in hand, a chip only picks.
	main.hands.stop()
	click_on(wall, wall.chip_rect(1).get_center())
	await frames(3)
	t.ok(main.hands.mode != Hands.DRAWING, "a chip click with nothing in hand doesn't start drawing")
	t.eq(wall.what, "stone_wall", "but it picks")
	PieceKinds.forget()
	wall.set_kind("timber_wall")
	main.build_mode.pick("timber_wall", true)
	await frames(3)
	t.eq(main.hands.mode, Hands.DRAWING, "drawing timber walls")
	click_on(floor_card, floor_card.chip_rect(1).get_center())
	await frames(3)
	t.eq(main.hands.what, "timber_wall", "another shape's chip leaves my hand alone")
	click_on(wall, wall.chip_rect(1).get_center())
	await frames(3)
	t.eq(main.hands.what, "stone_wall", "my hand follows the chip")
	t.eq(main.tray.card().lit_chip(), 1, "and so does the holding card")
	t.eq(main.tray.card().name_text(), "Stone wall", "")
	finish()


func test_drag_over_friend_walls_and_new_floors_puts_floors_first(t):
	await begin()
	var low := near(2, 3)
	var high := near(4, 5)
	for at in Pieces.laid("timber_wall", Edges.of_cell(low), Edges.of_cell(high), true):
		land.change({"do": "plans", "what": "timber_wall", "by": JO, "list": [at]})
	tell()
	var walls: int = land.state.plans.size()
	main.tray.piece_picked.emit("timber_floor")
	main.hands.pick_shape(Drafting.AREA)
	point_at_cell(low)
	await drag_to(Vector2(high) + Vector2.ONE * 0.5)
	t.eq(kinds().size(), walls + 9, "Jo's walls and the nine new floors")
	var floors := main.worker.jobs.list.slice(0, 9)
	t.ok(floors.all(func(job): return Edges.is_cell(job.place.at)), "floors first: %s" % [places()])
	finish()


func test_drag_over_only_existing_plans_still_adds_them(t):
	await begin()
	for cell in Plot.cells(Rect2i(near(2, 3), Vector2i(2, 2))):
		plan_floor(cell)
	tell()
	main.tray.piece_picked.emit("timber_floor")
	main.hands.pick_shape(Drafting.AREA)
	point_at_cell(near(2, 3))
	await drag_to(Vector2(near(3, 4)) + Vector2.ONE * 0.5)
	t.eq(kinds().size(), 4, "nothing new to plan, and still all four")
	finish()


func test_click_on_half_built_finishes_it(t):
	await begin()
	var id: int = land.state.next_id
	var here := far_seen([])
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": here, "turn": 0, "left": 2, "by": JO}})
	tell()
	point_at_cell(here)
	await click()
	t.eq(kinds(), [Jobs.FINISH], "")
	finish()


func test_area_takedown_skips_friends_builds(t):
	await begin()
	# Far enough that my character's still walking when they're looked at.
	var here := far_seen([Vector2i(1, 0)])
	var mine := put_build("crate", here)
	var jos: int = land.state.next_id
	land.change({"do": "build", "id": jos, "build": {"what": "crate", "cell": here + Vector2i(1, 0), "turn": 0, "left": 0, "by": JO}})
	tell()
	main.build_mode.pick_tool(BuildMode.TAKE_DOWN)
	main.hands.pick_shape(Drafting.AREA)
	point_at_cell(here)
	await drag_to(Vector2(here + Vector2i(1, 0)) + Vector2.ONE * 0.5)
	t.eq(kinds(), [Jobs.TAKE_DOWN], "only mine")
	t.eq(main.worker.jobs.list[0].place.cell, here, "")
	t.ok(land.state.builds.has(jos) and land.state.builds.has(mine), "")
	main.hands.pick_shape(Drafting.PAINT)
	point_at_cell(here + Vector2i(1, 0))
	await click()
	t.eq(kinds(), [Jobs.TAKE_DOWN, Jobs.TAKE_DOWN], "a click takes a friend's")
	finish()


func test_clearing_a_friends_area_is_one_job(t):
	await begin()
	var mine := plan_floor(near(2, 6), SAM)
	for cell in Plot.cells(Rect2i(near(2, 3), Vector2i(3, 2))):
		plan_floor(cell)
	tell()
	main.build_mode.pick_tool(BuildMode.TAKE_DOWN)
	main.hands.pick_shape(Drafting.AREA)
	point_at_cell(near(2, 3))
	await drag_to(Vector2(near(4, 6)) + Vector2.ONE * 0.5)
	t.eq(kinds(), [Jobs.UNPLAN], "one job for Jo's six")
	t.eq(main.worker.jobs.list[0].place.who, JO, "")
	t.ok(not land.state.plans.has(mine), "my own cleared at once")
	t.eq(land.state.plans.size(), 6, "Jo's wait for my character")
	finish()


func right_click() -> void:
	for is_down in [true, false]:
		var button := InputEventMouseButton.new()
		button.button_index = MOUSE_BUTTON_RIGHT
		button.pressed = is_down
		button.position = main._pointer
		button.global_position = main._pointer
		main._unhandled_input(button)
		await frames(1)


# Picked up from anywhere in Build; put down out of reach, it's a job to carry it there, with a ghost where it's going.
func test_move_tool_carries_far_things(t):
	await begin()
	var here := far_seen([Vector2i(0, 2)])
	var far := put_build("crate", here)
	tell()
	main.build_mode.pick_tool(BuildMode.MOVE)
	await frames()
	t.ok(main.hands.reach_ring_shows(), "the ring still shows my reach")
	point_at_cell(here)
	await frames()
	t.eq(main.hands.note, "Click to move it", "")
	await click()
	t.eq([main.hands.mode, main.hands.moving], [Hands.MOVING, far], "taken hold of from afar")
	point_at_cell(here + Vector2i(0, 2))
	await frames()
	await click()
	t.eq(main.hands.mode, "", "put down")
	t.eq(kinds(), [Jobs.MOVE], "a job to carry it")
	t.eq(land.state.builds[far].cell, here, "it hasn't moved yet")
	var job: Dictionary = main.worker.jobs.list[0] if not main.worker.jobs.list.is_empty() else {}
	t.eq(job.get("place", {}).get("to", {}).get("cell"), here + Vector2i(0, 2), "")
	t.eq(JobSheet.name_of(land.state, job) if not job.is_empty() else "", "Move Crate", "on the clipboard")
	await frames()
	t.eq(main._wishes.move_ghosts(), [job.place.to] if not job.is_empty() else [], "a ghost where it's going")
	t.ok(Plot.middle_of(job.place.to) in main._job_spots() if not job.is_empty() else false, "with my mark on it")
	finish()


# A right click on something takes hold of it, whatever tool's picked. Close by, it moves at once.
func test_right_click_moves(t):
	await begin()
	var close := put_build("crate", near(2, 2))
	tell()
	main.build_mode.pick("timber_floor", true)
	point_at_cell(near(2, 2))
	await frames()
	await right_click()
	t.eq([main.hands.mode, main.hands.moving], [Hands.MOVING, close], "taken hold of")
	point_at_cell(near(3, 3))
	await frames(2)
	await click()
	t.eq(land.state.builds[close].cell, near(3, 3), "moved at once")
	t.eq(main.worker.jobs.list, [], "never a job")
	var heard := []
	main.hands.said.connect(func(text: String) -> void: heard.append(text))
	main.build_mode.set_side(false)
	point_at_cell(near(3, 3))
	await frames()
	await right_click()
	t.eq(main.hands.mode, "", "never on the Plan side")
	t.ok(Hands.SWITCH_TO_MOVE in heard, "%s" % [heard])
	finish()


# My character walks over, picks it up, carries it there and sets it down. It rides along while carried.
func test_carrying_it_there(t):
	await begin()
	var here := far_seen([Vector2i(0, 2)])
	var crate := put_build("crate", here)
	tell()
	var to := Jobs.place_of(land.state.builds[crate]).merged({"cell": here + Vector2i(0, 2)}, true)
	main.worker.add(Jobs.MOVE, Jobs.place_of(land.state.builds[crate]).merged({"to": to}), main.folks.spot)
	var rode := false
	for i in 3000:
		await frames(1)
		tell()
		if land.state.get("carrying", {}).get(SAM, 0) == crate:
			var node: Node3D = main._builds._drawn[crate].node
			rode = rode or Vector2(node.global_position.x, node.global_position.z).distance_to(main.folks.spot) < 1.0
		if land.state.builds[crate].cell == to.cell:
			break
	t.eq(land.state.builds[crate].cell, to.cell, "carried there")
	t.ok(rode, "riding along with my character")
	t.eq(land.state.get("carrying", {}), {}, "and set down")
	await frames(2)
	tell()
	t.eq(main.worker.jobs.list, [], "the job's done")
	finish()


# Taking over mid-carry puts it back where it was.
func test_taking_over_puts_it_back(t):
	await begin()
	var here := far_seen([Vector2i(0, 2)])
	var crate := put_build("crate", here)
	tell()
	var to := Jobs.place_of(land.state.builds[crate]).merged({"cell": here + Vector2i(0, 2)}, true)
	main.worker.add(Jobs.MOVE, Jobs.place_of(land.state.builds[crate]).merged({"to": to}), main.folks.spot)
	for i in 3000:
		await frames(1)
		tell()
		if land.state.get("carrying", {}).has(SAM):
			break
	t.eq(land.state.get("carrying", {}).get(SAM, 0), crate, "picked up")
	press(KEY_B)
	main.take_over()
	for i in 10:
		await frames(1)
		tell()
	t.eq(land.state.get("carrying", {}), {}, "put back")
	t.eq(land.state.builds[crate].cell, here, "where it was")
	var node: Node3D = main._builds._drawn[crate].node
	t.ok(Vector2(node.global_position.x, node.global_position.z).distance_to(Plot.middle_of(land.state.builds[crate])) < 1.0, "and drawn there again")
	finish()


# In Plan, Take down on a friend's things, or anything built, leaves a take-down mark for everyone to see, and again clears it.
func test_plan_takedown_leaves_a_mark(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	var jos: int = land.state.next_id
	land.change({"do": "build", "id": jos, "build": {"what": "crate", "cell": here, "turn": 0, "left": 0, "by": JO}})
	var floor := plan_floor(here + Vector2i(1, 0))
	tell()
	main.build_mode.set_side(false)
	main.build_mode.pick_tool(BuildMode.TAKE_DOWN)
	point_at_cell(here)
	await click()
	t.eq(land.state.marks, {jos: {"by": SAM}}, "Jo's crate marked")
	t.ok(land.state.builds.has(jos), "and still there")
	point_at_cell(here + Vector2i(1, 0))
	await click()
	t.eq(land.state.marks.get(floor), {"by": SAM}, "Jo's plan marked")
	t.eq(kinds(), [], "and no jobs in Plan")
	point_at_cell(here)
	await click()
	t.ok(not land.state.marks.has(jos), "a click on a mark clears it")
	finish()


# In Build, a friend's marked things come down with a take-down drag, as mine do.
func test_build_takedown_of_a_mark_makes_a_job(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	var jos: int = land.state.next_id
	land.change({"do": "build", "id": jos, "build": {"what": "crate", "cell": here, "turn": 0, "left": 0, "by": JO}})
	var unmarked: int = land.state.next_id
	land.change({"do": "build", "id": unmarked, "build": {"what": "crate", "cell": here + Vector2i(1, 0), "turn": 0, "left": 0, "by": JO}})
	land.request(JO, "mark", {"ids": [jos], "ats": []})
	tell()
	main.build_mode.pick_tool(BuildMode.TAKE_DOWN)
	main.hands.pick_shape(Drafting.AREA)
	point_at_cell(here)
	await drag_to(Vector2(here + Vector2i(1, 0)) + Vector2.ONE * 0.5)
	t.eq(kinds(), [Jobs.TAKE_DOWN], "only the marked one")
	t.eq(main.worker.jobs.list[0].place.cell, here, "")
	finish()


# Every mark has its cross, on a thing, a floor or a wall, and it goes when the mark does.
func test_mark_look_shows_for_every_mark(t):
	await begin()
	var here := near(3, 4)
	var crate := put_build("crate", here)
	var floor := plan_floor(here + Vector2i(2, 0))
	var wall := Edges.between(here + Vector2i(0, 2), here + Vector2i(1, 2))
	land.change({"do": "piece", "at": wall, "piece": {"what": "timber_wall", "drew": JO, "built": JO}})
	land.request(JO, "mark", {"ids": [crate], "ats": [floor, wall]})
	tell()
	await frames(2)
	t.eq(main._crosses.shown().size(), 3, "three crosses")
	land.request(JO, "unmark", {"ids": [crate], "ats": [floor, wall]})
	tell()
	await frames(2)
	t.eq(main._crosses.shown().size(), 0, "none")
	finish()


# Drag to select: with nothing picked, a box takes in plans, planned things and what's built.

func jos_build(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": JO}})
	return id


func test_a_box_holds_what_it_covers(t):
	await begin()
	var here := near(3, 3)
	var mine := plan_floor(here, SAM)
	var jos := plan_floor(here + Vector2i(1, 0))
	var crate := jos_build("crate", here + Vector2i(0, 1))
	var outside := plan_floor(here + Vector2i(5, 0))
	var held := Selection.in_box(land.state, Rect2i(here, Vector2i(2, 2)))
	t.eq(held.plans.size(), 2, "both plans")
	t.ok(mine in held.plans and jos in held.plans and not outside in held.plans, "")
	t.eq(held.builds, [crate], "")
	finish()


func test_letting_go_in_build_adds_jobs(t):
	await begin()
	var here := far_seen([Vector2i(2, 0), Vector2i(0, 1)])
	for x in 3:
		plan_floor(here + Vector2i(x, 0))
	tell()
	point_at_cell(here)
	await drag_to(Vector2(here + Vector2i(2, 1)) + Vector2.ONE * 0.5)
	t.eq(kinds(), [Jobs.PIECE, Jobs.PIECE, Jobs.PIECE], "all three plans")
	t.eq(main.hands.selection(), Rect2i(here, Vector2i(3, 2)), "and the box stays")
	finish()


func test_del_in_plan_clears_mine_and_marks_the_rest(t):
	await begin()
	main.build_mode.set_side(false)
	var here := near(3, 3)
	var mine := plan_floor(here, SAM)
	var jos := plan_floor(here + Vector2i(1, 0))
	var crate := jos_build("crate", here + Vector2i(0, 1))
	var my_crate := put_build("crate", here + Vector2i(1, 1))
	tell()
	point_at_cell(here)
	await drag_to(Vector2(here + Vector2i(1, 1)) + Vector2.ONE * 0.5)
	t.eq(kinds(), [], "Plan adds no jobs")
	press(KEY_DELETE)
	await frames(1)
	tell()
	t.ok(not land.state.plans.has(mine), "my plan goes")
	t.ok(land.state.plans.has(jos), "Jo's stays")
	t.eq(land.state.marks.keys().size(), 3, "and Jo's plan and both crates are marked")
	t.ok(land.state.marks.has(jos) and land.state.marks.has(crate) and land.state.marks.has(my_crate), "")
	t.eq(main.hands.selection(), Rect2i(), "the box goes")
	finish()


func test_del_in_build_takes_down_mine_and_marked(t):
	await begin()
	var here := far_seen([Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])
	var mine := plan_floor(here, SAM)
	plan_floor(here + Vector2i(1, 0))
	var marked := jos_build("crate", here + Vector2i(0, 1))
	jos_build("crate", here + Vector2i(1, 1))
	land.request(JO, "mark", {"ids": [marked], "ats": []})
	tell()
	point_at_cell(here)
	await drag_to(Vector2(here + Vector2i(1, 1)) + Vector2.ONE * 0.5)
	main.worker.jobs.clear()
	press(KEY_DELETE)
	await frames(1)
	tell()
	t.ok(not land.state.plans.has(mine), "my plan goes at once")
	var got := kinds()
	got.sort()
	var want := [Jobs.TAKE_DOWN, Jobs.UNPLAN]
	want.sort()
	t.eq(got, want, "Jo's plan to clear, and the marked crate, not Jo's other one")
	finish()


func test_esc_clears_the_box_first(t):
	await begin()
	var here := near(3, 3)
	point_at_cell(here)
	await drag_to(Vector2(here + Vector2i(1, 1)) + Vector2.ONE * 0.5)
	t.ok(main.hands.selection() != Rect2i(), "a box")
	press(KEY_ESCAPE)
	t.eq(main.hands.selection(), Rect2i(), "the box goes")
	t.ok(main.build_mode.is_on, "and build mode stays")
	press(KEY_ESCAPE)
	t.ok(not main.build_mode.is_on, "")
	finish()


func test_a_click_still_adds_one_job(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	plan_floor(here)
	plan_floor(here + Vector2i(1, 0))
	tell()
	point_at_cell(here)
	await click()
	t.eq(kinds(), [Jobs.PIECE], "")
	t.eq(main.hands.selection(), Rect2i(), "no box")
	finish()


func box_over(from: Vector2i, to: Vector2i) -> void:
	point_at_cell(from)
	await drag_to(Vector2(to) + Vector2.ONE * 0.5)


func test_picking_something_or_leaving_clears_the_box(t):
	await begin()
	var here := near(3, 3)
	for step in ["tray", "tool", "leave"]:
		if not main.build_mode.is_on:
			press(KEY_B)
			main.build_mode.set_side(true)
		main.build_mode.pick_tool(BuildMode.PLACE)
		main.hands.stop()
		await frames(1)
		await box_over(here, here + Vector2i(1, 1))
		t.ok(main.hands.selection() != Rect2i(), step)
		match step:
			"tray":
				main.build_mode.pick("timber_floor", true)
			"tool":
				main.build_mode.pick_tool(BuildMode.TAKE_DOWN)
			"leave":
				press(KEY_B)
		await frames(2)
		t.eq(main.hands.selection(), Rect2i(), "gone after " + step)
	finish()


func test_del_in_build_drops_the_box_build_jobs(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	plan_floor(here)
	plan_floor(here + Vector2i(1, 0))
	tell()
	await box_over(here, here + Vector2i(1, 0))
	t.eq(kinds(), [Jobs.PIECE, Jobs.PIECE], "")
	press(KEY_DELETE)
	await frames(1)
	tell()
	t.eq(kinds(), [Jobs.UNPLAN], "only the clearing")
	finish()


func test_del_on_a_marked_box_clears_my_marks(t):
	await begin()
	main.build_mode.set_side(false)
	var here := near(3, 3)
	var crate := jos_build("crate", here)
	tell()
	await box_over(here, here + Vector2i(1, 1))
	press(KEY_DELETE)
	await frames(1)
	tell()
	t.ok(land.state.marks.has(crate), "marked")
	await box_over(here, here + Vector2i(1, 1))
	press(KEY_DELETE)
	await frames(1)
	tell()
	t.eq(land.state.marks, {}, "and cleared again")
	finish()


func test_a_box_takes_builds_wholly_in_it(t):
	await begin()
	var here := near(3, 3)
	var bed := jos_build("bed", here)
	var area := Plot.area(land.state.builds[bed])
	t.eq(Selection.in_box(land.state, Rect2i(area.position, Vector2i.ONE)).builds, [], "grazing it isn't enough")
	t.eq(Selection.in_box(land.state, area).builds, [bed], "")
	finish()


func test_the_note_says_what_del_does(t):
	await begin()
	main.build_mode.set_side(false)
	var here := near(3, 3)
	plan_floor(here, SAM)
	jos_build("crate", here + Vector2i(1, 0))
	tell()
	await box_over(here, here + Vector2i(1, 0))
	point_at_cell(here)
	await frames(2)
	t.eq(main.hands.note, "Del: 1 of yours goes, 1 marked to come down", "")
	finish()


func test_dragging_back_to_the_start_makes_one_cell(t):
	await begin()
	var here := near(3, 3)
	point_at_cell(here)
	_mouse(true)
	await frames(1)
	point_at_cell(here + Vector2i(2, 0))
	await frames(2)
	point_at_cell(here)
	await frames(2)
	_mouse(false)
	await frames(2)
	t.eq(main.hands.selection(), Rect2i(here, Vector2i.ONE), "")
	finish()


func test_crosses_are_kept_while_only_work_changes(t):
	await begin()
	var here := near(3, 3)
	var crate := put_build("crate", here)
	land.change({"do": "build", "id": crate, "build": land.state.builds[crate].merged({"left": 4}, true)})
	land.request(JO, "mark", {"ids": [crate], "ats": []})
	tell()
	await frames(2)
	var drawn: Array = main._crosses.get_children()
	t.eq(drawn.size(), 1, "")
	land.change({"do": "build", "id": crate, "build": land.state.builds[crate].merged({"left": 3}, true)})
	tell()
	await frames(2)
	t.eq(main._crosses.get_children(), drawn, "the same cross")
	finish()


# Somewhere on the tray, where the pointer is when something's picked from it.
func point_at_tray() -> void:
	var rect := main.get_viewport().get_visible_rect()
	main._pointer = Vector2(rect.size.x / 2.0, rect.size.y - 20.0)
	assert(main.tray.covers(main._pointer))


func test_clicking_the_tray_clears_the_box(t):
	await begin()
	var here := near(3, 3)
	await box_over(here, here + Vector2i(1, 1))
	point_at_tray()
	await frames(1)
	main.build_mode.pick("timber_floor", true)
	await frames(2)
	t.eq(main.hands.selection(), Rect2i(), "")
	finish()


func test_a_drag_across_the_tray_still_adds_jobs(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	plan_floor(here)
	plan_floor(here + Vector2i(1, 0))
	tell()
	point_at_cell(here)
	_mouse(true)
	await frames(1)
	point_at_cell(here + Vector2i(1, 0))
	await frames(2)
	point_at_tray()
	await frames(2)
	_mouse(false)
	await frames(2)
	t.eq(kinds(), [Jobs.PIECE, Jobs.PIECE], "")
	finish()


func test_del_past_the_most_marks_says_so(t):
	await begin()
	main.build_mode.set_side(false)
	var here := near(3, 3)
	jos_build("crate", here)
	var many := []
	for i in Carpentry.MOST_MARKED:
		many.append(9000 + i)
	land.change({"do": "marks", "by": SAM, "keys": many, "on": true})
	tell()
	var heard := []
	main.hands.said.connect(func(text): heard.append(text))
	await box_over(here, here + Vector2i(1, 0))
	t.ok(main.hands.selection() != Rect2i(), "a box")
	press(KEY_DELETE)
	await frames(1)
	t.ok(Carpentry.TOO_MANY_MARKS in heard, "")
	finish()
