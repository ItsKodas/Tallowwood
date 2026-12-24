extends "res://tests/build_main.gd"

# The short Esc panel and the Settings panel: Sound, Game and Online, and Settings on the title screen too.

const FOLDER := "user://settings_panel_tests/"
const SMALLEST := Vector2i(1090, 617)


func _words(under: Node) -> Array:
	var out := []
	for child in under.get_children():
		if child is PixelLabel:
			out.append(child.text)
		if child is ChunkyButton:
			for part in child.parts:
				if part.has("words"):
					out.append(part.words)
		out += _words(child)
	return out


func _button(under: Node, words: String) -> ChunkyButton:
	var found := under.find_children("*", "ChunkyButton", true, false).filter(func(button): return button.parts.any(func(part): return part.get("words") == words))
	return found[0] if not found.is_empty() else null


func _open_settings() -> SettingsPanel:
	main.around.press_esc()
	main.around._menu.settings_pressed.emit()
	await frames(2)
	return main.around._settings


func _esc() -> InputEventKey:
	var event := InputEventKey.new()
	event.keycode = KEY_ESCAPE
	event.physical_keycode = KEY_ESCAPE
	event.pressed = true
	return event


func test_esc_panel_is_short(t):
	await open_main()
	# Only while the menu's made: land without a path is a test stop, which has other words.
	Session._save_path = TEST_FOLDER + "land_test.save"
	main.around.press_esc()
	Session._save_path = ""
	await frames(2)
	var words := _words(main.around._menu)
	var wanted := ["Keep playing", "Settings", "Players", "Invite friends", "Save and leave"]
	if Session.state.place_name != "":
		wanted.push_front(Session.state.place_name)
	if Session.is_paused():
		wanted.insert(1 if Session.state.place_name != "" else 0, "Paused")
	t.eq(words, wanted, "just these")
	close_main()


func test_settings_tabs_and_rows(t):
	await open_main()
	var panel := await _open_settings()
	t.ok(panel != null, "Settings opens")
	for tab in SettingsPanel.TABS:
		t.ok(_button(panel, tab) != null, "a %s tab" % tab)
	panel.show_tab("Sound")
	await frames(1)
	for row in ["Master", "Music", "Sounds", "Radio"]:
		t.ok(_words(panel).has(row), "Sound has %s" % row)
	panel.show_tab("Game")
	await frames(1)
	for row in ["UI size", "Night", "Full screen"]:
		t.ok(_words(panel).has(row), "Game has %s" % row)
	panel.show_tab("Online")
	await frames(1)
	var online := _words(panel)
	t.ok(online.has("Port") and online.has("Open it on my router"), "Online has Port and the router switch")
	t.ok(not online.has("Discord") and not online.has("Friends of friends"), "and no Discord or Steam rows without them: %s" % [online])
	SettingsPanel.last_tab = "Sound"
	close_main()


func test_settings_fits_smallest_window_at_both_ui_sizes(t):
	await open_main()
	var window := main.get_window()
	var size_was := window.size
	var steps_was := main.ui.steps
	window.size = SMALLEST
	var room := Rect2(Vector2.ZERO, Vector2.ZERO)
	for steps in [-20, 20]:
		main.ui.steps = steps
		main.ui._fit()
		await frames(2)
		room = Rect2(Vector2.ZERO, main.get_viewport_rect().size)
		var panel := await _open_settings()
		for tab in SettingsPanel.TABS:
			panel.show_tab(tab)
			await frames(3)
			t.ok(room.encloses(panel.get_global_rect()), "%s at %d steps fits: %s in %s" % [tab, steps, panel.get_global_rect(), room])
		main.around.close_menu()
		await frames(1)
	main.ui.steps = steps_was
	main.ui._fit()
	window.size = size_was
	SettingsPanel.last_tab = "Sound"
	close_main()


func test_esc_steps_back(t):
	await open_main()
	var panel := await _open_settings()
	var menu: EscMenu = main.around._menu
	t.ok(not menu.hears_enter, "Enter is Settings' while it's open")
	t.eq(menu.modulate.a, 0.5, "and the Esc panel is faded")
	main.around.press_esc()
	await frames(2)
	t.eq([main.around._settings, main.around._menu == menu, menu.hears_enter, menu.modulate.a], [null, true, true, 1.0], "Esc closes only Settings")
	main.around.press_esc()
	await frames(2)
	t.ok(main.around._menu == null and not main.around.has_menu(), "the next closes the menu")
	close_main()


func test_enter_doesnt_close_menu_while_settings_open(t):
	await open_main()
	await _open_settings()
	var menu: EscMenu = main.around._menu
	var shut := []
	menu.closed.connect(func(): shut.append(true))
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.physical_keycode = KEY_ENTER
	enter.pressed = true
	menu._unhandled_input(enter)
	t.eq(shut, [], "Enter does nothing to the menu")
	main.around.press_esc()
	menu._unhandled_input(enter)
	t.eq(shut, [true], "but does again once Settings is shut")
	close_main()


func test_router_switch_saves(t):
	await open_main()
	DirAccess.remove_absolute(main.settings_path)
	var panel := await _open_settings()
	panel.show_tab("Online")
	await frames(1)
	var switch := _button(panel, "On")
	t.ok(switch != null, "on to start")
	switch.pressed.emit()
	t.eq(ViewSettings.load_open_router(main.settings_path), false, "kept")
	t.ok(_button(panel, "Off") != null, "and it says Off")
	SettingsPanel.last_tab = "Sound"
	close_main()


