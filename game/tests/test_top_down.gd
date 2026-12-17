extends "res://tests/build_main.gd"

# Build mode's top-down view: straight down, an eighth of a turn round so the tiles are square to the screen.


func make_screen() -> PixelScreen:
	var screen := PixelScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


func is_square(basis: Basis) -> bool:
	var right := basis.x
	return (absf(right.x) > 0.999 or absf(right.z) > 0.999) and absf(right.y) < 0.001


func test_straight_down_looks_down(t):
	var screen := make_screen()
	screen.tip(1.0)
	t.ok(screen.camera_facing().z.is_equal_approx(Vector3.UP), "the camera's back is to the sky: %s" % screen.camera_facing().z)
	t.near(Iso.slope, Iso.TOP_DOWN, "")
	screen.tip(0.0)
	t.ok(screen.camera_facing().is_equal_approx(Iso.camera_basis_at(0, Iso.SLOPE, 0.0)), "and back as it was")
	t.near(Iso.slope, Iso.SLOPE, "")
	t.near(Iso.eighth, 0.0, "")
	screen.free()


func test_tiles_are_square_to_the_screen(t):
	var screen := make_screen()
	t.ok(not is_square(screen.camera_facing()), "the playing view has diamonds")
	screen.tip(1.0)
	t.ok(is_square(screen.camera_facing()), "%s" % screen.camera_facing())
	screen.tip(0.5)
	t.ok(not is_square(screen.camera_facing()), "halfway is on the way round")
	screen.free()


func test_tiles_are_whole_pixels_straight_down(t):
	var screen := make_screen()
	screen.tip(1.0)
	t.eq(screen.zooms().size(), PixelScreen.ZOOMS.size() + 2, "two more steps out, looking down")
	for i in screen.zooms().size():
		screen._zoom = i
		screen._fit()
		t.ok(is_equal_approx(screen._each_unit, roundf(screen._each_unit)), "zoom %d: %s pixels a tile" % [i, screen._each_unit])
		t.ok(screen.view_height() == screen.zooms()[i], "")
	screen.tip(0.0)
	t.eq(screen.zooms(), PixelScreen.ZOOMS, "only the usual ones in the playing view")
	screen.free()


func test_q_and_e_keep_square_tiles(t):
	var screen := make_screen()
	screen.tip(1.0)
	for turn in 4:
		screen.turn_to(turn)
		t.ok(is_square(screen.camera_facing()), "turn %d" % turn)
		t.near(Iso.eighth, 0.5, "still an eighth round")
	screen.free()


func test_wasd_pans_along_the_screen(t):
	var screen := make_screen()
	screen.tip(1.0)
	for turn in 4:
		screen.turn_to(turn)
		var basis := screen.camera_facing()
		var right := Vector2(basis.x.x, basis.x.z).normalized()
		var up := Vector2(basis.y.x, basis.y.z).normalized()
		t.ok(Iso.map_direction(Vector2.RIGHT).is_equal_approx(right), "D goes right at turn %d" % turn)
		t.ok(Iso.map_direction(Vector2.UP).is_equal_approx(up), "W goes up at turn %d" % turn)
	screen.free()


func test_leaving_tips_back(t):
	await open_main()
	press(KEY_B)
	t.near(Iso.slope, Iso.SLOPE, "opens in the view I play in")
	press(KEY_V)
	t.ok(main.build_mode.top_down, "")
	var frames_taken := 0
	while Iso.slope < Iso.TOP_DOWN - 0.0001 and frames_taken < 600:
		await frames(1)
		frames_taken += 1
	t.near(Iso.slope, Iso.TOP_DOWN, "glided all the way down")
	t.ok(is_square(main.screen.camera_facing()), "")
	press(KEY_B)
	frames_taken = 0
	while Iso.slope > Iso.SLOPE + 0.0001 and frames_taken < 600:
		await frames(1)
		frames_taken += 1
	t.near(Iso.slope, Iso.SLOPE, "and back up on leaving")
	t.near(Iso.eighth, 0.0, "")
	t.ok(ViewSettings.load_build_top_down(main.settings_path), "remembered")
	press(KEY_B)
	frames_taken = 0
	while Iso.slope < Iso.TOP_DOWN - 0.0001 and frames_taken < 600:
		await frames(1)
		frames_taken += 1
	t.near(Iso.slope, Iso.TOP_DOWN, "the next time it opens looking down")
	press(KEY_B)
	close_main()


func test_pictures_never_tip(t):
	var screen := make_screen()
	screen.tip(1.0)
	var shot := BuildShot.new("crate")
	var camera: Camera3D = shot.get_children().filter(func(one): return one is Camera3D)[0]
	t.ok(camera.basis.is_equal_approx(Iso.camera_basis_at(0, Iso.SLOPE, 0.0)), "as it looks in the playing view")
	shot.free()
	screen.free()


func test_tipping_back_from_the_furthest_zoom(t):
	var screen := make_screen()
	screen.tip(1.0)
	screen.zoom(-20)
	t.eq(screen._zoom, screen.zooms().size() - 1, "the furthest out")
	screen.tip(0.0)
	t.eq(screen._zoom, PixelScreen.ZOOMS.size() - 1, "")
	t.eq(screen.view_height(), PixelScreen.ZOOMS.back(), "")
	screen.free()
