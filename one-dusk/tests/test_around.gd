extends "res://tests/around_kit.gd"

# Which screen is up in every part of an evening, what's on it, and what its buttons do.


# The opening.

func test_the_opening_offers_to_host_or_join(t):
	await start()
	t.eq(around.showing, "opening", "up first")
	t.ok(buttons().has("Host") and buttons().has("Join"), "two ways on")
	t.ok(not main.keys.are_free(), "typing a name doesn't walk")
	t.ok(main.place.view.phase == "dusk" and main.place.view.players.is_empty(), "the stop at dusk")
	t.ok(buttons().Host.is_main and not buttons().Join.is_main, "Host is the next step")
	around.screen._address.text = "26.1.2.3"
	around.screen._address.text_changed.emit("26.1.2.3")
	t.ok(buttons().Join.is_main and not buttons().Host.is_main, "until there's an address")
	await finish()

func test_picking_changes_me_and_is_remembered(t):
	await start()
	type_name("Zoë")
	for words in ["Male", "Female", "Bun", "Pink hair", "No beard", "Clothes", "Straw hat", "Hi-vis", "Purple", "Overalls", "Olive pants"]:
		await press(words)
	var wanted := {"name": "Zoë", "gender": "female", "hair": "bun", "hair_color": "pink", "beard": "none", "hat": "straw", "top": "hivis", "color": "purple", "pants": "overalls", "pants_color": "olive"}
	t.eq(around.screen.look().merged(wanted, true), around.screen.look(), "all picked")
	var mine: Dictionary = around.screen.look()
	await press("Host")
	t.eq(Session.looks.get("Zoë"), Looks.clean(mine), "that's who I am")
	t.eq(Remembered.read(Session.folder).look, Looks.clean(mine), "and next time too")
	around.open()
	await press("New")
	t.eq(around.screen.look(), mine, "filled in")
	await finish()

func test_hair_goes_with_the_gender_until_its_picked(t):
	await start()
	await press("Male")
	t.eq(around.screen.look().hair, "short", "his")
	await press("Female")
	t.eq(around.screen.look().hair, "ponytail", "hers")
	await press("Curly")
	await press("Male")
	t.eq(around.screen.look().hair, "curly", "mine")
	await press("Surprise me")
	t.eq(around.screen.look().gender, "male", "that's not for the dice")
	await finish()

# The look I'm given at first can have a beard nobody asked for.
func test_a_beard_stays_only_if_i_picked_it(t):
	await start()
	around.screen._creator.look.beard = "full"
	await press("Female")
	t.eq(around.screen.look().beard, "none", "not hers")
	await press("Moustache")
	await press("Male")
	await press("Female")
	t.eq(around.screen.look().beard, "mustache", "mine")
	await finish()

func test_going_back_keeps_who_i_made(t):
	await start()
	type_name("Sam")
	await press("Female")
	await press("Long")
	await press("Back")
	await press("Co-op")
	await press("Male")
	t.eq([around.screen.look().name, around.screen.look().hair], ["Sam", "long"], "still my hair")
	await finish()

# Letting go over another program tells us nothing.
func test_turning_stops_once_the_button_is_up(t):
	await start()
	var stage := main.stage
	for step in [[MOUSE_BUTTON_MASK_LEFT, true], [0, false], [0, false]]:
		if step[1]:
			var press_it := InputEventMouseButton.new()
			press_it.button_index = MOUSE_BUTTON_LEFT
			press_it.pressed = true
			stage._gui_input(press_it)
		var was := stage._turn
		var move := InputEventMouseMotion.new()
		move.relative = Vector2(50.0, 0.0)
		move.button_mask = step[0]
		stage._gui_input(move)
		t.eq(stage._turn != was, step[1], "button down: %s" % step[1])
	await finish()

func test_loading_shows_who_i_was_then(t):
	await start()
	var then := Looks.clean({"name": "Sam", "gender": "female", "hair": "long"})
	var days := [{"evening": 1, "day": 1, "over": false, "players": ["Sam"], "saved_at": 1.0e9, "my_look": then}]
	around._swap("")
	main.show_stage()
	var opening := Opening.new(main.stage, Opening.LOAD, {"look": Looks.clean({"name": "Sam", "hair": "none"}), "address": ""}, days, [])
	var expected := Figure.new()
	expected.wear(then)
	t.eq(main.stage.figure._parts.head.mesh.get_aabb(), expected._parts.head.mesh.get_aabb(), "her, not who I made last")
	expected.free()
	opening.free()
	await finish()

