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


# What's picked out: each kind with something in it, {kind: [key]}.
func held() -> Dictionary:
	var out := {}
	var got: Dictionary = main.hands.selection()
	for kind in Selection.KINDS:
		if not got.get(kind, []).is_empty():
			out[kind] = got[kind]
	return out


func del() -> void:
	press(KEY_DELETE)
	await frames(1)
	tell()
	await frames(1)
	tell()


# Holds the button down where the pointer is and moves to here, without letting go.
func hold_and_move_to(ground: Vector2) -> void:
	_mouse(true)
	await frames(1)
	point_at(ground)
	await frames(2)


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
	var id := put_build("crate", near(-6, -1))
	tell()
	point_at_cell(near(-6, -1))
	await click()
	await del()
	t.eq(main.worker.jobs.list, [], "never a job")
	t.ok(land.state.plans.has(friends) and land.state.builds.has(id), "")
	t.eq(land.state.marks.get(id), {"by": SAM}, "marked instead")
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


func test_del_on_a_box_skips_friends_builds(t):
	await begin()
	# Far enough that my character's still walking when they're looked at.
	var here := far_seen([Vector2i(1, 0)])
	var mine := put_build("crate", here)
	var jos: int = land.state.next_id
	land.change({"do": "build", "id": jos, "build": {"what": "crate", "cell": here + Vector2i(1, 0), "turn": 0, "left": 0, "by": JO}})
	tell()
	var heard := []
	main.hands.said.connect(func(text: String) -> void: heard.append(text))
	await box_over(here, here + Vector2i(1, 0))
	await del()
	t.eq(kinds(), [Jobs.TAKE_DOWN], "only mine")
	t.eq(main.worker.jobs.list[0].place.cell, here, "")
	t.ok(land.state.builds.has(jos) and land.state.builds.has(mine), "")
	# A friend's on its own, not marked: Del does nothing, and says why.
	point_at_cell(here + Vector2i(1, 0))
	await click()
	t.eq(held(), {"builds": [jos]}, "picked out")
	await del()
	t.eq(kinds(), [Jobs.TAKE_DOWN], "nothing more")
	t.ok(Selection.NOT_YOURS in heard, "%s" % [heard])
	t.eq(held(), {"builds": [jos]}, "and it stays picked out")
	finish()


func test_clearing_a_friends_area_is_one_job(t):
	await begin()
	var mine := plan_floor(near(2, 6), SAM)
	for cell in Plot.cells(Rect2i(near(2, 3), Vector2i(3, 2))):
		plan_floor(cell)
	tell()
	await box_over(near(2, 3), near(4, 6))
	await del()
	t.eq(kinds(), [Jobs.UNPLAN], "one job for Jo's six")
	t.eq(main.worker.jobs.list[0].place.who, JO, "")
	t.ok(not land.state.plans.has(mine), "my own cleared at once")
	t.eq(land.state.plans.size(), 6, "Jo's wait for my character")
	finish()


