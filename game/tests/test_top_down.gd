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
	for turn in Iso.TURNS:
		screen.turn_to(turn)
		t.ok(is_square(screen.camera_facing()), "turn %d" % turn)
		t.near(Iso.eighth, -0.5 if turn % 2 == 0 else 0.0, "an eighth back, anticlockwise, from a corner, none straight on")
	screen.free()


func test_wasd_pans_along_the_screen(t):
	var screen := make_screen()
	screen.tip(1.0)
	for turn in Iso.TURNS:
		screen.turn_to(turn)
		var basis := screen.camera_facing()
		var right := Vector2(basis.x.x, basis.x.z).normalized()
		var up := Vector2(basis.y.x, basis.y.z).normalized()
		t.ok(Iso.map_direction(Vector2.RIGHT).is_equal_approx(right), "D goes right at turn %d" % turn)
		t.ok(Iso.map_direction(Vector2.UP).is_equal_approx(up), "W goes up at turn %d" % turn)
	screen.free()


func test_leaving_tips_back(t):
	await open_main()
	press(KEY_R)
	t.near(Iso.slope, Iso.SLOPE, "opens in the view I play in")
	press(KEY_V)
	t.ok(main.build_mode.top_down, "")
	var frames_taken := 0
	while Iso.slope < Iso.TOP_DOWN - 0.0001 and frames_taken < 600:
		await frames(1)
		frames_taken += 1
	t.near(Iso.slope, Iso.TOP_DOWN, "glided all the way down")
	t.ok(is_square(main.screen.camera_facing()), "")
	press(KEY_R)
	frames_taken = 0
	while Iso.slope > Iso.SLOPE + 0.0001 and frames_taken < 600:
		await frames(1)
		frames_taken += 1
	t.near(Iso.slope, Iso.SLOPE, "and back up on leaving")
	t.near(Iso.eighth, 0.0, "")
	t.ok(ViewSettings.load_build_top_down(main.settings_path), "remembered")
	press(KEY_R)
	frames_taken = 0
	while Iso.slope < Iso.TOP_DOWN - 0.0001 and frames_taken < 600:
		await frames(1)
		frames_taken += 1
	t.near(Iso.slope, Iso.TOP_DOWN, "the next time it opens looking down")
	press(KEY_R)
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


func look_down() -> void:
	press(KEY_V)
	var frames_taken := 0
	while Iso.slope < Iso.TOP_DOWN - 0.0001 and frames_taken < 600:
		await frames(1)
		frames_taken += 1


func test_no_cutaway_straight_down(t):
	await open_main()
	var here := Vector2i(main.folks.spot.floor())
	for cell in Plot.cells(Rect2i(here - Vector2i(1, 1), Vector2i(3, 3))):
		land.state.roofs[cell] = {"what": "gable", "of": "planks", "turn": 0, "by": SAM}
	main._on_joined(main.folks.spot, 0.0)
	await frames(10)
	t.ok(not main._houses.inside.is_empty(), "indoors")
	# Even out of build mode, a camera looking down doesn't cut the room open round me.
	main.screen.tip(1.0)
	for i in 300:
		if main._houses.shut == 0.0:
			break
		await frames(1)
	t.eq([main._houses.inside, main._houses.gone], [{}, 0.0], "")
	main.screen.tip(0.0)
	close_main()


func test_trees_over_hidden_people_straight_down_are_finite(t):
	var hidden := [Vector4(10.0, 0.8, 10.0, 1.0)]
	for to_camera in [Vector3.UP, Iso.camera_basis_at(0, Iso.SLOPE, 0.0).z]:
		var gone := Builds.tree_gone_at(Vector3(10.5, 0.0, 10.2), to_camera, 1.6, 3.4, 1.8, hidden)
		t.ok(is_finite(gone) and gone >= 0.0 and gone <= 1.0, "%s looking along %s" % [gone, to_camera])