func test_what_goes_wrong_is_said_in_plain_words(t):
	await start()
	type_name("")
	await press("Host")
	t.eq(around.notice.words(), ConnectWords.NO_NAME, "no name")
	await key(KEY_ENTER)
	t.eq([around.notice.words(), around.showing], ["", "opening"], "Enter says OK")
	type_name("Sam")
	for typed in [["", ConnectWords.NO_ADDRESS], ["sam's place", ConnectWords.BAD_ADDRESS]]:
		around.screen._address.text = typed[0]
		await press("Join")
		t.eq(around.notice.words(), typed[1], "'%s'" % typed[0])
		await press("OK")
	around.screen._address.text = "127.0.0.1"
	await press("Join")
	t.eq(around.notice.words(), ConnectWords.TRYING % "127.0.0.1", "trying")
	for why in [Session.CANT_REACH, Session.OLD_VERSION, Session.ALREADY_STARTED, Session.FULL, Session.SAME_PC]:
		Session.leave()
		Session.could_not_join.emit(why)
		t.eq(around.notice.words(), ConnectWords.advice(why, "127.0.0.1"), why)
	t.ok(buttons().has("Try again") and buttons().has("Back"), "two ways on")
	await press("Back")
	t.eq([around.showing, around.screen.look().name, around.screen.address()], ["opening", "Sam", "127.0.0.1"], "nothing to type again")
	await finish()

func test_a_port_in_use(t):
	await start()
	var other := await _someone_else_hosting()
	t.expect_error("ENet host")
	type_name("Sam")
	await press("Host")
	t.eq([around.notice.words(), around.showing], [ConnectWords.PORT_IN_USE, "opening"], "said so")
	other.leave()
	await press("OK")
	await press("Host")
	t.eq(around.showing, "lobby", "and it works once that's closed")
	await finish()

func _someone_else_hosting() -> Node:
	var out := SESSION.new()
	out.folder = _folder + "Alex/"
	DirAccess.make_dir_recursive_absolute(out.folder)
	tree.root.add_child(out)
	friends.append(out)
	out.host({"name": "Alex"}, around.port)
	return out


# The lobby.

func test_the_lobby_from_alone_to_starting(t):
	await start()
	await lobby()
	t.eq(around.showing, "lobby", "straight there")
	t.ok(main.keys.are_free(), "and I can walk around")
	t.eq(main.station, "", "but not work")
	t.ok(shown().contains(LobbyWords.status(Session.jobs, ["Sam"], "Sam")), "alone")
	t.ok(buttons().has("Practice first") and buttons().has("Start day 1"), "alone is fine")
	var alex := await join("Alex")
	t.ok(shown().contains("Alex's here."), "news")
	t.eq(buttons().keys().filter(func(words): return words.begins_with("Start") or words.begins_with("Practice")), [], "nobody has a job")
	await press("cook+yard_boss")
	t.eq(Session.jobs, {"Sam": "cook+yard_boss"}, "mine")
	t.ok(shown().contains("Waiting for Alex to pick a job."), "and it says who's next")
	await press("cook+yard_boss")
	t.eq(Session.jobs, {}, "again gives it up")
	await press("cook+yard_boss")
	await press("Share out the jobs")
	t.eq(Session.jobs, {"Sam": "cook+yard_boss", "Alex": "grower+fire+builder"}, "one click for the rest")
	t.ok(buttons()["Practice first"].is_main and not buttons()["Start day 1"].is_main, "practice is the highlighted one")
	alex.leave()
	await until(func(): return Session.looks.size() == 1)
	await frames(2)
	t.ok(shown().contains("Alex's gone."), "news")
	await finish()

