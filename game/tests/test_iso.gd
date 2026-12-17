extends RefCounted


func test_turn_zero_is_unchanged(t):
	var old := Basis.looking_at(Vector3(Iso.UP.x * cos(Iso.SLOPE), -sin(Iso.SLOPE), Iso.UP.y * cos(Iso.SLOPE)))
	t.ok(Iso.camera_basis(0).is_equal_approx(old), "same basis")
	Iso.turn = 0
	t.ok(Iso.camera_basis().is_equal_approx(old), "current turn is 0 at the start")
	t.ok(Iso.right().is_equal_approx(Iso.RIGHT) and Iso.up().is_equal_approx(Iso.UP), "same directions")


func test_partway_meets_the_whole_turns(t):
	for turn in Iso.TURNS:
		t.ok(Iso.camera_basis_at(turn).is_equal_approx(Iso.camera_basis(turn)), "turn %d" % turn)
	var half := Iso.camera_basis_at(0.5)
	t.ok(not half.is_equal_approx(Iso.camera_basis(0)) and not half.is_equal_approx(Iso.camera_basis(1)), "between the two")
	t.ok(half.z.y > 0.0 and is_equal_approx(half.z.dot(Vector3.UP), Iso.camera_basis(0).z.dot(Vector3.UP)), "the same slope halfway")


func test_eight_turns_come_back(t):
	t.eq(Iso.TURNS, 8, "a corner view, then a straight-on one, all the way round")
	for turn in Iso.TURNS:
		t.near(Iso.up(turn).dot(Iso.up((turn + 1) % 8)), sqrt(0.5), "an eighth turn %d" % turn)
		t.ok(absf(Iso.up(turn).dot(Iso.up((turn + 2) % 8))) < 0.0001, "square turn %d" % turn)
		t.ok(Iso.up(turn).is_equal_approx(-Iso.up((turn + 4) % 8)), "opposite turn %d" % turn)
		t.ok(absf(Iso.right(turn).dot(Iso.up(turn))) < 0.0001, "right and up are square %d" % turn)


func test_keys_follow_the_turn(t):
	for turn in Iso.TURNS:
		Iso.turn = turn
		t.ok(Iso.map_direction(Vector2.UP).is_equal_approx(Iso.up(turn)), "up key at turn %d" % turn)
		t.ok(Iso.map_direction(Vector2.RIGHT).is_equal_approx(Iso.right(turn)), "right key at turn %d" % turn)
	Iso.turn = 0


func test_snap_is_crisp_every_turn(t):
	for turn in Iso.TURNS:
		Iso.turn = turn
		var at: Vector3 = Iso.snap(Vector3(3.3, 0, 7.7), 20.0).at
		var seen := Iso.camera_basis(turn).inverse() * at * 20.0
		t.ok(absf(seen.x - roundf(seen.x)) < 0.001 and absf(seen.y - roundf(seen.y)) < 0.001, "whole pixel at turn %d" % turn)
	Iso.turn = 0


# What's worked out at turn 0 and turned with the camera lands where the turned camera would have it.
func test_ways_turn_with_the_camera(t):
	for turn in Iso.TURNS:
		Iso.turn = turn
		# Diagonal from a corner, straight along a side from straight on.
		t.ok(Vector2(Iso.nearer()).is_equal_approx(-Iso.up() * (sqrt(2.0) if turn % 2 == 0 else 1.0)), "towards the camera at turn %d" % turn)
		t.ok(Vector2(Iso.way(Vector2i.RIGHT)).is_equal_approx(Vector2.RIGHT.rotated(turn / 2 * PI / 2.0)), "a step at turn %d" % turn)
		t.near(Iso.angle(), turn * PI / 4.0, "the angle at turn %d" % turn)
		t.ok(Iso.turned(Iso.camera_basis(0).z).is_equal_approx(Iso.camera_basis().z), "a way in the world at turn %d" % turn)
	Iso.turn = 0


func test_arrows_no_longer_walk(t):
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		t.ok(InputMap.has_action(action), "%s exists" % action)
		for event in InputMap.action_get_events(action):
			if event is InputEventKey:
				t.ok(event.physical_keycode not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN], "%s has no arrow" % action)
		t.ok(not InputMap.action_get_events(action).is_empty(), "%s still has a letter" % action)


func test_turn_is_remembered(t):
	var file := "user://test_view.cfg"
	DirAccess.remove_absolute(file)
	t.eq(ViewSettings.load_turn(file), 0, "missing file")
	ViewSettings.save_turn(5, file)
	t.eq(ViewSettings.load_turn(file), 5, "kept")
	ViewSettings.save_turn(-1, file)
	t.eq(ViewSettings.load_turn(file), 7, "stored with posmod")
	ViewSettings.save_turn(10, file)
	t.eq(ViewSettings.load_turn(file), 2, "wraps")
	var bad := ConfigFile.new()
	bad.set_value("view", "eighths", 9)
	bad.save(file)
	t.eq(ViewSettings.load_turn(file), 0, "out of range")
	bad.set_value("view", "eighths", "left")
	bad.save(file)
	t.eq(ViewSettings.load_turn(file), 0, "wrong type")
	# Kept before there were eight, in quarter turns.
	var old := ConfigFile.new()
	old.set_value("view", "turn", 3)
	old.save(file)
	t.eq(ViewSettings.load_turn(file), 6, "an old quarter turn is the same corner")
	DirAccess.remove_absolute(file)
