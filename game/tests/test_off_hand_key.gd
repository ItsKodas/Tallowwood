extends "res://tests/build_main.gd"

# H picks the Off hand. With nothing there my hands are empty; with the flashlight there a click turns it on or off.


func settle() -> void:
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()


func bar_slot_of(item: String) -> int:
	var bar: Array = land.state.people[SAM].bar
	for i in bar.size():
		if bar[i] != null and bar[i].item == item:
			return i
	return -1


func wheel(button: MouseButton) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	main._hear_mouse(event)


func test_h_picks_the_off_hand(t):
	await open_main()
	give(SAM, {"axe": 1})
	await settle()
	main.hands.pick_slot(bar_slot_of("axe"))
	await frames()
	t.eq(main.folks.held, "axe", "the axe to start with")
	press(KEY_H)
	await frames()
	t.ok(main.hands.is_off_hand, "the Off hand is picked")
	t.eq([main.hud.bar.chosen, main.hud.off_hand.chosen], [-1, 0], "its box lights up, and no hotbar box does")
	t.eq(main.folks.held, "", "nothing in my hand")
	t.eq(main.hands.in_hand(), null, "")
	close_main()


func test_1_to_9_leave_the_off_hand(t):
	await open_main()
	press(KEY_H)
	press(KEY_3)
	await frames()
	t.ok(not main.hands.is_off_hand, "")
	t.eq([main.hands.slot, main.hud.bar.chosen, main.hud.off_hand.chosen], [2, 2, -1], "the third box")
	close_main()


func test_the_wheel_goes_1_to_9_then_0(t):
	await open_main()
	main.hands.pick_slot(Things.BAR - 1)
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	t.ok(main.hands.is_off_hand, "after 9 comes the Off hand")
	wheel(MOUSE_BUTTON_WHEEL_DOWN)
	t.eq([main.hands.is_off_hand, main.hands.slot], [false, 0], "then 1")
	wheel(MOUSE_BUTTON_WHEEL_UP)
	t.ok(main.hands.is_off_hand, "back from 1 is the Off hand")
	wheel(MOUSE_BUTTON_WHEEL_UP)
	t.eq([main.hands.is_off_hand, main.hands.slot], [false, Things.BAR - 1], "then 9")
	close_main()


func test_empty_hands_put_nothing_down(t):
	await open_main()
	give(SAM, {"grass": 20, "bell": 1})
	await settle()
	main.hands.pick_slot(bar_slot_of("grass"))
	t.ok(main.hands.can_put_down(), "grass can go down")
	press(KEY_H)
	t.ok(not main.hands.can_put_down(), "but not from empty hands")
	main.hands.pick_slot(bar_slot_of("bell"))
	t.eq(main.hands.sets_down(), "bell", "a bell sets down")
	press(KEY_H)
	t.eq(main.hands.sets_down(), "", "but not from empty hands")
	close_main()


func swing_at_a_tree(t, is_off_hand: bool) -> Vector2i:
	var cell := Vector2i(main.folks.spot.floor()) + Vector2i(1, 0)
	land.change({"do": "wild", "cell": cell, "what": "wattle"})
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[0] = {"item": Things.AXE, "count": 1}
	land.set_person(SAM, {"bar": bar})
	await settle()
	main.hands.pick_slot(0)
	if is_off_hand:
		press(KEY_H)
	await frames()
	main._pointer = main.screen.on_screen(Vector3(cell.x + 0.5, 0.3, cell.y + 0.5))
	main.hands.press(true)
	for i in 30:
		main.hands.step(0.05, main._pointer, true)
		await settle()
	main.hands.press(false)
	return cell


func test_the_axe_swings_at_a_tree(t):
	await open_main()
	var cell: Vector2i = await swing_at_a_tree(t, false)
	t.ok(land.state.dents.get(cell, 0) > 0 or not land.state.wild.has(cell), "the tree's hit")
	close_main()


func test_empty_hands_swing_nothing(t):
	await open_main()
	var cell: Vector2i = await swing_at_a_tree(t, true)
	t.eq(main.hands._swing, 0.0, "no swing")
	t.eq(land.state.dents.get(cell, 0), 0, "and the tree's untouched")
	close_main()


# Empty hands pick what's ripe, as an empty hotbar box does, whatever's in the box I was on.
func test_empty_hands_pick_what_is_ripe(t):
	await open_main()
	var cell := Vector2i(main.folks.spot.floor()) + Vector2i(1, 0)
	land.change({"do": "soil", "cell": cell, "soil": Garden.plant("radishes", land.state.day - Things.CROPS.radishes.days)})
	give(SAM, {"radish_seeds": 5})
	await settle()
	main.hands.pick_slot(0)
	press(KEY_H)
	await frames()
	main._pointer = main.screen.on_screen(Vector3(cell.x + 0.5, 0.1, cell.y + 0.5))
	main.hands.press(true)
	for i in 30:
		main.hands.step(0.05, main._pointer, true)
		await settle()
	main.hands.press(false)
	t.ok(not Garden.is_planted(land.state.soil.get(cell, {})), "picked")
	t.eq(land.state.people[SAM].get("light_on", false), false, "and no light")
	close_main()


