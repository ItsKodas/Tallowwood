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


func test_wasd_moves_the_camera_not_me(t):
	await open_main()
	var me := main.folks.spot
	press(KEY_B)
	Input.action_press("move_up")
	await frames(10)
	Input.action_release("move_up")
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
	Input.action_press("move_up")
	Input.action_press("move_left")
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
	t.eq([main.hud.off_hand.keys, main.hud.off_hand.chosen], [[], -1], "with no key, never chosen")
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
	t.ok(Hands.DIG_IT_UP.contains("press B, then Take down") and Farming.CLEAR_DEAD == "To clear it, press B, then Take down", "")
	t.ok(not EscMenu.KEYS.any(func(line): return "hammer" in str(line)), "no hammer in the Esc menu's help")
	close_main()
