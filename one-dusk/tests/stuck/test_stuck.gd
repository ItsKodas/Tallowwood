# Only for test_runner.gd, which checks that the time limit stops this. It gives up by itself, so nothing is left running.
func test_goes_round_in_circles(t):
	var stop_at := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < stop_at:
		pass
	t.ok(true, "the time limit didn't stop this")
