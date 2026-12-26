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


# Presses and lets go on one spot: a click.
func click(steps: PrepSteps, at: Vector2) -> Array:
	var said := []
	said.append_array(steps.press(at))
	said.append_array(steps.release(at))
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
	t.ok("nope" in drag(steps, "radishes"), "only one radish")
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
	steps.press(food_spot(steps, "pineapples"))
	t.ok("pick" in steps.drag_to(Vector2(0.55, 0.3)), "picked up as the drag starts")
	t.eq(steps.held, "pineapples", "")
	t.eq(steps.hand, Vector2(0.55, 0.3), "")


func test_a_sandwich_has_bread_first_and_last(t):
	var steps := PrepSteps.new("salad_sandwich", 6)
	chop_all(steps)
	t.ok("nope" in drag(steps, "tomatoes"), "bread first")
	t.ok("drop" in drag(steps, "loaves"), "")
	t.ok("nope" in drag(steps, "loaves"), "not the top before the filling")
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
	t.eq(steps.words(), "Click it or drag across to roll it", "")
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
	t.eq(steps.words(), "Cut on the marks. The closer, the better", "")
	chop_all(steps)
	t.eq(steps.words(), "Click or drag in a slice of bread", "")
	drag(steps, "loaves")
	t.eq(steps.words(), "Click or drag in the filling", "")
	drag(steps, "lettuces")
	drag(steps, "tomatoes")
	t.eq(steps.words(), "Bread on top", "")
	drag(steps, "loaves")
	t.eq(steps.words(), "Click it or drag it onto the pile", "")
	var salad := PrepSteps.new("garden_salad", 5)
	chop_all(salad)
	t.eq(salad.words(), "Click or drag the pieces in", "")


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


func test_a_click_on_a_pile_sends_a_piece_to_the_bowl(t):
	var steps := PrepSteps.new("garden_salad", 4)
	chop_all(steps)
	var said := click(steps, food_spot(steps, "tomatoes"))
	t.ok("drop" in said, "%s" % [said])
	t.eq(steps.in_bowl, ["tomatoes"], "")
	t.eq(steps.held, "", "nothing left in hand")
	t.eq(steps.left_of("tomatoes"), 3, "one off its pile")


func test_a_click_the_bowl_cant_take_leaves_the_piece_on_its_pile(t):
	var steps := PrepSteps.new("salad_sandwich", 4)
	chop_all(steps)
	var said := click(steps, food_spot(steps, "tomatoes"))
	t.ok("nope" in said, "bread goes first: %s" % [said])
	t.eq(steps.in_bowl, [], "")
	t.eq(steps.held, "", "")
	t.eq(steps.left_of("tomatoes"), 4, "still on its pile")
	click(steps, food_spot(steps, "loaves"))
	click(steps, food_spot(steps, "lettuces"))
	t.ok("nope" in click(steps, food_spot(steps, "lettuces")), "one lettuce a sandwich")
	t.eq(steps.in_bowl, ["loaves", "lettuces"], "")


func test_a_click_is_as_far_up_as_across(t):
	var steps := PrepSteps.new("garden_salad", 4)
	steps.shape = Vector2(1.0, 112.0 / 420.0)
	chop_all(steps)
	var spot := food_spot(steps, "tomatoes")
	steps.press(spot)
	t.ok("drop" in steps.release(spot + Vector2(0.0, 0.04)), "a 4 px wobble up and down is still a click")
	t.eq(steps.in_bowl, ["tomatoes"], "")


func test_a_click_on_the_finished_serving_stacks_it(t):
	var steps := PrepSteps.new("fruit_cup", 4)
	chop_all(steps)
	build_one(steps)
	var said := click(steps, PrepSteps.BOWL)
	t.ok("stack" in said, "%s" % [said])
	t.eq(steps.stacked, 1, "")
	t.eq(steps.step, PrepSteps.TOGETHER, "a fresh cup")


func test_a_whole_lot_of_every_dish_by_clicks_alone(t):
	for dish in PrepSteps.NEEDS:
		var steps := PrepSteps.new(dish, PrepSteps.MOST)
		chop_all(steps)
		for i in PrepSteps.MOST:
			for food in PrepSteps.NEEDS[dish]:
				t.ok("drop" in click(steps, food_spot(steps, food)), "%s: %s goes in" % [dish, food])
			if dish == "pumpkin_wrap":
				for j in PrepSteps.ROLL_CLICKS:
					click(steps, PrepSteps.BOWL)
			t.ok("stack" in click(steps, PrepSteps.BOWL), "%s: serving %d on the pile" % [dish, i + 1])
		t.ok(steps.is_done(), dish)
		for food in steps.foods:
			t.eq(steps.left_of(food), 0, "%s: no %s left over" % [dish, food])


func test_a_click_never_leaves_anything_in_hand(t):
	var board := PrepBoard.new()
	board.steps = PrepSteps.new("garden_salad", 4)
	chop_all(board.steps)
	var spot := food_spot(board.steps, "radishes")
	board.feed_press(spot)
	board.feed_release(spot)
	t.eq(board.steps.held, "", "nothing follows the mouse after a click")
	t.eq(board.steps.in_bowl, ["radishes"], "")
	board.free()