# In Plan, picking out a friend's things, or anything built, and Del leaves a take-down mark for everyone to see, and
# again clears it.
func test_plan_takedown_leaves_a_mark(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	var jos: int = land.state.next_id
	land.change({"do": "build", "id": jos, "build": {"what": "crate", "cell": here, "turn": 0, "left": 0, "by": JO}})
	var floor := plan_floor(here + Vector2i(1, 0))
	tell()
	main.build_mode.set_side(false)
	point_at_cell(here)
	await click()
	await del()
	t.eq(land.state.marks, {jos: {"by": SAM}}, "Jo's crate marked")
	t.ok(land.state.builds.has(jos), "and still there")
	point_at_cell(here + Vector2i(1, 0))
	await click()
	await del()
	t.eq(land.state.marks.get(floor), {"by": SAM}, "Jo's plan marked")
	t.eq(kinds(), [], "and no jobs in Plan")
	point_at_cell(here)
	await click()
	await del()
	t.ok(not land.state.marks.has(jos), "Del on a mark clears it")
	finish()


# In Build, a friend's marked things come down with Del on a box, as mine do.
func test_build_takedown_of_a_mark_makes_a_job(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	var jos: int = land.state.next_id
	land.change({"do": "build", "id": jos, "build": {"what": "crate", "cell": here, "turn": 0, "left": 0, "by": JO}})
	var unmarked: int = land.state.next_id
	land.change({"do": "build", "id": unmarked, "build": {"what": "crate", "cell": here + Vector2i(1, 0), "turn": 0, "left": 0, "by": JO}})
	land.request(JO, "mark", {"ids": [jos], "ats": []})
	tell()
	await box_over(here, here + Vector2i(1, 0))
	await del()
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
	t.eq(main.hands.selection().box, Rect2i(here, Vector2i(3, 2)), "and the box stays")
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
	t.ok(not main.hands.has_selection(), "the box goes")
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
	put_build("crate", here)
	tell()
	point_at_cell(here)
	await drag_to(Vector2(here + Vector2i(1, 1)) + Vector2.ONE * 0.5)
	t.ok(main.hands.has_selection(), "a box")
	press(KEY_ESCAPE)
	t.ok(not main.hands.has_selection(), "the box goes")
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
	t.eq(held(), {"plans": [Edges.of_cell(here)]}, "and it's picked out, not a box")
	finish()


func box_over(from: Vector2i, to: Vector2i) -> void:
	point_at_cell(from)
	await drag_to(Vector2(to) + Vector2.ONE * 0.5)


func test_picking_something_or_leaving_clears_the_box(t):
	await begin()
	var here := near(3, 3)
	put_build("crate", here)
	tell()
	for step in ["tray", "tool", "leave"]:
		if not main.build_mode.is_on:
			press(KEY_B)
			main.build_mode.set_side(true)
		main.build_mode.pick_tool(BuildMode.PLACE)
		main.hands.stop()
		await frames(1)
		await box_over(here, here + Vector2i(1, 1))
		t.ok(main.hands.has_selection(), step)
		match step:
			"tray":
				main.build_mode.pick("timber_floor", true)
			"tool":
				main.build_mode.pick_tool(BuildMode.ROOF)
			"leave":
				press(KEY_B)
		await frames(2)
		t.ok(not main.hands.has_selection(), "gone after " + step)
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
	t.eq(main.hands.note, "Plan: Del: 1 of yours goes, 1 marked to come down\n" + Hands.DRAG_TO_MOVE, "")
	finish()


# While picking things out the note says which side I'm on, as it does with anything else in hand.
func test_the_note_says_which_side_while_picking(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	put_build("crate", here)
	tell()
	point_at_cell(here)
	await frames(2)
	t.ok(main.hands.note.begins_with("Build: "), main.hands.note)
	main.build_mode.set_side(false)
	await frames(2)
	t.ok(main.hands.note.begins_with("Plan: "), main.hands.note)
	point_at_cell(here + Vector2i(0, 3))
	await frames(2)
	t.eq(main.hands.note, "Plan", "pointing at nothing")
	finish()


# Esc after pressing but before it's a drag: what was picked out goes, and letting go doesn't pick it out again.
func test_esc_before_a_drag_starts_stays_cleared(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	t.ok(main.hands.has_selection(), "picked out")
	_mouse(true)
	await frames(1)
	press(KEY_ESCAPE)
	await frames(1)
	t.ok(not main.hands.has_selection(), "Esc lets it go")
	_mouse(false)
	await frames(2)
	t.ok(not main.hands.has_selection(), "and letting go doesn't pick it again: %s" % [held()])
	t.ok(main.build_mode.is_on, "")
	finish()


func test_dragging_back_to_the_start_makes_one_cell(t):
	await begin()
	var here := near(3, 3)
	put_build("crate", here)
	tell()
	point_at_cell(here)
	_mouse(true)
	await frames(1)
	point_at_cell(here + Vector2i(2, 0))
	await frames(2)
	point_at_cell(here)
	await frames(2)
	_mouse(false)
	await frames(2)
	t.eq(main.hands.selection().get("box"), Rect2i(here, Vector2i.ONE), "")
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
	put_build("crate", here)
	tell()
	await box_over(here, here + Vector2i(1, 1))
	point_at_tray()
	await frames(1)
	main.build_mode.pick("timber_floor", true)
	await frames(2)
	t.ok(not main.hands.has_selection(), "")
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
	t.ok(main.hands.has_selection(), "a box")
	press(KEY_DELETE)
	await frames(1)
	t.ok(Carpentry.TOO_MANY_MARKS in heard, "")
	finish()


# Picking out and moving: a click picks one thing, a box many, Del acts on what's picked, and dragging it plans a move.

func test_a_click_picks_out_one_thing_of_each_kind(t):
	await begin()
	var here := far_seen([Vector2i(8, 0), Vector2i(0, 2)])
	var crate := put_build("crate", here)
	var wall := Edges.between(here + Vector2i(2, 0), here + Vector2i(2, 1))
	land.change({"do": "piece", "at": wall, "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	var plan := plan_floor(here + Vector2i(4, 0))
	land.request(JO, "want", {"what": "crate", "cell": here + Vector2i(6, 0), "turn": 0})
	var want: int = land.state.wanted.keys()[0]
	land.state.soil[here + Vector2i(8, 0)] = {"what": ""}
	tell()
	await frames(2)
	point_at_cell(here)
	await click()
	t.eq(held(), {"builds": [crate]}, "a build")
	point_at_wall(wall)
	await click()
	t.eq(held(), {"pieces": [wall]}, "a wall, in place of the build")
	point_at_cell(here + Vector2i(4, 0))
	await click()
	t.eq(held(), {"plans": [plan]}, "a plan")
	point_at_cell(here + Vector2i(6, 0))
	await click()
	t.eq(held(), {"wants": [want]}, "a planned thing")
	point_at_cell(here + Vector2i(8, 0))
	await click()
	t.eq(held(), {"soil": [here + Vector2i(8, 0)]}, "tilled soil")
	# The wall stands in front of the tiles behind it, so it goes first.
	land.change({"do": "piece", "at": wall, "piece": null})
	tell()
	await frames(2)
	point_at_cell(here + Vector2i(0, 2))
	await click()
	t.eq(held(), {}, "a click on nothing clears it")
	t.ok(not main.hands.has_selection(), "")
	finish()


func test_a_click_on_a_roof_picks_it(t):
	await begin()
	var here := far_seen([Vector2i(1, 1)])
	for cell in Plot.cells(Rect2i(here, Vector2i(2, 2))):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
	await drawn_again()
	point_at_cell(here)
	await click()
	t.eq(held().keys(), ["roofs"], "%s" % [held()])
	# Anywhere on the same roof is on what's picked out.
	var other := here + Vector2i(1, 1)
	point_at_cell(other)
	await frames(2)
	t.eq(main.hands._thing_at_pointer().get("kind"), "roofs", "")
	t.ok("Del: " in main.hands.note, "the hover says what Del does: %s" % main.hands.note)
	await hold_and_move_to(Vector2(other + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	t.ok(Hands.SELECT_WHAT_ITS_ON in main.hands.note, main.hands.note)
	_mouse(false)
	await frames(2)
	t.eq(held().keys(), ["roofs"], "still the roof, not a box: %s" % [held()])
	point_at_cell(here)
	await del()
	t.eq(land.state.roofs, {}, "Del takes it off at once")
	finish()


# Everything drawn again as if I'd just joined, for what's put straight into the state, and back in build mode.
func drawn_again() -> void:
	main._on_joined(main.folks.spot, 0.0)
	if not main.build_mode.is_on:
		press(KEY_B)
	main.build_mode.set_side(true)
	await frames(2)


# The changes that come with a selection.
func counting_changes() -> Array:
	var seen := [0]
	main.hands.selection_changed.connect(func() -> void: seen[0] += 1)
	return seen


func test_the_selection_follows_the_land(t):
	await begin()
	var here := far_seen([Vector2i(1, 0)])
	var one := put_build("crate", here)
	var other := put_build("crate", here + Vector2i(1, 0))
	tell()
	var seen := counting_changes()
	await box_over(here, here + Vector2i(1, 0))
	t.eq(held().get("builds"), [one, other], "")
	var was: int = seen[0]
	land.change({"do": "build", "id": one, "build": null})
	tell()
	await frames(1)
	t.eq(held().get("builds"), [other], "what's gone drops out")
	t.ok(seen[0] > was, "and says so")
	land.change({"do": "build", "id": other, "build": null})
	tell()
	await frames(1)
	t.ok(not main.hands.has_selection(), "nothing left, nothing picked out")
	finish()


func test_del_on_each_kind_in_plan_and_build(t):
	await begin()
	var here := far_seen([Vector2i(6, 0)])
	var crate := put_build("crate", here)
	var plan := plan_floor(here + Vector2i(2, 0), SAM)
	var soil := here + Vector2i(4, 0)
	land.state.soil[soil] = {"what": ""}
	# Nobody's: it came with the land.
	var nobodys: int = land.state.next_id
	land.change({"do": "build", "id": nobodys, "build": {"what": "crate", "cell": here + Vector2i(6, 0), "turn": 0, "left": 0}})
	tell()
	var heard := []
	main.hands.said.connect(func(text: String) -> void: heard.append(text))
	# Plan: mine is marked, my plan goes, and soil waits for Build.
	main.build_mode.set_side(false)
	point_at_cell(here)
	await click()
	await del()
	t.eq(land.state.marks.get(crate), {"by": SAM}, "marked in Plan")
	t.ok(not main.hands.has_selection(), "and let go of")
	point_at_cell(soil)
	await click()
	await del()
	t.ok(land.state.soil.has(soil) and Hands.SWITCH_TO_TAKE in heard, "soil stays in Plan: %s" % [heard])
	t.eq(held(), {"soil": [soil]}, "and stays picked out")
	point_at_cell(here + Vector2i(2, 0))
	await click()
	await del()
	t.ok(not land.state.plans.has(plan), "my plan goes")
	t.eq(kinds(), [], "never a job in Plan")
	# Build: they become my jobs.
	main.build_mode.set_side(true)
	for cell in [here, soil, here + Vector2i(6, 0)]:
		point_at_cell(cell)
		await click()
		await del()
	t.eq(kinds(), [Jobs.TAKE_DOWN, Jobs.CLEAR_SOIL, Jobs.TAKE_DOWN], "mine, the soil and nobody's")
	finish()


func test_more_than_ten_to_take_down_asks_first(t):
	await begin()
	var here := far_seen([Vector2i(5, 1)])
	for cell in Plot.cells(Rect2i(here, Vector2i(6, 2))):
		put_build("crate", cell)
	tell()
	var asked := []
	main.hands.asks_to_take_down.connect(func(count: int) -> void: asked.append(count))
	await box_over(here, here + Vector2i(5, 1))
	await del()
	t.eq(asked, [12], "asked")
	t.eq(kinds(), [], "and nothing yet")
	t.ok(main.hands.has_selection(), "still picked out")
	main.hands.confirm_take_down()
	t.eq(kinds().size(), 12, "all of them once I'm sure")
	t.ok(not main.hands.has_selection(), "")
	# Plan never asks.
	main.worker.jobs.clear()
	main.build_mode.set_side(false)
	await box_over(here, here + Vector2i(5, 1))
	await del()
	t.eq(asked, [12], "")
	t.eq(land.state.marks.size(), 12, "all marked")
	finish()


func test_dragging_a_crate_plans_its_move(t):
	await begin()
	var here := far_seen([Vector2i(2, 0)])
	var crate := put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	t.eq(held(), {"builds": [crate]}, "")
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	t.ok(main.hands.is_dragging(), "dragging it")
	t.ok(main.hands._ghost.visible, "its ghost follows")
	_mouse(false)
	await frames(1)
	tell()
	await frames(1)
	tell()
	t.eq(land.state.moves.size(), 1, "a move planned")
	if land.state.moves.size() == 1:
		var move: Dictionary = land.state.moves.values()[0]
		t.eq([move.ids, move.to.cell], [[crate], here + Vector2i(2, 0)], "")
	t.eq(land.state.builds[crate].cell, here, "it hasn't gone yet")
	t.eq(kinds(), [Jobs.SHIFT], "it's on my jobs")
	t.eq(held(), {}, "and nothing's picked out")
	t.eq(main.hands.mode, "", "")
	finish()



# In build mode the roofs are hidden, so a click on what's in a roofed building picks that out, not the roof over it.
# Bare floor under the roof still picks the roof.
func test_a_click_in_a_roofed_building_picks_what_s_there(t):
	await begin()
	var at := far_seen([Vector2i(6, 2)])
	var tiles := Rect2i(at, Vector2i(4, 4))
	for cell in Plot.cells(tiles):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
	var crate := put_build("crate", at + Vector2i(1, 1))
	tell()
	await drawn_again()
	await frames(2)
	point_at_cell(at + Vector2i(1, 1))
	await frames(2)
	t.eq(main.hands._thing_at_pointer(), {"kind": "builds", "key": crate}, "the crate, not the roof")
	point_at_cell(at + Vector2i(3, 3))
	await frames(2)
	t.eq(main.hands._thing_at_pointer().get("kind"), "roofs", "bare floor under it")
	point_at_cell(at + Vector2i(1, 1))
	await click()
	t.eq(held().keys(), ["builds"], "%s" % [held()])
	finish()


# A shed of floors and walls with a crate in it and a roof on it, at at.
func shed(at: Vector2i) -> Rect2i:
	var tiles := Rect2i(at, Vector2i(3, 3))
	for cell in Plot.cells(tiles):
		land.state.floors[cell] = {"what": "timber_floor", "drew": SAM, "built": SAM}
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
		for side in Plot.SIDES:
			if not tiles.has_point(cell + side):
				land.state.walls[Edges.between(cell, cell + side)] = {"what": "timber_wall", "drew": SAM, "built": SAM}
	put_build("crate", at + Vector2i(1, 1))
	tell()
	await drawn_again()
	return tiles


func test_dragging_a_box_plans_a_group_move(t):
	await begin()
	var at := far_seen([Vector2i(6, 2)])
	var tiles: Rect2i = await shed(at)
	await frames(2)
	await box_over(at, at + Vector2i(2, 2))
	t.eq(main.hands.selection().box, tiles, "the shed's picked out")
	point_at_cell(at + Vector2i(1, 1))
	await hold_and_move_to(Vector2(at + Vector2i(5, 1)) + Vector2.ONE * 0.5)
	t.ok(main.hands.is_dragging(), "dragging it")
	_mouse(false)
	await frames(1)
	tell()
	await frames(1)
	tell()
	t.eq(land.state.moves.size(), 1, "a move planned")
	if land.state.moves.size() == 1:
		var move: Dictionary = land.state.moves.values()[0]
		t.eq(move.off, Vector2i(4, 0), "")
		t.eq(move.ats.size(), Shifting.for_box(land.state, tiles).ats.size(), "every piece")
	t.ok(land.state.floors.has(at), "it hasn't gone yet")
	t.eq(kinds(), [Jobs.SHIFT], "it's on my jobs")
	t.ok(not main.hands.has_selection(), "")
	finish()


func test_dragging_in_plan_plans_it_for_whoever(t):
	await begin()
	main.build_mode.set_side(false)
	var here := far_seen([Vector2i(2, 0)])
	var crate := put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	_mouse(false)
	await frames(1)
	tell()
	await frames(1)
	tell()
	t.eq(land.state.moves.size(), 1, "a move planned")
	t.eq(land.state.moves.values()[0].get("ids") if land.state.moves.size() == 1 else [], [crate], "")
	t.eq(kinds(), [], "but not on my jobs")
	finish()


func test_esc_mid_drag_calls_it_off(t):
	await begin()
	var here := far_seen([Vector2i(2, 0)])
	var crate := put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	t.ok(main.hands.is_dragging(), "dragging it")
	press(KEY_ESCAPE)
	await frames(1)
	t.ok(not main.hands.is_dragging(), "called off")
	t.ok(main.build_mode.is_on, "build mode stays")
	t.eq(held(), {"builds": [crate]}, "and it's still picked out")
	_mouse(false)
	await frames(2)
	tell()
	t.eq(land.state.moves, {}, "letting go after does nothing")
	t.eq(held(), {"builds": [crate]}, "")
	finish()


func test_letting_go_where_it_started_does_nothing(t):
	await begin()
	var at := far_seen([Vector2i(4, 2)])
	var tiles: Rect2i = await shed(at)
	await frames(2)
	await box_over(at, at + Vector2i(2, 2))
	point_at_cell(at + Vector2i(1, 1))
	await hold_and_move_to(Vector2(at + Vector2i(3, 1)) + Vector2.ONE * 0.5)
	point_at_cell(at + Vector2i(1, 1))
	await frames(2)
	_mouse(false)
	await frames(2)
	tell()
	t.eq(land.state.moves, {}, "no move")
	t.eq(main.hands.selection().get("box"), tiles, "still picked out")
	finish()


func test_soil_and_a_planned_move_stay_where_they_are(t):
	await begin()
	var here := far_seen([Vector2i(4, 0)])
	var soil := here + Vector2i(4, 0)
	land.state.soil[soil] = {"what": ""}
	var crate := put_build("crate", here)
	tell()
	main.build_mode.set_side(false)
	land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "to": {"cell": here + Vector2i(2, 0), "turn": 0}})
	tell()
	var move: int = land.state.moves.keys()[0]
	main.build_mode.set_side(true)
	await frames(1)
	point_at_cell(soil)
	await click()
	await hold_and_move_to(Vector2(soil + Vector2i(0, 1)) + Vector2.ONE * 0.5)
	t.ok(Hands.SOIL_STAYS in main.hands.note, main.hands.note)
	_mouse(false)
	await frames(2)
	t.eq(held(), {"soil": [soil]}, "")
	# A planned move is picked by its outline, and in Build that puts it on my jobs.
	point_at_cell(here + Vector2i(2, 0))
	await click()
	t.eq(held(), {"moves": [move]}, "the outline")
	t.eq(kinds(), [Jobs.SHIFT], "on my jobs")
	await hold_and_move_to(Vector2(here + Vector2i(2, 1)) + Vector2.ONE * 0.5)
	t.ok(Hands.SELECT_WHAT_ITS_ON in main.hands.note, main.hands.note)
	_mouse(false)
	await frames(2)
	tell()
	t.eq(land.state.moves.size(), 1, "still the one")
	await del()
	t.eq(land.state.moves, {}, "Del calls it off")
	finish()



# The selection card and the take-down panel, through the whole game.

func card() -> SelectionCard:
	return main.tray.selection_card


func right(is_down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = is_down
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT if is_down else 0
	event.position = main._pointer
	event.global_position = main._pointer
	main._input(event)
	main._unhandled_input(event)


func key(code: Key, is_echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.echo = is_echo
	main._unhandled_input(event)


# Twelve crates of mine, boxed and Del pressed: the panel asks. The second time, the same crates.
func ask_about_twelve(here := Vector2i(-1, -1)) -> Vector2i:
	if here == Vector2i(-1, -1):
		here = far_seen([Vector2i(5, 1)])
		for cell in Plot.cells(Rect2i(here, Vector2i(6, 2))):
			put_build("crate", cell)
		tell()
	await box_over(here, here + Vector2i(5, 1))
	await del()
	return here


func test_the_card_shows_while_something_is_picked_out(t):
	await begin()
	var here := far_seen([Vector2i(2, 0)])
	put_build("crate", here)
	tell()
	await frames(1)
	t.ok(not card().visible, "nothing picked out, no card")
	point_at_cell(here)
	await click()
	await frames(1)
	t.ok(card().visible, "a card for the crate")
	t.eq([card().name_text(), card().button_text(), card().is_greyed()], [Things.BUILDS.crate.name, Selection.TAKE_DOWN, false], "")
	t.ok(not main.tray.card().visible, "and no holding card")
	main.build_mode.set_side(false)
	await frames(2)
	t.ok(not card().visible, "switching sides lets go of it")
	point_at_cell(here)
	await click()
	await frames(1)
	t.eq(card().button_text(), Selection.MARK, "in Plan it marks")
	main.tray.picked.emit("crate")
	await frames(2)
	t.ok(not card().visible and main.tray.card().visible, "picking from the tray: the holding card instead")
	main.hands.stop()
	point_at_cell(here)
	await click()
	await frames(1)
	t.ok(card().visible, "")
	point_at_cell(here + Vector2i(1, 0))
	await click()
	await frames(1)
	t.ok(not card().visible, "a click on nothing lets go")
	point_at_cell(here)
	await click()
	press(KEY_B)
	await frames(2)
	t.ok(not card().visible, "gone with build mode")
	finish()


func test_the_cards_button_takes_it_down(t):
	await begin()
	var here := far_seen([Vector2i(2, 0)])
	put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	await frames(1)
	card().press()
	await frames(1)
	tell()
	t.eq(kinds(), [Jobs.TAKE_DOWN], "on my jobs")
	finish()


# A friend's crate in Build: greyed, and pointing at the button says why.
func test_a_greyed_card_says_why_by_the_pointer(t):
	await begin()
	var here := far_seen([Vector2i(2, 0)])
	var crate: int = land.state.next_id
	land.change({"do": "build", "id": crate, "build": {"what": "crate", "cell": here, "turn": 0, "left": 0, "by": JO}})
	tell()
	point_at_cell(here)
	await click()
	await frames(2)
	t.ok(card().visible and card().is_greyed(), "greyed")
	t.eq(card().why_greyed(), Selection.NOT_YOURS, "")
	main._pointer = card().get_global_transform() * (card().button_rect().get_center())
	await frames(2)
	t.ok(main.tray.covers(main._pointer), "the card isn't the land")
	t.eq(main._overlay.note, Selection.NOT_YOURS, "the note says why")
	card().press()
	await frames(1)
	t.eq(kinds(), [], "and it does nothing")
	finish()


func test_del_over_ten_asks_and_enter_says_yes(t):
	await begin()
	await ask_about_twelve()
	t.ok(main.panel is TakeDownPanel, "the panel asks")
	if main.panel is TakeDownPanel:
		t.eq(main.panel.count, 12, "about twelve")
	t.eq(kinds(), [], "nothing yet")
	key(KEY_DELETE, true)
	await frames(1)
	t.ok(main.panel is TakeDownPanel and kinds().is_empty(), "Del still held from before does nothing")
	key(KEY_ENTER)
	await frames(1)
	tell()
	t.eq(kinds().size(), 12, "Enter takes them down")
	t.ok(main.panel == null, "and it closes")
	finish()


# Take down on a mouse button: asked, the same button says yes, and doesn't ask again.
func test_a_mouse_button_take_down_says_yes(t):
	await begin()
	InputMap.action_add_event("delete_picked", Keys.event_for({"mouse": MOUSE_BUTTON_XBUTTON1}))
	await ask_about_twelve()
	t.ok(main.panel is TakeDownPanel, "the panel asks")
	for is_down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_XBUTTON1
		event.pressed = is_down
		event.position = main._pointer
		event.global_position = main._pointer
		main.get_viewport().push_input(event)
	await frames(1)
	tell()
	t.eq(kinds().size(), 12, "Mouse 4 takes them down")
	t.ok(main.panel == null, "and it closes, not asking again")
	Keys.start()
	finish()


func test_a_fresh_del_says_yes_and_esc_keeps_them(t):
	await begin()
	var here := await ask_about_twelve()
	key(KEY_ESCAPE)
	await frames(1)
	t.ok(main.panel == null, "Esc closes it")
	t.ok(main.build_mode.is_on, "only it")
	t.eq(main.hands.selection().get("box"), Rect2i(here, Vector2i(6, 2)), "still picked out")
	t.eq(kinds(), [], "nothing taken down")
	await del()
	t.ok(main.panel is TakeDownPanel, "asked again")
	await del()
	t.eq(kinds().size(), 12, "a fresh Del says yes")
	t.ok(main.panel == null, "")
	finish()


func test_a_change_of_selection_closes_the_panel(t):
	await begin()
	var here := await ask_about_twelve()
	main.hands.clear_selection()
	await frames(1)
	t.ok(main.panel == null, "let go of, it closes")
	key(KEY_ENTER)
	await frames(1)
	t.eq(kinds(), [], "doing nothing")
	await ask_about_twelve(here)
	t.ok(main.panel is TakeDownPanel, "")
	press(KEY_TAB)
	await frames(2)
	t.ok(main.panel == null, "switching to Plan closes it")
	t.eq(kinds(), [], "")
	finish()


# The smallest window, at the smallest and largest UI size: the card and the panel are on screen and clear of the tray.
func test_the_card_and_panel_fit_in_the_game(t):
	await begin()
	var window := main.get_window()
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	var here := far_seen([Vector2i(5, 1)])
	for cell in Plot.cells(Rect2i(here, Vector2i(6, 2))):
		put_build("crate", cell)
	tell()
	await box_over(here, here + Vector2i(5, 1))
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in [-4, 8]:
		await frames(2)
		window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, steps)
		await frames(3)
		var room := main.get_viewport().get_visible_rect()
		var tray: Rect2 = main.tray._box.get_global_rect()
		t.ok(card().visible, "the card at %s" % steps)
		var rect := card().get_global_rect()
		t.ok(room.encloses(rect) and not rect.intersects(tray), "the card fits above the tray at %s: %s in %s" % [steps, rect, room])
		main.hands.delete_selection()
		await frames(2)
		t.ok(main.panel is TakeDownPanel, "")
		if main.panel is TakeDownPanel:
			rect = main.panel.get_global_rect()
			t.ok(room.encloses(rect), "the panel fits at %s: %s in %s" % [steps, rect, room])
			t.ok(not rect.intersects(tray), "and sits above the tray at %s" % steps)
		key(KEY_ESCAPE)
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	finish()


# The right button while a crate's ghost is being dragged calls the drag off, rather than planning the move there.
func test_a_right_click_mid_drag_calls_it_off(t):
	await begin()
	var here := far_seen([Vector2i(2, 0)])
	var crate := put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	t.ok(main.hands.is_dragging(), "dragging it")
	t.eq(main._builds.lifted, 0, "the crate shows where it is while its ghost is dragged")
	right(true)
	await frames(1)
	right(false)
	await frames(2)
	tell()
	t.eq(land.state.moves, {}, "no move planned")
	t.ok(not main.hands.is_dragging(), "called off")
	t.eq(main._builds.lifted, 0, "and after")
	t.eq(held(), {"builds": [crate]}, "still picked out")
	_mouse(false)
	await frames(2)
	tell()
	t.eq(land.state.moves, {}, "letting go after does nothing")
	finish()


# While a crate's ghost is dragged, the card above the tray says how to turn it, and the line says to let go.
func test_dragging_a_ghost_says_let_go(t):
	await begin()
	var here := far_seen([Vector2i(2, 0)])
	put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	t.eq(main.hands.mode, Hands.MOVING, "")
	t.eq(main._placing_keys().slice(0, 2), [{"key": "R"}, {"words": "Turn"}], "R turns it")
	t.eq(main._what_now()[0], {"words": "Let go where it goes"}, "")
	t.ok(not card().visible, "no selection card while dragging")
	_mouse(false)
	await frames(2)
	tell()
	finish()


# Esc with Roof picked and its panel open: the panel goes, then Roof, then build mode.
func test_esc_closes_the_roof_panel_first(t):
	await begin()
	var at := near(2, 2)
	await shed(at)
	main.build_mode.pick_tool(BuildMode.ROOF)
	main.open_roofs(at)
	await frames(1)
	t.ok(main.panel is RoofPanel, "the roof panel")
	press(KEY_ESCAPE)
	t.ok(main.panel == null, "Esc closes it")
	t.eq(main.build_mode.tool, BuildMode.ROOF, "and Roof stays")
	press(KEY_ESCAPE)
	t.eq(main.build_mode.tool, BuildMode.PLACE, "then Roof's put away")
	t.ok(main.build_mode.is_on, "")
	press(KEY_ESCAPE)
	t.ok(not main.build_mode.is_on, "then build mode closes")
	finish()


# Final review: what's picked out going mid-drag, refused moves, outlines, and what the notes teach.

# A wall picked out and dragged, then taken down by a friend before I let go: the drag ends, and nothing's asked.
func test_a_selection_that_goes_mid_drag_lets_go(t):
	await begin()
	var here := far_seen([Vector2i(3, 0)])
	var wall := Edges.between(here, here + Vector2i(0, 1))
	land.change({"do": "piece", "at": wall, "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	tell()
	await frames(2)
	point_at_wall(wall)
	await click()
	t.eq(held(), {"pieces": [wall]}, "")
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2(0.5, 0.0))
	t.eq(main.hands._drag, Hands.SHIFTING, "dragging it")
	land.change({"do": "piece", "at": wall, "piece": null})
	tell()
	await frames(2)
	t.ok(not main.hands.is_dragging(), "the drag ends")
	_mouse(false)
	await frames(2)
	tell()
	t.eq(land.state.moves, {}, "nothing asked")
	t.ok(not main.hands.has_selection(), "")
	finish()


# Pressing on what's picked out, which goes before the drag starts: no drag.
func test_a_selection_that_goes_mid_press_lets_go(t):
	await begin()
	var here := far_seen([Vector2i(3, 0)])
	var crate := put_build("crate", here)
	var other := put_build("crate", here + Vector2i(1, 0))
	tell()
	await box_over(here, here + Vector2i(1, 0))
	point_at_cell(here)
	_mouse(true)
	await frames(1)
	land.change({"do": "build", "id": crate, "build": null})
	land.change({"do": "build", "id": other, "build": null})
	tell()
	point_at(Vector2(here + Vector2i(3, 0)) + Vector2.ONE * 0.5)
	await frames(2)
	t.ok(not main.hands.is_dragging(), "no drag")
	_mouse(false)
	await frames(2)
	tell()
	t.eq(land.state.moves, {}, "nothing asked")
	finish()


# A refused move keeps what's picked out, to try again; one that's planned lets go of it.
func test_a_refused_move_keeps_the_selection(t):
	await begin()
	var here := far_seen([Vector2i(2, 0)])
	var crate := put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	# The host knows something my PC hasn't heard yet: the crate's Jo's.
	var real := land.state
	Session.state = real.duplicate(true)
	land.state.builds[crate].by = JO
	_mouse(false)
	await frames(2)
	Session.state = real
	tell()
	t.eq(land.state.moves, {}, "refused")
	t.eq(held(), {"builds": [crate]}, "still picked out")
	land.state.builds[crate].by = SAM
	point_at_cell(here)
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	_mouse(false)
	await frames(2)
	tell()
	t.eq(land.state.moves.size(), 1, "planned")
	t.eq(held(), {}, "and let go")
	finish()


# With as many moves planned as one person can, the drag says so before letting go.
func test_too_many_moves_shows_while_dragging(t):
	await begin()
	var here := far_seen([Vector2i(2, 0), Vector2i(0, 2)])
	var crate := put_build("crate", here)
	var other := put_build("crate", here + Vector2i(0, 2))
	tell()
	for i in Shifting.MOST_EACH:
		land.state.moves[1000 + i] = {"by": SAM, "ids": [other], "ats": [], "off": Vector2i(0, -1), "pack": 1, "set_up": 1, "of": "Crate"}
	point_at_cell(here)
	await click()
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	t.ok(Shifting.TOO_MANY in main.hands.note, main.hands.note)
	_mouse(false)
	await frames(2)
	tell()
	t.eq(land.state.moves.size(), Shifting.MOST_EACH, "nothing more asked")
	t.eq(held(), {"builds": [crate]}, "")
	finish()


# The drag says how much work the move is.
func test_the_drag_says_the_work(t):
	await begin()
	var at := far_seen([Vector2i(6, 2), Vector2i(6, 0)])
	var tiles: Rect2i = await shed(at)
	await frames(2)
	await box_over(at, at + Vector2i(2, 2))
	point_at_cell(at + Vector2i(1, 1))
	await hold_and_move_to(Vector2(at + Vector2i(5, 1)) + Vector2.ONE * 0.5)
	var work := Shifting.work(land.state, Shifting.for_box(land.state, tiles))
	t.ok(Hands.SWINGS % work in main.hands.note, "%d: %s" % [work, main.hands.note])
	call_off_and_let_go()
	await frames(2)
	var here := at + Vector2i(4, 0)
	var crate := put_build("crate", here)
	tell()
	point_at_cell(here)
	await click()
	await hold_and_move_to(Vector2(here + Vector2i(2, 0)) + Vector2.ONE * 0.5)
	work = Shifting.work(land.state, {"ids": [crate], "ats": []})
	t.ok(Hands.SWINGS % work in main.hands.note, "a crate's ghost, %d: %s" % [work, main.hands.note])
	call_off_and_let_go()
	finish()


func call_off_and_let_go() -> void:
	press(KEY_ESCAPE)
	_mouse(false)


# Over what's picked out, the note teaches dragging it, but not for what doesn't move on its own.
func test_the_note_says_drag_to_move(t):
	await begin()
	var here := far_seen([Vector2i(4, 0)])
	put_build("crate", here)
	land.state.soil[here + Vector2i(4, 0)] = {"what": ""}
	tell()
	point_at_cell(here)
	await click()
	await frames(2)
	t.ok(Hands.DRAG_TO_MOVE in main.hands.note, main.hands.note)
	await box_over(here + Vector2i(1, 0), here)
	t.eq(main.hands.selection().get("box"), Rect2i(here, Vector2i(2, 1)), "")
	point_at_cell(here)
	await frames(2)
	t.ok(Hands.DRAG_TO_MOVE in main.hands.note, "a box: %s" % main.hands.note)
	point_at_cell(here + Vector2i(4, 0))
	await click()
	await frames(2)
	t.ok(not Hands.DRAG_TO_MOVE in main.hands.note, "soil: %s" % main.hands.note)
	finish()


# A radio planned onto another table has no land of its own where it's going, but its outline can still be clicked there.
func test_a_riders_outline_can_be_clicked(t):
	await begin()
	var here := far_seen([Vector2i(3, 0)])
	var crate := put_build("crate", here)
	var table := put_build("crate", here + Vector2i(3, 0))
	var radio: int = land.state.next_id
	land.change({"do": "build", "id": radio, "build": Tops.riding("wireless", {"on": crate, "at": Vector2(here) + Vector2.ONE * 0.5}, 0).merged({"left": 0, "by": SAM})})
	tell()
	var to: Dictionary = Tops.riding("wireless", {"on": table, "at": Vector2(here + Vector2i(3, 0)) + Vector2.ONE * 0.5}, 0)
	to.erase("what")
	t.eq(land.request(SAM, "plan_move", {"ids": [radio], "ats": [], "to": to}), "", "planned")
	tell()
	var move: int = land.state.moves.keys()[0] if land.state.moves.size() == 1 else 0
	t.eq(Shifting.landing(land.state).cells, {}, "it holds no land")
	point_at_cell(here + Vector2i(3, 0))
	await frames(2)
	t.eq(main.hands._thing_at_pointer(), {"kind": "moves", "key": move}, "its outline's there")
	finish()


# Where moves land is worked out again only when moves, or what's in them, change.
func test_outlines_are_kept_till_moves_change(t):
	await begin()
	var here := far_seen([Vector2i(3, 0)])
	var crate := put_build("crate", here)
	tell()
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "to": {"cell": here + Vector2i(2, 0), "turn": 0}}), "", "")
	tell()
	var move: int = land.state.moves.keys()[0]
	point_at_cell(here + Vector2i(2, 0))
	await frames(2)
	t.eq(main.hands._thing_at_pointer(), {"kind": "moves", "key": move}, "")
	var kept: Dictionary = main.hands._outlines
	await frames(3)
	land.change({"do": "wild", "cell": here + Vector2i(0, 3), "what": ""})
	tell()
	await frames(2)
	t.ok(is_same(kept, main.hands._outlines), "kept while nothing's changed")
	t.eq(land.request(SAM, "call_off_move", {"id": move}), "", "")
	t.eq(land.request(SAM, "plan_move", {"ids": [crate], "ats": [], "to": {"cell": here + Vector2i(0, 2), "turn": 0}}), "", "")
	tell()
	await frames(2)
	t.eq(main.hands._thing_at_pointer(), {}, "the old outline's gone")
	finish()


# Letting go of a box leaves its pale dots on the land while the pointer's elsewhere.
func test_a_box_shows_its_dots_after_letting_go(t):
	await begin()
	var here := far_seen([Vector2i(3, 2)])
	put_build("crate", here)
	put_build("crate", here + Vector2i(2, 1))
	tell()
	await box_over(here, here + Vector2i(2, 1))
	point_at_cell(here + Vector2i(3, 2))
	await frames(2)
	var dots: MeshInstance3D = main.hands._box_mark
	t.ok(dots.is_visible_in_tree(), "the dots show")
	t.eq([dots.position.x, dots.position.z, dots.scale.x, dots.scale.z], [here.x + 1.5, here.y + 1.0, 3.0, 2.0], "over the box")
	finish()


# The card's only made again for changes it reads.
func test_the_card_is_made_again_only_when_it_could_change(t):
	await begin()
	var here := far_seen([Vector2i(3, 0)])
	var crate := put_build("crate", here)
	tell()
	await frames(2)
	main._card_is_old = false
	land.change({"do": "wild", "cell": here + Vector2i(0, 3), "what": ""})
	tell()
	t.ok(not main._card_is_old, "long grass trodden down")
	land.change({"do": "marks", "by": SAM, "keys": [crate], "on": true})
	tell()
	t.ok(main._card_is_old, "marks")
	finish()
