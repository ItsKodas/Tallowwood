func test_screen_directions_on_the_map(t):
	t.ok(Iso.map_direction(Vector2.RIGHT).is_equal_approx(Vector2(-1, -1).normalized()), "right")
	t.ok(Iso.map_direction(Vector2.LEFT).is_equal_approx(Vector2(1, 1).normalized()), "left")
	t.ok(Iso.map_direction(Vector2.UP).is_equal_approx(Vector2(-1, 1).normalized()), "up")
	t.ok(Iso.map_direction(Vector2.DOWN).is_equal_approx(Vector2(1, -1).normalized()), "down")
	t.ok(Iso.map_direction(Vector2(1, -1).normalized()).is_equal_approx(Vector2.LEFT), "up and right runs along the stations")
	t.eq(Iso.map_direction(Vector2.ZERO), Vector2.ZERO, "standing still")

func test_what_the_camera_shows_matches_the_keys(t):
	var view := Iso.camera_basis().inverse()
	for keys in [Vector2.RIGHT, Vector2.UP, Vector2(1, 1).normalized(), Vector2(-1, 1).normalized()]:
		var step := Iso.map_direction(keys)
		var seen := view * Vector3(step.x, 0.0, step.y)
		t.eq(Vector2(signf(snappedf(seen.x, 0.001)), -signf(snappedf(seen.y, 0.001))), keys.sign(), "keys %s" % keys)

func test_a_cell_is_a_whole_number_of_pixels(t):
	for height in [720, 900, 1080, 1440, 2160]:
		var across := Iso.pixels_per_unit(height / 3) * sqrt(0.5)
		t.near(across, roundf(across), "across, at %d" % height)
		var shown: float = height / 3 / Iso.pixels_per_unit(height / 3)
		t.ok(absf(shown - Iso.VIEW_HEIGHT) < 0.8, "about as much is shown at %d: %.2f" % [height, shown])

func test_the_camera_only_stops_on_whole_pixels(t):
	var each: float = Iso.pixels_per_unit(240)
	for i in 50:
		var spot := Vector3(3.0 + i * 0.0517, 0.0, 9.0 - i * 0.0211)
		var snapped: Dictionary = Iso.snap(spot, each)
		var seen: Vector3 = Iso.camera_basis().inverse() * snapped.at * each
		t.near(seen.x, roundf(seen.x), "x of %s" % spot)
		t.near(seen.y, roundf(seen.y), "y of %s" % spot)
		t.ok(absf(snapped.left_over.x) <= 0.501 and absf(snapped.left_over.y) <= 0.501, "less than a pixel left over")
		var moved: Vector3 = Iso.camera_basis().inverse() * (spot - snapped.at) * each
		t.ok(Vector2(moved.x, -moved.y).distance_to(snapped.left_over) < 0.001, "the rest is given back, right and down")
