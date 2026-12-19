extends RefCounted

# On the prep board, what a click sends hops over to where it goes, and lands before it shows there; and in the cook trial
# the knife is the pointer, its edge right where the cut lands. Board spots go from (0, 0) at the top left to (1, 1) at the
# bottom right.


func _board(dish: String) -> PrepBoard:
	var board := PrepBoard.new()
	board.size = Vector2(936.0, 279.0)
	board.steps = PrepSteps.new(dish, 4)
	return board


func _food(board: PrepBoard, food: String) -> Vector2:
	return Vector2(board.steps.food_x(board.steps.foods.find(food)), 0.6)


func _chop_all(board: PrepBoard) -> void:
	for i in board.steps.foods.size():
		for j in PrepSteps.CUTS:
			board.steps.press(Vector2(board.steps.food_x(i), 0.5))
			board.steps.release(Vector2(board.steps.food_x(i), 0.5))


func _click(board: PrepBoard, at: Vector2) -> void:
	board.feed_press(at)
	board.feed_release(at)


func _wait(board: PrepBoard, seconds: float) -> void:
	board._process(seconds)


func test_a_clicked_piece_hops_into_the_bowl_and_shows_there_when_it_lands(t):
	var board := _board("garden_salad")
	_chop_all(board)
	_click(board, _food(board, "radishes"))
	t.eq(board.steps.in_bowl, ["radishes"], "it's in, as far as the rules go")
	t.eq(board.glides.size(), 1, "on its way")
	t.eq(board.shown_in_bowl(), 0, "not in the bowl till it lands")
	_wait(board, PrepBoard.GLIDE * 0.5)
	t.eq(board.shown_in_bowl(), 0, "still in the air halfway")
	_wait(board, PrepBoard.GLIDE + PrepBoard.LAND)
	t.eq(board.glides.size(), 0, "")
	t.eq(board.shown_in_bowl(), 1, "landed")
	board.free()


func test_a_dragged_piece_does_not_hop(t):
	var board := _board("garden_salad")
	_chop_all(board)
	board.feed_press(_food(board, "radishes"))
	board.feed_drag(PrepSteps.BOWL)
	board.feed_release(PrepSteps.BOWL)
	t.eq(board.glides.size(), 0, "it's already where it was let go")
	t.eq(board.shown_in_bowl(), 1, "")
	board.free()


func test_a_refused_click_does_not_hop(t):
	var board := _board("salad_sandwich")
	_chop_all(board)
	_click(board, _food(board, "tomatoes"))
	t.eq(board.glides.size(), 0, "it shakes instead")
	board.free()


func test_the_bowl_gets_its_lid_when_the_last_piece_lands(t):
	var board := _board("fruit_cup")
	_chop_all(board)
	_click(board, _food(board, "strawberries"))
	_click(board, _food(board, "pineapples"))
	t.eq(board.steps.step, PrepSteps.STACK, "")
	t.ok(not board.is_packed_shown(), "open while the last piece is in the air")
	_wait(board, PrepBoard.GLIDE + PrepBoard.LAND)
	t.ok(board.is_packed_shown(), "lidded once it's in")
	board.free()


func test_a_clicked_serving_hops_onto_the_pile(t):
	var board := _board("fruit_cup")
	_chop_all(board)
	_click(board, _food(board, "strawberries"))
	_click(board, _food(board, "pineapples"))
	_wait(board, PrepBoard.GLIDE + PrepBoard.LAND)
	_click(board, PrepSteps.BOWL)
	t.eq(board.steps.stacked, 1, "")
	t.eq(board.shown_stacked(), 0, "the pile grows when it lands")
	_wait(board, PrepBoard.GLIDE + PrepBoard.LAND)
	t.eq(board.shown_stacked(), 1, "")
	board.free()


func test_clicking_the_bowl_lands_what_is_still_going_into_it(t):
	var board := _board("fruit_cup")
	_chop_all(board)
	var landed := []
	board.landed.connect(func(words): landed.append_array(words))
	_click(board, _food(board, "strawberries"))
	_click(board, _food(board, "pineapples"))
	_click(board, PrepSteps.BOWL)
	t.ok("drop" in landed and "pack" in landed, "the pieces land first: %s" % [landed])
	t.eq(board.glides.size(), 1, "just the serving's in the air")
	board.free()


func test_sounds_of_a_hop_wait_for_its_landing(t):
	var board := _board("garden_salad")
	_chop_all(board)
	var hushed := []
	var landed := []
	board.happened.connect(func(words): hushed.append(board.hush))
	board.landed.connect(func(words): landed.append_array(words))
	_click(board, _food(board, "radishes"))
	t.eq(hushed, [true], "the strip is told to keep the sound for later")
	t.eq(landed, [], "")
	_wait(board, PrepBoard.GLIDE + PrepBoard.LAND)
	t.eq(landed, ["drop"], "")
	hushed.clear()
	board.feed_press(_food(board, "lettuces"))
	board.feed_drag(PrepSteps.BOWL)
	board.feed_release(PrepSteps.BOWL)
	t.eq(hushed, [false, false], "a drag's sounds aren't held back")
	board.free()


