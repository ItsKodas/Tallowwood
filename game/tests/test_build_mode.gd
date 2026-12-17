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