func test_a_click_with_the_flashlight_turns_it_on(t):
	await open_main()
	give(SAM, {"flashlight": 1})
	land.request(SAM, "carry_move", {"from_list": "bar", "from": bar_slot_of("flashlight"), "to_list": "off", "to": 0, "item": "flashlight"})
	await settle()
	press(KEY_H)
	await frames()
	main.hands.press(true)
	await settle()
	main.hands.press(false)
	await settle()
	t.eq(land.state.people[SAM].get("light_on", false), true, "on")
	main.hands.press(true)
	await settle()
	main.hands.press(false)
	await settle()
	t.eq(land.state.people[SAM].get("light_on", false), false, "and off")
	close_main()


func test_the_box_shows_picked_and_lit_apart(t):
	await open_main()
	give(SAM, {"flashlight": 1})
	land.request(SAM, "carry_move", {"from_list": "bar", "from": bar_slot_of("flashlight"), "to_list": "off", "to": 0, "item": "flashlight"})
	land.request(SAM, "light", {})
	await settle()
	t.eq([main.hud.off_hand.chosen, main.hud.off_hand.modulate], [-1, Hud.LIGHT_ON], "lit, not picked")
	press(KEY_H)
	await frames()
	t.eq([main.hud.off_hand.chosen, main.hud.off_hand.modulate], [0, Hud.LIGHT_ON], "lit and picked")
	land.request(SAM, "light", {})
	await settle()
	t.eq([main.hud.off_hand.chosen, main.hud.off_hand.modulate], [0, Color.WHITE], "picked, not lit")
	close_main()


func test_clicking_the_box_picks_it(t):
	await open_main()
	main.hud.off_hand.clicked.emit(0, false)
	t.ok(main.hands.is_off_hand, "")
	close_main()


func test_h_works_with_the_map_open(t):
	# A run with no screen has a 64 pixel window, too small for the map. This is the smallest a real one goes.
	(Engine.get_main_loop() as SceneTree).root.size = Main.SMALLEST_WINDOW
	await open_main()
	press(KEY_M)
	await frames()
	press(KEY_H)
	t.ok(main.hands.is_off_hand, "")
	close_main()


func test_empty_hands_store_nothing(t):
	await open_main()
	give(SAM, {"grass": 20})
	await settle()
	main.hands.pick_slot(bar_slot_of("grass"))
	press(KEY_H)
	var said := []
	main.hands.said.connect(func(text): said.append(text))
	main.hands.put_in_at_pointer()
	await settle()
	t.eq(land.state.people[SAM].bar[bar_slot_of("grass")].count, 20, "the grass stays in my bar")
	close_main()


func test_with_a_slot_picked_a_click_leaves_the_light(t):
	await open_main()
	give(SAM, {"flashlight": 1})
	land.request(SAM, "carry_move", {"from_list": "bar", "from": bar_slot_of("flashlight"), "to_list": "off", "to": 0, "item": "flashlight"})
	await settle()
	main.hands.press(true)
	await settle()
	main.hands.press(false)
	await settle()
	t.eq(land.state.people[SAM].get("light_on", false), false, "a click with a hotbar box picked leaves it")
	close_main()



# H only picks the Off hand: it never turns the flashlight on by itself. That's a click.
func test_h_leaves_the_light_alone(t):
	await open_main()
	give(SAM, {"flashlight": 1})
	land.request(SAM, "carry_move", {"from_list": "bar", "from": bar_slot_of("flashlight"), "to_list": "off", "to": 0, "item": "flashlight"})
	await settle()
	press(KEY_H)
	await settle()
	press(KEY_H)
	await settle()
	t.ok(main.hands.is_off_hand, "the Off hand is picked")
	t.eq(land.state.people[SAM].get("light_on", false), false, "and the light's still off")
	t.ok(not ("flashlight" in Keys.ACTIONS.map(func(action): return action["id"])), "there's no Flashlight key")
	close_main()



# The hint line says how to light it, while the Off hand's picked with the flashlight in it.
func test_the_hint_says_click_for_the_light(t):
	await open_main()
	give(SAM, {"flashlight": 1})
	land.request(SAM, "carry_move", {"from_list": "bar", "from": bar_slot_of("flashlight"), "to_list": "off", "to": 0, "item": "flashlight"})
	await settle()
	press(KEY_H)
	await settle()
	t.eq(main._what_now(), [{"words": "Click to turn the flashlight on"}], "how to light it")
	main.hands.press(true)
	await settle()
	main.hands.press(false)
	await settle()
	t.eq(main._what_now(), [{"words": "Click to turn the flashlight off"}], "and how to put it out")
	press(KEY_1)
	await settle()
	t.ok(main._what_now() != [{"words": "Click to turn the flashlight off"}], "not with a hotbar box picked")
	close_main()
