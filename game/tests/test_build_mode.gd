extends "res://tests/build_main.gd"

# B opens build mode: the camera roams the land and the character stays put.


func test_b_opens_and_closes(t):
	await open_main()
	press(KEY_B)
	t.ok(main.build_mode.is_on, "open")
	t.ok(not main.folks.keys.are_free(), "it has the keys")
	t.eq(main.build_mode.eye, main.folks.spot, "looking at me to start with")
	await frames()
	t.ok(not main.hud.bar.is_visible_in_tree(), "no hotbar")
	t.ok(not main._guide.visible, "no hint line")
	press(KEY_B)
	t.ok(not main.build_mode.is_on, "shut")
	t.ok(main.folks.keys.are_free(), "keys back")
	await frames()
	t.ok(main.hud.bar.is_visible_in_tree(), "hotbar back")
	close_main()


func test_esc_drops_then_closes(t):
	await open_main()
	press(KEY_B)
	main.hands.start_placing("crate")
	press(KEY_ESCAPE)
	t.eq(main.hands.mode, "", "dropped what's picked")
	t.ok(main.build_mode.is_on, "still building")
	press(KEY_ESCAPE)
	t.ok(not main.build_mode.is_on, "then out")
	t.ok(not main.around.has_menu(), "never the Esc menu")
	close_main()


func test_arrows_move_the_camera_not_me(t):
	await open_main()
	var me := main.folks.spot
	press(KEY_B)
	t.ok(not Keys.build_swap, "the Pan keys pan to start with")
	t.eq(Keys.cap("pan_up"), "Up", "and they're the arrows")
	Input.action_press("pan_up")
	await frames(10)
	Input.action_release("pan_up")
	await frames()
	t.ok(main.folks.spot.distance_to(me) < 0.01, "I stayed put")
	t.ok(main.build_mode.eye.distance_to(me) > 0.5, "the camera moved: %s" % main.build_mode.eye)
	t.ok(main._middle().is_equal_approx(main.build_mode.eye), "and that's where it looks")
	press(KEY_B)
	t.ok(main._middle().is_equal_approx(main.folks.spot), "back to me")
	close_main()


func test_camera_stays_on_the_land(t):
	await open_main()
	press(KEY_B)
	Input.action_press("pan_up")
	Input.action_press("pan_left")
	for i in 40:
		main.build_mode.step(0.5)
	t.ok(MapView.AREA.has_point(main.build_mode.eye) or main.build_mode.eye.is_equal_approx(main.build_mode.eye.clamp(MapView.AREA.position, MapView.AREA.end)), "")
	t.ok(main.build_mode.eye.x >= MapView.AREA.position.x and main.build_mode.eye.y >= MapView.AREA.position.y, "%s" % main.build_mode.eye)
	t.ok(main.build_mode.eye.x <= MapView.AREA.end.x and main.build_mode.eye.y <= MapView.AREA.end.y, "")
	close_main()


func test_space_finds_me(t):
	await open_main()
	press(KEY_B)
	main.build_mode.eye = Vector2(70, 50)
	press(KEY_SPACE)
	t.eq(main.build_mode.eye, main.folks.spot, "")
	close_main()


func test_closes_on_sleep_and_rescue(t):
	await open_main()
	press(KEY_B)
	land.state.people[SAM].asleep = true
	main.build_mode.step(0.05)
	t.ok(not main.build_mode.is_on, "asleep")
	land.state.people[SAM].asleep = false
	press(KEY_B)
	t.ok(main.build_mode.is_on, "")
	land.state.people[SAM].out = {"at": Vector2(5, 5)}
	main.build_mode.step(0.05)
	t.ok(not main.build_mode.is_on, "knocked over")
	press(KEY_B)
	t.ok(not main.build_mode.is_on, "and can't open while out cold")
	land.state.people[SAM].erase("out")
	close_main()


# Review Focus 2.
func test_b_at_awkward_moments(t):
	await open_main()
	main.start_talk(Chats.BY_MOOD.values()[0])
	press(KEY_B)
	t.ok(not main.build_mode.is_on, "not in a chat")
	main.end_talk()
	main.toggle_map()
	press(KEY_B)
	t.ok(main.build_mode.is_on and not main.map.visible, "from the map, the map shuts and build mode opens")
	t.ok(main.folks.keys.are_free_but(main.build_mode), "and the map gave the keys back")
	press(KEY_B)
	main.hands.start_placing("wireless")
	press(KEY_B)
	t.ok(main.build_mode.is_on and main.hands.mode == "", "setting a radio down stops first")
	press(KEY_B)
	land.state.people[SAM].asleep = true
	press(KEY_B)
	t.ok(not main.build_mode.is_on, "not asleep")
	land.state.people[SAM].asleep = false
	var bench := put_build("bench", Vector2i(20, 4))
	land.state.people[SAM].seat = {"id": bench, "place": 0, "is_turned": false}
	press(KEY_B)
	t.ok(not main.build_mode.is_on, "not while seated")
	land.state.people[SAM].erase("seat")
	main.around.press_esc()
	press(KEY_B)
	t.ok(not main.build_mode.is_on, "not behind the Esc menu")
	t.ok(main.around.has_menu(), "")
	close_main()


