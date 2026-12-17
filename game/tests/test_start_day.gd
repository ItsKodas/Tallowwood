extends "res://tests/helper.gd"

# Each day waits at dawn, behind the morning card, until someone presses Start day.


func _changes_of(kind: String) -> Array:
	return land.take_changes().filter(func(change): return change.do == kind)


func test_after_a_night_the_day_waits(t):
	start()
	land.end_day()
	t.ok(land.state.get("awaits_start", false), "the morning waits")
	land.take_changes()
	var hour: float = land.state.hour
	land.traffic._until_next = [0.0, 0.0]
	for i in 200:
		land.tick(0.1)
	t.eq(land.state.hour, hour, "the clock doesn't move")
	t.eq(land.traffic.vehicles.size(), 0, "and nobody drives by")


func test_anyone_starts_the_day_for_everyone(t):
	start([SAM, JO])
	land.end_day()
	land.take_changes()
	var hour: float = land.state.hour
	t.eq(land.request(JO, "start_day", {}), "", "anyone may")
	t.ok(not land.state.awaits_start, "it's started")
	var started := _changes_of("day_started")
	t.eq(started.size(), 1, "everyone hears")
	t.eq(started[0].get("by", ""), JO, "who started it")
	land.tick(1.0)
	t.ok(land.state.hour > hour, "and the clock runs")


func test_starting_a_started_day_does_nothing(t):
	start()
	t.eq(land.request(SAM, "start_day", {}), "", "a second press is no trouble")
	t.eq(_changes_of("day_started"), [], "nothing sent")


func test_a_new_game_waits_too(t):
	t.ok(Homestead.start(7, true).state.awaits_start, "a new game waits at dawn")
	t.ok(not Homestead.start(7).state.get("awaits_start", false), "unless asked not to")


func test_an_old_save_carries_on_running(t):
	start()
	var saved: Dictionary = land.saved()
	saved.state.erase("awaits_start")
	land = Homestead.new(saved.state, saved.today)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START + PLAYS_AT)
	var hour: float = land.state.hour
	land.tick(1.0)
	t.ok(land.state.hour > hour, "it isn't held up")


func test_a_morning_save_still_waits_when_loaded(t):
	start()
	land.end_day()
	var saved: Dictionary = land.saved()
	land = Homestead.new(saved.state, saved.today)
	t.ok(land.state.awaits_start, "loaded at dawn, it waits")
