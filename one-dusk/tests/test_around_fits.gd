extends "res://tests/around_kit.gd"

# Every screen around an evening, with six people with the longest names there are, in the window sizes friends will
# have. Everything has to be on the window, and nothing may lie over anything else.

const WINDOWS := [Vector2i(1280, 720), Vector2i(1280, 800), Vector2i(1920, 1080), Vector2i(2560, 1361), Vector2i(2560, 1440)]
const ADDRESSES := ["26.123.145.156", "100.101.102.103", "192.168.100.200"]


# As if these people were here, with no network. The first one hosts.
func be(names: Array, me: String) -> void:
	Session.leave()
	var looks := {}
	for player in names:
		looks[player] = Looks.clean({"name": player, "color": Looks.CHOICES.color[looks.size()], "hat": "straw"})
	Session.me = me
	Session.looks = looks
	Session._peer_of = {names[0]: Link.HOST} if me == names[0] else {}
	Session.joined.emit(me, Vector2(12.5, 7.0), 0.0)
	Session.looks_changed.emit(looks)

func in_the_lobby(names: Array, me: String, has_everyone_picked: bool) -> void:
	be(names, me)
	Session.jobs = CrewJobs.shared_out(CrewJobs.fill_in({}, names), names) if has_everyone_picked else {}
	Session.jobs_changed.emit(Session.jobs)
	if around.screen._invite != null:
		around.screen._invite.show_addresses(PcAddresses.sorted(ADDRESSES))
	await frames(3)

func playing(phase: String, names: Array, me: String, changes := {}) -> void:
	be(names, me)
	var view := World.start(1, CrewJobs.shared_out(CrewJobs.fill_in({}, names), names)).view_for_players()
	Session.state_changed.emit(view.merged({"phase": phase}, true).merged(changes, true))
	await frames(3)

func long_night() -> Dictionary:
	var plates := []
	for i in 12:
		plates.append({"dish": "parmy", "result": "hit" if i == 0 else "miss", "flaw": "", "pay": 1, "says": "", "parts_by": [], "saved_by": "", "col": false})
	return {
		"takings": 1234, "plates": plates, "left_hungry": range(12), "patches": range(12),
		"drove_on": [{"vehicle": "semi", "col": false, "diners": 12}],
	}

# Every box that mustn't lie over another, besides the ones that shade everything.
func check(t, what: String) -> void:
	var room := Rect2(Vector2.ZERO, around.size)
	var boxes: Array = main.edges()
	if around.showing in ["title", "opening"]:
		boxes.append_array(around.screen.get_children().map(func(child): return child.get_global_rect()))
	for i in boxes.size():
		t.ok(room.encloses(boxes[i]), "%s: %s is on the window" % [what, boxes[i]])
		for j in i:
			t.ok(not boxes[i].intersects(boxes[j]), "%s: %s and %s are apart" % [what, boxes[i], boxes[j]])
	for control in around.find_children("*", "Control", true, false):
		if control.is_visible_in_tree() and not control.is_queued_for_deletion() and control.size != Vector2.ZERO:
			t.ok(room.encloses(control.get_global_rect()), "%s: a %s at %s fits" % [what, control.get_class(), control.get_global_rect()])
	for button in buttons().values():
		if button is JobCard or button is PickButton:
			continue
		var wants: Vector2 = Brush.new(button).line_size(button.parts)
		t.ok(button.size.x >= wants.x and button.size.y >= wants.y, "%s: room for %s" % [what, button.parts])


func test_every_screen_fits_every_window(t):
	for window in WINDOWS:
		await start(window)
		var size := str(window)
		await _check_opening(t, size)
		for count in range(1, 7):
			for has_everyone_picked in [false, true]:
				for me in [LONGEST[0], LONGEST[count - 1]]:
					await in_the_lobby(LONGEST.slice(0, count), me, has_everyone_picked)
					check(t, "%s lobby of %d" % [size, count])
					t.ok(around.screen._status.get_minimum_size().x >= 0.0 and _is_status_whole(), "%s lobby of %d: all of '%s'" % [size, count, around.screen._status.text])
		await _check_playing(t, size)
		await _check_the_end(t, size)
		await _check_menu_and_notices(t, size)
		await finish()

