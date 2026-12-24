extends "res://tests/helper.gd"

# The host's console, and the weather it can set.


func test_tab_fills_in_names_and_what_follows(t) -> void:
	t.eq(ConsoleCommands.completions("we", Homestead.start(7)), ["weather"])
	t.eq(ConsoleCommands.completions("", Homestead.start(7)), ["help", "weather", "time", "give", "money", "unlock", "points", "research", "chip", "unchip", "share", "mine", "town", "home", "xray", "preset"])
	t.eq(ConsoleCommands.completions("weather ", Homestead.start(7)), ["weather clear", "weather showers", "weather rain", "weather storm", "weather auto"])
	t.eq(ConsoleCommands.completions("Weather s", Homestead.start(7)), ["weather showers", "weather storm"])
	t.eq(ConsoleCommands.completions("weather storm ", Homestead.start(7)), [])
	t.eq(ConsoleCommands.completions("nope ", Homestead.start(7)), [])


func test_weather_is_forced_for_everyone_until_morning(t) -> void:
	start()
	var copy: Dictionary = land.state.duplicate(true)
	t.eq(ConsoleCommands.run(land, "weather storm"), ConsoleCommands.WEATHER_SET.storm)
	for change in land.take_changes():
		Homestead.apply(copy, change)
	for state in [land.state, copy]:
		var sky := Weather.now(state, state.hour)
		t.eq(sky.what, "storm")
		t.eq(sky.strength, 1.0)
		t.eq(Music.mood_for(state, sky), Music.mood_for(state, {"what": "storm", "strength": 1.0, "cloud": 1.0, "kind": "storm", "spell": 0}))
	# Before it was set, the day's own.
	t.eq(Weather.now(land.state, land.state.hour - 0.1), Weather.at(land.state.number, land.state.day, land.state.hour - 0.1))
	# Someone joining later gets it with the rest, as does a save.
	var saved: Dictionary = land.saved()
	var again := Homestead.new(saved.state, saved.today)
	t.eq(Weather.now(again.state, again.state.hour).what, "storm")
	land.end_day()
	for change in land.take_changes():
		Homestead.apply(copy, change)
	t.ok(not land.state.has("forced_weather"))
	t.ok(not copy.has("forced_weather"))


func test_auto_gives_the_day_back(t) -> void:
	start()
	ConsoleCommands.run(land, "weather rain")
	t.eq(Weather.now(land.state, land.state.hour).what, "heavy")
	t.eq(ConsoleCommands.run(land, "weather auto"), ConsoleCommands.WEATHER_SET.auto)
	t.eq(Weather.now(land.state, land.state.hour), Weather.at(land.state.number, land.state.day, land.state.hour))


func test_what_it_says_to_nonsense(t) -> void:
	start()
	t.eq(ConsoleCommands.run(land, "fly"), ConsoleCommands.UNKNOWN % "fly")
	t.ok(ConsoleCommands.run(land, "weather").begins_with("weather what?"))
	t.ok(ConsoleCommands.run(land, "weather snow").begins_with("weather what?"))
	t.eq(ConsoleCommands.run(land, "weather storm please"), ConsoleCommands.TOO_MANY % ["weather", "one more word"])
	t.eq(ConsoleCommands.run(land, "help").split("\n").size(), ConsoleCommands.LIST.size())
	# Help, and what was typed for it, all stay in sight.
	t.ok(ConsoleCommands.LIST.size() + 1 <= Console.SHOWN, "more commands than the console shows")
	t.ok(not land.state.has("forced_weather"))
	# Capitals are fine.
	t.eq(ConsoleCommands.run(land, "WEATHER Storm"), ConsoleCommands.WEATHER_SET.storm)


func test_old_or_broken_forced_weather_is_ignored(t) -> void:
	start()
	var state := land.state
	for bad in [null, "storm", {"day": state.day, "what": "snow", "from": 6.0}, {"day": state.day - 1, "what": "storm", "from": 6.0}, {"what": "storm"}]:
		state.forced_weather = bad
		t.eq(Weather.now(state, state.hour), Weather.at(state.number, state.day, state.hour))


