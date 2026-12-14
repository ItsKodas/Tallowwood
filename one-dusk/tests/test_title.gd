extends "res://tests/around_kit.gd"

# The title screen: what its three buttons lead to, how it's laid out, and the traffic going past.


func test_the_title_is_up_first_and_new_starts_a_game(t):
	await start(Vector2i(1280, 720), true)
	t.eq(around.showing, "title", "up first")
	t.ok(main.title.visible and not main._overlay.visible, "its picture, without the signs at the stop showing through")
	t.ok(road_sign("New") != null and road_sign("Load") != null and road_sign("Co-op") != null, "three buttons")
	await press("New")
	t.eq(around.showing, "opening", "who I am next")
	t.ok(not main.title.visible and main._overlay.visible, "the stop again")
	t.ok(buttons().Start.is_main and not buttons().has("Join"), "only one way on")
	type_name("Sam")
	await press("Start")
	t.eq([around.showing, Session.is_host()], ["lobby", true], "and I'm in")
	await finish()

func test_co_op_hosts_or_joins(t):
	await start(Vector2i(1280, 720), true)
	await press("Co-op")
	t.ok(buttons().has("Host") and buttons().has("Join") and not buttons().has("Start"), "both")
	await press("Back")
	t.eq(around.showing, "title", "and back")
	t.ok(not main.keys.are_free(), "nobody walks about behind it")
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

func test_the_stop_is_not_drawn_behind_the_title(t):
	await start(Vector2i(1280, 720), true)
	await frames(WarmUp.FRAMES + 3)
	t.eq(main.screen.world.render_target_update_mode, SubViewport.UPDATE_DISABLED, "resting")
	await press("New")
	await frames(2)
	t.eq(main.screen.world.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "drawn again")
	var was: float = main.title.road.gone
	await frames(3)
	t.eq(main.title.road.gone, was, "and the highway waits its turn")
	await finish()

func test_small_pixels_stay_whole_in_every_window(t):
	for window in {720: 3, 800: 3, 1080: 4, 1361: 5, 1440: 6, 2160: 9, 100: 1}.keys():
		var each := TitleView.size_of_each(window)
		t.eq(each, {720: 3, 800: 3, 1080: 4, 1361: 5, 1440: 6, 2160: 9, 100: 1}[window], "%d high" % window)
		if window > 700:
			var rows := ceili(float(window) / each)
			t.ok(rows > TitleView.ROAD_HIGH + TitleSign.size().y, "%d high: room for the sign above the road" % window)

func test_every_sign_has_letters_for_its_words(t):
	for words in TitleSign.WORDS + ["NEW", "LOAD", "CO-OP", TitleSign.ROUTE]:
		for letter in words:
			t.ok(SignLetters.LETTERS.contains(letter), "%s in %s" % [letter, words])
	for letter in SignLetters.LETTERS:
		var image := Image.create_empty(11, 12, false, Image.FORMAT_RGBA8)
		SignLetters.paint(image, letter, Rect2i(0, 0, 11, 12), 3.0, Color.WHITE)
		t.ok(not image.is_invisible(), "%s shows" % letter)

func test_a_long_row_joins_up_at_its_ends(t):
	for spot in [1.0, 50.0, 99.0]:
		var spots := TreeLine._ends(spot, 100.0, 2.0)
		t.eq(spots.size(), 1 if spot == 50.0 else 2, "at %s" % spot)
	t.ok(Peaks.ROW.all(func(peak): return Peaks.SHAPES.has(peak[0]) and peak[1] < Peaks.LENGTH), "every mountain has a shape and a place")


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
