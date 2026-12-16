extends "res://tests/helper.gd"

# The host's console, and the weather it can set.


func test_tab_fills_in_names_and_what_follows(t) -> void:
	t.eq(ConsoleCommands.completions("we"), ["weather"])
	t.eq(ConsoleCommands.completions(""), ["help", "weather"])
	t.eq(ConsoleCommands.completions("weather "), ["weather clear", "weather showers", "weather rain", "weather storm", "weather auto"])
	t.eq(ConsoleCommands.completions("Weather s"), ["weather showers", "weather storm"])
	t.eq(ConsoleCommands.completions("weather storm "), [])
	t.eq(ConsoleCommands.completions("nope "), [])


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