# Joining someone else's game, with their copy played by a bare session.
func test_joining_waits_for_the_host(t):
	await start()
	var host := await _someone_else_hosting()
	type_name("Alex")
	await press("Clothes")
	await press("Red")
	around.screen._address.text = "127.0.0.1"
	await press("Join")
	await until(func(): return around.showing == "lobby")
	t.eq([around.showing, Session.me], ["lobby", "Alex 2"], "in")
	t.ok(shown().contains("so you're Alex 2."), "a name that was taken")
	t.ok(shown().contains("Someone's in red already"), "and a color")
	t.ok(around.notice.words() == "", "the trying is over")
	var came_in_at := main.crew.spot
	await until(func(): return main.crew._heading_for != null)
	t.ok(main.crew.spot.y > 12.0, "I come in from the road")
	host.share_out_jobs()
	await until(func(): return shown().contains("Waiting for Alex to start."))
	t.ok(shown().contains("Waiting for Alex to start."), "for the host")
	for words in ["Practice first", "Start day 1", "Share out the jobs", "Copy"]:
		t.ok(not buttons().has(words), "only the host has " + words)
	host.start_practice(host.jobs)
	await until(func(): return around.showing == "practice")
	t.eq(buttons().has("Start day 1"), false, "nor in practice")
	host.world.tick(Tuning.PRACTICE_SECONDS + 1.0)
	await until(func(): return shown().contains("Waiting for Alex to start day 1"))
	t.ok(shown().contains("Waiting for Alex to start day 1"), "once the time's up")
	host.leave()
	await until(func(): return around.notice.visible)
	t.eq(around.notice.words(), ConnectWords.LOST_HOST, "what to do without a host")
	await press("Back")
	t.eq(around.showing, "opening", "back at the start")
	await finish()


# Practice, and the days.

func test_practice_then_day_one(t):
	await start()
	await lobby()
	await press("Practice first")
	await until(func(): return around.showing == "practice")
	await frames(2)
	t.ok(shown().contains(PracticeNote.ONCE), "says it doesn't count")
	t.ok(not buttons()["Start day 1"].is_main, "no rush")
	var goal := Goals.goal(main.place.view, "Sam")
	t.ok(not goal.is_empty() and goal.station != "", "the arrow has somewhere to go: %s" % goal)
	Session.world.tick(Tuning.PRACTICE_SECONDS + 1.0)
	await until(func(): return buttons()["Start day 1"].is_main)
	t.ok(buttons()["Start day 1"].is_main, "time's up")
	await press("Start day 1")
	await until(func(): return around.showing == "")
	t.eq([around.showing, Session.world.state.phase, Session.world.state.day], ["", "pause", 1], "day 1, with nothing in the way")
	await finish()

func test_back_to_the_lobby_from_practice(t):
	await start()
	await lobby(2)
	Session.share_out_jobs()
	var badges := Session.jobs.duplicate()
	await press("Practice first")
	await until(func(): return around.showing == "practice")
	await press("Back to the lobby")
	t.ok(await until(func(): return around.showing == "lobby"), "there")
	t.eq([Session.jobs, friends[0].me, friends[0].jobs], [badges, "Alex", badges], "with the same jobs, both of us")
	t.ok(main.place.view.players.is_empty(), "and the practice stop is gone")
	await press("Practice first")
	t.ok(await until(func(): return around.showing == "practice"), "and it can start again")
	await finish()

func test_no_way_back_to_the_lobby_for_anyone_else(t):
	await start()
	var host := await _someone_else_hosting()
	type_name("Sam")
	around.screen._address.text = "127.0.0.1"
	await press("Join")
	await until(func(): return around.showing == "lobby")
	host.share_out_jobs()
	await until(func(): return not Session.jobs.is_empty())
	host.start_practice(host.jobs)
	await until(func(): return around.showing == "practice")
	t.ok(not buttons().has("Back to the lobby"), "the host decides")
	host.back_to_lobby()
	t.ok(await until(func(): return around.showing == "lobby"), "taken back with them")
	await finish()

