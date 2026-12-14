extends "res://tests/around_kit.gd"

# The title screen: what its three buttons lead to, how it's laid out, and the traffic going past.


func test_the_title_is_up_first_and_new_starts_a_game(t):
	await start(Vector2i(1280, 720), true)
	t.eq(around.showing, "title", "up first")
	t.ok(main.title.visible and not main._overlay.visible, "its picture, without the signs at the stop showing through")
	t.ok(road_sign("New") != null and road_sign("Load") != null and road_sign("Co-op") != null, "three buttons")
	await press("New")
	t.eq(around.showing, "opening", "who I am next")
	t.ok(not main.title.visible and main.stage.visible and not main._overlay.visible, "beside the highway")
	t.ok(buttons().Start.is_main and not buttons().has("Join"), "only one way on")
	type_name("Sam")
	await press("Start")
	t.eq([around.showing, Session.is_host()], ["lobby", true], "and I'm in")
	t.ok(not main.stage.visible and main._overlay.visible, "at the stop")
	await finish()

func test_co_op_hosts_or_joins(t):
	await start(Vector2i(1280, 720), true)
	await press("Co-op")
	t.ok(buttons().has("Host") and buttons().has("Join") and not buttons().has("Start"), "both")
	await press("Back")
	t.eq(around.showing, "title", "and back")
	t.ok(not main.keys.are_free(), "nobody walks about behind it")
	await finish()

func test_going_back_keeps_what_i_typed(t):
	await start(Vector2i(1280, 720), true)
	await press("New")
	type_name("Priya")
	await press("Back")
	await press("Co-op")
	t.eq(around.screen._name.text, "Priya", "my name")
	around.screen._address.text = "26.1.2.3"
	await key(KEY_ESCAPE)
	await press("Co-op")
	t.eq([around.screen._name.text, around.screen.address()], ["Priya", "26.1.2.3"], "and the address")
	type_name("")
	around.screen._address.text = "junk!!"
	await press("Back")
	await press("Co-op")
	t.eq([around.screen._name.text, around.screen.address()], ["Priya", "26.1.2.3"], "not swapped for nonsense")
	around.screen._address.text = ""
	await press("Back")
	await press("Co-op")
	t.eq(around.screen.address(), "", "though an address can be cleared")
	await finish()

func test_the_menu_song_plays_until_the_day_starts(t):
	await start(Vector2i(1280, 720), true)
	t.eq(around._music.track, Music.MENU, "title")
	await press("New")
	type_name("Sam")
	await press("Start")
	t.eq(around._music.track, Music.MENU, "waiting for friends")
	await press("Start day 1")
	await until(func(): return around.showing == "pause")
	t.eq(around._music.track, Music.NIGHT, "planning the first day")
	around.open()
	t.eq(around._music.track, Music.MENU, "and back")
	await finish()

func test_load_waits_until_something_is_saved(t):
	await start(Vector2i(1280, 720), true)
	t.ok(road_sign("Load").disabled, "nothing yet")
	t.eq(road_sign("Load").tooltip_text, TitleScreen.NOTHING_SAVED, "and says why")
	await press("Load")
	t.eq(around.showing, "title", "so nothing happens")
	await press("New")
	type_name("Sam")
	await press("Start")
	await press("Start day 1")
	skip_to_the_end_of(1, Session.world)
	await until(func(): return around.showing == "pause")
	around.open()
	await frames(2)
	t.ok(not road_sign("Load").disabled, "now there is")
	await press("Load")
	t.ok(buttons().keys().any(func(words): return words.begins_with("Evening 1, day 2")), "the day")
	t.ok(not buttons().has("Host") and not buttons().has("Start"), "and nothing else to press but Back")
	t.ok(not around.screen._name.is_visible_in_tree(), "it knows who I am")
	await press("Back")
	t.eq(around.showing, "title", "back")
	DirAccess.remove_absolute(Session.folder + Remembered.FILE)
	await press("Load")
	t.ok(around.screen._name.is_visible_in_tree(), "unless it's forgotten")
	await finish()

