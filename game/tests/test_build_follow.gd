extends "res://tests/build_main.gd"

# Follow me, on build mode's tray: the camera stays on my character as it walks, until I pan away.


func follow_button() -> ChunkyButton:
	return main.tray._follows[0]


# Flips Follow me as a click does: a switch changes, then says so. The tray tests press their buttons this way too.
func switch(button: ChunkyButton = null) -> void:
	if button == null:
		var shown: Array = main.tray._follows.filter(func(one): return one.is_visible_in_tree())
		button = shown[0] if not shown.is_empty() else follow_button()
	button.button_pressed = not button.button_pressed
	await frames(1)


func test_off_to_start_with(t):
	await open_main()
	press(KEY_R)
	t.ok(not main.build_mode.follows, "the camera roams on its own")
	t.ok(follow_button().toggle_mode, "the button is a switch")
	t.ok(not follow_button().button_pressed, "and it's off")
	close_main()


func test_the_camera_stays_on_me(t):
	await open_main()
	press(KEY_R)
	main.build_mode.eye = Vector2(70, 50)
	await switch()
	t.ok(main.build_mode.follows, "on")
	t.ok(follow_button().button_pressed, "and the switch shows it")
	t.eq(main.build_mode.eye, main.folks.spot, "straight back to me")
	main.folks.spot += Vector2(3, 2)
	main.build_mode.step(0.016)
	t.eq(main.build_mode.eye, main.folks.spot, "and stays on me as I go")
	t.ok(main._middle().is_equal_approx(main.folks.spot), "that's where it looks")
	close_main()


func test_walking_keys_bring_the_camera_along(t):
	await open_main()
	press(KEY_R)
	await switch()
	var me := main.folks.spot
	Input.action_press("move_right")
	await frames(20)
	Input.action_release("move_right")
	await frames()
	t.ok(main.folks.spot.distance_to(me) > 0.3, "I walked: %s" % main.folks.spot)
	t.ok(main.build_mode.eye.is_equal_approx(main.folks.spot), "the camera came with me: %s" % main.build_mode.eye)
	close_main()


func test_off_again_leaves_the_camera(t):
	await open_main()
	press(KEY_R)
	await switch()
	await switch()
	t.ok(not main.build_mode.follows, "off")
	t.ok(not follow_button().button_pressed, "")
	var eye: Vector2 = main.build_mode.eye
	main.folks.spot += Vector2(3, 2)
	main.build_mode.step(0.016)
	t.eq(main.build_mode.eye, eye, "the camera stays where it was")
	close_main()


func test_pan_keys_stop_following(t):
	await open_main()
	press(KEY_R)
	await switch()
	Input.action_press("pan_up")
	await frames(10)
	Input.action_release("pan_up")
	await frames()
	t.ok(not main.build_mode.follows, "panning lets go of me")
	t.ok(not follow_button().button_pressed, "the switch goes off too")
	t.ok(main.build_mode.eye.distance_to(main.folks.spot) > 0.5, "and the camera moved: %s" % main.build_mode.eye)
	close_main()


func test_a_right_drag_stops_following(t):
	await open_main()
	press(KEY_R)
	await switch()
	t.ok(main.build_mode.follows, "on before the drag")
	var middle := Vector2(main.get_viewport().get_visible_rect().size / 2.0)
	main.build_mode.press_right(middle)
	main.build_mode.slide_right(middle + Vector2(2, 1), true)
	t.ok(main.build_mode.follows, "a nudge isn't a pan")
	main.build_mode.slide_right(middle + Vector2(80, 40), true)
	t.ok(not main.build_mode.follows, "a drag lets go of me")
	t.ok(not follow_button().button_pressed, "")
	main.build_mode.let_go_right()
	close_main()


func test_remembered(t):
	await open_main()
	press(KEY_R)
	await switch()
	press(KEY_R)
	t.ok(ViewSettings.load_build_follow(main.settings_path), "kept in the settings")
	main.folks.spot += Vector2(4, 0)
	press(KEY_R)
	t.ok(main.build_mode.follows, "on the next time")
	t.ok(follow_button().button_pressed, "")
	t.eq(main.build_mode.eye, main.folks.spot, "")
	await switch()
	press(KEY_R)
	t.ok(not ViewSettings.load_build_follow(main.settings_path), "and off again")
	close_main()


func test_both_rows_have_it(t):
	await open_main()
	press(KEY_R)
	t.eq(main.tray._follows.size(), 2, "with words and with only an icon")
	await switch(main.tray._follows[1])
	t.ok(main.build_mode.follows, "")
	for button in main.tray._follows:
		t.ok(button.button_pressed, "both show it")
		t.ok(button.tooltip_text != "", "")
	close_main()


func test_with_swap_the_walking_keys_pan_away(t):
	await open_main()
	Keys.build_swap = true
	press(KEY_R)
	await switch()
	Input.action_press("pan_up")
	await frames(10)
	Input.action_release("pan_up")
	await frames()
	t.ok(main.build_mode.follows, "the Pan keys walk me now, and the camera comes along")
	t.ok(main.build_mode.eye.is_equal_approx(main.folks.spot), "%s" % main.build_mode.eye)
	Input.action_press("move_up")
	await frames(10)
	Input.action_release("move_up")
	await frames()
	t.ok(not main.build_mode.follows, "the walking keys pan, so they let go of me")
	t.ok(not follow_button().button_pressed, "")
	close_main()


func test_at_the_edge_it_keeps_following(t):
	await open_main()
	press(KEY_R)
	await switch()
	main.folks.spot = MapView.AREA.end + Vector2(5, 5)
	main.build_mode.step(0.016)
	t.ok(main.build_mode.follows, "")
	t.eq(main.build_mode.eye, MapView.AREA.end, "the camera stops at the edge of the land")
	close_main()