func test_the_pause_card_comes_once_a_night(t):
	await start()
	await lobby(2)
	Session.share_out_jobs()
	await press("Start day 1")
	skip_to_the_end_of(1, Session.world)
	t.ok(await until(func(): return around.showing == "pause"), "the card")
	t.ok(shown().contains("tonight"), "takings")
	t.ok(main.keys.are_free(), "walking still works beside it")
	around.news.clear()
	for player in ["Sam", "Alex"]:
		t.ok(not shown().contains(player), "no names")
	t.ok(main.edges().any(func(rect): return rect == around.screen.get_global_rect()), "signs keep off it")
	await press("Righto")
	t.eq(around.showing, "", "closed")
	await until(func(): return false, 0.4)
	t.eq(around.showing, "", "and it stays closed")
	await finish()

func test_dropping_out_says_so_and_shows_the_address(t):
	await start()
	await lobby(2)
	Session.share_out_jobs()
	await press("Start day 1")
	friends[0].leave()
	t.ok(await until(func(): return shown().contains("Alex dropped out.")), "news")
	t.ok(around._invite != null, "the address again, to let them back in")
	friends[0].join("127.0.0.1", {"name": "Alex"}, around.port)
	t.ok(await until(func(): return shown().contains("Alex's back.")), "news")
	t.ok(await until(func(): return around._invite == null), "and it goes")
	await finish()


# The end.

func test_the_vote_the_questions_and_the_report(t):
	await start()
	await lobby(3)
	await after_the_last_day()
	t.eq([around.showing, Session.now_asked], ["pause", "another_day"], "how it went comes first")
	await press("Next")
	t.eq(around.showing, "vote", "then the vote")
	t.ok(shown().contains(EndCards.PRIVATE), "it's private")
	await press("No")
	await until(func(): return around.showing == "waiting")
	around.news.clear()
	t.eq(shown().count("Alex") + shown().count("Jo"), 0, "nothing about who we're waiting for")
	friends[0].answer_another_day(true)
	friends[1].answer_another_day(false)
	t.ok(await until(func(): return around.showing == "result"), "the same for everyone")
	t.ok(shown().contains(EndCards.ENOUGH), "no more days")
	await press("Next")
	t.ok(await until(func(): return around.showing == "questions"), "then the questions")
	t.ok(shown().contains(Questions.I_CAN_READ), "who reads them")
	await press("Next")
	around.screen.find_children("*", "TextEdit", true, false)[0].text = "the big truck"
	around.screen.find_children("*", "TextEdit", true, false)[0].text_changed.emit()
	await press("Next")
	t.ok(buttons().Next.disabled, "pick someone first")
	t.eq(buttons().keys().filter(func(words): return words in CREW + ["Nobody"]), ["Alex", "Jo", "Nobody"], "everyone but me")
	await press("Jo")
	await press("Next")
	t.ok(shown().contains("What did Jo do?"), "about them")
	await press("Back")
	await press("Back")
	t.eq(around.screen.find_children("*", "TextEdit", true, false)[0].text, "the big truck", "going back keeps it")
	await press("Next")
	await press("Next")
	await press("Next")
	t.ok(not buttons().has("Next") and buttons().Send.disabled, "the last one")
	await press("A bit")
	await press("Send")
	t.ok(await until(func(): return around.showing == "thanks"), "thanks")
	t.ok(shown().contains(EndCards.KEEP_OPEN), "keep it open")
	t.ok(not buttons().has("Open the report"), "no report yet")
	var answers := {"remember": "emus", "depended_on": "", "what_they_did": "", "nothing_to_do": "no"}
	for friend in friends:
		await until(func(): return friend.now_asked == "questions")
		t.eq(around.showing, "thanks", "nothing changes while someone's writing")
		friend.answer_questions(answers)
		await frames(5)
	t.ok(await until(func(): return around.showing == "all_done"), "everyone's finished")
	t.eq(opened, [], "nothing opens by itself")
	t.ok(not shown().contains("emus"), "and none of it is on the screen")
	await press("Open the report")
	t.eq([opened.size(), opened[0][0]], [1, "file"], "the report")
	t.ok(opened[0][1].ends_with(".txt") and FileAccess.get_file_as_string(opened[0][1]).contains("emus"), "with what people wrote")
	await press("Show its folder")
	t.eq(opened[1][0], "folder", "and where it is")
	await finish()