func test_esc_goes_back_even_while_typing(t):
	await start(Vector2i(1280, 720), true)
	await press("New")
	around.screen._name.grab_focus()
	await press("Start")
	t.eq(around.notice.words(), ConnectWords.NO_NAME, "asks for a name")
	await key(KEY_ESCAPE)
	t.eq([around.showing, around.notice.visible], ["opening", true], "not while there's something to read")
	await press("OK")
	await key(KEY_ESCAPE)
	t.eq(around.showing, "title", "back")
	await finish()

func test_the_stop_is_not_drawn_behind_the_title_or_the_opening(t):
	await start(Vector2i(1280, 720), true)
	await frames(WarmUp.FRAMES + 3)
	t.eq(main.screen.world.render_target_update_mode, SubViewport.UPDATE_DISABLED, "resting")
	t.ok(not main.stage.visible, "and nor is where I'm made")
	await press("New")
	await frames(2)
	t.eq(main.screen.world.render_target_update_mode, SubViewport.UPDATE_DISABLED, "still resting")
	var was: float = main.title.road.gone
	await frames(3)
	t.eq(main.title.road.gone, was, "and the highway waits its turn")
	type_name("Sam")
	await press("Start")
	await frames(2)
	t.eq(main.screen.world.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "drawn again")
	await finish()

func test_small_pixels_stay_whole_in_every_window(t):
	# The last few are half of a screen, with the guide open beside the game.
	for window in [[1280, 720, 3], [1280, 800, 3], [1440, 900, 3], [1600, 900, 3], [1920, 1080, 4], [2560, 1361, 5], [2560, 1440, 6], [3840, 2160, 9], [100, 100, 1],
			[960, 1010, 3], [1280, 1370, 4], [640, 720, 2]]:
		var each := TitleView.size_of_each(Vector2(window[0], window[1]))
		t.eq(each, window[2], "%s" % [window])
		if window[0] > 600:
			var rows := ceili(float(window[1]) / each)
			var board_ends := roundi(rows * TitleView.SIGN_DOWN + TitleSign.size().y / 2.0)
			t.ok(board_ends < rows - TitleView.ROAD_HIGH + 20, "%s: the sign is above the pines, at %d of %d" % [window, board_ends, rows])
			t.ok(window[0] / each >= SignButton.CELLS.x * 3 + TitleScreen.BETWEEN * 2, "%s: room for the buttons" % [window])

func test_every_sign_has_letters_for_its_words(t):
	for words in TitleSign.WORDS + ["NEW", "LOAD", "CO-OP", TitleSign.ROUTE]:
		for letter in words:
			t.ok(SignLetters.LETTERS.contains(letter), "%s in %s" % [letter, words])
	for letter in SignLetters.LETTERS:
		var image := Image.create_empty(11, 12, false, Image.FORMAT_RGBA8)
		SignLetters.paint(image, letter, Rect2i(0, 0, 11, 12), 3.0, Color.WHITE)
		t.ok(not image.is_invisible(), "%s shows" % letter)

func test_the_pines_never_hide_the_rock(t):
	var tops := []
	for name in ["far_pines", "pines"]:
		tops.append(TitleView.STRIPS[name].up + TitleView.STRIPS[name].cells.y)
	for layer in Peaks.LAYERS:
		if layer.has("rock"):
			var foot: float = layer.rock.map(func(spot): return spot[1]).max()
			t.ok(TitleView.STRIPS.peaks.up + (Peaks.GROUND - foot) * Peaks.SCALE >= tops.max() - 3, layer.name)
	t.ok(TitleView.STRIPS.peaks.up <= TitleView.STRIPS.far_pines.up + TitleView.STRIPS.far_pines.cells.y * 0.84, "and no sky shows under the mountains")

# Summits and notches measured on the photo: across, and down.
func test_the_mountains_keep_their_real_shapes(t):
	var picture := Peaks.picture()
	t.eq(picture.get_size(), Vector2i(Peaks.LENGTH, Peaks.HIGH), "size")
	for spot in [[200, 94, "Tibrogargan's top"], [178, 100, "the dip beside it"], [161, 100, "its other top"], [229, 118, "its shoulder"],
			[129, 146, "its steep side"], [262, 145, "its other side"], [715, 118, "Beerwah's top"], [693, 137, "Beerwah's step"], [671, 153, "Beerwah's left"],
			[755, 149, "Beerwah's right"], [881, 138, "Coonowrin's top"], [462, 163, "the ranges"]]:
		t.ok(absf(_top_of(picture, spot[0]) - spot[1]) < 4.0, "%s, at %s" % [spot[2], _top_of(picture, spot[0])])