func test_treetops_thin_over_jobs_from_above(t):
	await open_main()
	var at := Edges.of_cell(Vector2i(main.folks.spot.floor()) + Vector2i(5, 0))
	land.change({"do": "plans", "what": "timber_floor", "by": SAM, "list": [at]})
	for change in land.take_changes():
		Session.changed.emit(change)
	main.worker.jobs.add_batch(land.state, [{"kind": Jobs.PIECE, "place": {"at": at}}], main.folks.spot)
	press(KEY_R)
	await frames()
	var near_it := func(): return Blocks.thin.any(func(one: Vector4): return Vector2(one.x, one.z).distance_to(Edges.middle(at)) < 0.1)
	t.ok(not near_it.call(), "not in the slanted view")
	await look_down()
	await frames()
	t.ok(near_it.call(), "trees thin over my job from above")
	press(KEY_R)
	for i in 600:
		if Iso.slope <= Iso.SLOPE + 0.0001:
			break
		await frames(1)
	await frames()
	t.ok(not near_it.call(), "and not after")
	close_main()


func test_names_from_above(t):
	await open_main()
	land.arrive(JO, Looks.clean({"name": JO}))
	land.stand(JO, main.folks.spot + Vector2(2.0, 0.0))
	for change in land.take_changes():
		Session.changed.emit(change)
	var jo_at := main.folks.spot + Vector2(2.0, 0.0)
	main.folks.hear(JO, {"position": jo_at, "facing": 0.0, "held": "", "work": ""})
	press(KEY_R)
	await look_down()
	main.folks.hear(JO, {"position": jo_at, "facing": 0.0, "held": "", "work": ""})
	await frames()
	t.ok(JO in main._overlay.shown_names(), "a friend's name shows from above: %s" % [main._overlay.shown_names()])
	press(KEY_R)
	close_main()


func test_edge_arrow_when_off_screen(t):
	await open_main()
	var window := (Engine.get_main_loop() as SceneTree).root
	var was := window.size
	window.size = Vector2i(1280, 720)
	press(KEY_R)
	for i in 30:
		if main.get_viewport().get_visible_rect().size == Vector2(1280, 720):
			break
		await frames(1)
	await frames()
	t.eq(main._overlay.edge_arrow(), null, "no arrow while I can be seen")
	main.build_mode.eye = main.folks.spot + Vector2(30.0, 25.0)
	await frames(5)
	var arrow: Variant = main._overlay.edge_arrow()
	t.ok(arrow != null and main.get_viewport().get_visible_rect().has_point(arrow.at), "an arrow on the edge of the screen: %s" % [arrow])
	if arrow != null:
		var towards: Vector2 = main.screen.on_screen(Vector3(main.folks.spot.x, 0.0, main.folks.spot.y)) - arrow.at
		t.ok(Vector2.from_angle(arrow.angle).dot(towards.normalized()) > 0.9, "pointing at me")
	# Off the corners, where the clock, the music note and the clipboard are, the arrow comes out from under them.
	var at := Edges.of_cell(Vector2i(main.folks.spot.floor()) + Vector2i(5, 0))
	land.change({"do": "plans", "what": "timber_floor", "by": SAM, "list": [at]})
	for change in land.take_changes():
		Session.changed.emit(change)
	main.worker.jobs.add_batch(land.state, [{"kind": Jobs.PIECE, "place": {"at": at}}], main.folks.spot)
	var sheet_seen := false
	for far in [Vector2(28.0, 22.0), Vector2(-22.0, -28.0), Vector2(30.0, -10.0), Vector2(10.0, 30.0), Vector2(30.0, 30.0), Vector2(-30.0, -30.0), Vector2(20.0, 0.0), Vector2(0.0, 20.0)]:
		main.build_mode.eye = main.folks.spot + far
		await frames(5)
		var one: Variant = main._overlay.edge_arrow()
		sheet_seen = sheet_seen or main.job_sheet.is_visible_in_tree()
		var covers: Array[Rect2] = main._overlay.arrow_covers()
		t.eq(covers.size(), 2, "the clock and the clipboard: the music note is only on the menus")
		t.ok(one != null and not covers.any(func(cover: Rect2): return cover.has_point(one.at)), "not under any of them from %s: %s" % [far, one])
	t.ok(sheet_seen, "with the clipboard up")
	press(KEY_SPACE)
	await frames(30)
	t.eq(main._overlay.edge_arrow(), null, "and gone once Space finds me")
	press(KEY_R)
	await frames()
	t.eq(main._overlay.edge_arrow(), null, "never out of build mode")
	close_main()
	window.size = was


