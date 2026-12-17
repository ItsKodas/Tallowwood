extends RefCounted

# The prep board's rules: chop, put it together, pack it, for each dish. Board spots go from (0, 0) at the top left to (1, 1)
# at the bottom right.


func chopped(dish: String, plates := 5) -> PrepSteps:
	var steps := PrepSteps.new(dish, plates)
	for i in PrepSteps.CUTS:
		steps.press(Vector2(0.4, 0.4))
		steps.release()
	return steps


func along_the_row(steps: PrepSteps) -> Array:
	var said := []
	said.append_array(steps.press(Vector2(0.02, PrepSteps.ROW_Y)))
	for i in 41:
		said.append_array(steps.drag_to(Vector2(0.02 + i * 0.024, PrepSteps.ROW_Y)))
	steps.release()
	return said


func test_four_clicks_chop_anything(t):
	for dish in PrepSteps.GESTURES:
		var steps := PrepSteps.new(dish, 5)
		var last := []
		for i in PrepSteps.CUTS:
			t.eq(steps.step, 0, "%s still chopping" % dish)
			last = steps.press(Vector2(0.1 + i * 0.2, 0.3))
			steps.release()
		t.ok("cut" in last and "next" in last, "%s: %s" % [dish, last])
		t.eq(steps.step, 1, dish)
		t.eq(steps.cuts, PrepSteps.CUTS, "")


func test_toss_is_a_hold(t):
	var steps := chopped("garden_salad")
	steps.press(Vector2(0.5, 0.5))
	steps.hold(0.5)
	t.eq(steps.step, 1, "")
	t.ok(absf(steps.together - 0.5 / PrepSteps.TOSS_SECONDS) < 0.01, "part tossed")
	steps.release()
	steps.hold(0.5)
	t.ok(absf(steps.together - 0.5 / PrepSteps.TOSS_SECONDS) < 0.01, "not while let go")
	steps.press(Vector2(0.5, 0.5))
	var said := steps.hold(0.45)
	t.eq(steps.step, 2, "")
	t.ok("next" in said, "")


func test_stack_drops_layers_in_order(t):
	var steps := chopped("salad_sandwich")
	for i in PrepSteps.LAYERS.size():
		t.eq(steps.step, 1, "")
		var said := steps.press(Vector2(0.9, 0.1))
		steps.release()
		t.ok("layer" in said, "")
	t.eq(steps.step, 2, "")


func test_roll_is_a_drag_up(t):
	var steps := chopped("pumpkin_wrap")
	steps.press(Vector2(0.5, 0.2))
	steps.drag_to(Vector2(0.5, 0.9))
	steps.release()
	t.eq(steps.together, 0.0, "down does nothing")
	steps.press(Vector2(0.5, 0.9))
	steps.drag_to(Vector2(0.5, 0.6))
	steps.release()
	t.ok(steps.together > 0.4 and steps.together < 0.6, "halfway: %s" % steps.together)
	steps.press(Vector2(0.5, 0.9))
	steps.drag_to(Vector2(0.5, 0.75))
	steps.release()
	t.ok(steps.together > 0.4, "never goes back")
	steps.press(Vector2(0.5, 0.6))
	var said := steps.drag_to(Vector2(0.5, 0.25))
	t.eq(steps.step, 2, "rolled")
	t.ok("next" in said, "")


func test_spoon_and_pack_follow_the_pointer(t):
	var steps := chopped("fruit_cup", 8)
	var said: Array = along_the_row(steps)
	t.eq(said.count("fill"), 8, "every cup")
	t.eq(steps.step, 2, "")
	said = along_the_row(steps)
	t.eq(said.count("pack"), 8, "")
	t.eq(steps.step, 3, "")
	t.ok(steps.is_done() and "done" in said, "")


func test_pack_a_few_at_a_time(t):
	var steps := chopped("pumpkin_wrap", 5)
	steps.press(Vector2(0.5, 0.9))
	steps.drag_to(Vector2(0.5, 0.2))
	steps.release()
	t.eq(steps.step, 2, "")
	var said: Array = steps.press(Vector2(steps.plate_x(0), PrepSteps.ROW_Y))
	said.append_array(steps.drag_to(Vector2(steps.plate_x(1), PrepSteps.ROW_Y)))
	steps.release()
	t.eq(said.count("pack"), 2, "")
	t.eq(steps.packed, [true, true, false, false, false], "")
	said = along_the_row(steps)
	t.eq(said.count("pack"), 3, "only the rest")
	t.ok(steps.is_done(), "")


func test_presses_off_the_row_do_nothing_when_packing(t):
	var steps := chopped("salad_sandwich", 6)
	for i in PrepSteps.LAYERS.size():
		steps.press(Vector2(0.5, 0.5))
		steps.release()
	t.eq(steps.step, 2, "")
	t.eq(steps.press(Vector2(0.5, 0.1)), [], "")
	t.eq(steps.drag_to(Vector2(0.9, 0.1)), [], "")
	t.eq(steps.packed.count(true), 0, "")


func test_plates_sit_along_the_row(t):
	var steps := PrepSteps.new("fruit_cup", 8)
	t.ok(steps.plate_x(0) > 0.0 and steps.plate_x(7) < 1.0 and steps.plate_x(0) < steps.plate_x(7), "")


func test_words_for_every_step(t):
	for dish in PrepSteps.GESTURES:
		var steps := PrepSteps.new(dish, 5)
		for step in 4:
			steps.step = step
			t.ok(steps.words() != "", "%s step %d" % [dish, step])
