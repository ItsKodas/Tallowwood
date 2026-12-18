extends RefCounted

# The cut quality trial: each chop is rated by how close it lands to its mark, and fake Cook XP fills a bar. Board spots go
# from (0, 0) at the top left to (1, 1) at the bottom right.


func _cut(steps: PrepSteps, i: int, x: float) -> Array:
	var said := steps.press(Vector2(x, 0.6))
	steps.release(Vector2(x, 0.6))
	return said


func _gap(steps: PrepSteps, i: int) -> float:
	return steps.marks_of(i)[1] - steps.marks_of(i)[0]


func test_a_cut_on_its_mark_is_spot_on(t):
	var steps := PrepSteps.new("garden_salad", 4)
	var x: float = steps.marks_of(0)[0]
	var said := _cut(steps, 0, x)
	t.ok("cut" in said and "spot_on" in said, "%s" % [said])
	t.eq(steps.cut_spots[0].size(), 1, "")
	t.ok(absf(steps.cut_spots[0][0] - x) < 0.000001, "where it was clicked")
	t.eq(steps.last_cut, 0, "")


func test_ratings_by_distance(t):
	var steps := PrepSteps.new("garden_salad", 4)
	var g := _gap(steps, 0)
	t.ok("spot_on" in _cut(steps, 0, steps.marks_of(0)[0] - 0.2 * g), "a fifth of the gap off")
	t.ok("near_enough" in _cut(steps, 0, steps.marks_of(0)[1] + 0.4 * g), "two fifths off")
	t.ok("bit_off" in _cut(steps, 0, steps.marks_of(0)[2] + 0.7 * g), "well past the last mark")


func test_halving_first_is_spot_on(t):
	var steps := PrepSteps.new("fruit_cup", 4)
	t.ok("spot_on" in _cut(steps, 0, steps.marks_of(0)[1]), "the middle first")
	t.ok("spot_on" in _cut(steps, 0, steps.marks_of(0)[0]), "then the left")


func test_a_used_mark_is_not_aimed_at_again(t):
	var steps := PrepSteps.new("garden_salad", 4)
	var x: float = steps.marks_of(0)[0]
	_cut(steps, 0, x)
	var said := _cut(steps, 0, x)
	t.ok(not "spot_on" in said, "the left mark's taken, so it's a whole gap from the middle: %s" % [said])


func test_a_cut_off_the_food_is_kept_on_it(t):
	var steps := PrepSteps.new("garden_salad", 4)
	var span := steps.span_of(0)
	var slot_edge := steps.food_x(0) + (PrepSteps.FOOD_TO - PrepSteps.FOOD_FROM) * 0.5 / steps.foods.size() - 0.001
	t.ok(slot_edge > span.y, "the slot is wider than the food")
	t.ok("bit_off" in _cut(steps, 0, slot_edge), "")
	t.ok(absf(steps.cut_spots[0][0] - span.y) < 0.000001, "cut at the food's edge")


func test_cuts_still_count(t):
	var steps := PrepSteps.new("pumpkin_wrap", 4)
	for k in PrepSteps.CUTS:
		_cut(steps, 0, steps.marks_of(0)[k])
	t.eq(steps.cuts, [PrepSteps.CUTS, 0], "")
	t.ok(steps.is_cut(0), "")


func test_board_marks_are_used(t):
	var steps := PrepSteps.new("garden_salad", 4)
	var x := steps.food_x(0)
	steps.marks = [[x - 0.02, x, x + 0.02]]
	steps.spans = [Vector2(x - 0.03, x + 0.03)]
	t.eq(steps.marks_of(0), [x - 0.02, x, x + 0.02], "")
	t.ok("spot_on" in _cut(steps, 0, x), "")
	t.eq(steps.span_of(1), Vector2(steps.food_x(1) - 0.05, steps.food_x(1) + 0.05), "foods the board didn't measure keep the default")


func test_levels(t):
	var at := [0, 49, 50, 124, 125, 224, 225].map(func(total): return CookTrial.level_at(total))
	t.eq(at, [1, 1, 2, 2, 3, 3, 4], "50, then 75, then 100 more")


func test_add_says_when_the_level_goes_up(t):
	CookTrial.forced = -1
	CookTrial.reset()
	CookTrial.reset()
	var ups := []
	for k in 5:
		ups.append(CookTrial.add("spot_on"))
	t.eq(ups, [false, false, false, false, true], "")
	t.eq(CookTrial.xp, 50, "")
	t.eq(CookTrial.level(), 2, "")
	t.eq([CookTrial.into_level(), CookTrial.needed()], [0, 75], "")
	CookTrial.add("near_enough")
	CookTrial.add("bit_off")
	t.eq(CookTrial.xp, 61, "7 and 4")
	t.eq(CookTrial.add("cut"), false, "other words give nothing")
	t.eq(CookTrial.xp, 61, "")
	CookTrial.reset()


func test_xp_outlives_a_bar(t):
	CookTrial.forced = -1
	CookTrial.reset()
	CookTrial.reset()
	var bar := CookTrial.new()
	CookTrial.add("spot_on")
	bar.free()
	bar = CookTrial.new()
	t.eq(CookTrial.xp, 10, "")
	bar.free()
	CookTrial.reset()