# Half a screen, and as small as it goes.
func test_the_character_screen_fits_small_windows(t):
	for window in [Main.SMALLEST_WINDOW, Vector2i(800, 620), Vector2i(960, 620), Vector2i(1040, 620), Vector2i(1104, 620), Vector2i(960, 1010)]:
		await start(window)
		for page in ["Body", "Clothes"]:
			await press(page)
			check(t, "%s %s" % [window, page])
			_check_buttons(t, "%s %s" % [window, page])
		await finish()

# Going to a big window and back leaves it as it was.
func test_boxes_to_type_in_shrink_again(t):
	await start()
	var was: Vector2 = around.screen._side.size
	for window in [Vector2i(960, 620), Vector2i(1920, 1017), Vector2i(1280, 720)]:
		tree.root.size = window
		await frames(6)
	t.eq(around.screen._side.size, was, "the same again")
	await finish()

func test_the_build_shows_again_once_there_is_room(t):
	await start(Vector2i(800, 620))
	var build: PixelLabel = around.screen._build
	t.ok(not build.visible, "the panel's in the way")
	for window in [Vector2i(960, 1010), Vector2i(1280, 720)]:
		tree.root.size = window
		await frames(6)
		t.ok(build.visible, "%s" % window)
		t.eq(build.size, Brush.words_size(build.text, -1.0, build.font_size).ceil(), "%s: as big as its words" % window)
		check(t, "%s" % window)
	await finish()

func test_how_to_play_fits_small_windows(t):
	for window in [Main.SMALLEST_WINDOW, Vector2i(800, 620), Vector2i(960, 1010), Vector2i(1280, 720)]:
		await start(window)
		await playing("prep", ["Sam"], "Sam")
		around.press_esc()
		await frames(2)
		await press("How to play")
		await frames(3)
		var keys: KeysPicture = around.find_children("*", "Control", true, false).filter(func(one): return one is KeysPicture)[0]
		t.ok(Rect2(Vector2.ZERO, around.size).encloses(keys.get_global_rect()), "%s: %s is on the window" % [window, keys.get_global_rect()])
		for row in KeysPicture.REST:
			t.ok(keys._words_at + Brush.words_size(row[1]).x <= keys.size.x + 1.0, "%s: room for %s" % [window, row[1]])
		await finish()

func _is_status_whole() -> bool:
	var status: PixelLabel = around.screen._status
	return Brush.words_size(status.text, -1.0, Brush.WORDS + 2).x <= status.size.x

func _check_opening(t, size: String) -> void:
	around.open()
	await frames(3)
	check(t, size + " title")
	for words in ["New", "Co-op"]:
		around.open()
		await press(words)
		check(t, "%s %s" % [size, words])
		_check_stage(t, "%s %s" % [size, words])
		await press("Clothes")
		check(t, "%s %s, clothes" % [size, words])
	var days := range(5).map(func(i): return {"evening": 2, "day": 5 - i, "over": true, "players": LONGEST, "saved_at": 1.0e9})
	var skipped := range(3).map(func(i): return {"evening": 1, "day": i + 1, "why": "old version"})
	var opening := Opening.new(main.stage, Opening.LOAD, {"look": Looks.clean({"name": "W".repeat(16)}), "address": "255.255.255.255"}, days, skipped)
	around._swap("")
	main.show_stage()
	around.screen = opening
	around.showing = "opening"
	around.add_child(opening)
	await frames(3)
	check(t, size + " days to carry on from")
	_check_stage(t, size + " days")
	t.eq(buttons().size(), 6, size + " five days and Back")

# Nothing's over the buttons that turn me.
func _check_buttons(t, what: String) -> void:
	if not main.stage._buttons.visible:
		return
	var buttons_at := main.stage._buttons.get_global_rect()
	t.ok(Rect2(Vector2.ZERO, main.stage.size).encloses(buttons_at), what + ": the turning buttons are on the window")
	for child in around.screen.get_children():
		t.ok(not child.visible or not child.get_global_rect().intersects(buttons_at), what + ": and in the clear")