# In build mode, clicking with nothing picked never swings what's in my hand: my character only works through the list.
func test_clicking_swings_nothing(t):
	await open_main()
	var cell := Vector2i(main.folks.spot.floor()) + Vector2i(1, 0)
	land.change({"do": "wild", "cell": cell, "what": "wattle"})
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[0] = {"item": Things.AXE, "count": 1}
	land.set_person(SAM, {"bar": bar})
	main.hands.pick_slot(0)
	await frames()
	press(KEY_B)
	t.ok(main.build_mode.is_on, "")
	t.eq(main.hands.mode, "", "nothing picked")
	main._pointer = main.screen.on_screen(Vector3(cell.x + 0.5, 0.3, cell.y + 0.5))
	main.hands.press(true)
	for i in 10:
		main.hands.step(0.05, main._pointer, true)
	main.hands.press(false)
	t.eq(main.hands._swing, 0.0, "no swing")
	t.eq(land.state.dents.get(cell, 0), 0, "and the tree's untouched")
	close_main()


# Out of build mode my character only does what I could pay for as I left. Back in, it's all mine to do again.
func test_leaving_sets_the_budget(t):
	await open_main()
	land.change({"do": "plans", "what": "timber_floor", "by": SAM, "list": [Edges.of_cell(Vector2i(30, 12))]})
	main.worker.jobs.add_batch(land.state, [{"kind": Jobs.PIECE, "place": {"at": Edges.of_cell(Vector2i(30, 12))}}], Vector2.ZERO)
	var job: Dictionary = main.worker.jobs.list[0]
	press(KEY_B)
	job.why = Homestead.SOMEONE_THERE
	press(KEY_B)
	t.ok(not job.in_budget, "nothing to pay with")
	press(KEY_B)
	t.ok(job.in_budget, "")
	t.eq(job.why, "", "and it tries again")
	await frames()
	t.ok(main.job_sheet.is_visible_in_tree(), "the sheet shows in build mode")
	t.eq(main.job_sheet.title(), JobSheet.TITLE % 1, "")
	main.worker.jobs.drop(0)
	await frames()
	t.ok(not main.job_sheet.is_visible_in_tree(), "nor with nothing on it")
	press(KEY_B)
	await frames()
	t.ok(not main.job_sheet.is_visible_in_tree(), "and not out of it, with nothing being done")
	close_main()


# Sam's working through a floor out of build mode, with planks to pay for it.
func set_to_work() -> void:
	if main.worker.jobs.list.is_empty():
		var at := Edges.of_cell(Vector2i(Plot.START) + Vector2i(9, 3))
		give(SAM, {"planks": 10})
		land.change({"do": "plans", "what": "timber_floor", "by": SAM, "list": [at]})
		land.take_changes()
		main.worker.jobs.add_batch(land.state, [{"kind": Jobs.PIECE, "place": {"at": at}}], main.folks.spot)
	press(KEY_B)
	await frames()
	press(KEY_B)
	await frames()


func mouse(button: MouseButton) -> void:
	for is_down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.pressed = is_down
		event.position = Vector2(300, 200)
		main._unhandled_input(event)


func test_each_take_over_stops_the_work(t):
	await open_main()
	var take_overs := {
		"walking": func():
			Input.action_press("move_right")
			await frames()
			Input.action_release("move_right"),
		"a left click": func(): mouse(MOUSE_BUTTON_LEFT),
		"a right click": func(): mouse(MOUSE_BUTTON_RIGHT),
		"F": func():
			press(KEY_F)
			main.let_go_of_f(),
		"the hotbar": func(): press(KEY_2),
		"a panel": func():
			press(KEY_C)
			main.close_panel(),
		"the map": func():
			press(KEY_M)
			main.map.close(),
		"talking": func():
			main.start_talk(Chats.BY_MOOD.values()[0])
			main.end_talk(),
		"Z": func(): press(KEY_Z),
	}
	for name in take_overs:
		await set_to_work()
		t.ok(main.worker.is_working(), "working before %s" % name)
		await take_overs[name].call()
		await frames(3)
		t.ok(not main.worker.is_working(), "%s takes over" % name)
		t.eq(main.worker.jobs.list.size(), 1, "and %s keeps the job for later" % name)
		main.around.notice.visible = false
		main._to_bed = null
	close_main()