# From side to side, measured on the photo at three heights.
func test_coonowrin_is_as_thick_as_it_really_is(t):
	var picture := Peaks.picture()
	for level in [[142, 8], [148, 14], [154, 17]]:
		var wide := 0
		for x in range(860, 902):
			wide += 1 if _top_of(picture, x) <= level[0] else 0
		t.ok(absf(wide - level[1]) < 3.0, "%d down it's %d, not %d" % [level[0], level[1], wide])

func test_no_mountain_shows_twice_at_once(t):
	for window in [[1280, 720], [1366, 705], [1366, 768], [1600, 900], [1920, 1009], [1920, 1080], [2560, 1361], [2560, 1440], [3440, 1440]]:
		var wide := ceili(float(window[0]) / TitleView.size_of_each(Vector2(window[0], window[1])))
		t.ok(wide < Peaks.LENGTH, "%s shows %d of %d" % [window, wide, Peaks.LENGTH])

func test_there_is_always_a_mountain_to_see(t):
	var picture := Peaks.picture()
	var highs := range(Peaks.LENGTH).map(func(column): return roundi((Peaks.GROUND - _top_of(picture, (column + 0.5) / Peaks.SCALE)) * Peaks.SCALE))
	# How much is above the ranges and the hills. A half-screen window is the narrowest.
	for wide in [427, 320]:
		for gone in range(0, Peaks.LENGTH, 5):
			var seen := range(wide).filter(func(column): return highs[(gone + column) % Peaks.LENGTH] > 35).size()
			t.ok(seen > 0, "%d across, after %d" % [wide, gone])

func test_the_skyline_joins_up_at_its_ends(t):
	var picture := Peaks.picture()
	t.ok(absf(_top_of(picture, Peaks.ACROSS - 1.0) - _top_of(picture, 1.0)) < 4.0, "no step")

# Where the sky stops, in the photo's pixels.
func _top_of(picture: Image, x: float) -> float:
	var column := mini(floori(x * Peaks.SCALE), Peaks.LENGTH - 1)
	for row in picture.get_height():
		if picture.get_pixel(column, row).a > 0.5:
			return Peaks.TOP + row / Peaks.SCALE
	return Peaks.GROUND


# The traffic.

func test_nobody_drives_into_anyone_or_pops_up(t):
	var traffic := Traffic.new(TitleRoad.SPEEDS, 12)
	traffic.fill(20.0)
	var seen := {}
	var most := 0
	for i in 6000:
		traffic.step(0.03, 20.0)
		most = maxi(most, traffic.lanes[0].size() + traffic.lanes[1].size())
		for lane in traffic.lanes:
			for place in lane.size():
				var vehicle: Dictionary = lane[place]
				var front: float = vehicle.at + Traffic.LENGTHS[vehicle.kind] / 2.0
				if not seen.has(vehicle.number) and i > 0:
					t.ok(front < -5.0, "comes on out of sight, at %s" % front)
				seen[vehicle.number] = vehicle.kind
				if place > 0 and front > Traffic.back_of(lane[place - 1]) - Traffic.CLOSEST + 0.001:
					t.ok(false, "too close at step %d" % i)
	for kind in Traffic.LENGTHS:
		t.ok(seen.values().has(kind), "a %s goes by" % kind)
	t.ok(most < 16, "never more lights than the road can take, %d" % most)

func test_a_long_stop_does_not_empty_the_road(t):
	var traffic := Traffic.new(TitleRoad.SPEEDS, 3)
	traffic.fill(20.0)
	var before := traffic.lanes[0].size()
	traffic.step(60.0, 20.0)
	t.ok(traffic.lanes[0].size() >= before - 1, "they carry on from where they were")