func test_jos_on_it(t):
	await open_main()
	land.arrive(JO, Looks.clean({"name": JO}))
	var at := Edges.of_cell(Vector2i(main.folks.spot.floor()) + Vector2i(4, 0))
	land.change({"do": "plans", "what": "timber_floor", "by": SAM, "list": [at]})
	land.change({"do": "heading", "name": JO, "to": {"at": at}})
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()
	var tags: Array = main._overlay.on_it()
	t.eq(tags.map(func(tag): return tag.words), ["Jo's on it"], "")
	if not tags.is_empty():
		t.eq(tags[0].colour, Folks.colour_of(land.state.people[JO]), "in Jo's colour")
		t.ok(tags[0].ground.distance_to(Edges.middle(at)) < 0.01, "over the plan")
	land.change({"do": "heading", "name": JO, "to": {}})
	for change in land.take_changes():
		Session.changed.emit(change)
	await frames()
	t.eq(main._overlay.on_it(), [], "gone when Jo stops")
	close_main()


func test_e_turns_a_quarter_from_above(t):
	await open_main()
	press(KEY_R)
	press(KEY_V)
	var frames_taken := 0
	while Iso.slope < Iso.TOP_DOWN - 0.0001 and frames_taken < 600:
		await frames(1)
		frames_taken += 1
	var was := Iso.turn
	main.turn_camera(1)
	frames_taken = 0
	while main._is_turning and frames_taken < 600:
		await frames(1)
		frames_taken += 1
	t.eq(Iso.turn, posmod(was + 2, Iso.TURNS), "two eighths, so the tiles stay square")
	t.ok(is_square(main.screen.camera_facing()), "")
	close_main()


# What stands on a path is picked before the path, from above too, even pointing beside its top, which is smaller than its
# tile.
func test_from_above_what_stands_on_a_path_is_picked(t):
	var window := (Engine.get_main_loop() as SceneTree).root
	var was_size := window.size
	await open_main()
	window.size = Vector2i(1280, 720)
	for cell in land.state.wild.keys():
		land.change({"do": "wild", "cell": cell, "what": ""})
	var here := Vector2i(main.folks.spot.floor()) + Vector2i(2, 0)
	for x in range(-2, 4):
		for y in range(-2, 4):
			put_build("gravel_path", here + Vector2i(x, y))
	for change in land.take_changes():
		Session.changed.emit(change)
	press(KEY_R)
	for view in ["playing", "top-down"]:
		if view == "top-down":
			press(KEY_V)
			var frames_taken := 0
			while Iso.slope < Iso.TOP_DOWN - 0.0001 and frames_taken < 600:
				await frames(1)
				frames_taken += 1
		for what in ["crate", "lantern", "sign", "bench", "fridge", "picnic_table"]:
			var size: Vector2i = Things.BUILDS[what].size
			var id := put_build(what, here)
			for change in land.take_changes():
				Session.changed.emit(change)
			await frames(2)
			for spot in [Vector2(0.15, 0.15), Vector2(0.5, 0.5), Vector2(0.85, 0.85), Vector2(0.15, 0.85)]:
				var at: Vector2 = Vector2(here) + spot * Vector2(size)
				main._pointer = main.screen.on_screen(Vector3(at.x, 0.0, at.y))
				main.hands._pointer = main._pointer
				t.eq(main.hands._thing_at_pointer(), {"kind": "builds", "key": id}, "%s, %s at %s" % [view, what, spot])
			land.change({"do": "build", "id": id, "build": null})
	close_main()
	window.size = was_size
