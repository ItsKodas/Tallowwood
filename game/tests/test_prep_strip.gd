extends RefCounted

# The prep strip: pick a dish, make it on the board, and the host puts it in the fridge. Runs as the host, so what I ask is
# answered straight away, without the rest of the screen.

const KitchenLand := preload("res://tests/kitchen_land.gd")
const SAM := "Sam"

var kitchen: KitchenLand
var strip: PrepStrip
var heard: Array = []
var _was := []


func _start(tree: SceneTree, plenty := true) -> void:
	CookTrial.reset()
	kitchen = KitchenLand.new()
	kitchen.kitchen()
	if not plenty:
		var bar: Array = kitchen.land.state.people[SAM].bar.duplicate(true)
		for item in ["lettuces", "tomatoes", "radishes"]:
			Bag.take(bar, item, 3)
		kitchen.land.set_person(SAM, {"bar": bar})
	kitchen.land.take_changes()
	_was = [Session.state, Session.me, Session.world, Session.folder]
	Session.folder = "user://prep_tests/"
	Session.state = kitchen.land.state
	Session.me = SAM
	Session.world = kitchen.land
	heard = []
	strip = PrepStrip.new(kitchen.table, func(sound: String, _loud := 1.0): heard.append(sound))
	tree.root.add_child(strip)
	await tree.process_frame


func _end(tree: SceneTree) -> void:
	if is_instance_valid(strip):
		strip.queue_free()
	await tree.process_frame
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]
	Session.folder = _was[3]
	CookTrial.reset()
	CookTrial.forced = -1


# Time passes on the host, and the strip hears what changed, and settles at the end of the frame.
func _pass(seconds: float) -> void:
	kitchen.drive(seconds)
	_tell_strip(kitchen.land.take_changes())
	strip.refresh()
	var tree: SceneTree = Engine.get_main_loop()
	await tree.process_frame
	await tree.process_frame


# What Main does with the host's news of a lot made.
func _tell_strip(changes: Array) -> void:
	for change in changes:
		if change.get("do", "") == "made_dish" and change.by == SAM and change.id == strip.id:
			strip.made(change.dish, change.many)


func _salads() -> int:
	return Bag.count(kitchen.land.state.builds[kitchen.fridge].slots, "garden_salad")


# A whole garden salad by hand, through the board: chop each food, then build each bowl and stack it.
func _make_a_salad(board: PrepBoard) -> void:
	var steps := board.steps
	for i in steps.foods.size():
		for j in PrepSteps.CUTS:
			board.feed_press(Vector2(steps.food_x(i), 0.5))
			board.feed_release(Vector2(steps.food_x(i), 0.5))
	for k in steps.plates:
		for food in PrepSteps.NEEDS[steps.dish]:
			var from := Vector2(steps.food_x(steps.foods.find(food)), 0.5)
			board.feed_press(from)
			board.feed_drag(PrepSteps.BOWL)
			board.feed_release(PrepSteps.BOWL)
		board.feed_press(PrepSteps.BOWL)
		board.feed_drag(Vector2(0.92, 0.5))
		board.feed_release(Vector2(0.92, 0.5))