func test_lost_host_empties_the_list(t):
	await open_main()
	await set_to_work()
	Session.lost_host.emit(false)
	t.eq(main.worker.jobs.list.size(), 0, "")
	t.ok(not main.worker.is_working(), "")
	close_main()


# However I leave the land, build mode shuts, so the next land doesn't start in it.
func test_leaving_shuts_build_mode(t):
	await open_main()
	press(KEY_B)
	await frames()
	t.ok(main.build_mode.is_on, "")
	Session.lost_host.emit(false)
	await frames()
	t.eq([main.build_mode.is_on, main.tray.visible, main.hands.in_build], [false, false, false], "shut")
	close_main()


func test_hosting_again_empties_the_list(t):
	await open_main()
	await set_to_work()
	main._on_joined(Plot.START, 0.0)
	t.eq(main.worker.jobs.list.size(), 0, "")
	t.ok(not main.worker.is_working(), "")
	close_main()


func test_no_hammer(t):
	await open_main()
	t.ok(not "has_hammer_out" in main.hands and not "hammer" in main.hud, "no hammer to pick")
	main.hud.off_hand._look_at(0)
	t.eq(main.hud.off_hand.tooltip_text, "Off hand", "an Off hand slot in its place")
	t.eq([main.hud.off_hand.keys, main.hud.off_hand.chosen], [[Keys.cap("off_hand")], -1], "with only its own key, never chosen")
	# Holding the mouse on a plan beside me, with the planks for it, builds nothing.
	var at := Edges.of_cell(Vector2i(main.folks.spot.floor()) + Vector2i(1, 0))
	give(SAM, {"planks": 5})
	land.change({"do": "plans", "what": "timber_floor", "by": SAM, "list": [at]})
	for change in land.take_changes():
		Session.changed.emit(change)
	main.hands.ground_under = func(_pointer: Vector2) -> Vector2: return Edges.middle(at)
	main.hands.press(true)
	await frames(40)
	main.hands.press(false)
	t.ok(land.state.plans.has(at) and not land.state.floors.has(Edges.cell_of(at)), "the plan's still a plan")
	t.eq(main.folks.work, "", "and nothing swung")
	# X only stops.
	press(KEY_X)
	t.eq(main.hands.mode, "", "X takes nothing down")
	t.ok(Hands.dig_it_up().contains("press B, click it, then Del") and Hands.clear_dead() == "To clear it, press B, click it, then Del", "")
	t.ok(Keys.tip("delete_picked").contains("selected"), "Del in the Controls page's keys: %s" % Keys.tip("delete_picked"))
	t.ok(ControlsPage.FIXED.any(func(line): return line[0] == "Right drag"), "and the right drag")
	t.ok(not (Keys.ACTIONS + ControlsPage.FIXED).any(func(line): return "hammer" in str(line)), "no hammer in the Esc menu's help")
	close_main()


# A roof over these tiles, shown as if it came with the game.
func roof_over(cells: Rect2i) -> void:
	for cell in Plot.cells(cells):
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
	main._on_joined(main.folks.spot, 0.0)


func roofs_cast(cells_of: Vector2i) -> Array:
	var out := []
	for roof in main._houses._roofs:
		if roof.cells.has(cells_of):
			for part in roof.node.get_children():
				out.append(part.cast_shadow)
	return out


func test_roofed_rooms_open_in_build_mode(t):
	await open_main()
	var away := Vector2i(main.folks.spot.floor()) + Vector2i(6, 0)
	roof_over(Rect2i(away, Vector2i(3, 3)))
	await frames()
	t.ok(not roofs_cast(away).is_empty() and roofs_cast(away).all(func(cast): return cast == GeometryInstance3D.SHADOW_CASTING_SETTING_ON), "a roof, seen")
	press(KEY_B)
	await frames()
	t.ok(roofs_cast(away).all(func(cast): return cast == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY), "hidden in build mode, still shading")
	press(KEY_B)
	await frames()
	t.ok(roofs_cast(away).all(func(cast): return cast == GeometryInstance3D.SHADOW_CASTING_SETTING_ON), "and back after")
	close_main()