# There's room for all of me too.
func _check_stage(t, what: String) -> void:
	var stage := main.stage
	t.ok(stage._buttons.visible, what + ": the turning buttons show")
	_check_buttons(t, what)
	var shown := stage._wanted().high * stage.size.x / stage.size.y as float
	t.ok(shown * stage._room >= Stage.WIDE - 0.01, what + ": all of me shows")

func _check_playing(t, size: String) -> void:
	for me in [LONGEST[0], LONGEST[5]]:
		for over in [false, true]:
			await playing("practice", LONGEST, me, {"over": over, "money": 12345})
			check(t, "%s practice, over: %s" % [size, over])
	var players := {}
	for player in LONGEST:
		players[player] = {"badge": "cook", "holding": null, "ready": player == LONGEST[0], "connected": player != LONGEST[5]}
	await playing("pause", LONGEST, LONGEST[0], {"last_night": long_night(), "day": 2, "money": 12345, "players": players, "awaited": LONGEST.slice(4)})
	around._invite.show_addresses(PcAddresses.sorted(ADDRESSES))
	await frames(3)
	t.eq(around.showing, "pause", size)
	check(t, size + " pause")

func _check_the_end(t, size: String) -> void:
	for me in [LONGEST[0], LONGEST[5]]:
		await playing("pause", LONGEST, me, {"last_night": long_night(), "day": 4, "over": true})
		await press("Next")
		Session.now_due = PrivateAnswers.ANOTHER_DAY
		for what in [PrivateAnswers.ANOTHER_DAY, ""]:
			Session.now_asked = what
			Session.asked.emit(what)
			await frames(3)
			check(t, "%s vote, %s" % [size, around.showing])
		for another_day in [true, false]:
			Session.vote_ended.emit(another_day)
			await frames(3)
			check(t, "%s result" % size)
			await press("Righto" if another_day else "Next")
		Session.now_due = PrivateAnswers.QUESTIONS
		Session.now_asked = PrivateAnswers.QUESTIONS
		Session.asked.emit(PrivateAnswers.QUESTIONS)
		await frames(3)
		around.screen.answers.depended_on = LONGEST[1]
		for page in around.screen.pages().size():
			check(t, "%s question %d" % [size, page])
			if page < around.screen.pages().size() - 1:
				around.screen._go(1)
				await frames(3)
		Session.now_asked = ""
		Session.asked.emit("")
		await frames(3)
		check(t, "%s thanks" % size)
	be(LONGEST, LONGEST[0])
	await playing("pause", LONGEST, LONGEST[0], {"last_night": long_night(), "day": 4, "over": true})
	await press("Next")
	for who in [Session.EVERYONE_HERE, Session.EVERYONE]:
		Session.finished_changed.emit(who)
		await frames(3)
		t.eq(around.showing, "here_done" if who == Session.EVERYONE_HERE else "all_done", size)
		check(t, "%s %s done" % [size, who])

func _check_menu_and_notices(t, size: String) -> void:
	await playing("dusk", LONGEST, LONGEST[0])
	around.press_esc()
	around._menu._can_finish = true
	around._menu._show_first()
	for page in ["", "How to play", "Connections"]:
		if page != "":
			await press(page)
		await frames(3)
		check(t, "%s menu %s" % [size, page])
		if page != "":
			await press("Back")
	around.press_esc()
	for why in [Session.CANT_REACH, Session.OLD_VERSION, Session.ALREADY_STARTED, Session.FULL, Session.SAME_PC]:
		around._on_could_not_join(why)
		await frames(3)
		check(t, "%s notice: %s" % [size, why])
	for words in [ConnectWords.LOST_HOST, ConnectWords.PORT_IN_USE, ConnectWords.NO_NAME, EscMenu.STOP % 2]:
		around.notice.say(words, {"Keep playing": func(): pass, "Stop hosting": func(): pass})
		await frames(3)
		check(t, "%s notice" % size)
	around.notice.hide()
