extends "res://tests/pages_kit.gd"

# Everything the rules allow can be done from some key, button or click, and nothing is offered that the host refuses.

const LOOKS_BETWEEN_CHECKS := 50


func all_actions() -> Array:
	return World._actions().keys() + Kitchen.actions().keys() + Yard.actions().keys() + Building.actions().keys()


func test_every_action_can_be_reached(t):
	var reached := {}
	var views := [view_in("pause"), view_in(), view_in("prep", 3), busy_yard(), full_view(), full_view("dusk", 3)]
	for view in views.slice(1, 4):
		stock(view)
	views[2].pots.sauce.merge({"fire": {"heat": "flame", "seconds_left": 60.0}}, true)
	in_pot(views[2], 91, "sauce")
	views[2].rack = [{"id": 60, "heat": "coals", "label": ""}]
	views[3].yard.vehicles[1].loose = true
	give_plate(views[3], 80, "pass")
	var serving := busy_yard()
	give_plate(serving, 80)
	var loading := view_in()
	add(loading, 41, "tomato", "held:Sam")
	for view in views + [serving, loading]:
		for deed in every_deed(view).filter(func(one): return one.has("ask")):
			reached[deed.ask] = true
			t.ok(Messages.fits("request", {"action": deed.ask, "args": deed.args}), "%s %s can be sent" % [deed.ask, deed.args])
	for action in all_actions():
		t.ok(reached.has(action), "%s can be reached" % action)
	for action in reached:
		t.ok(all_actions().has(action), "%s is a real action" % action)

func is_fine(world: World, player: String, deed: Dictionary) -> String:
	var copy := World.new()
	copy.state = world.snapshot()
	return "" if copy.request(player, deed.ask, deed.args).ok else copy.request(player, deed.ask, deed.args).why

# Bots play, and now and then everything each player could press or click is tried on a copy of the world.
func test_nothing_is_offered_that_would_be_refused(t):
	var looks := {"count": 0}
	var tried := {}
	var check := func(world: World):
		looks.count += 1
		if looks.count % LOOKS_BETWEEN_CHECKS != 0 and not (world.state.phase == "pause" and looks.count % 3 == 0):
			return
		var view := world.view_for_players()
		for player in view.players:
			for station in Stations.places(view).keys() + [Stations.BUILD_AREA]:
				var deed := StationUse.at(station, view, player)
				var words := StationWords.prompt(station, view, player)
				var does_something: bool = deed.has("open") or deed.has("place") or (deed.has("ask") and is_fine(world, player, deed) == "")
				t.eq(words.contains("E: "), does_something, "%s at the %s in %s: '%s' %s" % [player, station, view.phase, words, deed.get("ask", deed.get("say", ""))])
				for inside in follow([deed] if deed.has("open") or deed.has("place") else [], view, player):
					if inside.has("ask"):
						tried[inside.ask] = true
						var why := is_fine(world, player, inside)
						if why != "":
							t.ok(false, "%s at the %s in %s: %s %s: %s" % [player, station, view.phase, inside.ask, inside.args, why])
	BotEvening.play(1, 5, Callable(), check)
	BotEvening.play(2, 2, Callable(), check)
	for action in ["park", "plate", "take_plate", "taste", "bell", "set_board", "set_sign", "build"]:
		t.ok(tried.has(action), "someone could %s" % action)
