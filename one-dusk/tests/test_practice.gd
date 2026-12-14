# The five minutes before evening 1, which don't count.

const CREWS := [2, 3, 4, 5, 6]


func crew(players: int) -> Dictionary:
	var out := {}
	for i in players:
		out[BotEvening.NAMES[i]] = Tuning.BADGES_BY_CREW[players][i]
	return out

func on_shelf(w: World, kind: String, cooked := false) -> int:
	for crate in w.state.crates.values():
		if crate.kind == kind and crate.cooked == cooked and crate.where == "shelf":
			return crate.id
	return 0

func plate_for(w: World, want: String) -> Dictionary:
	if want == "mild":
		return {"dish": "parmy", "crates": [on_shelf(w, "chicken"), on_shelf(w, "cheese"), on_shelf(w, "tomato", true)]}
	return {"dish": "roll", "crates": [on_shelf(w, "beef", true), on_shelf(w, "bread"), on_shelf(w, "pickle")]}

func accepted(t, w: World, player: String, action: String, args := {}) -> void:
	var answer := w.request(player, action, args)
	t.ok(answer.ok, "%s %s: %s" % [player, action, answer.why])

func park_everyone(t, w: World, player: String) -> void:
	w.tick(40.0)
	var square := 1
	for vehicle in w.state.yard.vehicles.duplicate():
		accepted(t, w, player, "park", {"vehicle": vehicle.id, "square": square})
		square += vehicle.squares


func test_practice_opens_ready_to_play(t):
	var w := World.start_practice(crew(5))
	t.eq([w.state.phase, w.state.board, w.state.over], ["practice", ["parmy", "roll"], false], "straight into it")
	t.eq(w.state.yard.coming.size(), 2, "two vehicles")
	t.eq(w.state.players.Sam.badge, "grower", "badges")
	var view := w.view_for_players()
	t.eq(view.forecast.weather, "clear", "a clear day")
	t.eq(view.forecast.guess, {"smoky": 0, "hearty": 3, "mild": 3, "light": 0}, "who's coming, and nothing about day 1")

func test_everyone_can_serve_a_plate_in_practice(t):
	for players in CREWS:
		var w := World.start_practice(crew(players))
		var names: Array = w.state.players.keys()
		park_everyone(t, w, names.back())
		t.ok(w.state.yard.diners.size() >= players, "%d players have someone each" % players)
		for i in players:
			var diner: Dictionary = w.state.yard.diners[i]
			accepted(t, w, names.back(), "take_order", {"diner": diner.id})
			accepted(t, w, names[i], "plate", plate_for(w, diner.want))
			accepted(t, w, names[i], "serve", {"diner": diner.id})
		t.eq(w.state.tonight.plates.map(func(p): return p.result), range(players).map(func(_i): return "hit"), "%d plates, all just right" % players)

# Each badge's own work, so nobody meets it for the first time when it counts.
func test_every_job_has_something_to_practise(t):
	var w := World.start_practice(crew(5))
	accepted(t, w, "Sam", "pick", {"bed": "hill"})
	accepted(t, w, "Sam", "chop", {"style": "fine"})
	accepted(t, w, "Sam", "put", {"spot": "shelf"})
	accepted(t, w, "Alex", "take", {"crate": on_shelf(w, "tomato")})
	accepted(t, w, "Alex", "load_pot", {"pot": "sauce"})
	accepted(t, w, "Jo", "lay_fire", {"logs": ["dry_pine", "dry_pine", "dry_pine", "dry_pine"], "label": "SAUCE"})
	accepted(t, w, "Jo", "light", {"pot": "sauce", "fire": w.state.rack[0].id})
	accepted(t, w, "Alex", "stir", {"pot": "sauce"})
	accepted(t, w, "Kit", "build", {"what": "bench", "cell": Layout.BENCH_AREA.position})
	park_everyone(t, w, "Robin")
	accepted(t, w, "Kit", "patch", {"vehicle": w.state.yard.vehicles[0].id})

