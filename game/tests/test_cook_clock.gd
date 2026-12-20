extends "res://tests/helper.gd"

# The cook clock: real seconds of play. Synced, paused with the day, never hurried by a sleepy night.


func _clocks() -> Array:
	return land.take_changes().filter(func(one): return one.do == "clock")


func _four_with_two_asleep() -> void:
	start([SAM, JO, "Al", "Bo"])
	land.set_person("Al", {"asleep": true})
	land.set_person("Bo", {"asleep": true})
	land.state.hour = 21.0


func test_cook_clock_counts_real_seconds(t):
	start()
	var from: float = land.state.get("cook_clock", 0.0)
	for i in 10:
		land.tick(1.0)
	t.near(land.state.cook_clock - from, 10.0, "ten seconds")
	var clocks := _clocks()
	t.ok(not clocks.is_empty(), "a clock change went out")
	t.near(clocks[-1].cook, land.state.cook_clock, "and carries it")


func test_hurrying_leaves_the_cook_clock(t):
	_four_with_two_asleep()
	t.ok(Homestead.is_hurrying(land.state), "the night is hurried")
	var hour: float = land.state.hour
	var from: float = land.state.cook_clock
	for i in 10:
		land.tick(1.0)
	t.ok(land.state.hour - hour > 1.0 - 0.001 or land.state.day > 1, "the hour moves faster")
	t.near(land.state.cook_clock - from, 10.0, "the oil doesn't")


func test_fast_forward_leaves_it_too(t):
	start([SAM])
	land.state.hour = 10.0
	land.set_person(SAM, {"asleep": true})
	t.ok(Homestead.is_fast_forward(land.state), "the day goes by fast")
	var hour: float = land.state.hour
	var from: float = land.state.cook_clock
	for i in 10:
		land.tick(1.0)
	t.ok(land.state.hour - hour > 1.0, "the hour races")
	t.near(land.state.cook_clock - from, 10.0, "the oil doesn't")


func test_waits_with_the_day(t):
	start()
	land.state.awaits_start = true
	var from: float = land.state.cook_clock
	for i in 10:
		land.tick(1.0)
	t.eq(land.state.cook_clock, from, "waiting at dawn")


func test_a_client_follows(t):
	start()
	var copy := land.state.duplicate(true)
	land.take_changes()
	for i in 5:
		land.tick(1.0)
	for one in land.take_changes():
		Homestead.apply(copy, one)
	t.ok(copy.cook_clock > 0.0, "the copy's clock moved")
	t.near(copy.cook_clock, land.state.cook_clock, "to the host's")
	t.near(Ages.cook_now, copy.cook_clock, "and so did what's read")


func test_creep(t):
	start()
	land.tick(3.0)
	land.take_changes()
	Ages.set_clock(land.state)
	var from := Ages.cook_now
	for i in 4:
		Ages.creep(0.25)
	t.near(Ages.cook_now - from, 1.0, "it creeps between changes")
	Ages.creep(1.0)
	t.ok(Ages.cook_now != land.state.cook_clock, "it has wandered off the host's")
	land.tick(1.0)
	var copy := land.state.duplicate(true)
	for one in land.take_changes():
		Homestead.apply(copy, one)
	t.near(Ages.cook_now, copy.cook_clock, "the next change snaps it back")
	t.near(copy.cook_clock, land.state.cook_clock, "to the host's")


func test_creep_stops_two_seconds_on(t):
	start()
	land.tick(3.0)
	Ages.set_clock(land.state)
	var said := Ages.cook_now
	for i in 10:
		Ages.creep(1.0)
	t.near(Ages.cook_now, said + 2.0 * Homestead.CLOCK_SECONDS, "no clock change, no further")


func test_the_host_follows_its_state(t):
	start()
	Ages.cook_now = -99.0
	land.tick(1.0)
	t.near(Ages.cook_now, land.state.cook_clock, "the host's reading is the state's")


func test_old_save(t):
	start()
	var saved: Dictionary = land.saved()
	saved.state.erase("cook_clock")
	land = Homestead.new(saved.state, saved.today)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START + PLAYS_AT)
	land.state.awaits_start = false
	land.tick(2.0)
	t.near(land.state.cook_clock, 2.0, "it starts from nothing")
