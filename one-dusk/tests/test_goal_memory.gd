extends "res://tests/pages_kit.gd"

# What the goals remember from one moment to the next: how long work has been waiting, and the bell.


func yard() -> Dictionary:
	var view := view_in("dusk")
	view.players.Alex.badge = "yard_boss"
	view.players.Jo = view.players.Alex.merged({"badge": "grower+fire+builder"}, true)
	view.yard.vehicles = [vehicle(7, "semi", 0)]
	return view


func test_whoever_has_the_job_goes_first(t):
	var memory := GoalMemory.new()
	var view := yard()
	t.ok(memory.goal(view, "Sam").ask != "park", "Alex parks trucks")
	t.eq(GoalMemory.new().goal(view, "Alex").ask, "park", "and is asked straight away")
	view.now += GoalMemory.OWNER_GOES_FIRST - 1.0
	t.ok(memory.goal(view, "Sam").ask != "park", "Alex might still be on the way")
	view.now += 1.0
	t.eq(memory.goal(view, "Sam").ask, "park", "it's been waiting too long")
	view.yard.vehicles.append(vehicle(8, "ute", 0))
	view.yard.vehicles[0].square = 1
	t.ok(memory.goal(view, "Sam").ask != "park", "that one's done, and the next has only just come")

func test_a_new_game_starts_the_wait_again(t):
	var memory := GoalMemory.new()
	var view := yard()
	view.now = 200.0
	memory.goal(view, "Sam")
	view.now = 0.0
	memory.goal(view, "Sam")
	view.now = GoalMemory.OWNER_GOES_FIRST
	t.eq(memory.goal(view, "Sam").ask, "park", "counting from the new clock")

func test_a_job_with_nobody_in_it_does_not_wait(t):
	var view := yard()
	view.players.Alex.connected = false
	t.eq(GoalMemory.new().goal(view, "Sam").ask, "park", "Alex dropped out")

func test_the_bell_is_mentioned_for_a_while_each_day(t):
	var memory := GoalMemory.new()
	var view := busy_yard()
	view.players.Alex.badge = "grower+fire+builder+yard_boss"
	view.yard.vehicles.append(vehicle(10, "ute", 5))
	view.yard.diners.append(diner(23, 10))
	view.yard.orders = [21, 22, 23]
	view.now = 0.0
	t.eq(memory.goal(view, "Sam").ask, "bell", "three orders")
	view.now += GoalMemory.BELL_SECONDS
	t.eq(memory.goal(view, "Sam").ask, "bell", "for a while")
	view.now += 1.0
	t.ok(memory.goal(view, "Sam").ask != "bell", "then it's up to me")
	view.day = 2
	t.eq(memory.goal(view, "Sam").ask, "bell", "until tomorrow")

func test_the_cook_leaves_whole_tomatoes_to_the_grower_at_first(t):
	var memory := GoalMemory.new()
	var view := view_in()
	view.players.Alex.badge = "grower+fire+builder+yard_boss"
	add(view, 41, "tomato", "shelf")
	t.ok(memory.goal(view, "Sam").ask != "take", "the Grower chops them")
	view.now += GoalMemory.OWNER_GOES_FIRST
	t.eq(memory.goal(view, "Sam").args, {"crate": 41}, "they've been there a while")
	view.players.Sam.holding = {"what": "crate", "id": 41}
	view.crates[41].where = "held:Sam"
	t.eq(memory.goal(view, "Sam").ask, "load_pot", "and go in whole")
