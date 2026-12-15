extends RefCounted


func test_turn_zero_is_unchanged(t):
	var old := Basis.looking_at(Vector3(Iso.UP.x * cos(Iso.SLOPE), -sin(Iso.SLOPE), Iso.UP.y * cos(Iso.SLOPE)))
	t.ok(Iso.camera_basis(0).is_equal_approx(old), "same basis")
	Iso.turn = 0
	t.ok(Iso.camera_basis().is_equal_approx(old), "current turn is 0 at the start")
	t.ok(Iso.right().is_equal_approx(Iso.RIGHT) and Iso.up().is_equal_approx(Iso.UP), "same directions")


func test_four_turns_come_back(t):
	for turn in 4:
		t.ok(absf(Iso.up(turn).dot(Iso.up((turn + 1) % 4))) < 0.0001, "square turn %d" % turn)
		t.ok(Iso.up(turn).is_equal_approx(-Iso.up((turn + 2) % 4)), "opposite turn %d" % turn)
		t.ok(absf(Iso.right(turn).dot(Iso.up(turn))) < 0.0001, "right and up are square %d" % turn)


func test_keys_follow_the_turn(t):
	for turn in 4:
		Iso.turn = turn
		t.ok(Iso.map_direction(Vector2.UP).is_equal_approx(Iso.up(turn)), "up key at turn %d" % turn)
		t.ok(Iso.map_direction(Vector2.RIGHT).is_equal_approx(Iso.right(turn)), "right key at turn %d" % turn)
	Iso.turn = 0


func test_snap_is_crisp_every_turn(t):
	for turn in 4:
		Iso.turn = turn
		var at: Vector3 = Iso.snap(Vector3(3.3, 0, 7.7), 20.0).at
		var seen := Iso.camera_basis(turn).inverse() * at * 20.0
		t.ok(absf(seen.x - roundf(seen.x)) < 0.001 and absf(seen.y - roundf(seen.y)) < 0.001, "whole pixel at turn %d" % turn)
	Iso.turn = 0


# What's worked out at turn 0 and turned with the camera lands where the turned camera would have it.
func test_ways_turn_with_the_camera(t):
	for turn in 4:
		Iso.turn = turn
		t.ok(Vector2(Iso.nearer()).is_equal_approx(-Iso.up() * sqrt(2.0)), "towards the camera at turn %d" % turn)
		t.ok(Vector2(Iso.way(Vector2i.RIGHT)).is_equal_approx(Vector2.RIGHT.rotated(turn * PI / 2.0)), "a step at turn %d" % turn)
		t.ok(Iso.turned(Iso.camera_basis(0).z).is_equal_approx(Iso.camera_basis().z), "a way in the world at turn %d" % turn)
	Iso.turn = 0
