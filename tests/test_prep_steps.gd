extends RefCounted

# The prep board's rules: chop each food, build each serving in the bowl, stack it on the pile. Board spots go from (0, 0)
# at the top left to (1, 1) at the bottom right.

# Above the board, over the world, in line with the bowl.
const OFF_THE_BOARD := Vector2(0.65, -0.4)
const PILE := Vector2(0.92, 0.5)


func food_spot(steps: PrepSteps, food: String) -> Vector2:
	return Vector2(steps.food_x(steps.foods.find(food)), 0.6)


func chop_all(steps: PrepSteps) -> Array:
	var said := []
	for i in steps.foods.size():
		for j in PrepSteps.CUTS:
			said.append_array(steps.press(Vector2(steps.food_x(i), 0.5)))
			steps.release(Vector2(steps.food_x(i), 0.5))
	return said


# Drags a piece of food from its pile and lets go at to.
func drag(steps: PrepSteps, food: String, to := PrepSteps.BOWL) -> Array:
	var said := []
	said.append_array(steps.press(food_spot(steps, food)))
	said.append_array(steps.drag_to((food_spot(steps, food) + to) / 2.0))
	said.append_array(steps.drag_to(to))
	said.append_array(steps.release(to))
	return said


func roll(steps: PrepSteps) -> Array:
	var said := []
	said.append_array(steps.press(PrepSteps.BOWL - Vector2(PrepSteps.ROLL_SPAN * 0.5, 0.0)))
	for i in 11:
		said.append_array(steps.drag_to(PrepSteps.BOWL + Vector2(PrepSteps.ROLL_SPAN * (i / 10.0 - 0.5) + 0.01, 0.0)))
	said.append_array(steps.release(PrepSteps.BOWL + Vector2(PrepSteps.ROLL_SPAN * 0.5, 0.0)))
	return said


func build_one(steps: PrepSteps) -> Array:
	var said := []
	for food in PrepSteps.NEEDS[steps.dish]:
		said.append_array(drag(steps, food))
	if steps.dish == "pumpkin_wrap":
		said.append_array(roll(steps))
	return said


func stack(steps: PrepSteps, to := PILE) -> Array:
	var said := []
	said.append_array(steps.press(PrepSteps.BOWL))
	said.append_array(steps.drag_to(to))
	said.append_array(steps.release(to))
	return said


func test_each_food_takes_three_cuts(t):
	var steps := PrepSteps.new("garden_salad", 5)
	t.eq(steps.foods, ["lettuces", "tomatoes", "radishes"], "")
	for i in steps.foods.size():
		for j in PrepSteps.CUTS:
			t.eq(steps.step, PrepSteps.CHOP, "still chopping")
			var said := steps.press(Vector2(steps.food_x(i), 0.4))
			steps.release(Vector2(steps.food_x(i), 0.4))
			t.ok("cut" in said, "%s cut %d: %s" % [steps.foods[i], j, said])
		t.ok(steps.is_cut(i), "%s in pieces" % steps.foods[i])
	t.eq(steps.step, PrepSteps.TOGETHER, "all chopped")


func test_a_click_off_the_food_cuts_nothing(t):
	var steps := PrepSteps.new("garden_salad", 5)
	t.eq(steps.press(PrepSteps.BOWL), [], "the bowl isn't food")
	t.eq(steps.press(PILE), [], "nor the pile")
	t.eq(steps.cuts, [0, 0, 0], "")


func test_a_chopped_food_takes_no_more_cuts(t):
	var steps := PrepSteps.new("fruit_cup", 8)
	var spot := food_spot(steps, "strawberries")
	for i in PrepSteps.CUTS + 2:
		steps.press(spot)
		steps.release(spot)
	t.eq(steps.cuts, [PrepSteps.CUTS, 0], "")
	t.eq(steps.step, PrepSteps.CHOP, "the pineapple's still whole")


func test_bread_is_sliced_and_wraps_are_not_cut(t):
	t.eq(PrepSteps.new("salad_sandwich", 6).foods, ["loaves", "lettuces", "tomatoes"], "")
	t.eq(PrepSteps.new("pumpkin_wrap", 7).foods, ["pumpkins", "tomatoes"], "the wrap is what it's built on")


func test_a_salad_takes_one_of_each_in_any_order(t):
	var steps := PrepSteps.new("garden_salad", 5)
	chop_all(steps)
	t.ok("drop" in drag(steps, "radishes"), "")
	t.ok("miss" in drag(steps, "radishes"), "only one radish")
	t.ok("drop" in drag(steps, "lettuces"), "")
	t.eq(steps.step, PrepSteps.TOGETHER, "")
	var said := drag(steps, "tomatoes")
	t.ok("drop" in said and "pack" in said and "next" in said, "%s" % [said])
	t.eq(steps.in_bowl, ["radishes", "lettuces", "tomatoes"], "")
	t.eq(steps.step, PrepSteps.STACK, "")