func test_port_box_refuses_bad_and_keeps_good(t):
	var folder_was := Session.folder
	DirAccess.make_dir_recursive_absolute(FOLDER)
	DirAccess.remove_absolute(FOLDER + Remembered.FILE)
	await open_main()
	Session.folder = FOLDER
	Remembered.save_port(FOLDER, "24690")
	var panel := await _open_settings()
	panel.show_tab("Online")
	await frames(1)
	var box: LineEdit = panel.find_children("*", "LineEdit", true, false)[0]
	t.eq(box.text, "24690", "starts at the kept port")
	t.eq(box.max_length, 5)
	box.text = "99"
	box.text_submitted.emit("99")
	t.eq([box.text, Remembered.read(FOLDER).port], ["24690", "24690"], "a bad port goes back and is not kept")
	box.text = "24700"
	box.text_submitted.emit("24700")
	t.eq(Remembered.read(FOLDER).port, "24700", "a good one is kept")
	_button(panel, "Default").pressed.emit()
	t.eq([box.text, Remembered.read(FOLDER).port], [str(Session.PORT), str(Session.PORT)], "Default puts 24680 back")
	Session.folder = folder_was
	DirAccess.remove_absolute(FOLDER + Remembered.FILE)
	SettingsPanel.last_tab = "Sound"
	close_main()


func test_title_screen_opens_settings(t):
	await open_main()
	main.around.open()
	await frames(2)
	var title: TitleScreen = main.around.screen
	var sign: SignButton = title.find_children("*", "SignButton", true, false).filter(func(one: SignButton): return one.words == "Settings")[0]
	sign.pressed.emit()
	await frames(2)
	t.ok(main.around._settings != null and main.around._menu == null, "Settings opens with no Esc panel behind")
	t.ok(main.around.has_menu(), "and counts as a menu")
	main.around.press_esc()
	await frames(2)
	t.ok(main.around._settings == null and main.around.screen == title, "Esc closes it back to the title")
	SettingsPanel.last_tab = "Sound"
	close_main()


func test_full_screen_switch_follows_changes(t):
	await open_main()
	var full := FullScreen.new("user://test_view.cfg")
	main.add_child(full)
	var panel := SettingsPanel.new({"music": main.around._music, "sounds": main._sounds, "radio": main._radios.volume, "all": main.all_volume, "night": NightBrightness.new(), "ui": main.ui, "full_screen": full, "settings_path": "user://test_view.cfg"})
	main.around.add_child(panel)
	panel.show_tab("Game")
	await frames(1)
	# Other switches there say On and Off too.
	var switch: ChunkyButton = panel._full_switch
	t.ok(switch.is_visible_in_tree(), "it's there")
	t.eq(switch.parts, [{"words": "Off"}], "Off to start")
	full._full = true
	full.changed.emit()
	t.eq(switch.parts, [{"words": "On"}], "On once it changes")
	full._full = false
	full.changed.emit()
	t.eq(switch.parts, [{"words": "Off"}], "and back")
	panel.queue_free()
	full.free()
	close_main()


func test_esc_panel_waits_at_the_left_behind_settings(t):
	await open_main()
	main.get_window().size = SMALLEST
	await frames(2)
	var alone := (await _open_menu_only()).get_global_rect()
	t.ok(absf(alone.get_center().x - main.get_viewport_rect().size.x / 2.0) < 2.0, "centred when alone")
	main.around._menu.settings_pressed.emit()
	await frames(3)
	var menu: Rect2 = main.around._menu.get_global_rect()
	var settings: Rect2 = main.around._settings.get_global_rect()
	t.ok(menu.position.x < 30.0, "at the left edge: %s" % menu)
	t.ok(not settings.encloses(menu), "not wholly under Settings: %s under %s" % [menu, settings])
	close_main()


# The start of the day's card, or any other, never reads through Settings. The other panels look as they did.
func test_nothing_reads_through_settings(t):
	await open_main()
	var panel := await _open_settings()
	t.eq(Brush.inside_of(panel.fill, panel.solid).a, 1.0, "Settings is solid")
	t.eq(panel.fill, Brush.DARK, "in the same colour")
	var menu: EscMenu = main.around._menu
	t.near(Brush.inside_of(menu.fill, menu.solid).a, Brush.SEE_THROUGH, "the Esc panel still shows the world a little")
	close_main()


func _open_menu_only() -> EscMenu:
	main.around.press_esc()
	await frames(3)
	return main.around._menu


func test_all_slider_moves_master(t):
	await open_main()
	var panel := await _open_settings()
	panel.show_tab("Sound")
	await frames(1)
	var slider: ChunkySlider = panel.find_children("*", "ChunkySlider", true, false)[0]
	var was := main.all_volume.volume
	slider.set_value(0.5)
	t.near(AudioServer.get_bus_volume_db(0), linear_to_db(0.25), "the master bus follows")
	main.all_volume.set_volume(was)
	t.near(AudioServer.get_bus_volume_db(0), linear_to_db(was * was), "and goes back")
	close_main()
