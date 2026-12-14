extends "res://tests/hands_kit.gd"

# Pressing E and clicking, from the key to the host and back.


func test_one_press_picks_and_puts_down(t):
	await play()
	await go_to("hill")
	await press_e()
	t.ok(holding() != null, "picked")
	t.eq(title(), "", "no panel")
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

func test_a_panel_takes_the_keyboard_and_gives_it_back(t):
	await play()
	await go_to("wood")
	await press_e()
	t.eq(title(), "Wood pile", "open")
	t.eq(main._overlay.prompt, "", "the prompt hides")
	var spot := main.crew.spot
	key(KEY_D, true)
	await frames(10)
	t.eq(main.crew.spot, spot, "nobody walks")
	await press_e()
	t.eq(title(), "", "E closes it")
	await frames(10)
	t.ok(main.crew.spot != spot, "and walking works again, with the key still down")
	key(KEY_D, false)
	await go_to("wood")
	await press_e()
	await press(KEY_ESCAPE)
	t.eq(title(), "", "Esc closes it")
	await press_e()
	t.ok(await click_button("Close"), "there's a button")
	t.eq(title(), "", "so does the button")
	t.ok(main.keys.are_free(), "nothing holds the keyboard")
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

func test_naming_a_fire(t):
	await play()
	await go_to("wood")
	await press_e()
	var box: LineEdit = main.panels.find_children("*", "LineEdit", true, false)[0]
	await click(box.get_global_rect().get_center())
	for letter in "beef":
		await press(OS.find_keycode_from_string(letter.to_upper()), letter.unicode_at(0))
	t.eq([title(), box.text], ["Wood pile", "beef"], "E types an e")
	t.ok(await click_button("Lay it"), "lay it")
	t.eq(state().rack.map(func(bundle): return [bundle.heat, bundle.label]), [["coals", "beef"]], "on the rack, with its name")
	t.eq(box.text, "", "ready for the next name")
	await press_e()
	t.eq(title(), "", "and E closes the panel again")
	await finish()

func test_someone_else_takes_a_crate_off_your_list(t):
	await play()
	await go_to("drop")
	await press_e()
	t.eq(title(), "Deliveries", "open")
	var first: int = panel()._rows.get_child(0).key.get_slice(":", 1).to_int()
	var before: int = panel()._shown.size()
	state().crates[first].where = "shelf"
	Session._has_news = true
	await frames(4)
	t.eq(panel()._shown.size(), before - 1, "gone from the list")
	t.ok(not panel()._shown.has("crate:%d" % first), "the right one")
	state().crates.clear()
	state().today.planks_bought = true
	Session._has_news = true
	await frames(4)
	t.eq(title(), "", "nothing left, so it closes")
	t.ok(main.keys.are_free(), "and walking works")
	await finish()

func test_taking_from_the_shelves(t):
	await play()
	await go_to("shelves")
	await press_e()
	t.ok(await click_button("Taste"), "taste")
	t.eq(title(), "Shelves", "still open")
	t.ok(panel().find_children("*", "Label", true, false).any(func(label): return label.text == FoodWords.sentence(Food.words(Food.make("pickle")))), "the words are there")
	t.ok(await click_button("Pick up"), "pick up")
	t.ok(holding() != null, "in hand")
	t.eq(title(), "", "closed")
	await finish()

func test_chopping_takes_time_and_everyone_can_see(t):
	await play()
	await go_to("hill")
	await press_e()
	var id: int = holding().id
	await go_to("chopping_board")
	await press_e()
	t.ok(await click_button("Chop them fine"), "choose")
	t.eq(title(), "", "the panel gets out of the way")
	await frames(2)
	t.eq(main.hands.work.word, "chop", "working")
	t.eq(Session._places.Sam.busy, "chop", "and the others are told")
	t.ok(main.crew.working().has("Sam"), "and I can see it")
	t.ok(main._overlay.prompt.contains("Esc"), "how to stop: " + main._overlay.prompt)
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
		t.ok(await click_button("Chop them fine"), "start")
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
	await click_button("Chop them fine")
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
		await click_button("Chop them fine")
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
	t.eq(title(), "", "the panel closes too")
	t.ok(main.keys.are_free(), "and lets go of the keyboard")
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
	t.ok(await click_button("Chop them fine"), "try to chop")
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