func test_a_piece_let_go_off_the_bowl_goes_back(t):
	var steps := PrepSteps.new("garden_salad", 5)
	chop_all(steps)
	t.ok("miss" in drag(steps, "lettuces", OFF_THE_BOARD), "")
	t.ok("miss" in drag(steps, "lettuces", PILE), "not into the pile either")
	t.eq(steps.in_bowl, [], "")
	t.eq(steps.held, "", "")


func test_what_is_held_follows_the_mouse(t):
	var steps := PrepSteps.new("fruit_cup", 8)
	chop_all(steps)
	t.ok("pick" in steps.press(food_spot(steps, "pineapples")), "")
	steps.drag_to(Vector2(0.55, 0.3))
	t.eq(steps.held, "pineapples", "")
	t.eq(steps.hand, Vector2(0.55, 0.3), "")


func test_a_sandwich_has_bread_first_and_last(t):
	var steps := PrepSteps.new("salad_sandwich", 6)
	chop_all(steps)
	t.ok("miss" in drag(steps, "tomatoes"), "bread first")
	t.ok("drop" in drag(steps, "loaves"), "")
	t.ok("miss" in drag(steps, "loaves"), "not the top before the filling")
	t.ok("drop" in drag(steps, "tomatoes"), "")
	t.ok("drop" in drag(steps, "lettuces"), "either order")
	t.ok("drop" in drag(steps, "loaves"), "the top")
	t.eq(steps.step, PrepSteps.STACK, "")


func test_a_wrap_is_rolled_once_it_is_filled(t):
	var steps := PrepSteps.new("pumpkin_wrap", 7)
	chop_all(steps)
	roll(steps)
	t.eq(steps.rolled, 0.0, "nothing to roll yet")
	drag(steps, "pumpkins")
	drag(steps, "tomatoes")
	t.eq(steps.step, PrepSteps.TOGETHER, "filled but not rolled")
	t.eq(steps.words(), "Drag across to roll it", "")
	var said := roll(steps)
	t.ok("roll" in said and "pack" in said and "next" in said, "%s" % [said])
	t.eq(steps.step, PrepSteps.STACK, "")


func test_an_unfinished_serving_stays_put(t):
	var steps := PrepSteps.new("garden_salad", 5)
	chop_all(steps)
	drag(steps, "lettuces")
	t.eq(stack(steps), [], "")
	t.eq(steps.stacked, 0, "")


func test_a_finished_serving_goes_on_the_pile(t):
	var steps := PrepSteps.new("fruit_cup", 8)
	chop_all(steps)
	build_one(steps)
	t.ok("miss" in stack(steps, OFF_THE_BOARD), "")
	t.eq(steps.step, PrepSteps.STACK, "still to stack")
	var said := stack(steps)
	t.ok("stack" in said and "next" in said, "%s" % [said])
	t.eq(steps.stacked, 1, "")
	t.eq(steps.in_bowl, [], "a fresh cup")
	t.eq(steps.step, PrepSteps.TOGETHER, "")


func test_a_whole_lot_of_every_dish(t):
	for dish in PrepSteps.NEEDS:
		var plates: int = Dishes.RECIPES[dish].gives
		var steps := PrepSteps.new(dish, plates)
		chop_all(steps)
		var said := []
		for i in plates:
			t.ok(not steps.is_done(), dish)
			said.append_array(build_one(steps))
			said.append_array(stack(steps))
		t.ok(steps.is_done(), dish)
		t.eq(steps.stacked, plates, dish)
		t.eq(said.count("done"), 1, dish)
		t.eq(said.count("stack"), plates, dish)
		t.eq(steps.press(PrepSteps.BOWL), [], "%s: nothing more to do" % dish)


func test_the_words_say_what_to_do(t):
	var steps := PrepSteps.new("salad_sandwich", 6)
	t.eq(steps.words(), "Click each one to chop it", "")
	chop_all(steps)
	t.eq(steps.words(), "Drag in a slice of bread", "")
	drag(steps, "loaves")
	t.eq(steps.words(), "Drag in the filling", "")
	drag(steps, "lettuces")
	drag(steps, "tomatoes")
	t.eq(steps.words(), "Bread on top", "")
	drag(steps, "loaves")
	t.eq(steps.words(), "Drag it onto the pile", "")
	var salad := PrepSteps.new("garden_salad", 5)
	chop_all(salad)
	t.eq(salad.words(), "Drag the pieces in", "")


func test_click_to_pick_up_and_click_to_put_down(t):
	var steps := PrepSteps.new("garden_salad", 5)
	chop_all(steps)
	var spot := food_spot(steps, "tomatoes")
	steps.press(spot)
	t.eq(steps.release(spot), [], "a click keeps hold of it")
	t.eq(steps.held, "tomatoes", "")
	steps.drag_to(Vector2(0.6, 0.4))
	t.eq(steps.hand, Vector2(0.6, 0.4), "it follows the mouse with the button up")
	t.ok("drop" in steps.press(PrepSteps.BOWL), "the next click puts it down")
	t.eq(steps.release(PrepSteps.BOWL), [], "")
	t.eq(steps.in_bowl, ["tomatoes"], "")
	steps.press(food_spot(steps, "lettuces"))
	steps.release(food_spot(steps, "lettuces"))
	t.ok("miss" in steps.press(OFF_THE_BOARD), "a click off the board sends it back")
	t.eq(steps.held, "", "")