func test_one_more_day_goes_back_to_the_pause(t):
	await start()
	await lobby()
	await after_the_last_day()
	await press("Next")
	await press("Yes")
	t.ok(await until(func(): return around.showing == "result"), "how it went")
	t.ok(shown().contains(EndCards.ANOTHER), "one more")
	await press("Righto")
	t.eq([around.showing, Session.world.state.day], ["", 4], "and on with it")
	await finish()

# As someone else's friend: nothing about a report, and what I'd written is still there after dropping out.
func test_dropping_out_in_the_middle_of_the_questions(t):
	await start()
	var host := await _someone_else_hosting()
	type_name("Sam")
	around.screen._address.text = "127.0.0.1"
	await press("Join")
	await until(func(): return around.showing == "lobby")
	host.share_out_jobs()
	host.start_evening(1, host.jobs)
	skip_to_the_end_of(Tuning.LAST_DAY, host.world)
	await until(func(): return around.showing == "pause" and Session.now_asked != "")
	await press("Next")
	await press("No")
	host.answer_another_day(false)
	await until(func(): return around.showing == "result")
	await press("Next")
	await until(func(): return around.showing == "questions")
	t.ok(shown().contains("Alex can read these afterwards, and they have your name on them."), "the host can")
	await press("Next")
	around.screen.find_children("*", "TextEdit", true, false)[0].text = "the storm"
	around.screen.find_children("*", "TextEdit", true, false)[0].text_changed.emit()
	host._link.cut(host._peer_of.Sam)
	await until(func(): return around.notice.visible)
	await press("Try again")
	await until(func(): return around.showing == "pause" and Session.now_asked == "questions")
	await press("Next")
	t.eq([around.showing, around.screen.answers.remember], ["questions", "the storm"], "straight back, with what I'd written")
	for words in ["Next", "Next", "Nobody", "Next", "No", "Send"]:
		await press(words)
	t.ok(await until(func(): return around.showing == "thanks"), "thanks")
	t.ok(shown().contains(EndCards.YOU_CAN_GO) and buttons().has("Leave"), "and I can go")
	await press("Leave")
	t.eq([around.showing, Session.me], ["title", ""], "home")
	await finish()

# After my answer's in, dropping out and coming back still says so.
func test_back_after_answering_still_says_thanks(t):
	await start()
	var host := await _someone_else_hosting()
	type_name("Sam")
	around.screen._address.text = "127.0.0.1"
	await press("Join")
	await until(func(): return around.showing == "lobby")
	host.share_out_jobs()
	host.start_evening(1, host.jobs)
	skip_to_the_end_of(Tuning.LAST_DAY, host.world)
	for step in [["vote", "waiting"], ["questions", "thanks"]]:
		await until(func(): return Session.now_asked != "")
		if step[0] == "vote":
			Session.answer_another_day(false)
		else:
			Session.answer_questions({"remember": "", "depended_on": "", "what_they_did": "", "nothing_to_do": "no"})
		await until(func(): return Session.now_asked == "")
		host._link.cut(host._peer_of.Sam)
		await until(func(): return around.notice.visible)
		await press("Try again" if buttons().has("Try again") else "OK")
		if around.showing == "title":
			await press("Co-op")
			around.screen._address.text = "127.0.0.1"
			await press("Join")
		await until(func(): return around.showing == "pause")
		await press("Next")
		t.ok(await until(func(): return around.showing == step[1]), "%s, not %s" % [step[1], around.showing])
		if step[0] == "vote":
			host.answer_another_day(false)
			await until(func(): return around.showing == "result")
			await press("Next")
	await finish()

# Nobody's named, and the host can't throw away a late answer by accident.
func test_finished_without_someone_who_dropped_out(t):
	await start()
	await lobby(2)
	await after_the_last_day()
	Session.answer_another_day(false)
	friends[0].answer_another_day(false)
	await until(func(): return Session.now_asked == "questions")
	Session.answer_questions({"remember": "", "depended_on": "", "what_they_did": "", "nothing_to_do": "no"})
	friends[0].leave()
	await press("Next")
	await press("Next")
	t.ok(await until(func(): return around.showing == "here_done"), "a card of its own, not %s" % around.showing)
	around.news.clear()
	t.ok(shown().contains("Everyone who's still here has finished. Someone dropped out and can still come back to answer."), "says so")
	t.ok(not shown().contains("Alex"), "and not who")
	await press("Stop hosting")
	t.ok(around.notice.visible and Session.me != "", "asks once")
	await press("Keep the game open")
	friends[0].join("127.0.0.1", {"name": "Alex"}, around.port)
	t.ok(await until(func(): return around.showing == "thanks"), "they're back, so it isn't finished")
	await until(func(): return friends[0].now_asked == "questions")
	friends[0].answer_questions({"remember": "", "depended_on": "", "what_they_did": "", "nothing_to_do": "no"})
	t.ok(await until(func(): return around.showing == "all_done"), "now it is")
	await press("Stop hosting")
	t.eq(around.showing, "title", "nothing to ask about")
	await finish()

