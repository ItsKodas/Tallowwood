const PLACE := {"position": Vector2(3.0, 4.0), "facing": 1.0}

func arrived(notes: Attendance, token: String, wanted: String) -> String:
	var player := notes.name_for(token, wanted)
	notes.arrive(token, player, wanted)
	return player

func test_reports_how_each_connection_is_going(t):
	var notes := Attendance.new()
	arrived(notes, "a", "Sam")
	notes.count(5.5)
	arrived(notes, "b", "Alex")
	notes.count(2.0)
	for i in Attendance.DELAYS_NEEDED:
		notes.add_delay("a", 0)
		notes.add_delay("b", 48)
	notes.set_fps("b", 60)
	t.eq(notes.report(), {
		"Sam": {"delay": 0, "fps": 0, "seconds": 7, "drops": 0, "here": true},
		"Alex": {"delay": 48, "fps": 60, "seconds": 2, "drops": 0, "here": true},
	}, "report")

func test_dropping_is_counted_and_leaving_is_not(t):
	var notes := Attendance.new()
	arrived(notes, "a", "Sam")
	notes.count(10.0)
	notes.leave("a", PLACE, true)
	notes.count(30.0)
	t.eq(notes.report().Sam, {"delay": Attendance.NOT_MEASURED, "fps": 0, "seconds": 10, "drops": 1, "here": false}, "time away isn't counted")
	arrived(notes, "a", "Sam")
	notes.count(4.0)
	notes.leave("a", PLACE, false)
	t.eq(notes.report().Sam, {"delay": Attendance.NOT_MEASURED, "fps": 0, "seconds": 14, "drops": 1, "here": false}, "left on purpose")
	notes.leave("nobody", PLACE, true)
	t.eq(notes.report().size(), 1, "someone who was never here")

func test_arriving_twice_is_a_drop(t):
	var notes := Attendance.new()
	arrived(notes, "a", "Sam")
	arrived(notes, "a", "Sam")
	t.eq([notes.report().Sam.here, notes.report().Sam.drops], [true, 1], "the host hadn't noticed yet")

func test_coming_back_gets_the_old_name_and_place(t):
	var notes := Attendance.new()
	arrived(notes, "a", "Sam")
	arrived(notes, "b", "Sam")
	t.eq(notes.place_for("b"), {}, "nowhere yet")
	notes.leave("a", {"position": Vector2.ONE, "facing": 0.0}, true)
	notes.leave("b", PLACE, true)
	t.eq(arrived(notes, "b", "Sam"), "Sam 2", "even when the first Sam isn't back yet")
	t.eq(notes.place_for("b"), PLACE, "where they stood")
	t.eq(arrived(notes, "c", "Sam"), "Sam 3", "nobody takes the name of someone who may come back")
	t.eq(arrived(notes, "a", "Sam"), "Sam", "the first one")

func test_coming_back_with_a_new_name(t):
	var notes := Attendance.new()
	arrived(notes, "a", "Sam")
	notes.leave("a", PLACE, false)
	t.eq(arrived(notes, "a", "Boss"), "Boss", "what they typed")
	t.eq(notes.report().keys(), ["Boss"], "still one person")

func test_delay_is_evened_out(t):
	var notes := Attendance.new()
	arrived(notes, "a", "Sam")
	for msec in [1049, 40]:
		notes.add_delay("a", msec)
		t.eq(notes.report().Sam.delay, Attendance.NOT_MEASURED, "not sure yet")
	notes.add_delay("a", 50)
	t.eq(notes.report().Sam.delay, 50, "a slow moment while the window loads doesn't show")
	notes.add_delay("a", 60)
	notes.add_delay("a", 900)
	t.eq(notes.report().Sam.delay, 60, "nor does one later")
	for i in Attendance.DELAYS_KEPT:
		notes.add_delay("a", 500)
	t.eq(notes.report().Sam.delay, 500, "but staying slow does")
	for odd in [-5, Attendance.MOST_DELAY_MSEC + 1]:
		for i in Attendance.DELAYS_KEPT:
			notes.add_delay("a", odd)
	t.eq(notes.report().Sam.delay, 500, "impossible ones are ignored")
	notes.leave("a", PLACE, true)
	arrived(notes, "a", "Sam")
	t.eq(notes.report().Sam.delay, Attendance.NOT_MEASURED, "starts again after a dropout")

func test_the_last_delay_is_kept_for_the_results(t):
	var notes := Attendance.new()
	arrived(notes, "a", "Sam")
	for i in Attendance.DELAYS_NEEDED:
		notes.add_delay("a", 48)
	notes.leave("a", PLACE, false)
	t.eq([notes.report().Sam.here, notes.report().Sam.delay], [false, 48], "after leaving")
	arrived(notes, "a", "Sam")
	t.eq(notes.report().Sam.delay, Attendance.NOT_MEASURED, "measured again when they're back")
	notes.add_delay("a", 900)
	notes.leave("a", PLACE, true)
	t.eq(notes.report().Sam.delay, 48, "gone again before there was a new one")

func test_odd_frame_rates_are_kept_sensible(t):
	var notes := Attendance.new()
	arrived(notes, "a", "Sam")
	notes.set_fps("a", -5)
	t.eq(notes.report().Sam.fps, 0, "low")
	notes.set_fps("a", 99999999)
	t.eq(notes.report().Sam.fps, Attendance.MOST_FPS, "high")

func test_forgets_the_earliest_when_too_many_have_left(t):
	var notes := Attendance.new()
	arrived(notes, "host", "Sam")
	for i in Attendance.MOST_GONE + 3:
		arrived(notes, "token %d" % i, "Friend %d" % i)
		notes.leave("token %d" % i, PLACE, false)
	var names := notes.report().keys()
	t.eq(names.size(), Attendance.MOST_GONE + 1, "only so many")
	t.ok("Sam" in names and "Friend %d" % (Attendance.MOST_GONE + 2) in names and not "Friend 0" in names, "who")