func test_let_go_drops_whatever_is_held(t):
	var steps := PrepSteps.new("fruit_cup", 8)
	chop_all(steps)
	steps.press(food_spot(steps, "pineapples"))
	steps.drag_to(Vector2(0.55, 0.2))
	t.ok("miss" in steps.let_go(), "")
	t.eq(steps.held, "", "")
	t.eq(steps.in_bowl, [], "")


func test_dragging_a_piece_back_to_its_pile_puts_it_back(t):
	var steps := PrepSteps.new("garden_salad", 4)
	chop_all(steps)
	var spot := food_spot(steps, "tomatoes")
	steps.press(spot)
	steps.drag_to(PrepSteps.BOWL)
	steps.drag_to(spot)
	t.ok("miss" in steps.release(spot), "")
	t.eq(steps.held, "", "not stuck to the mouse")


func test_clicking_the_pile_again_puts_it_back(t):
	var steps := PrepSteps.new("garden_salad", 4)
	chop_all(steps)
	var spot := food_spot(steps, "tomatoes")
	steps.press(spot)
	steps.release(spot)
	t.ok("miss" in steps.press(spot), "")
	t.eq(steps.held, "", "")


func test_a_click_is_as_far_up_as_across(t):
	var steps := PrepSteps.new("garden_salad", 4)
	steps.shape = Vector2(1.0, 112.0 / 420.0)
	chop_all(steps)
	var spot := food_spot(steps, "tomatoes")
	steps.press(spot)
	t.eq(steps.release(spot + Vector2(0.0, 0.04)), [], "a 4 px wobble up and down is still a click")
	t.eq(steps.held, "tomatoes", "")


func test_clicks_roll_a_wrap_too(t):
	var steps := PrepSteps.new("pumpkin_wrap", 4)
	chop_all(steps)
	drag(steps, "pumpkins")
	drag(steps, "tomatoes")
	var said := []
	for i in 3:
		said.append_array(steps.press(PrepSteps.BOWL))
		said.append_array(steps.release(PrepSteps.BOWL))
	t.ok("roll" in said and "pack" in said, "%s" % [said])
	t.eq(steps.step, PrepSteps.STACK, "")


func test_the_mouse_leaving_the_board_drops_what_a_click_picked_up(t):
	var board := PrepBoard.new()
	board.steps = PrepSteps.new("garden_salad", 4)
	chop_all(board.steps)
	var spot := food_spot(board.steps, "radishes")
	board.feed_press(spot)
	board.feed_release(spot)
	t.eq(board.steps.held, "radishes", "carried by a click")
	board.notification(Control.NOTIFICATION_MOUSE_EXIT)
	t.eq(board.steps.held, "", "back to its pile, so a click on the world doesn't leave it stuck")
	board.free()


func test_each_pile_holds_just_what_the_lot_takes(t):
	var steps := PrepSteps.new("salad_sandwich", 4)
	chop_all(steps)
	t.eq([steps.left_of("loaves"), steps.left_of("lettuces"), steps.left_of("tomatoes")], [8, 4, 4], "two slices a sandwich")
	steps.press(food_spot(steps, "loaves"))
	t.eq(steps.left_of("loaves"), 7, "one in hand")
	steps.drag_to(OFF_THE_BOARD)
	steps.release(OFF_THE_BOARD)
	t.eq(steps.left_of("loaves"), 8, "back on the pile")
	drag(steps, "loaves")
	t.eq(steps.left_of("loaves"), 7, "one in the sandwich")
	build_one(steps)
	stack(steps)
	t.eq([steps.left_of("loaves"), steps.left_of("lettuces"), steps.left_of("tomatoes")], [6, 3, 3], "one sandwich made")


func test_the_last_serving_empties_every_pile(t):
	for dish in PrepSteps.NEEDS:
		var steps := PrepSteps.new(dish, PrepSteps.MOST)
		chop_all(steps)
		for i in PrepSteps.MOST:
			build_one(steps)
			stack(steps)
		for food in steps.foods:
			t.eq(steps.left_of(food), 0, "%s: no %s left over" % [dish, food])


func test_an_empty_pile_gives_nothing(t):
	var steps := PrepSteps.new("garden_salad", 1)
	chop_all(steps)
	drag(steps, "lettuces")
	t.eq(steps.left_of("lettuces"), 0, "")
	t.eq(steps.press(food_spot(steps, "lettuces")), [], "")
	t.eq(steps.held, "", "nothing to pick up")


func test_a_piece_picked_up_by_a_click_is_off_its_pile(t):
	var steps := PrepSteps.new("fruit_cup", 4)
	chop_all(steps)
	var spot := food_spot(steps, "pineapples")
	steps.press(spot)
	steps.release(spot)
	t.eq(steps.left_of("pineapples"), 3, "")
	build_one(steps)
	t.eq(steps.step, PrepSteps.TOGETHER, "the cup still wanted a strawberry")
