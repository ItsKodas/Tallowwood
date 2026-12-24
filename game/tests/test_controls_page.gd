extends "res://tests/build_main.gd"

# The Controls page: clicking a cap and pressing a key, what capture swallows, swaps, clashes, emptying a spare, resets,
# and fitting the smallest window.

const MINE := "user://test_controls_page_keys.cfg"
const RUN := "user://test_keys.cfg"
const SMALLEST := Vector2i(1090, 617)

var _size_was := Vector2i.ZERO


func _fresh() -> void:
	DirAccess.remove_absolute(MINE)
	Keys.kept_in = MINE
	Keys.start()


func _done() -> void:
	SettingsPanel.last_tab = "Sound"
	main.get_window().size = _size_was
	close_main()
	DirAccess.remove_absolute(MINE)
	Keys.kept_in = RUN
	DirAccess.remove_absolute(RUN)
	Keys.start()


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


# Esc, Settings, Controls, as a player gets there.
func _open() -> ControlsPage:
	_fresh()
	await open_main()
	# A window as big as a player's, so the caps are where a click would find them.
	_size_was = main.get_window().size
	main.get_window().size = Vector2i(1280, 720)
	main.around.press_esc()
	main.around._menu.settings_pressed.emit()
	await frames(2)
	main.around._settings.show_tab("Controls")
	await frames(3)
	return main.around._settings.controls()


func _panel() -> SettingsPanel:
	return main.around._settings


func _key(code: Key, pressed := true) -> InputEventKey:
	var out := InputEventKey.new()
	out.keycode = code
	out.physical_keycode = code
	out.pressed = pressed
	return out


func _mouse(button: MouseButton, at: Vector2, pressed := true) -> InputEventMouseButton:
	var out := InputEventMouseButton.new()
	out.button_index = button
	out.pressed = pressed
	out.position = at
	out.global_position = at
	return out


# Through the viewport, as the keyboard and mouse send them.
func _send(event: InputEvent) -> void:
	main.get_viewport().push_input(event)


func _press(code: Key) -> void:
	_send(_key(code))
	_send(_key(code, false))


func _middle_of(control: Control) -> Vector2:
	return control.get_global_rect().get_center()


func test_rows_and_groups(t):
	var page := await _open()
	t.ok(page != null, "Controls has the page")
	var words := _words(_panel())
	for wanted in Keys.GROUPS + ["Fixed", "Walk up", "Craft", "Hotbar", "Off hand", "Reset all"]:
		t.ok(words.has(wanted), "it says %s" % wanted)
	t.ok(not words.has("Hotbar 1"), "the hotbar is one row")
	for n in range(1, 10):
		t.eq(page.cap_for("hotbar_%d" % n, 0).parts, [{"key": str(n)}], "hotbar cap %d" % n)
	t.eq(page.cap_for("hotbar_1", 1), null, "no spares on the hotbar")
	t.eq(page.cap_for("off_hand", 0).parts, [{"key": "H"}], "Off hand has its own cap")
	t.eq(page.cap_for("phone", 1).parts, [{"key": "P"}], "Phone's spare is P")
	t.eq(page.cap_for("backpack", 1).parts, [{"words": "+"}], "Backpack has no spare")
	t.eq(page.cap_for("craft", 1).parts, [{"words": "+"}], "an empty spare says +")
	t.ok(page.cap_for("craft", 1).is_empty, "and looks empty")
	for line in ControlsPage.FIXED:
		t.ok(words.has(line[0]) and words.has(line[1]), "Fixed has %s" % line[0])
	_done()


func test_click_cap_then_key_rebinds(t):
	var page := await _open()
	page.cap_for("craft", 0).pressed.emit()
	t.ok(page.is_waiting(), "waiting for a key")
	t.eq(page.cap_for("craft", 0).parts, [{"words": "Press a key"}], "the cap says so")
	_press(KEY_K)
	await frames(1)
	t.eq(Keys.cap("craft"), "K", "Craft is K")
	t.eq(page.cap_for("craft", 0).parts, [{"key": "K"}], "the cap shows K")
	t.eq(Keys.part("craft"), {"key": "K"}, "and the hints name K")
	t.ok(not page.is_waiting(), "not waiting any more")
	t.ok(main.around._settings != null, "Settings is still open")
	_done()