func test_indoors_doesnt_limit_pointing(t):
	await open_main()
	var here := Vector2i(main.folks.spot.floor())
	var away := here + Vector2i(8, 0)
	roof_over(Rect2i(here - Vector2i(1, 1), Vector2i(3, 3)))
	roof_over(Rect2i(away, Vector2i(3, 3)))
	await frames(10)
	t.ok(not main._houses.inside.is_empty(), "indoors")
	t.ok(not main._houses.can_point_at(away + Vector2i.ONE), "another roofed room can't be pointed into")
	press(KEY_B)
	for i in 300:
		if main._houses.shut == 0.0:
			break
		await frames(1)
	t.ok(main._houses.can_point_at(away + Vector2i.ONE) and main._houses.can_point_at_wall(Edges.of_cell(away) + Vector2i(1, 0)), "in build mode it can")
	t.eq([main._houses.inside, main._houses.shut], [{}, 0.0], "and the room I'm in doesn't darken or cut away")
	close_main()


func test_my_jobs_are_marked(t):
	await open_main()
	var at := Edges.of_cell(Vector2i(main.folks.spot.floor()) + Vector2i(5, 0))
	land.change({"do": "plans", "what": "timber_floor", "by": SAM, "list": [at]})
	for change in land.take_changes():
		Session.changed.emit(change)
	press(KEY_B)
	await frames()
	t.eq(main._wishes.job_marks(), [], "no jobs, no marks")
	t.ok(main.folks.marker_shows(), "my character's marked in build mode")
	t.eq(main.folks.marker_colour(), PlainLook.PEOPLE.get(land.state.people[SAM].look.get("color", ""), PlainLook.CREAM), "in my colour")
	main.worker.jobs.add_batch(land.state, [{"kind": Jobs.PIECE, "place": {"at": at}}], main.folks.spot)
	await frames()
	t.eq(main._wishes.job_marks(), [Edges.middle(at)], "a mark on my job")
	t.eq(main._houses.paints_of(at), [Houses.plan_paint(true)], "and it's the blue of getting built")
	var want := {"what": "crate", "cell": Vector2i(main.folks.spot.floor()) + Vector2i(-4, 0), "turn": 0}
	land.change({"do": "wanted", "id": 900, "want": want.merged({"by": SAM})})
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()
	t.eq(main._wishes.paint_of(900), Houses.plan_paint(), "a plan that isn't on my jobs is plain")
	main.worker.jobs.add_batch(land.state, [{"kind": Jobs.WANT, "place": want}], main.folks.spot)
	await frames()
	t.eq(main._wishes.paint_of(900), Houses.plan_paint(true), "until it is")
	main.worker.jobs.clear()
	await frames()
	t.eq([main._houses.paints_of(at), main._wishes.paint_of(900)], [[Houses.plan_paint()], Houses.plan_paint()], "dropped, they're plain again")
	press(KEY_B)
	await frames()
	t.ok(not main.folks.marker_shows(), "and none out of build mode")
	close_main()