func test_the_bell_works_in_practice(t):
	var w := World.start_practice(crew(5))
	park_everyone(t, w, "Robin")
	var diner: int = w.state.yard.diners[0].id
	accepted(t, w, "Alex", "bell")
	accepted(t, w, "Robin", "take_order", {"diner": diner})
	t.eq([w.state.yard.orders, w.state.yard.bell.held], [[], [diner]], "held")
	accepted(t, w, "Alex", "bell")
	t.eq([w.state.yard.orders, w.state.yard.bell.held], [[diner], []], "sent")
	accepted(t, w, "Robin", "take_order", {"diner": w.state.yard.diners[1].id})
	t.eq(w.request("Alex", "bell").why, "Give the bell a rest for a bit.", "the same rest as at dusk")
	w.tick(Tuning.BELL_WAIT_SECONDS)
	accepted(t, w, "Alex", "bell")
	w.tick(Tuning.BELL_HOLD_SECONDS)
	t.eq(w.state.yard.bell.hold_left, 0.0, "a hold still runs out")

func test_nobody_gives_up_or_drives_on_in_practice(t):
	var w := World.start_practice(crew(5))
	w.tick(100.0)
	t.eq(w.state.yard.vehicles.size(), 2, "both still on the road")
	park_everyone(t, w, "Robin")
	w.tick(150.0)
	t.eq(w.state.yard.diners.filter(func(d): return d.patience > 0.0).size(), 6, "everyone's still waiting")
	t.eq(w.take_events().filter(func(e): return e.type in ["drove_on", "left_hungry"]), [], "nobody left")

func test_practice_stops_after_five_minutes(t):
	var w := World.start_practice(crew(3))
	w.tick(Tuning.PRACTICE_SECONDS - 1.0)
	t.eq(w.state.over, false, "not yet")
	w.tick(10.0)
	t.eq([w.state.phase, w.state.over, w.state.day], ["practice", true, 1], "time's up, and still before day 1")
	t.near(w.state.clock, Tuning.PRACTICE_SECONDS, "nothing moves after that")
	var before := w.snapshot()
	t.eq(w.request("Sam", "pick", {"bed": "hill"}), {"ok": false, "why": "That's practice done."}, "told why")
	w.tick(30.0)
	t.eq(w.state, before, "nothing changes")

func test_dropping_out_of_practice(t):
	var w := World.start_practice(crew(3))
	accepted(t, w, "Sam", "pick", {"bed": "hill"})
	var id: int = w.state.players.Sam.holding.id
	w.put_down("Sam", Vector2(3.5, 7.0))
	w.set_connected("Sam", false)
	t.eq([w.state.players.Sam.holding, w.state.crates[id].where], [null, "ground"], "put down")
	w.set_connected("Sam", true)
	accepted(t, w, "Sam", "take", {"crate": id})

# The evening that follows is the same as if nobody had practised.
func test_practice_resets_everything(t):
	var players := crew(5)
	var practised := World.start_practice(players)
	var bots := {}
	for player in players:
		bots[player] = Bot.new()
	for look in 800:
		var view := practised.view_for_players()
		for player in players:
			bots[player].act(view, player, players[player], func(action, args): return practised.request(player, action, args))
		practised.tick(0.25)
	t.ok(practised.state.tonight.plates.size() > 0, "bots served %d" % practised.state.tonight.plates.size())
	var fresh := World.start(1, players)
	t.eq([fresh.state.phase, fresh.state.day, fresh.state.money, fresh.state.last_night], ["pause", 1, Tuning.START_MONEY, {}], "the first pause")
	t.eq([fresh.state.beds.hill.crates, fresh.state.crates.size(), fresh.state.builds, fresh.state.wood.planks], [Tuning.HILL_BED_CRATES, Tuning.START_PICKLE, [], 0], "nothing used, nothing left over")
	t.eq([fresh.state.next_id > 0, fresh.state.now, fresh.state.tonight.plates], [true, 0.0, []], "nothing served")
	var tables := [Kitchen.EMPTY_POT, Yard.EMPTY_PAGE, Yard.QUIET_BELL, Yard.NO_FORECAST, Building.FRESH_DAY].duplicate(true)
	World.start_practice(players).tick(60.0)
	t.eq([Kitchen.EMPTY_POT, Yard.EMPTY_PAGE, Yard.QUIET_BELL, Yard.NO_FORECAST, Building.FRESH_DAY], tables, "what every day starts from")
	t.eq(World.start(1, players).state, fresh.state, "the same evening either way")
