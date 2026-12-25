extends "res://tests/build_main.gd"

# The Off hand on screen: its box, H, the flashlight in the left hand and the light it throws.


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


func flashlight_in_hand() -> void:
	give(SAM, {"flashlight": 1})
	land.request(SAM, "carry_move", {"from_list": "bar", "from": bar_slot_of("flashlight"), "to_list": "off", "to": 0, "item": "flashlight"})
	await settle()


func test_the_box_shows_what_the_off_hand_holds(t):
	await open_main()
	t.eq([main.hud.off_hand.slots, main.hud.off_hand.modulate.a], [[null], 0.5], "faded while empty")
	await flashlight_in_hand()
	t.eq(main.hud.off_hand.slots, [{"item": "flashlight", "count": 1}], "")
	t.eq([main.hud.off_hand.modulate.a, main.hud.off_hand.keys], [1.0, ["H"]], "full strength, with the key that picks it")
	main.hud.off_hand._look_at(0)
	t.eq(main.hud.off_hand.tooltip_text, ItemWords.under("Flashlight", "flashlight"), "")
	var empty: int = land.state.people[SAM].bar.find(null)
	land.request(SAM, "carry_move", {"from_list": "off", "from": 0, "to_list": "bar", "to": empty, "item": "flashlight"})
	land.set_person(SAM, {"plates": Plates.of(["garden_salad", "garden_salad"])})
	await settle()
	t.eq(main.hud.off_hand.slots, [{"item": "garden_salad", "count": 2}], "the plates are in the Off hand")
	close_main()


# H picks the Off hand, and a click on nothing turns the flashlight on or off.
func test_h_then_a_click_turns_the_flashlight_on_and_off(t):
	await open_main()
	await flashlight_in_hand()
	press(KEY_H)
	await settle()
	t.eq(land.state.people[SAM].get("light_on", false), false, "H only picks it")
	main.hands.press(true)
	await settle()
	main.hands.press(false)
	await settle()
	t.eq(land.state.people[SAM].light_on, true, "a click turns it on")
	t.eq(main.hud.off_hand.modulate, Hud.LIGHT_ON, "the box glows")
	main.hands.press(true)
	await settle()
	main.hands.press(false)
	await settle()
	t.eq([land.state.people[SAM].light_on, main.hud.off_hand.modulate], [false, Color.WHITE], "and off")
	close_main()


func test_dragging_into_the_off_hand(t):
	await open_main()
	give(SAM, {"flashlight": 1})
	await settle()
	t.ok(main.drag.targets.any(func(target): return target.get("list") == "off"), "the Off hand takes drops")
	main._on_dropped("bar", bar_slot_of("flashlight"), "off", 0, "flashlight")
	await settle()
	t.eq(land.state.people[SAM].get("off_hand"), {"item": "flashlight", "count": 1}, "")
	close_main()


func test_held_in_the_left_hand(t):
	await open_main()
	var me: Node3D = main.folks.person_of(SAM)
	t.eq(me.off_hand_item(), "", "nothing")
	await flashlight_in_hand()
	await frames(3)
	t.eq(me.off_hand_item(), "flashlight", "the flashlight")
	close_main()


func test_a_lit_flashlight_lights_the_ground_ahead(t):
	await open_main()
	await flashlight_in_hand()
	t.eq(main.flashlights(), [], "off, no light")
	land.request(SAM, "light", {})
	await settle()
	var lights: Array = main.flashlights()
	t.eq(lights.size(), 2, "a pool ahead and a glow at my feet")
	var spot: Vector2 = main.folks.spot
	var ahead := Vector2(lights[0].at.x, lights[0].at.z)
	var facing: float = main.folks.person_of(SAM).aim()
	t.ok(ahead.distance_to(spot) > 1.5, "a few steps away")
	t.ok((ahead - spot).normalized().dot(Vector2.from_angle(facing)) > 0.9, "the way I face")
	t.ok(main.lights_shown().any(func(light): return light.at == lights[0].at), "lit at night like the lanterns")
	close_main()
