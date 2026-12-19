extends RefCounted

# Being told it's late, before passing out.


func test_three_warnings_in_good_time(t):
	var heard := []
	var tired := Tiredness.new()
	tired.warned.connect(heard.append)
	for hour in [20.0, 24.9, 25.0, 25.5, 26.0, 26.4, 26.5, 26.9]:
		tired.step(0.1, hour, false)
	t.eq(heard, Tiredness.WARNINGS.keys().map(Tiredness.words), "once each")
	tired.step(0.1, 6.0, false)
	tired.step(0.1, 25.1, false)
	t.eq(heard.size(), 4, "and again the next night")
	tired.free()


func test_nobody_asleep_is_told(t):
	var heard := []
	var tired := Tiredness.new()
	tired.warned.connect(heard.append)
	tired.step(0.1, 26.0, true)
	t.eq(heard, [], "")
	tired.free()


func test_the_last_one_leaves_time_to_lie_down(t):
	t.ok((Day.PASS_OUT - Tiredness.WARNINGS.keys().max()) * Day.SECONDS_AN_HOUR >= 25.0, "")
	t.eq([Tiredness.at(24.0), Tiredness.at(Day.PASS_OUT)], [0.0, 1.0], "")