func test_time_sets_the_clock_for_everyone(t) -> void:
	start()
	var copy: Dictionary = land.state.duplicate(true)
	t.eq(ConsoleCommands.run(land, "time dusk"), ConsoleCommands.TIME_SET % Day.words(18.0))
	t.eq(land.state.hour, 18.0)
	ConsoleCommands.run(land, "time 9")
	t.eq(land.state.hour, 9.0)
	# After midnight the clock keeps counting until someone sleeps.
	ConsoleCommands.run(land, "time 1")
	t.eq(land.state.hour, 25.0)
	ConsoleCommands.run(land, "time Midnight")
	t.eq(land.state.hour, 24.0)
	for change in land.take_changes():
		Homestead.apply(copy, change)
	t.eq(copy.hour, 24.0, "everyone's clock")
	t.ok(ConsoleCommands.run(land, "time 3").begins_with("time what?"), "3 am is past when everyone's passed out")
	t.ok(ConsoleCommands.run(land, "time").begins_with("time what?"))
	t.eq(land.state.hour, 24.0)


func test_forced_weather_stays_when_the_clock_goes_back(t) -> void:
	start()
	ConsoleCommands.run(land, "time dusk")
	ConsoleCommands.run(land, "weather storm")
	ConsoleCommands.run(land, "time morning")
	t.eq(Weather.now(land.state, land.state.hour).what, "storm")


func test_give_puts_things_in_my_bag(t) -> void:
	start()
	t.eq(ConsoleCommands.run(land, "give planks 5", SAM), ConsoleCommands.GAVE % Things.some("planks", 5))
	t.eq(Carry.count(land.state.people[SAM], "planks"), 5)
	# No number is a stack.
	ConsoleCommands.run(land, "give stone", SAM)
	t.eq(Carry.count(land.state.people[SAM], "stone"), Bag.stack_of("stone"))
	ConsoleCommands.run(land, "give hoe", SAM)
	t.eq(Carry.count(land.state.people[SAM], "hoe"), 1, "tools come one at a time")
	t.eq(ConsoleCommands.completions("give pla", Homestead.start(7)), ["give plain_dough", "give planks"])
	t.ok(ConsoleCommands.run(land, "give planks lots", SAM).begins_with("give planks needs a number"))
	t.ok(ConsoleCommands.run(land, "give planks 0", SAM).begins_with("give planks needs a number"))
	t.ok(ConsoleCommands.run(land, "give gold", SAM).begins_with("give what?"))
	t.eq(ConsoleCommands.run(land, "give planks 5", "Nobody"), ConsoleCommands.NOBODY)
	ConsoleCommands.run(land, "give radio", SAM)
	t.eq(Carry.count(land.state.people[SAM], "wireless"), 1, "a radio by the name players know")


func test_give_says_what_did_not_fit(t) -> void:
	start()
	var said := ConsoleCommands.run(land, "give stone 999", SAM)
	var got := Carry.count(land.state.people[SAM], "stone")
	t.ok(got > 0 and got < 999, "some fit")
	t.eq(said, ConsoleCommands.GAVE_SOME % [Things.some("stone", got), 999 - got])
	t.eq(ConsoleCommands.run(land, "give planks 1", SAM), ConsoleCommands.NO_ROOM)
	t.eq(Carry.count(land.state.people[SAM], "planks"), 0)


func test_help_lists_them_all(t) -> void:
	start()
	var help := ConsoleCommands.run(land, "help")
	var lines := help.split("\n")
	t.eq(lines.size(), ConsoleCommands.LIST.size())
	for i in lines.size():
		t.ok(lines[i].begins_with(ConsoleCommands.LIST.keys()[i]), lines[i])
	t.ok(help.contains("give <thing> <how many>"))