func test_finishing_here(t):
	await start()
	await lobby()
	await press("Start day 1")
	await until(func(): return around.showing == "")
	await key(KEY_ESCAPE)
	t.ok(not buttons().has("Finish here"), "nothing to finish yet")
	await key(KEY_ESCAPE)
	skip_to_the_end_of(1, Session.world)
	await until(func(): return around.showing == "pause")
	await key(KEY_ESCAPE)
	await press("Finish here")
	t.ok(around.notice.words().begins_with("Finish here?"), "asks once")
	await press("Finish here")
	t.ok(await until(func(): return Session.now_asked == "questions"), "no vote")
	t.ok(not shown().contains("Tomorrow:"), "and no tomorrow on the card")
	await press("Next")
	t.eq(around.showing, "questions", "straight to the questions")
	await key(KEY_ESCAPE)
	t.ok(not buttons().has("Finish here"), "done already")
	await finish()

func test_finishing_here_after_the_day_has_started(t):
	await start()
	await lobby()
	await press("Start day 1")
	await until(func(): return around.showing == "")
	skip_to_the_end_of(1, Session.world)
	await until(func(): return around.showing == "pause")
	await key(KEY_ESCAPE)
	await press("Finish here")
	Session.ask("ready", {"phase": "pause"})
	await until(func(): return main.place.view.phase == "prep")
	await press("Finish here")
	t.eq(around.notice.words(), "Day 2 has already started. You can finish here after it.", "says why nothing happened")
	await finish()



# Always.

func test_the_esc_menu(t):
	await start()
	await key(KEY_ESCAPE)
	t.ok(not buttons().has("Keep playing"), "not in the opening")
	t.eq(around.showing, "title", "that goes back to the title")
	await key(KEY_ESCAPE)
	t.eq([around.showing, around._menu], ["title", null], "and no further")
	await press("Co-op")
	await lobby()
	await key(KEY_ESCAPE)
	t.ok(buttons()["Keep playing"].is_main, "open")
	t.ok(not main.keys.are_free(), "and I stand still")
	await press("How to play")
	t.ok(around.find_children("*", "Control", true, false).any(func(one): return one is KeysPicture), "the keys")
	await press("Back")
	await press("Connections")
	t.ok(shown().contains("Sam (you)") and buttons().has("Copy results"), "everyone's connection")
	await key(KEY_ESCAPE)
	t.ok(not buttons().has("Back") and main.keys.are_free(), "Esc closes it")
	await key(KEY_ESCAPE)
	await press("Stop hosting")
	t.ok(around.notice.words().begins_with("Stop hosting?"), "asks once")
	await press("Keep playing")
	t.eq([Session.me, around.showing], ["Sam", "lobby"], "still here")
	await key(KEY_ESCAPE)
	await press("Stop hosting")
	await press("Stop hosting")
	t.eq([Session.me, around.showing], ["", "title"], "gone")
	await finish()

func test_carrying_on_from_a_saved_day(t):
	await start()
	await lobby()
	await press("Start day 1")
	skip_to_the_end_of(1, Session.world)
	await until(func(): return around.showing == "pause")
	var broken := FileAccess.open(_folder + "evening_1_day_3.save", FileAccess.WRITE)
	broken.store_string("nonsense")
	broken.close()
	around.open()
	await frames(2)
	await press("Load")
	var days: Array = buttons().keys().filter(func(words): return words.begins_with("Evening 1"))
	t.eq(days, ["Evening 1, day 2  (just now)", "Evening 1, day 1  (just now)"], "each day, the latest first")
	t.ok(shown().contains("Evening 1, day 3: the file's damaged"), "and why one's missing")
	await press(days[0])
	t.ok(await until(func(): return around.showing == "pause"), "right back in the pause")
	t.eq([Session.is_host(), Session.world.state.day], [true, 2], "day 2, hosting")
	await finish()