func test_picking_a_dish_starts_the_board(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	t.ok(strip.steps != null and strip.steps.dish == "garden_salad", "")
	t.eq(strip.steps.plates, PrepSteps.MOST, "four bowls make the five salads")
	t.ok(Session.state.prepping.get(SAM, {}).get("by_hand", false), "the host knows")
	await _end(tree)


func test_a_whole_lot_by_hand(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(0.5)
	_make_a_salad(strip.board)
	t.ok(strip.steps.is_done(), "packed")
	t.ok("chop" in heard and "finished" in heard, "%s" % [heard])
	await _pass(Dishes.HAND_SECONDS + 0.5)
	t.eq(_salads(), 5, "in the fridge")
	t.ok(strip.steps != null and not strip.steps.is_done() and strip.steps.dish == "garden_salad", "straight into the next lot")
	_make_a_salad(strip.board)
	await _pass(Dishes.HAND_SECONDS + 0.5)
	t.eq(_salads(), 10, "two lots")
	await _end(tree)


func test_the_pile_flies_into_the_fridge(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(0.5)
	_make_a_salad(strip.board)
	t.eq(strip.flights.size(), 0, "not till the host's put it in")
	await _pass(Dishes.HAND_SECONDS + 0.5)
	t.eq(strip.flights.size(), PrepSteps.MOST, "each serving off the pile")
	t.eq(strip.into_fridge, 5, "and the five plates it made")
	for i in 40:
		strip._process(0.05)
	t.eq(strip.flights.size(), 0, "all in")
	t.ok("stacked" in heard, "each lands with a sound")
	for i in 40:
		strip._process(0.05)
	t.eq(strip.into_fridge, 0, "the count's gone")
	await _end(tree)


func test_nothing_flies_when_the_host_turns_it_away(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(0.5)
	_make_a_salad(strip.board)
	# A friend takes the lettuce while I'm finishing.
	var bar: Array = kitchen.land.state.people[SAM].bar.duplicate(true)
	Bag.take(bar, "lettuces", Bag.count(bar, "lettuces"))
	kitchen.land.set_person(SAM, {"bar": bar})
	await _pass(Dishes.HAND_SECONDS + 0.5)
	t.eq(_salads(), 0, "")
	t.eq([strip.flights.size(), strip.into_fridge], [0, 0], "no pile going into the fridge")
	kitchen.land.set_person(SAM, {"bar": kitchen.land.state.people[SAM].bar.duplicate(true)})
	var more: Array = kitchen.land.state.people[SAM].bar.duplicate(true)
	Bag.put(more, "lettuces", 4)
	kitchen.land.set_person(SAM, {"bar": more})
	strip.pick("garden_salad")
	await _pass(0.5)
	_make_a_salad(strip.board)
	strip.steps.stacked = 2
	await _pass(Dishes.HAND_SECONDS + 0.5)
	t.eq(_salads(), 5, "the next one's made")
	t.eq(strip.flights.size(), 2, "its own pile flies, not the one turned away")
	await _end(tree)


func test_the_top_of_the_pile_goes_first(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(0.5)
	_make_a_salad(strip.board)
	await _pass(Dishes.HAND_SECONDS + 0.5)
	t.eq(strip.flights[0].k, PrepSteps.MOST - 1, "")
	await _end(tree)


func test_back_to_the_list_when_theres_not_enough(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree, false)
	strip.pick("garden_salad")
	_make_a_salad(strip.board)
	await _pass(Dishes.HAND_SECONDS + 0.5)
	t.eq(_salads(), 5, "")
	t.eq(strip.steps, null, "nothing more to make")
	await _end(tree)


func test_refresh_keeps_the_board(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(0.2)
	var lettuce := Vector2(strip.steps.food_x(0), 0.5)
	for i in 2:
		strip.board.feed_press(lettuce)
		strip.board.feed_release(lettuce)
	for i in 50:
		strip.refresh()
	t.eq(strip.steps.cuts, [2, 0, 0], "")
	await _end(tree)


func test_a_refused_start_goes_back_to_the_list(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	kitchen.land.change({"do": "build", "id": kitchen.fridge, "build": null})
	strip.pick("garden_salad")
	t.eq(strip.steps, null, "")
	t.eq(Session.state.prepping, {}, "")
	await _end(tree)


func test_stopped_by_the_host_goes_back_to_the_list(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(Dishes.HAND_LONGEST + 1.0)
	t.eq(strip.steps, null, "forgotten, so it ended")
	await _end(tree)


func test_stop_frees_the_table(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	strip.stop()
	t.eq(strip.steps, null, "")
	t.eq(Session.state.prepping, {}, "")
	await _end(tree)


func test_closing_stops_the_lot(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	strip.queue_free()
	await tree.process_frame
	t.eq(Session.state.prepping, {}, "")
	await _end(tree)


func test_what_i_cant_make_is_faint(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	t.ok(strip.can_make("garden_salad"), "")
	t.ok(not strip.can_make("fruit_cup"), "no fruit")
	await _end(tree)


# As a friend sees it: the host's changes come one at a time to my own copy of the land, with a refresh after each, as
# Session and Main do on a client.
func _as_a_client() -> void:
	Session.state = kitchen.land.state.duplicate(true)


func _deliver(tree: SceneTree) -> void:
	for change in kitchen.land.take_changes():
		Homestead.apply(Session.state, change)
		_tell_strip([change])
		strip.refresh()
	await tree.process_frame
	await tree.process_frame


func test_keep_going_on_a_client(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	_as_a_client()
	strip.pick("garden_salad")
	await _deliver(tree)
	kitchen.drive(Dishes.HAND_SECONDS + 0.5)
	await _deliver(tree)
	_make_a_salad(strip.board)
	await _deliver(tree)
	kitchen.drive(0.5)
	await _deliver(tree)
	t.eq(_salads(), 5, "the first lot's in the fridge")
	t.eq(kitchen.land.state.prepping.get(SAM, {}).get("lot", 0), 2, "and the host started the next")
	t.ok(strip.steps != null and strip.steps.step == PrepSteps.CHOP, "so my board's on the next lot too")
	t.eq(strip.flights.size(), PrepSteps.MOST, "and the last lot's pile flies into the fridge")
	await _end(tree)


func test_closing_on_a_client_after_a_lot_frees_the_table(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	_as_a_client()
	strip.pick("garden_salad")
	await _deliver(tree)
	kitchen.drive(Dishes.HAND_SECONDS + 0.5)
	await _deliver(tree)
	_make_a_salad(strip.board)
	await _deliver(tree)
	kitchen.drive(0.5)
	await _deliver(tree)
	strip.queue_free()
	await tree.process_frame
	t.eq(kitchen.land.state.prepping.has(SAM), false, "the table's free when I close the strip")
	await _end(tree)


func test_clicks_alone_make_a_salad_and_sound_right(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(0.1)
	var board := strip.board
	var steps := board.steps
	for i in steps.foods.size():
		for j in PrepSteps.CUTS:
			board.feed_press(Vector2(steps.food_x(i), 0.5))
			board.feed_release(Vector2(steps.food_x(i), 0.5))
	heard.clear()
	var lettuce := Vector2(steps.food_x(steps.foods.find("lettuces")), 0.5)
	board.feed_press(lettuce)
	board.feed_release(lettuce)
	t.eq(heard, [], "heard when it lands in the bowl")
	board.land_now()
	t.eq(heard, ["put_leafy"], "one sound for one click")
	heard.clear()
	board.feed_press(lettuce)
	board.feed_release(lettuce)
	t.eq(heard, ["cant"], "a second lettuce won't go in, and it sounds like it")
	for k in steps.plates:
		for food in PrepSteps.NEEDS[steps.dish]:
			if k == 0 and food == "lettuces":
				continue
			var from := Vector2(steps.food_x(steps.foods.find(food)), 0.5)
			board.feed_press(from)
			board.feed_release(from)
		board.feed_press(PrepSteps.BOWL)
		board.feed_release(PrepSteps.BOWL)
	t.ok(steps.is_done(), "every serving on the pile")
	t.ok(not "finished" in heard, "the last one's still hopping on")
	board.land_now()
	t.ok("finished" in heard, "%s" % [heard])
	await _end(tree)


# Makes a garden salad with clicks alone, and leaves the last serving hopping onto the pile.
func _click_a_salad(board: PrepBoard) -> void:
	var steps := board.steps
	for i in steps.foods.size():
		for j in PrepSteps.CUTS:
			board.feed_press(Vector2(steps.food_x(i), 0.5))
			board.feed_release(Vector2(steps.food_x(i), 0.5))
	for k in steps.plates:
		for food in PrepSteps.NEEDS[steps.dish]:
			var from := Vector2(steps.food_x(steps.foods.find(food)), 0.5)
			board.feed_press(from)
			board.feed_release(from)
		board.feed_press(PrepSteps.BOWL)
		board.feed_release(PrepSteps.BOWL)


func test_a_clicked_lot_goes_off_once_its_last_serving_lands(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(0.5)
	_click_a_salad(strip.board)
	t.ok(strip.steps.is_done(), "")
	t.ok(not strip._sent_done, "the host isn't told while it's in the air")
	strip.refresh()
	t.ok(not strip._sent_done, "not even when something else changes meanwhile (Main refreshes on every change)")
	strip.board.land_now()
	t.ok(strip._sent_done, "told once it lands")
	await _pass(Dishes.HAND_SECONDS + 0.5)
	t.eq(_salads(), 5, "in the fridge")
	await _end(tree)


func test_closing_mid_hop_still_makes_the_lot(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	# Past the host's shortest time for a lot, so it's made the moment it's done.
	await _pass(Dishes.HAND_SECONDS + 0.5)
	_click_a_salad(strip.board)
	strip.queue_free()
	await tree.process_frame
	kitchen.drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(_salads(), 5, "it lands as the strip closes, so nothing's lost")
	await _end(tree)


func test_stop_mid_hop_lands_it_first(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	# Past the host's shortest time for a lot, so it's made the moment it's done.
	await _pass(Dishes.HAND_SECONDS + 0.5)
	_click_a_salad(strip.board)
	strip.stop()
	kitchen.drive(Dishes.HAND_SECONDS + 0.5)
	t.eq(_salads(), 5, "the finished lot still counts")
	await _end(tree)


# Chops every food on the strip's board, each cut right on its mark.
func _chop_on_the_marks() -> void:
	var board := strip.board
	board.measure_food()
	var steps := board.steps
	for i in steps.foods.size():
		for k in PrepSteps.CUTS:
			var at := Vector2(steps.marks_of(i)[k], 0.6)
			board.feed_press(at)
			board.feed_release(at)


func test_a_rated_cut_fills_the_cook_bar(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	CookTrial.reset()
	strip.pick("garden_salad")
	await _pass(0.1)
	strip.board.measure_food()
	var at := Vector2(strip.board.steps.marks_of(0)[0], 0.6)
	strip.board.feed_press(at)
	t.eq(CookTrial.xp, CookTrial.XP.spot_on, "")
	t.ok(strip.cook != null and strip.cook.is_inside_tree(), "the bar's in the strip")
	await _end(tree)


func test_the_cook_bar_keeps_its_xp_across_visits(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	CookTrial.reset()
	strip.pick("garden_salad")
	await _pass(0.1)
	_chop_on_the_marks()
	var xp := CookTrial.xp
	t.eq(xp, 9 * CookTrial.XP.spot_on, "nine cuts, all spot on")
	t.eq(CookTrial.level(), 2, "")
	strip.queue_free()
	await tree.process_frame
	strip = PrepStrip.new(kitchen.table)
	tree.root.add_child(strip)
	await tree.process_frame
	t.eq(CookTrial.xp, xp, "the same XP on the next visit")
	await _end(tree)


func test_a_level_up_shows_on_the_bar(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	CookTrial.reset()
	CookTrial.xp = CookTrial.FIRST - 1
	strip.pick("garden_salad")
	await _pass(0.1)
	strip.board.measure_food()
	var at := Vector2(strip.board.steps.marks_of(0)[0], 0.6)
	strip.board.feed_press(at)
	t.eq(CookTrial.level(), 2, "")
	t.ok(strip.cook._shout > 0.0, "it says so")
	await _end(tree)


func test_chopping_asks_the_host_nothing_new(t):
	var tree: SceneTree = Engine.get_main_loop()
	await _start(tree)
	strip.pick("garden_salad")
	await _pass(0.1)
	kitchen.land.take_changes()
	_chop_on_the_marks()
	var changes := kitchen.land.take_changes()
	t.eq(changes, [], "chopping is all on my screen")
	t.eq(Session.state.get("cook_xp", null), null, "")
	await _end(tree)


func test_no_bar_when_the_trial_is_off(t):
	var tree: SceneTree = Engine.get_main_loop()
	CookTrial.forced = 0
	await _start(tree)
	t.eq(strip.cook, null, "")
	strip.pick("garden_salad")
	await _pass(0.1)
	var at := Vector2(strip.board.steps.marks_of(0)[0], 0.6)
	strip.board.feed_press(at)
	t.eq(CookTrial.xp, 0, "no XP either")
	await _end(tree)
