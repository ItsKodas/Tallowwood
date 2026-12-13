func test_a_stuck_test_fails_the_run_and_is_named(t):
	var said := []
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "tests/run.gd", "--", "res://tests/stuck", "2"]
	var code := OS.execute(OS.get_executable_path(), args, said, true)
	t.ok(code != 0, "exit code %d" % code)
	t.ok(said[0].contains("Out of time after 2 seconds, during res://tests/stuck/test_stuck.gd::test_goes_round_in_circles"), "names it: " + said[0])
