extends "res://tests/pages_kit.gd"

# Seeing what the others are busy at.


func crew_of(names: Array) -> Crew:
	Session.me = "Sam"
	var crew := Crew.new()
	var looks := {}
	for player in names:
		looks[player] = Looks.clean({"name": player})
	crew.enter(Vector2(12.0, 8.0), 0.0)
	crew.show_looks(looks)
	return crew

func finish(crew: Crew) -> void:
	crew.free()
	Session.me = ""
	Blocks.kept.clear()


func test_the_bar_grows_while_they_work(t):
	var crew := crew_of(["Sam", "Alex"])
	for i in 3:
		crew.hear("Alex", Vector2(6.0, 4.5), 0.0, "chop")
		crew.step(0.1)
	t.eq(crew.working().keys(), ["Alex"], "only Alex")
	var early: float = crew.working().Alex.share
	t.ok(early > 0.0 and early < 0.1, "just started: %s" % early)
	crew.step(5.0)
	t.ok(crew.working().Alex.share > 0.5, "half done")
	crew.step(20.0)
	t.eq(crew.working().Alex.share, 1.0, "never past the end, even if they started long ago")
	crew.hear("Alex", Vector2(6.0, 4.5), 0.0, "plate")
	t.eq(crew.working().Alex.share, 0.0, "another job starts again")
	crew.hear("Alex", Vector2(6.0, 4.5), 0.0, "")
	t.eq(crew.working(), {}, "done")
	finish(crew)

func test_a_word_from_a_newer_version_shows_nothing(t):
	var crew := crew_of(["Sam", "Alex"])
	crew.hear("Alex", Vector2(6.0, 4.5), 0.0, "juggle")
	crew.step(0.1)
	t.eq(crew.working(), {}, "nothing to show")
	crew.hear("Nobody", Vector2(6.0, 4.5), 0.0, "chop")
	t.eq(crew.working(), {}, "nor for someone who isn't here")
	finish(crew)

func test_dropping_out_or_leaving_midway(t):
	var crew := crew_of(["Sam", "Alex"])
	crew.hear("Alex", Vector2(6.0, 4.5), 0.0, "chop")
	crew.step(0.1)
	var view := view_in()
	view.players.Alex.connected = false
	crew.show_view(view)
	t.eq(crew.working(), {}, "nodding off, not chopping")
	crew.hear("Alex", Vector2(6.0, 4.5), 0.0, "chop")
	crew.show_looks({"Sam": Looks.clean({"name": "Sam"})})
	crew.step(0.1)
	t.eq(crew.working(), {}, "gone")
	finish(crew)

func test_the_crate_goes_down_on_the_board_while_chopping(t):
	var person := Person.new()
	person.wear(Looks.clean({"hat": "cap"}))
	person.hold(BoxMesh.new(), true, false)
	person.stand_at(Vector2.ONE, 0.0, 0.1)
	var up := person.above_head().y
	t.eq(person._held.position, Person.CRATE_SPOT, "up high")
	person.work("chop")
	person.stand_at(Vector2.ONE, 0.0, 0.1)
	t.eq(person._held.position, Person.ON_THE_BOARD, "on the board")
	t.ok(person.above_head().y < up, "so the bar sits lower")
	person.work("")
	person.stand_at(Vector2.ONE, 0.0, 0.1)
	t.eq(person._held.position, Person.CRATE_SPOT, "and up again")
	person.free()
	Blocks.kept.clear()

# A bot says what it's working on, and nothing while it's walking there.
func test_bots_say_what_they_are_busy_at(t):
	var said := {}
	var bots: Array[Bot] = []
	var look := func(_world):
		for bot in bots:
			var word := bot.busy()
			if not word in Messages.BUSY or (word != "" and (word != bot.doing().action or bot._walking)):
				t.ok(false, "'%s' while doing %s, walking: %s" % [word, bot.doing(), bot._walking])
			said[word] = true
	BotEvening.play(2, 4, func(bot): bots.append(bot), look)
	for word in Messages.BUSY:
		t.ok(said.has(word), "someone was seen at '%s'" % word)

# One of them says whose order they're doing, all the way to the table.
func test_bots_say_whose_order_they_are_doing(t):
	var bots: Array[Bot] = []
	var seen := {"walking": 0, "carrying": 0}
	var look := func(world: World):
		for bot in bots:
			var order := bot.ticket()
			if bot.doing().get("action", "") == "plate" and world.state.yard.orders.has(bot.doing().diner) and order != bot.doing().diner:
				t.ok(false, "plating for %d, and says %d" % [bot.doing().diner, order])
			if order != 0 and not world.state.yard.diners.any(func(one): return one.id == order):
				t.ok(false, "%d isn't here" % order)
			if order != 0 and world.state.players[bot._me].holding != null:
				seen.carrying += 1
			elif order != 0 and bot._walking:
				seen.walking += 1
	BotEvening.play(1, 5, func(bot): bots.append(bot), look)
	t.ok(seen.walking > 0 and seen.carrying > 0, "on the way to make it, and on the way out: %s" % seen)

# Until they're nearly fed up, and then anyone helps.
func test_bots_leave_an_order_that_someone_else_is_doing(t):
	var bots: Array[Bot] = []
	var seen := {}
	var look := func(world: World):
		var theirs: Array = world.state.yard.diners.filter(func(one): return one.id % 2 == 1)
		for bot in bots:
			bot.taken = theirs.map(func(one): return one.id)
			if bot.ticket() != 0:
				seen[bot.ticket()] = true
			for one in theirs:
				if one.id == bot.ticket() and one.patience > Bot.HELP_BELOW_SECONDS:
					t.ok(false, "%s is on someone else's order, with %d seconds left" % [bot._me, one.patience])
	BotEvening.play(1, 5, func(bot): bots.append(bot), look)
	t.ok(seen.keys().any(func(id): return id % 2 == 0), "they do the rest")