func test_capture_swallows_esc_enter_tab_and_mouse(t):
	var page := await _open()
	var panel := _panel()
	var cap := page.cap_for("craft", 0)
	cap.pressed.emit()
	_press(KEY_ESCAPE)
	await frames(1)
	t.ok(main.around._settings == panel and main.around.has_menu(), "Esc only stops waiting: Settings and the menu stay")
	t.ok(not page.is_waiting(), "not waiting")
	cap.pressed.emit()
	_press(KEY_ENTER)
	await frames(1)
	t.eq(panel._help.text, Keys.FIXED_SAY, "Enter is refused")
	t.ok(main.around._menu != null and main.around._settings == panel, "and closes nothing")
	t.ok(page.is_waiting(), "still waiting")
	var focus := main.get_viewport().gui_get_focus_owner()
	_send(_key(KEY_TAB))
	var tab_kept := main.get_viewport().is_input_handled()
	_send(_key(KEY_TAB, false))
	await frames(1)
	t.eq(Keys.bindings("craft")[0], {"key": KEY_TAB}, "Tab can be had")
	t.ok(tab_kept, "and went no further, so it moved no focus")
	t.eq(main.get_viewport().gui_get_focus_owner(), focus, "nor did anything else")
	t.eq(Keys.bindings("phone")[0], {"key": KEY_C}, "Phone took C")
	cap.pressed.emit()
	var back: ChunkyButton = panel.find_children("*", "ChunkyButton", true, false).filter(func(button): return button.parts == [{"words": "Back"}])[0]
	var backed := []
	back.pressed.connect(func(): backed.append(true))
	_send(_mouse(MOUSE_BUTTON_XBUTTON1, _middle_of(back)))
	var mouse_kept := main.get_viewport().is_input_handled()
	_send(_mouse(MOUSE_BUTTON_XBUTTON1, _middle_of(back), false))
	await frames(1)
	t.eq(Keys.bindings("craft")[0], {"mouse": MOUSE_BUTTON_XBUTTON1}, "Mouse 4 is Craft")
	t.eq(page.cap_for("craft", 0).parts, [{"key": "Mouse 4"}], "and says so")
	t.ok(mouse_kept, "Mouse 4 went no further than capture")
	t.eq(backed, [], "so the button under the pointer wasn't pressed")
	t.ok(main.around._settings == panel, "Settings is still open")
	_done()


func test_left_click_cancels_without_pressing(t):
	var page := await _open()
	var panel := _panel()
	page.cap_for("craft", 0).pressed.emit()
	var tab: ChunkyButton = panel._tab_buttons["Sound"]
	_send(_mouse(MOUSE_BUTTON_LEFT, _middle_of(tab)))
	_send(_mouse(MOUSE_BUTTON_LEFT, _middle_of(tab), false))
	await frames(1)
	t.ok(not page.is_waiting(), "a click stops waiting")
	t.eq(panel.tab(), "Controls", "and presses nothing")
	t.eq(Keys.cap("craft"), "C", "Craft keeps C")
	_done()


func test_refused_key_says_why(t):
	var page := await _open()
	page.cap_for("craft", 0).pressed.emit()
	_press(KEY_CTRL)
	await frames(1)
	t.eq(_panel()._help.text, "That key's fixed", "Ctrl is refused")
	t.ok(page.is_waiting(), "still waiting")
	_send(_mouse(MOUSE_BUTTON_WHEEL_UP, Vector2.ZERO))
	t.eq(_panel()._help.text, "That key's fixed", "and the wheel")
	t.ok(page.is_waiting(), "still waiting")
	_done()


func test_swap_lights_the_other_row(t):
	var page := await _open()
	page.cap_for("craft", 0).pressed.emit()
	_press(KEY_I)
	await frames(1)
	t.eq(page.cap_for("backpack", 0).parts, [{"key": "C"}], "Backpack took C")
	t.ok(page.is_lit("backpack"), "and its row lights")
	t.ok(not page.is_lit("craft"), "not the one I changed")
	t.eq(_panel()._help.text, "Backpack is now C", "and the strip says what moved")
	page._process(ControlsPage.LIT_SECONDS + 0.1)
	t.ok(not page.is_lit("backpack"), "for a few seconds")
	_done()


func test_clash_is_marked_and_said(t):
	var page := await _open()
	# Turn view left can't have Space in its place: in build mode that's Back to me.
	page.cap_for("use_ahead", 0).pressed.emit()
	_press(KEY_Q)
	await frames(1)
	t.ok(page.cap_for("use_ahead", 0).clashes and page.cap_for("turn_left", 0).clashes, "both caps are marked")
	t.ok(not page.cap_for("phone", 0).clashes, "nothing else is")
	t.eq(_panel()._help.text, "Q is also Turn view left", "and it's said")
	_done()


func test_right_click_empties_spare(t):
	var page := await _open()
	var spare := page.cap_for("phone", 1)
	_panel()._scroll.ensure_control_visible(spare)
	await frames(2)
	_send(_mouse(MOUSE_BUTTON_RIGHT, _middle_of(spare)))
	_send(_mouse(MOUSE_BUTTON_RIGHT, _middle_of(spare), false))
	await frames(1)
	t.eq(Keys.bindings("phone").size(), 1, "Phone has only Tab")
	t.eq(page.cap_for("phone", 1).parts, [{"words": "+"}], "the spare says +")
	t.ok(not page.is_waiting(), "and nothing waits")
	_done()