func test_land_now_lands_everything_at_once(t):
	var board := _board("garden_salad")
	_chop_all(board)
	var landed := []
	board.landed.connect(func(words): landed.append_array(words))
	_click(board, _food(board, "radishes"))
	_click(board, _food(board, "lettuces"))
	board.land_now()
	t.eq(board.glides.size(), 0, "")
	t.eq(landed, ["drop", "drop"], "")
	t.eq(board.shown_in_bowl(), 2, "")
	board.free()


func test_new_steps_drop_what_was_hopping(t):
	var board := _board("garden_salad")
	_chop_all(board)
	_click(board, _food(board, "radishes"))
	board.steps = PrepSteps.new("fruit_cup", 4)
	t.eq(board.glides.size(), 0, "")
	board.free()


func test_a_hop_goes_up_and_over(t):
	var board := _board("garden_salad")
	_chop_all(board)
	var from := _food(board, "radishes")
	_click(board, from)
	var to := board.glide_to(board.glides[0])
	_wait(board, PrepBoard.GLIDE * 0.5)
	var mid := board.glide_at(board.glides[0])
	t.ok(mid.x > from.x and mid.x < to.x, "on its way across")
	t.ok(mid.y < minf(from.y, to.y), "higher than both ends")
	_wait(board, PrepBoard.GLIDE * 0.5)
	t.ok(board.glide_at(board.glides[0]).distance_to(to) < 0.001, "where it shows once it lands")
	board.free()


func test_clicks_roll_a_wrap_smoothly_and_drags_at_once(t):
	var board := _board("pumpkin_wrap")
	_chop_all(board)
	_click(board, _food(board, "pumpkins"))
	_click(board, _food(board, "tomatoes"))
	board.land_now()
	_click(board, PrepSteps.BOWL)
	t.ok(board.steps.rolled > 0.3, "")
	t.ok(board.shown_roll < board.steps.rolled, "it rolls over a moment")
	_wait(board, 1.0)
	t.ok(absf(board.shown_roll - board.steps.rolled) < 0.0001, "and gets there")
	board.feed_press(PrepSteps.BOWL - Vector2(0.06, 0.0))
	board.feed_drag(PrepSteps.BOWL + Vector2(0.04, 0.0))
	t.ok(absf(board.shown_roll - board.steps.rolled) < 0.0001, "a drag rolls it right under the mouse")
	board.free()


func test_a_wrap_rolled_by_clicks_is_bagged_once_it_is_rolled(t):
	var board := _board("pumpkin_wrap")
	_chop_all(board)
	_click(board, _food(board, "pumpkins"))
	_click(board, _food(board, "tomatoes"))
	board.land_now()
	for i in PrepSteps.ROLL_CLICKS:
		_click(board, PrepSteps.BOWL)
	t.eq(board.steps.step, PrepSteps.STACK, "")
	t.ok(not board.is_packed_shown(), "still rolling up")
	_wait(board, 1.0)
	t.ok(board.is_packed_shown(), "")
	board.free()


func test_hops_land_in_the_order_they_went(t):
	var board := _board("garden_salad")
	_chop_all(board)
	_click(board, _food(board, "radishes"))
	_wait(board, 0.1)
	_click(board, _food(board, "lettuces"))
	_wait(board, PrepBoard.GLIDE + PrepBoard.LAND - 0.1 + 0.001)
	t.eq(board.shown_in_bowl(), 1, "the first's in")
	t.eq(board.glides.size(), 1, "the second's still on its way")
	_click(board, _food(board, "tomatoes"))
	_wait(board, PrepBoard.GLIDE + PrepBoard.LAND)
	t.eq(board.shown_in_bowl(), 3, "")
	t.ok(board.is_packed_shown(), "")
	board.free()


func test_picking_up_the_bowl_lands_what_is_going_into_it(t):
	var board := _board("fruit_cup")
	_chop_all(board)
	_click(board, _food(board, "strawberries"))
	_click(board, _food(board, "pineapples"))
	board.feed_press(PrepSteps.BOWL)
	t.eq(board.glides.size(), 0, "in before it's carried off")
	t.ok(board.is_packed_shown(), "")
	board.free()


func test_what_is_carried_stays_on_the_board(t):
	var board := _board("garden_salad")
	_chop_all(board)
	board.feed_press(_food(board, "radishes"))
	board.feed_drag(Vector2(1.4, -0.3))
	var at := board.held_at()
	t.ok(at.x <= 1.0 and at.y >= 0.0, "drawn at the board's edge, not over the panel: %s" % at)
	board.free()


