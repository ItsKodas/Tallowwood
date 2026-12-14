extends "res://tests/hands_kit.gd"

# Pressing E and clicking, from the key to the host and back.


func test_one_press_picks_and_puts_down(t):
	await play()
	await go_to("hill")
	await press_e()
	t.ok(holding() != null, "picked")
	t.eq(title(), "", "nothing to choose")
	await press_e()
	t.eq(main.hands.refusals.showing(), ["Your hands are full."], "the host's reason")
	await go_to("shelves")
	await press_e()
	t.eq(holding(), null, "on the shelves")
	await finish()

# The second press comes before the host has answered the first.
func test_a_double_press_counts_once_except_for_logs(t):
	await play()
	await go_to("hill")
	for i in 2:
		key(KEY_E, true)
		key(KEY_E, false)
	await settle()
	t.ok(holding() != null, "picked one")
	t.eq(main.hands.refusals.showing(), [], "and wasn't told off for the second")
	var logs: int = state().wood.dry_gum
	var deed := {"ask": "feed", "args": {"pot": "meat", "log": "dry_gum"}}
	main.hands.do(deed)
	main.hands.do(deed)
	await settle()
	t.eq(state().wood.dry_gum, logs - 2, "two quick clicks put two logs on")
	await finish()

func test_another_text_box_stops_walking_and_e_too(t):
	await play()
	await go_to("hill")
	var box := LineEdit.new()
	main.keys.take(box)
	var spot := main.crew.spot
	key(KEY_S, true)
	await frames(5)
	key(KEY_S, false)
	await press_e()
	t.eq([main.crew.spot, holding()], [spot, null], "nothing happens")
	box.free()
	await press_e()
	t.ok(holding() != null, "it comes back by itself if the box is gone")
	await finish()

func test_chopping_takes_time_and_everyone_can_see(t):
	await play()
	await go_to("hill")
	await press_e()
	var id: int = holding().id
	await go_to("chopping_board")
	await press_e()
	t.ok(await choose("Chop them fine"), "choose")
	t.eq(title(), "", "the strip gets out of the way")
	await frames(2)
	t.eq(main.hands.work.word, "chop", "working")
	t.eq(Session._places.Sam.busy, "chop", "and the others are told")
	t.ok(main.crew.working().has("Sam"), "and I can see it")
	t.eq(main._guide.arrow_station(), "", "with no arrow in the way")
	main.hands.work.step(TimedWork.SECONDS.chop - 1.0, main.crew.spot)
	t.eq(state().crates[id].cut, "", "not yet")
	main.hands.work.step(1.0, main.crew.spot)
	await settle()
	t.eq(state().crates[id].cut, "fine", "chopped")
	t.eq(Session._places.Sam.busy, "", "finished")
	await finish()

func test_esc_and_walking_stop_the_chopping(t):
	await play()
	await go_to("hill")
	await press_e()
	for way in ["esc", "walk"]:
		await go_to("chopping_board")
		await press_e()
		t.ok(await choose("Chop them fine"), "start")
		main.hands.work.step(1.0, main.crew.spot)
		t.eq(main.hands.work.word, "chop", "working")
		await press_e()
		t.eq([main.hands.work.word, title()], ["chop", ""], "E doesn't get in the way")
		if way == "esc":
			await press(KEY_ESCAPE)
		else:
			key(KEY_S, true)
			for i in 60:
				if main.hands.work.word == "":
					break
				await tree.process_frame
			key(KEY_S, false)
		t.eq(main.hands.work.word, "", way + " stops it")
		t.ok(holding() != null, "still holding them")
	await finish()

func test_losing_the_crate_midway_says_why(t):
	await play()
	await go_to("hill")
	await press_e()
	await go_to("chopping_board")
	await press_e()
	await choose("Chop them fine")
	state().crates[holding().id].where = "ground"
	state().players.Sam.holding = null
	Session._has_news = true
	await settle()
	await frames(4)
	t.eq(main.hands.work.word, "", "stopped")
	t.eq(main.hands.refusals.showing(), ["You're not carrying a crate."], "and says why")
	await finish()

func test_dropping_out_ends_everything(t):
	for how in ["lost_host", "joined"]:
		await play()
		await go_to("hill")
		await press_e()
		await go_to("chopping_board")
		await press_e()
		await choose("Chop them fine")
		main.hands.refusals.say("Something.")
		main.hands.requests._waiting.append({"request": {}, "then": Callable()})
		if how == "lost_host":
			Session.lost_host.emit()
		else:
			Session.joined.emit("Sam", Vector2(12.0, 8.0), 0.0)
		t.eq([main.hands.work.word, main.hands.refusals.showing(), main.hands.requests._waiting.size()], ["", [], 0], how)
		await finish()
	await play()
	await go_to("wood")
	await press_e()
	Session.lost_host.emit()
	t.eq(title(), "", "the strip closes too")
	await finish()

func test_in_the_pause_nothing_moves_and_nobody_wastes_time(t):
	await play("pause")
	await go_to("hill")
	await press_e()
	t.eq(main.hands.refusals.showing(), ["Nothing moves until everyone's ready."], "picking")
	var id: int = state().crates.keys()[0]
	state().crates[id] = Food.make("tomato", "hill").merged({"id": id, "where": "held:Sam"}, true)
	state().players.Sam.holding = {"what": "crate", "id": id}
	Session._has_news = true
	main.hands.refusals.clear()
	await go_to("chopping_board")
	await frames(3)
	await press_e()
	t.ok(await choose("Chop them fine"), "try to chop")
	await settle()
	t.eq([main.hands.work.word, main.hands.refusals.showing()], ["", ["Nothing moves until everyone's ready."]], "told at once")
	await finish()

func test_stations_for_the_next_task_do_no_harm(t):
	await play()
	await go_to("radio")
	t.eq(main.station, "radio", "at the radio")
	await press_e()
	t.eq([title(), main.hands.refusals.showing(), state().forecast.heard_by], ["", [], ""], "nothing")
	await finish()