func let_go(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = false
	main._input(event)
	main._unhandled_input(event)


func hint_words() -> String:
	return " ".join(main.tray.hint.map(func(part): return part.get("words", part.get("key", ""))))


# R turns what I'm placing, held R spins it round, and Shift lets it go anywhere, in build mode as out of it.
func test_turning_and_placing_freely(t):
	await open_main()
	var window := (Engine.get_main_loop() as SceneTree).root
	var was := window.size
	window.size = Vector2i(1280, 720)
	for i in 30:
		if main.get_viewport().get_visible_rect().size == Vector2(1280, 720):
			break
		await frames(1)
	main._pointer = Vector2(640.0, 250.0)
	press(KEY_B)
	await frames()
	main.build_mode.pick("counter", false)
	await frames()
	t.eq(main.hands.mode, Hands.PLACING, "placing a counter")
	t.ok(hint_words().contains("R Turn") and hint_words().contains("Shift Place freely"), "the tray says how: %s" % hint_words())
	var turn: int = main.hands.turn
	press(KEY_R)
	let_go(KEY_R)
	t.eq(main.hands.turn, (turn + 1) % 4, "a tap of R turns it")
	press(KEY_SHIFT)
	t.ok(main.hands.is_off_grid, "Shift lets it go anywhere")
	await frames()
	t.ok(hint_words().contains("Shift Line it up"), "and the tray says how to line it up again")
	press(KEY_R)
	main._pointer += Vector2(30.0, 0.0)
	await frames(3)
	let_go(KEY_R)
	t.ok(main.hands.tilt != 0 or main.hands.turn != (turn + 1) % 4, "held R spins it to any angle: %d, %d" % [main.hands.turn, main.hands.tilt])
	# Planned where it is, at that angle.
	var angle: int = main.hands.turn * 90 + main.hands.tilt
	var spot := main.folks.spot + Vector2(3.3, 1.6)
	main.hands.ground_under = func(_pointer: Vector2) -> Vector2: return spot
	await frames()
	main.hands.press(true)
	await frames()
	main.hands.press(false)
	await frames()
	var wants: Array = land.state.wanted.values().filter(func(want): return want.what == "counter")
	t.eq(wants.size(), 1, "planned")
	if wants.size() == 1:
		t.eq(wants[0].get("angle"), angle, "at the angle I spun it to")
		t.ok(wants[0].has("at") and wants[0].at.distance_to(spot) < 0.6, "where I put it, off the grid: %s" % [wants[0]])
	press(KEY_SHIFT)
	t.ok(not main.hands.is_off_grid, "Shift again lines it up")
	# A wall's drawn, not turned, so there's nothing to say.
	main.build_mode.pick("timber_wall", true)
	await frames()
	t.eq(hint_words(), "C Kind", "a wall has no turning, only its kind")
	press(KEY_B)
	await frames()
	t.eq(main.tray.hint, [], "")
	t.ok(not main.tray.card().visible, "and the holding card is gone")
	close_main()
	window.size = was


# R turns which way a door opens in build mode, as out of it, and the tray says so. A wall's stone or timber is picked
# from the tray there, so R leaves it alone.
func test_turning_a_door(t):
	await open_main()
	press(KEY_B)
	await frames()
	main.build_mode.pick("door", true)
	await frames()
	t.eq(main.hands.mode, Hands.DRAWING, "drawing a door")
	t.ok(hint_words().contains("R Opens another way"), "the tray says how to turn it: %s" % hint_words())
	var way: int = main.hands.drafting.way
	press(KEY_R)
	let_go(KEY_R)
	await frames()
	t.ok(main.hands.drafting.way != way, "a tap of R turns the door")
	t.eq(main.hands.what, "door", "still a door")
	main.build_mode.pick("timber_wall", true)
	await frames()
	press(KEY_R)
	let_go(KEY_R)
	await frames()
	t.eq(main.hands.what, "timber_wall", "R doesn't swap the wall for stone: C does that")
	press(KEY_B)
	await frames()
	close_main()


func wall_card() -> Variant:
	for tile in main.tray.tiles():
		if tile.kinds.has("timber_wall"):
			return tile
	return null


# The Take down and Move tools are gone, and X with them: with nothing picked, build mode selects.
func test_take_down_and_move_are_gone(t):
	await open_main()
	var tools := (BuildMode as Script).get_script_constant_map()
	t.ok(not tools.has("TAKE_DOWN") and not tools.has("MOVE"), "only Place and Roof: %s" % [tools.keys()])
	press(KEY_B)
	t.eq(main.build_mode.tool, BuildMode.PLACE, "Place to start")
	press(KEY_X)
	t.eq([main.build_mode.tool, main.hands.mode], [BuildMode.PLACE, ""], "X does nothing")
	close_main()


# Roof toggles from the tray, and Esc puts it away before it closes build mode.
func test_roof_toggles_and_esc_puts_it_away(t):
	await open_main()
	press(KEY_B)
	await frames()
	main.tray.tool_button(BuildMode.ROOF).pressed.emit()
	t.eq([main.build_mode.tool, main.hands.build_tool], [BuildMode.ROOF, BuildMode.ROOF], "Roof picked")
	main.tray.tool_button(BuildMode.ROOF).pressed.emit()
	t.eq([main.build_mode.tool, main.hands.build_tool], [BuildMode.PLACE, BuildMode.PLACE], "pressed again, it's put away")
	main.tray.tool_button(BuildMode.ROOF).pressed.emit()
	press(KEY_ESCAPE)
	t.eq(main.build_mode.tool, BuildMode.PLACE, "Esc puts Roof away")
	t.ok(main.build_mode.is_on, "and leaves build mode open")
	press(KEY_ESCAPE)
	t.ok(not main.build_mode.is_on, "then closes it")
	close_main()


# WASD walks my character in build mode, as outside it, and the camera stays where it is. In Build the job list waits
# while I walk, and carries on once I let go.
func test_wasd_walks_and_the_jobs_wait(t):
	await open_main()
	await set_to_work()
	press(KEY_B)
	main.build_mode.set_side(true)
	await frames(3)
	t.ok(main.worker.is_working(), "working to start with")
	var me := main.folks.spot
	var eye := main.build_mode.eye
	Input.action_press("move_down")
	await (Engine.get_main_loop() as SceneTree).create_timer(0.3).timeout
	t.ok(not main.worker.is_working(), "walking holds the jobs")
	t.eq(main.worker.jobs.list.size(), 1, "and keeps them")
	Input.action_release("move_down")
	t.ok(main.folks.spot.distance_to(me) > 0.1, "I walked: %s to %s" % [me, main.folks.spot])
	t.ok(main.build_mode.eye.is_equal_approx(eye), "the camera stayed")
	await frames(3)
	t.ok(main.worker.is_working(), "let go, the jobs carry on")
	# In Plan too, or my character and the list would pull it two ways.
	main.build_mode.set_side(false)
	await frames(3)
	t.ok(main.worker.is_working(), "working in Plan")
	Input.action_press("move_down")
	await frames(3)
	t.ok(not main.worker.is_working(), "walking holds them in Plan too")
	Input.action_release("move_down")
	close_main()


# Holds a key down for a while of real time, as frames can be short with no window.
func hold(action: String, seconds := 0.3) -> void:
	Input.action_press(action)
	await (Engine.get_main_loop() as SceneTree).create_timer(seconds).timeout
	Input.action_release(action)


# With Swap with walking on, the walking keys pan and the Pan keys walk instead.
func test_swap_with_walking(t):
	await open_main()
	Keys.build_swap = true
	press(KEY_B)
	var me := main.folks.spot
	await hold("move_up")
	t.ok(main.folks.spot.distance_to(me) < 0.01, "WASD doesn't walk")
	t.ok(main.build_mode.eye.distance_to(me) > 0.5, "it pans: %s from %s, I am at %s" % [main.build_mode.eye, me, main.folks.spot])
	var eye := main.build_mode.eye
	await hold("pan_right")
	t.ok(main.folks.spot.distance_to(me) > 0.1, "the arrows walk")
	t.ok(main.build_mode.eye.is_equal_approx(eye), "and don't pan")
	press(KEY_B)
	# Outside build mode nothing changes: WASD walks and the arrows do nothing.
	me = main.folks.spot
	await hold("pan_right")
	var arrows_walk := main.folks.spot.distance_to(me) > 0.01
	await hold("move_up")
	var wasd_walks := main.folks.spot.distance_to(me) > 0.1
	Keys.build_swap = false
	t.ok(not arrows_walk, "arrows don't walk outside build mode")
	t.ok(wasd_walks, "WASD does")
	close_main()


func right(is_down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = is_down
	event.button_mask = MOUSE_BUTTON_MASK_RIGHT if is_down else 0
	event.position = at
	event.global_position = at
	main._input(event)
	main._unhandled_input(event)


func slide(at: Vector2, mask := MOUSE_BUTTON_MASK_RIGHT) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = mask
	event.position = at
	event.global_position = at
	main._input(event)
	main._unhandled_input(event)


# A right drag pans, with the ground under the pointer staying under it. Short of the drag distance it's a click, which
# drops what's picked as I let go.
func test_right_drag_pans(t):
	await open_main()
	press(KEY_B)
	await frames()
	main.hands.ground_under = func(pointer: Vector2) -> Vector2: return pointer / 20.0
	main.hands.start_placing("crate")
	var eye := main.build_mode.eye
	var from := Vector2(300, 200)
	right(true, from)
	t.eq(main.hands.mode, Hands.PLACING, "pressing drops nothing")
	slide(from + Vector2(Hands.DRAGS_FROM - 2.0, 0))
	t.eq(main.build_mode.eye, eye, "not past the drag distance, no pan")
	slide(from + Vector2(40, 0))
	t.ok(main.build_mode.eye.is_equal_approx(eye - Vector2(2, 0)), "the ground under the pointer stays under it: %s" % main.build_mode.eye)
	slide(from + Vector2(40, 60))
	t.ok(main.build_mode.eye.is_equal_approx(eye - Vector2(2, 3)), "and keeps following: %s" % main.build_mode.eye)
	right(false, from + Vector2(40, 60))
	t.eq(main.hands.mode, Hands.PLACING, "a drag isn't a click: still placing")
	slide(from, 0)
	t.ok(main.build_mode.eye.is_equal_approx(eye - Vector2(2, 3)), "let go, moving the mouse doesn't pan")
	# A click, a little wobbly, drops it as I let go.
	right(true, from)
	slide(from + Vector2(5, 5))
	t.eq(main.hands.mode, Hands.PLACING, "still placing while it's down")
	right(false, from + Vector2(5, 5))
	t.eq(main.hands.mode, "", "dropped on letting go")
	t.ok(main.build_mode.eye.is_equal_approx(eye - Vector2(2, 3)), "and no pan")
	close_main()


# A drag whose letting go never reached the land (it came up over a panel) ends with the next move of the mouse.
func test_lost_let_go_stops_panning(t):
	await open_main()
	press(KEY_B)
	await frames()
	main.hands.ground_under = func(pointer: Vector2) -> Vector2: return pointer / 20.0
	var eye := main.build_mode.eye
	right(true, Vector2(300, 200))
	slide(Vector2(340, 200))
	var panned := main.build_mode.eye
	t.ok(not panned.is_equal_approx(eye), "panned")
	slide(Vector2(400, 200), 0)
	t.ok(main.build_mode.eye.is_equal_approx(panned), "the button's up: no more pan")
	main.hands.start_placing("crate")
	right(false, Vector2(400, 200))
	t.eq(main.hands.mode, Hands.PLACING, "and its letting go is no click")
	close_main()


func test_c_cycles_the_kind(t):
	PieceKinds.forget()
	await open_main()
	press(KEY_B)
	await frames()
	main.build_mode.pick("timber_wall", true)
	await frames()
	press(KEY_C)
	await frames()
	t.eq(main.hands.what, "stone_wall", "C swaps the wall for stone")
	t.eq(main.hands.mode, Hands.DRAWING, "and I'm still drawing")
	t.eq(wall_card().what, "stone_wall", "and the Wall card shows it")
	press(KEY_C)
	await frames()
	t.eq(main.hands.what, "timber_wall", "again, and it's back to timber")
	main.build_mode.pick("timber_window", true)
	await frames()
	var seen := []
	for i in 4:
		press(KEY_C)
		await frames()
		seen.append(main.hands.what)
	t.eq(seen, ["stone_window", "timber_glass_window", "stone_glass_window", "timber_window"], "a window goes through its four kinds and round")
	main.build_mode.pick("timber_wall", true)
	await frames()
	t.eq(main.hands.what, "timber_wall", "picking a kind draws it")
	press(KEY_B)
	await frames()
	close_main()


# The holding card follows C, in Build and in Plan.
func test_holding_follows_c(t):
	PieceKinds.forget()
	await open_main()
	press(KEY_B)
	await frames()
	# Planks but no bricks, so the two kinds of wall cost differently.
	give(SAM, {"planks": 5})
	main.tray.show_counts(main.tray_counts())
	for is_build in [true, false]:
		main.build_mode.set_side(is_build)
		main.build_mode.pick("timber_wall", true)
		await frames()
		var card := main.tray.card()
		t.eq(card.name_text(), "Timber wall", "the card names the wall in hand")
		t.eq(card.make_text(), "x2", "and what the planks make")
		t.eq(card.lit_chip(), 0, "with the timber chip lit")
		press(KEY_C)
		await frames()
		t.eq(card.name_text(), "Stone wall", "C changes it: %s" % ("Build" if is_build else "Plan"))
		t.eq(card.make_text(), "x0", "and it takes bricks, which I haven't got")
		t.eq(card.make_text(), wall_card().make_text(), "the same count as the Wall card")
		t.eq(wall_card().what, "stone_wall", "the Wall card follows")
		t.eq(card.lit_chip(), 1, "the stone chip is lit")
		t.eq(card.lit_chip(), wall_card().kinds.find(wall_card().what), "the one the Wall card has picked")
		t.eq(card.cost_items(), ["bricks"], "and the card's cost is the stone's")
		press(KEY_C)
		await frames()
		t.eq(card.make_text(), wall_card().make_text(), "back to timber, the counts agree again")
		t.eq(card.cost_items(), ["planks"], "and the cost follows")
	main.build_mode.set_side(true)
	main.build_mode.pick_tool(BuildMode.ROOF)
	await frames()
	t.ok(not main.tray.card().visible, "nothing held with Roof picked")
	press(KEY_B)
	await frames()
	close_main()


func test_c_does_nothing_else(t):
	PieceKinds.forget()
	await open_main()
	press(KEY_B)
	await frames()
	main.build_mode.pick("door", true)
	await frames()
	press(KEY_C)
	await frames()
	t.eq(main.hands.what, "door", "a door has no other kind")
	t.eq(main.hands.mode, Hands.DRAWING, "and I'm still drawing it")
	t.ok(main.panel == null, "and C opens nothing")
	main.build_mode.pick("crate", false)
	await frames()
	press(KEY_C)
	await frames()
	t.eq(main.hands.what, "crate", "a crate stays a crate")
	t.eq(main.hands.mode, Hands.PLACING, "still placing it")
	main.build_mode.pick_tool(BuildMode.ROOF)
	await frames()
	press(KEY_C)
	await frames()
	t.eq(main.build_mode.tool, BuildMode.ROOF, "Roof stays")
	t.ok(main.panel == null, "and nothing opens")
	main.build_mode.pick_tool(BuildMode.PLACE)
	await frames()
	t.eq(main.hands.mode, "", "nothing in hand")
	press(KEY_C)
	await frames()
	t.ok(main.panel == null, "C doesn't open crafting with nothing in hand")
	press(KEY_B)
	await frames()
	press(KEY_C)
	await frames()
	t.ok(main.panel is CraftPanel, "outside build mode C still opens crafting: %s" % main.panel)
	close_main()


# The wheel zooms in build mode, but not over the tray or the jobs list, even once the list can't scroll any further.
func test_wheel_over_the_tray_doesnt_zoom(t):
	await open_main()
	var window := (Engine.get_main_loop() as SceneTree).root
	var was := window.size
	window.size = Vector2i(1280, 720)
	for i in 30:
		if main.get_viewport().get_visible_rect().size == Vector2(1280, 720):
			break
		await frames(1)
	press(KEY_B)
	await frames()
	var tray_box: Rect2 = main.tray._box.get_global_rect()
	main._pointer = tray_box.get_center()
	t.ok(main.tray.covers(main._pointer), "over the tray")
	var high: float = main.screen.view_height()
	wheel(MOUSE_BUTTON_WHEEL_UP)
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	t.eq(main.screen.view_height(), high, "no zooming over the tray")
	main._pointer = Vector2(tray_box.get_center().x, tray_box.position.y - 40.0)
	t.ok(not main.tray.covers(main._pointer) and not main.job_sheet.covers(main._pointer), "over the land: %s above %s" % [main._pointer, tray_box])
	high = main.screen.view_height()
	wheel(MOUSE_BUTTON_WHEEL_UP)
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	t.ok(main.screen.view_height() > high, "the wheel still zooms over the land")
	press(KEY_B)
	await frames()
	close_main()
	window.size = was


func wheel(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = main._pointer
	main._unhandled_input(event)


# Dragging driveway in build mode plans every tile, and on the Build side they're my jobs.
func test_dragging_driveway_plans_it(t):
	await open_main()
	var window := (Engine.get_main_loop() as SceneTree).root
	var was := window.size
	window.size = Vector2i(1280, 720)
	for i in 30:
		if main.get_viewport().get_visible_rect().size == Vector2(1280, 720):
			break
		await frames(1)
	main._pointer = Vector2(640.0, 250.0)
	give(SAM, {"gravel": 20})
	press(KEY_B)
	await frames()
	main.build_mode.pick("driveway", false)
	var from := Vector2i(main.folks.spot.floor()) + Vector2i(1, 2)
	main.hands.ground_under = func(_pointer: Vector2) -> Vector2: return Vector2(from + Vector2i(3, 0)) + Vector2(0.5, 0.5)
	main.hands._lay_from = from
	main.hands._lay_end = Vector2i(-99, -99)
	main.hands._lay_area = false
	await frames(3)
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()
	t.eq(land.state.builds.values().filter(func(one: Dictionary) -> bool: return one.what == "driveway").size(), 0, "nothing laid on the spot")
	var planned: Array = land.state.wanted.values().filter(func(one: Dictionary) -> bool: return one.what == "driveway")
	t.eq(planned.size(), 4, "four tiles planned")
	t.eq(main.worker.jobs.list.filter(func(job: Dictionary) -> bool: return job.kind == Jobs.WANT).size(), 4, "and all four are my jobs")
	press(KEY_B)
	close_main()
	window.size = was


# Just picked, with the pointer not yet anywhere it could go, there's nothing to judge, and no error every frame.
func test_picked_with_nowhere_to_go_yet(t):
	await open_main()
	press(KEY_B)
	await frames()
	main.build_mode.pick("counter", false)
	main.hands._to = {}
	t.eq([main.hands.why_not(), main.hands.would_plan()], ["", false], "nothing to say yet")
	main.build_mode.set_side(true)
	t.eq([main.hands.why_not(), main.hands.would_plan()], ["", false], "nor while building")
	close_main()