func test_the_trial_is_on_from_the_project(t):
	CookTrial.forced = -1
	t.ok(CookTrial.is_on(), "tests run from the project folder")
	t.ok(CookTrial.on_for(false), "")
	t.ok(not CookTrial.on_for(true), "off in exported builds, debug or not")
	CookTrial.forced = 0
	t.ok(not CookTrial.is_on(), "")
	CookTrial.forced = 1
	t.ok(CookTrial.is_on(), "")
	CookTrial.forced = -1


# A board out of the tree draws a picture's pixel 6 units across; this is the game's board at that scale.
func _board(dish: String) -> PrepBoard:
	var board := PrepBoard.new()
	board.size = Vector2(936.0, 279.0)
	board.steps = PrepSteps.new(dish, 4)
	return board


func test_marks_sit_on_the_food(t):
	CookTrial.forced = -1
	CookTrial.reset()
	for dish in PrepSteps.NEEDS:
		var board := _board(dish)
		board.measure_food()
		var steps := board.steps
		for i in steps.foods.size():
			var span := steps.span_of(i)
			var at := steps.marks_of(i)
			var half := (PrepSteps.FOOD_TO - PrepSteps.FOOD_FROM) * 0.5 / steps.foods.size()
			t.ok(span.x >= steps.food_x(i) - half and span.y <= steps.food_x(i) + half, "%s %s: the food fits its slot" % [dish, steps.foods[i]])
			t.ok(span.x < at[0] and at[0] < at[1] and at[1] < at[2] and at[2] < span.y, "%s %s: marks across it, %s in %s" % [dish, steps.foods[i], at, span])
		board.free()


func test_a_rated_cut_pops_up_over_its_food(t):
	CookTrial.forced = -1
	CookTrial.reset()
	var board := _board("garden_salad")
	board.measure_food()
	var x: float = board.steps.marks_of(1)[0]
	board.feed_press(Vector2(x, 0.6))
	board.feed_release(Vector2(x, 0.6))
	t.eq(board.popups.keys(), [1], "")
	t.eq(board.popups[1].word, "spot_on", "")
	var far: float = board.steps.span_of(1).y
	board.feed_press(Vector2(far, 0.6))
	board.feed_release(Vector2(far, 0.6))
	t.eq(board.popups[1].word, "bit_off", "the next cut on it takes its place")
	t.eq(board.popups.size(), 1, "")
	board.free()


func test_popups_fade(t):
	CookTrial.forced = -1
	CookTrial.reset()
	var board := _board("fruit_cup")
	board.measure_food()
	var x: float = board.steps.marks_of(0)[0]
	board.feed_press(Vector2(x, 0.6))
	board._process(PrepBoard.POP + 0.01)
	t.eq(board.popups, {}, "")
	board.free()


func test_nothing_pops_up_when_the_trial_is_off(t):
	CookTrial.forced = 0
	var board := _board("fruit_cup")
	var x: float = board.steps.marks_of(0)[0]
	board.feed_press(Vector2(x, 0.6))
	t.eq(board.popups, {}, "")
	t.eq([board.steps.marks, board.steps.spans], [[], []], "the board measures nothing")
	CookTrial.forced = -1
	board.free()


func test_a_narrow_board_keeps_each_food_in_its_slot(t):
	var board := _board("garden_salad")
	board.size = Vector2(600.0, 160.0)
	board.measure_food()
	var steps := board.steps
	var half := (PrepSteps.FOOD_TO - PrepSteps.FOOD_FROM) * 0.5 / steps.foods.size()
	for i in steps.foods.size():
		var span := steps.span_of(i)
		t.ok(span.x >= steps.food_x(i) - half and span.y <= steps.food_x(i) + half, "%s fits: %s" % [steps.foods[i], span])
	board.free()


func test_marks_are_evenly_spaced(t):
	for dish in PrepSteps.NEEDS:
		var board := _board(dish)
		board.measure_food()
		for i in board.steps.foods.size():
			var at := board.steps.marks_of(i)
			t.ok(absf((at[1] - at[0]) - (at[2] - at[1])) < 0.00001, "%s %s: %s" % [dish, board.steps.foods[i], at])
		board.free()


func test_a_bit_off_cut_uses_up_no_mark(t):
	var steps := PrepSteps.new("garden_salad", 4)
	var g := _gap(steps, 0)
	t.ok("bit_off" in _cut(steps, 0, steps.marks_of(0)[0] - 0.9 * g), "")
	t.ok("spot_on" in _cut(steps, 0, steps.marks_of(0)[0]), "the left mark's still there to hit")


func test_a_used_mark_says_so(t):
	var steps := PrepSteps.new("garden_salad", 4)
	var g := _gap(steps, 0)
	_cut(steps, 0, steps.marks_of(0)[0] + 0.45 * g)
	t.ok(steps.is_mark_used(0, 0), "near enough uses it")
	t.ok(not steps.is_mark_used(0, 1), "")


func test_big_foods_sit_on_whole_screen_pixels_and_fit_the_board(t):
	for dish in PrepSteps.NEEDS:
		for board_size in [Vector2(936.0, 279.0), Vector2(630.0, 168.0), Vector2(1572.0, 420.0)]:
			var board := _board(dish)
			board.size = board_size
			var px: float = board._food_px()
			t.eq(fmod(px, 3.0), 0.0, "%s at %s: %s is whole screen pixels" % [dish, board_size, px])
			var bottom: float = 0.6 * board_size.y + 13.0 * 6.0 * 0.5
			t.ok(bottom - 14.0 * px >= 0.0, "%s at %s: the food and its ticks fit under the top" % [dish, board_size])
			board.free()