# A spare scrolled out of sight is still under the tabs or Back. A right click there while waiting leaves it alone.
func test_right_click_leaves_hidden_spare(t):
	var page := await _open()
	var panel := _panel()
	panel._scroll.at_most = 120.0
	await frames(2)
	panel._scroll.scroll_vertical = 100000
	await frames(2)
	var spare := page.cap_for("phone", 1)
	var at := _middle_of(spare)
	var hidden := not panel._scroll.get_global_rect().has_point(at)
	page.cap_for("craft", 0).pressed.emit()
	_send(_mouse(MOUSE_BUTTON_RIGHT, at))
	_send(_mouse(MOUSE_BUTTON_RIGHT, at, false))
	await frames(1)
	t.ok(hidden, "Phone's spare is out of sight: %s" % at)
	t.eq(Keys.bindings("phone").size(), 2, "and keeps P")
	t.eq(Keys.cap("craft"), "C", "Craft keeps C")
	page.cancel()
	_done()


func test_hover_says_tip_and_default(t):
	var page := await _open()
	page.cap_for("craft", 0).mouse_entered.emit()
	t.eq(_panel()._help.text, Keys.tip("craft"), "the tip")
	Keys.give("craft", 0, {"key": KEY_K})
	await frames(1)
	page.cap_for("craft", 0).mouse_entered.emit()
	t.eq(_panel()._help.text, Keys.tip("craft") + "  Default: C", "and the key it was")
	_done()


func test_group_reset(t):
	var page := await _open()
	Keys.give("craft", 0, {"key": KEY_K})
	Keys.give("turn_left", 0, {"key": KEY_J})
	await frames(1)
	page.reset_button("Panels").pressed.emit()
	await frames(1)
	t.eq(Keys.cap("craft"), "C", "Panels went back")
	t.eq(Keys.cap("turn_left"), "J", "Camera didn't")
	t.eq(page.cap_for("craft", 0).parts, [{"key": "C"}], "the cap too")
	_done()


func test_reset_all_needs_two_clicks(t):
	var page := await _open()
	Keys.give("craft", 0, {"key": KEY_K})
	Keys.set_build_swap(false)
	await frames(1)
	page.reset_all.pressed.emit()
	t.eq(Keys.cap("craft"), "K", "one click does nothing yet")
	t.eq(page.reset_all.parts, [{"words": "Sure?"}], "but asks")
	page.reset_all.pressed.emit()
	t.eq(Keys.cap("craft"), "C", "the second puts every key back")
	t.ok(Keys.build_swap, "and Swap with walking back on")
	t.eq(page.reset_all.parts, [{"words": "Reset all"}], "and it says Reset all again")
	page.reset_all.pressed.emit()
	t.eq(_panel()._help.text, ControlsPage.SURE_SAY, "the strip asks too")
	page._process(ControlsPage.SURE_SECONDS + 0.1)
	t.eq(page.reset_all.parts, [{"words": "Reset all"}], "Sure? goes after a few seconds")
	t.eq(_panel()._help.text, "", "and so does what the strip said")
	_done()


func test_esc_cancels_capture_then_closes_settings(t):
	var page := await _open()
	page.cap_for("craft", 0).pressed.emit()
	_press(KEY_ESCAPE)
	await frames(1)
	t.ok(not page.is_waiting() and main.around._settings != null, "the first stops waiting")
	_press(KEY_ESCAPE)
	await frames(2)
	t.ok(main.around._settings == null and main.around._menu != null, "the next closes Settings")
	_done()


func test_back_cancels_waiting(t):
	var page := await _open()
	page.cap_for("craft", 0).pressed.emit()
	main.around.press_esc()
	t.ok(not page.is_waiting(), "Esc from the game stops waiting")
	t.ok(main.around._settings != null, "and leaves Settings open")
	_done()


func test_fits_at_largest_ui_size(t):
	var page := await _open()
	var window := main.get_window()
	var steps_was := main.ui.steps
	window.size = SMALLEST
	for steps in [20, -20]:
		main.ui.steps = steps
		main.ui._fit()
		await frames(4)
		var panel := _panel()
		page = panel.controls()
		var room := Rect2(Vector2.ZERO, main.get_viewport_rect().size)
		t.ok(room.encloses(panel.get_global_rect()), "at %d steps it fits: %s in %s" % [steps, panel.get_global_rect(), room])
		if steps < 0:
			t.eq(page.columns(), 2, "two columns where they fit")
		# The longest thing the strip says.
		panel.help(Keys.tip("use_facing") + "  Default: Backspace")
		await frames(2)
		t.ok(room.encloses(panel.get_global_rect()), "with the longest tip too: %s in %s" % [panel.get_global_rect(), room])
		panel.help("")
		panel._scroll.scroll_vertical = 100000
		await frames(2)
		var seen := panel._scroll.get_global_rect()
		t.ok(seen.encloses(page.fixed_title.get_global_rect()), "at %d steps it scrolls to Fixed: %s in %s" % [steps, page.fixed_title.get_global_rect(), seen])
		var last: Control = page.fixed_title.get_parent().get_child(-1)
		t.ok(seen.encloses(last.get_global_rect()), "and its last line")
	main.ui.steps = steps_was
	main.ui._fit()
	_done()