# ---- The knife, in the cook trial

func _trial(dish: String) -> PrepBoard:
	CookTrial.reset()
	CookTrial.forced = 1
	var board := _board(dish)
	board.measure_food()
	return board


func _column(board: PrepBoard) -> float:
	return board._food_px() / board.size.x


func test_a_cut_snaps_to_the_food_s_columns(t):
	var board := _trial("garden_salad")
	var px := _column(board)
	var mark: float = board.steps.marks_of(0)[1]
	t.ok(absf(board.cut_x(0, mark + px * 0.3) - mark) < 0.000001, "a bit off a tick is on it")
	t.ok(absf(board.cut_x(0, mark + px * 0.7) - (mark + px)) < 0.000001, "nearer the next column is on that")
	var span := board.steps.span_of(0)
	t.ok(absf(board.cut_x(0, span.x - 0.2) - span.x) < 0.000001, "never off the food")
	CookTrial.forced = -1
	board.free()


func test_the_knife_s_edge_is_where_the_cut_lands(t):
	var board := _trial("garden_salad")
	var px := _column(board)
	for dish_food in board.steps.foods.size():
		var i: int = dish_food
		var mouse := Vector2(board.steps.marks_of(i)[0] + px * 1.2, 0.6)
		board.feed_drag(mouse)
		var edge := board.knife_edge()
		t.ok(absf(edge - board.cut_x(i, mouse.x)) < 0.000001, "the edge shows the snapped spot")
		board.feed_press(mouse)
		board.feed_release(mouse)
		t.ok(absf(board.steps.cut_spots[i].back() - edge) < 0.000001, "and the cut lands there")
		t.ok("near_enough" in [board.popups[i].word], "one column off a tick is near enough: %s" % board.popups[i].word)
	CookTrial.forced = -1
	board.free()


func test_a_cut_on_a_tick_is_spot_on_and_two_columns_off_is_a_bit_off(t):
	var board := _trial("fruit_cup")
	var px := _column(board)
	var mark: float = board.steps.marks_of(0)[0]
	_click(board, Vector2(mark + px * 0.4, 0.6))
	t.eq(board.popups[0].word, "spot_on", "")
	var other: float = board.steps.marks_of(1)[2]
	_click(board, Vector2(other + px * 2.0, 0.6))
	t.eq(board.popups[1].word, "bit_off", "")
	CookTrial.forced = -1
	board.free()


func test_the_pointer_hides_only_over_a_food_to_chop_in_the_trial(t):
	var board := _trial("garden_salad")
	board.feed_drag(_food(board, "lettuces"))
	t.ok(board.hides_pointer(), "the knife is the pointer over a food")
	board.feed_drag(Vector2(0.65, 0.6))
	t.ok(not board.hides_pointer(), "not over the bowl")
	t.eq(board.knife_edge(), INF, "and no knife")
	board.feed_drag(_food(board, "lettuces"))
	CookTrial.forced = 0
	t.ok(not board.hides_pointer(), "not with the trial off")
	CookTrial.forced = 1
	_chop_all(board)
	board.feed_drag(_food(board, "lettuces"))
	t.ok(not board.hides_pointer(), "not once it's chopped")
	CookTrial.forced = -1
	board.free()


func test_the_arrow_hides_over_a_food_and_comes_back(t):
	var board := _trial("garden_salad")
	board.feed_drag(_food(board, "lettuces"))
	board._process(0.01)
	t.eq(board.mouse_default_cursor_shape, Cursors.NONE, "the knife is the pointer")
	board.feed_drag(Vector2(0.65, 0.6))
	board._process(0.01)
	t.eq(board.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "over the bowl")
	board.feed_drag(_food(board, "lettuces"))
	board._process(0.01)
	board.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	board._process(0.01)
	t.eq(board.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "back when the window loses the mouse")
	board.feed_drag(_food(board, "lettuces"))
	board.notification(Control.NOTIFICATION_MOUSE_EXIT)
	board._process(0.01)
	t.eq(board.mouse_default_cursor_shape, Control.CURSOR_POINTING_HAND, "and when the mouse leaves the board")
	CookTrial.forced = -1
	board.free()


func test_without_the_trial_cuts_are_not_snapped(t):
	CookTrial.reset()
	CookTrial.forced = 0
	var board := _board("garden_salad")
	var x := board.steps.food_x(0) + 0.0123
	board.feed_press(Vector2(x, 0.6))
	board.feed_release(Vector2(x, 0.6))
	t.ok(absf(board.steps.cut_spots[0][0] - x) < 0.000001, "where it was clicked")
	CookTrial.forced = -1
	board.free()