# The first and last rows of a board picture you can see.
func seen_rows(name: String) -> Vector2i:
	var image := PrepPictures.texture(name).get_image()
	var rows := Vector2i(image.get_height(), -1)
	for y in image.get_height():
		for x in image.get_width():
			if image.get_pixel(x, y).a > 0.0:
				rows = Vector2i(mini(rows.x, y), maxi(rows.y, y))
				break
	return rows


func test_the_rolled_wrap_shows_only_once_rolling_starts_and_sits_on_the_flat_one(t):
	var board := PrepBoard.new()
	board.size = Vector2(936, 279)
	board.steps = PrepSteps.new("pumpkin_wrap", 4)
	chop_all(board.steps)
	drag(board.steps, "pumpkins")
	drag(board.steps, "tomatoes")
	t.eq(board.log_at(PrepSteps.BOWL), Vector2.INF, "filled but not rolled: just the flat wrap")
	t.eq(board.flat_at(PrepSteps.BOWL), PrepSteps.BOWL, "where it was put together")
	# In board spots: a picture's row and the flat wrap's height, as drawn.
	var row := board._dot() / board.size.y
	var high := board._high("wrap_flat")
	var log_high := board._high("wrap_rolled")
	var flat_rows := seen_rows("wrap_flat")
	var log_rows := seen_rows("wrap_rolled")
	var was := -INF
	for clicks in [1, 2]:
		board.steps.press(PrepSteps.BOWL)
		board.steps.release(PrepSteps.BOWL)
		board._process(1.0)
		var squash := maxf(1.0 - board.steps.rolled, 0.15)
		# The flat part stands on its bottom, shrinking upwards.
		var flat_bottom := board.flat_at(PrepSteps.BOWL).y + high * 0.5
		var flat_top := flat_bottom - high * squash + flat_rows.x * row * squash
		var flat_low := flat_bottom - high * squash + (flat_rows.y + 1) * row * squash
		var at := board.log_at(PrepSteps.BOWL)
		var log_top := at.y - log_high * 0.5 + log_rows.x * row
		var log_bottom := at.y - log_high * 0.5 + (log_rows.y + 1) * row
		t.ok(log_bottom >= flat_top - 0.0001, "after %d: touching the flat wrap, no gap (bottom %s, flat's top %s)" % [clicks, log_bottom, flat_top])
		t.ok(log_top <= flat_top + 0.0001, "after %d: on top of it, not sunk into it" % clicks)
		var middle := (log_top + maxf(log_bottom, flat_low)) * 0.5
		t.ok(absf(middle - PrepSteps.BOWL.y) < 0.0001, "after %d: the two together are kept in the middle (%s)" % [clicks, middle])
		t.ok(at.y - flat_bottom > was, "after %d: rolled further down the flat part than before" % clicks)
		was = at.y - flat_bottom
	board.free()


func test_a_refused_click_shakes_its_pile(t):
	var board := PrepBoard.new()
	board.steps = PrepSteps.new("salad_sandwich", 4)
	chop_all(board.steps)
	var spot := food_spot(board.steps, "tomatoes")
	board.feed_press(spot)
	board.feed_release(spot)
	t.eq(board.refused, "tomatoes", "shows which one can't go in yet")
	board.feed_press(food_spot(board.steps, "loaves"))
	board.feed_release(food_spot(board.steps, "loaves"))
	t.eq(board.refused, "", "a piece that goes in shakes nothing")
	board.free()


func test_a_click_makes_one_sound_and_a_drag_picks_up_as_it_goes(t):
	var steps := PrepSteps.new("garden_salad", 4)
	chop_all(steps)
	var spot := food_spot(steps, "tomatoes")
	t.eq(steps.press(spot), [], "nothing heard yet: it may be a click")
	t.eq(steps.release(spot), ["drop"], "just the drop")
	spot = food_spot(steps, "lettuces")
	steps.press(spot)
	t.eq(steps.drag_to(spot + Vector2(0.01, 0.0)), [], "a wobble isn't a drag")
	t.eq(steps.drag_to(spot + Vector2(0.1, 0.0)), ["pick"], "picked up once it moves")
	t.eq(steps.drag_to(spot + Vector2(0.15, 0.0)), [], "only once")


func test_a_press_while_something_is_held_puts_it_back(t):
	var steps := PrepSteps.new("garden_salad", 4)
	chop_all(steps)
	steps.press(food_spot(steps, "tomatoes"))
	# Its let-go never came.
	steps.press(PrepSteps.BOWL)
	t.eq(steps.held, "", "")
	t.eq(steps.left_of("tomatoes"), 4, "back on its pile")
	steps.release(PrepSteps.BOWL)
	t.eq(steps.in_bowl, [], "the lost one doesn't drop in")


func test_a_far_let_go_is_a_drag_even_without_moves(t):
	var steps := PrepSteps.new("garden_salad", 4)
	chop_all(steps)
	steps.press(food_spot(steps, "tomatoes"))
	t.ok("miss" in steps.release(OFF_THE_BOARD), "it goes back, not into the bowl")
	t.eq(steps.in_bowl, [], "")


func test_a_refused_click_shakes_for_a_moment(t):
	var board := PrepBoard.new()
	board.steps = PrepSteps.new("salad_sandwich", 4)
	chop_all(board.steps)
	var spot := food_spot(board.steps, "tomatoes")
	board.feed_press(spot)
	board.feed_release(spot)
	t.ok(board._shake > 0.0, "it shakes")
	board._process(PrepBoard.SHAKE + 0.01)
	t.eq(board._shake, 0.0, "and stops")
	board.free()