# The places the others stand in keep coming on a bad line, but the news doesn't.
func test_a_struggling_connection_says_so(t):
	await start()
	var host := await _someone_else_hosting()
	type_name("Sam")
	around.screen._address.text = "127.0.0.1"
	await press("Join")
	await until(func(): return around.showing == "lobby")
	host.share_out_jobs()
	host.start_evening(1, host.jobs)
	await until(func(): return around.showing == "")
	await until(func(): return false, 0.5)
	t.ok(not shown().contains(Around.STRUGGLING), "fine")
	host.set_process(false)
	t.ok(await until(func(): return shown().contains(Around.STRUGGLING), 4.0), "after two seconds without news")
	host.set_process(true)
	t.ok(await until(func(): return not shown().contains(Around.STRUGGLING), 2.0), "and it goes as soon as there's some")
	await finish()

func test_the_host_sees_when_the_evening_is_not_being_saved(t):
	await start()
	await lobby()
	await press("Start day 1")
	await until(func(): return around.showing == "")
	Session.keeping_changed.emit(false)
	await frames(2)
	t.ok(shown().contains(Around.NOT_KEPT), "on the screen")
	await until(func(): return false, 0.3)
	Session.keeping_changed.emit(true)
	t.ok(await until(func(): return shown().contains(Around.KEPT_AGAIN) and not shown().contains(Around.NOT_KEPT)), "and when it's fine again")
	await finish()


# The keys.

func started(phase := "pause") -> void:
	await start()
	await lobby()
	await press("Start day 1")
	if phase != "pause":
		Session.ask("ready", {"phase": "pause"})
	await until(func(): return main.place.view.get("phase", "") == phase)
	main.ready_note._settling = 0.0

func test_enter_in_the_menu_only_closes_it(t):
	await started("prep")
	for page in ["", "How to play"]:
		await key(KEY_ESCAPE)
		if page != "":
			await press(page)
		await key(KEY_ENTER)
		t.ok(not buttons().has("Keep playing") and main.keys.are_free(), "closed from '%s'" % page)
		await frames(5)
		t.eq([Session.world.state.phase, Session.world.state.players.Sam.ready], ["prep", false], "and nobody's said they're ready")
	await key(KEY_ENTER)
	await until(func(): return Session.world.state.phase == "dusk")
	t.eq(Session.world.state.phase, "dusk", "with the menu gone it does say so")
	await finish()

func test_a_notice_swallows_keys_and_stops_me_walking(t):
	await started()
	around.notice.say("Stop hosting?", {"Keep playing": func(): pass})
	await frames(2)
	t.ok(not main.keys.are_free(), "walking asks who has the keys")
	var answered := []
	around.notice.say("Stop hosting?", {"Keep playing": func(): answered.append("kept")})
	await key(KEY_E)
	await key(KEY_ESCAPE)
	t.ok(around._menu == null and main.hands.panel == null and around.notice.visible, "E and Esc do nothing behind it")
	await key(KEY_ENTER)
	t.eq([answered, around.notice.visible, Session.world.state.phase], [["kept"], false, "pause"], "Enter presses its button and nothing else")
	t.ok(main.keys.are_free(), "and I can walk again")
	await finish()

func test_holding_enter_down_says_ready_once(t):
	await started()
	var event := InputEventKey.new()
	event.keycode = KEY_ENTER
	event.physical_keycode = KEY_ENTER
	event.pressed = true
	event.echo = true
	tree.root.push_input(event, true)
	await frames(4)
	t.eq(Session.world.state.phase, "pause", "a held key from before isn't a press")
	await finish()

func test_the_menu_takes_the_keys_from_what_i_am_writing(t):
	await start()
	be_asked()
	var box: TextEdit = around.screen.find_children("*", "TextEdit", true, false)[0]
	box.grab_focus()
	await key(KEY_ESCAPE)
	t.ok(buttons().has("Keep playing"), "the menu's up")
	t.ok(not box.has_focus(), "so typing doesn't go on behind it")
	await finish()

# The last pause, straight to the first question with something to write.
func be_asked() -> void:
	Session.me = "Sam"
	Session.looks = {"Sam": Looks.clean({"name": "Sam"}), "Jo": Looks.clean({"name": "Jo"})}
	Session.joined.emit("Sam", Vector2(12.5, 7.0), 0.0)
	around._read_day = 4
	Session.now_asked = PrivateAnswers.QUESTIONS
	Session.state_changed.emit(World.start(1, {"Sam": "cook", "Jo": "grower"}).view_for_players().merged({"last_night": NO_NIGHT, "day": 4, "over": true}, true))
	around.screen._go(1)

func test_old_answers_never_turn_up_on_another_evening(t):
	await start()
	be_asked()
	around.screen.answers.remember = "the emu"
	Session.joined.emit("Sam", Vector2(12.5, 7.0), 0.0)
	Session.state_changed.emit(World.start(1, {"Sam": "cook", "Jo": "grower"}).view_for_players())
	be_asked()
	t.eq(around.screen.answers.remember, "", "a new evening")
	around.screen.answers.remember = "the emu"
	Session.joined.emit("Sam", Vector2(12.5, 7.0), 0.0)
	be_asked()
	t.eq(around.screen.answers.remember, "the emu", "but dropping out of this one loses nothing")
	await finish()

func test_a_strip_closes_when_a_screen_takes_the_keys(t):
	await started()
	main.hands.open(func(_view, _me): return {"title": "The shelves", "lines": ["Nothing here."], "rows": []})
	Session.now_asked = PrivateAnswers.ANOTHER_DAY
	around._read_day = 4
	Session.state_changed.emit(main.place.view.merged({"last_night": NO_NIGHT, "day": 4, "over": true}, true))
	t.eq([around.showing, main.hands.panel], ["vote", null], "nothing left open behind the vote")
	await finish()

func test_dusk_music_stops_with_the_dusk(t):
	await started("prep")
	t.eq(around._music.track, "day", "the prep")
	around.open()
	t.eq(around._music.track, Music.MENU, "back at the title")
	await press("Co-op")
	await lobby()
	await press("Practice first")
	await until(func(): return around._music.track == "day")
	await press("Back to the lobby")
	await until(func(): return around.showing == "lobby")
	t.eq(around._music.track, Music.MENU, "and back in the lobby")
	await finish()

func test_the_music_slider_opens_clear_of_the_card(t):
	await started()
	skip_to_the_end_of(1, Session.world)
	await until(func(): return around.showing == "pause")
	main._music_button._open.pressed.emit()
	await frames(3)
	var slider: Rect2 = main._music_button._row.get_global_rect()
	t.ok(slider.has_area() and not slider.intersects(around.screen.get_global_rect()), "%s and %s" % [slider, around.screen.get_global_rect()])
	await finish()

# The runner fails on any error in the log.
func test_nothing_breaks_when_a_screen_goes_early(t):
	await start()
	await lobby()
	await press("grower+cook+fire+builder+yard_boss")
	var card: JobCard = buttons().values().filter(func(button): return button is JobCard)[0]
	card.show_who(["Sam", "Someone who's gone"], true)
	await frames(2)
	var copy := Invite.copy_button("Copy", func(): return "an address")
	around.add_child(copy)
	copy.pressed.emit()
	copy.free()
	t.ok(not await until(func(): return false, Invite.THANKS_SECONDS + 0.3), "nothing in the log")
	await finish()

func test_the_lobby_says_what_the_game_notes(t):
	await start()
	await lobby()
	t.ok(shown().contains("This is an early test. The game notes what each of us does and when"), shown())
	await finish()

func test_the_vote_does_not_lean_either_way(t):
	await start()
	await lobby()
	await after_the_last_day()
	await press("Next")
	t.ok(shown().contains("Play another day?"), shown())
	t.ok(buttons().has("Yes") and buttons().has("No"), "%s" % [buttons().keys()])
	await finish()
