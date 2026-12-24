extends "res://tests/build_main.gd"

# The game asks for actions, not keys: a key moved in Settings moves what it does, and a mouse button can do any of them.

# Keys anywhere in view/ are only the fixed ones. Ctrl, Shift, Alt and Meta are only ever asked whether they're held, Z
# is only in main's Ctrl+Z, and Tab, Up and Down are only the console's and the notice box's. Left and Right are only for
# winding the time to wake up at, and only while they aren't bound to anything else there. KEY_NONE isn't a key.
const FIXED := ["KEY_ESCAPE", "KEY_ENTER", "KEY_KP_ENTER", "KEY_F11", "KEY_QUOTELEFT"]
const MODIFIERS := ["KEY_CTRL", "KEY_SHIFT", "KEY_ALT", "KEY_META"]
const TYPING := ["KEY_TAB", "KEY_UP", "KEY_DOWN"]
const TYPED_IN := ["res://view/around/console.gd", "res://view/notice.gd"]
const WINDING := ["KEY_LEFT", "KEY_RIGHT"]
const WOUND_IN := ["res://view/panels/wake_picker.gd"]
const MAIN := "res://view/main.gd"


func bind(id: String, binding: Dictionary) -> void:
	InputMap.action_erase_events(id)
	InputMap.action_add_event(id, Keys.event_for(binding))


func let_go(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = false
	main._input(event)
	main._unhandled_input(event)


# Ctrl and the key in Z's place, printed something else, as on AZERTY.
func press_ctrl_on(physical: Key, printed: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = printed
	event.physical_keycode = physical
	event.ctrl_pressed = true
	event.pressed = true
	main._unhandled_input(event)


func press_ctrl(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.ctrl_pressed = true
	event.pressed = true
	main._unhandled_input(event)


# A real button, through the viewport's own input, so it meets main, the panels and the GUI in the order the game does.
func button(index: MouseButton, is_down: bool, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = is_down
	event.position = at
	event.global_position = at
	main.get_viewport().push_input(event)


func click(index: MouseButton, at: Vector2) -> void:
	button(index, true, at)
	button(index, false, at)


func middle_of_screen() -> Vector2:
	return main.get_viewport().get_visible_rect().size / 2.0


func wait_for_turning() -> void:
	for frame in 600:
		if not main._is_turning:
			return
		await frames(1)


# A real key, down and up, through the viewport's own input, so anything focused would have it first, as in the game.
func tap(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	main.get_viewport().push_input(event)
	event = event.duplicate()
	event.pressed = false
	main.get_viewport().push_input(event)


func test_tab_opens_and_closes_the_phone(t):
	await open_main()
	tap(KEY_TAB)
	await frames()
	t.ok(main.panel is PhonePanel, "Tab opens the phone")
	if main.panel is PhonePanel:
		t.eq(main.panel.close_button.parts, [{"words": "Close"}, {"key": "Tab"}], "its Close says Tab")
	tap(KEY_TAB)
	await frames()
	t.eq(main.panel, null, "and Tab again closes it")
	tap(KEY_P)
	await frames()
	t.ok(main.panel is PhonePanel, "P opens it too")
	tap(KEY_TAB)
	await frames()
	t.eq(main.panel, null, "and Tab closes that")
	main.toggle_phone(PhonePanel.STORAGE)
	await frames()
	t.ok(main.panel is PhonePanel and main.panel.app == PhonePanel.STORAGE, "on Storage, with the keys on its map")
	tap(KEY_TAB)
	await frames()
	t.eq(main.panel, null, "Tab closes it there too")
	close_main()


func test_i_opens_and_closes_the_backpack(t):
	await open_main()
	tap(KEY_I)
	await frames()
	t.ok(main.panel is CharacterPanel, "I shows me and my backpack")
	tap(KEY_I)
	await frames()
	t.eq(main.panel, null, "and T again closes it")
	tap(KEY_I)
	await frames()
	tap(KEY_TAB)
	await frames()
	t.ok(main.panel is PhonePanel, "Tab with the backpack open goes to the phone")
	tap(KEY_I)
	await frames()
	t.ok(main.panel is CharacterPanel, "and T goes back")
	close_main()


func test_tab_in_build_mode_swaps_the_kind(t):
	PieceKinds.forget()
	await open_main()
	tap(KEY_B)
	await frames()
	t.ok(main.build_mode.is_on, "B opens build mode")
	main.build_mode.pick("timber_wall", true)
	await frames()
	tap(KEY_TAB)
	await frames()
	t.eq(main.hands.what, "stone_wall", "Tab swaps the kind")
	t.eq(main.panel, null, "and opens no phone")
	main.hands.stop()
	PieceKinds.forget()
	tap(KEY_B)
	await frames()
	t.ok(not main.build_mode.is_on, "out of build mode")
	tap(KEY_TAB)
	await frames()
	t.ok(main.panel is PhonePanel, "on foot, Tab is the phone again")
	close_main()


func test_defaults_still_work(t):
	await open_main()
	press(KEY_C)
	t.ok(main.crafting() != null, "C crafts")
	main.close_panel()
	press(KEY_I)
	t.ok(main.panel is CharacterPanel, "I shows the backpack")
	main.close_panel()
	press(KEY_TAB)
	t.ok(main.panel is PhonePanel, "Tab the phone")
	main.close_panel()
	press(KEY_P)
	t.ok(main.panel is PhonePanel, "and so does P")
	main.close_panel()
	await frames()
	press(KEY_M)
	t.ok(main.map.visible, "M the map")
	press(KEY_M)
	t.ok(not main.map.visible, "and M again shuts it")
	press(KEY_B)
	t.ok(main.build_mode.is_on, "B build mode")
	press(KEY_B)
	t.ok(not main.build_mode.is_on, "and out again")
	press(KEY_3)
	t.eq(main.hands.slot, 2, "3 picks the third slot")
	var was: int = main._wanted_turn
	var by := 2 if main.screen.is_square() else 1
	press(KEY_Q)
	t.ok(main._is_turning, "Q turns the view")
	await wait_for_turning()
	t.eq(main._wanted_turn, posmod(was - by, Iso.TURNS), "to the left")
	press_ctrl(KEY_Z)
	t.eq([main.panel == null, main._to_bed == null], [true, true], "Ctrl+Z doesn't sleep")
	close_main()


# On AZERTY the key in Z's place prints W, so Ctrl on it isn't the Ctrl+Z guard's. It still never sleeps.
func test_ctrl_on_sleep_key_never_sleeps(t):
	await open_main()
	press_ctrl_on(KEY_Z, KEY_W)
	t.eq([main.panel == null, main._to_bed == null], [true, true], "Ctrl and the Z place doesn't ask to sleep")
	press(KEY_Z)
	t.ok(main.panel is SleepPanel, "the Z place alone asks")
	press_ctrl_on(KEY_Z, KEY_W)
	var asleep: bool = main.folks.is_asleep() or main._to_bed != null
	t.ok(main.panel is SleepPanel, "and Ctrl on it leaves the asking open")
	t.ok(not asleep, "without going to bed")
	main.close_panel()
	close_main()


func test_rebound_craft_on_k(t):
	await open_main()
	bind("craft", {"key": KEY_K})
	press(KEY_K)
	var k_crafts: bool = main.crafting() != null
	main.close_panel()
	press(KEY_C)
	var c_does := main.panel != null
	Keys.start()
	t.ok(k_crafts, "K crafts")
	t.ok(not c_does, "and C does nothing on foot")
	close_main()


func test_rebound_turn_release_stops_spinning(t):
	await open_main()
	bind("turn", {"key": KEY_K})
	press(KEY_B)
	await frames()
	main.build_mode.pick("counter", false)
	await frames()
	press(KEY_T)
	var r_spins: bool = main.hands.is_spinning
	press(KEY_K)
	var t_spins: bool = main.hands.is_spinning
	let_go(KEY_T)
	var r_lets_go := not main.hands.is_spinning
	let_go(KEY_K)
	var t_lets_go := not main.hands.is_spinning
	Keys.start()
	t.ok(not r_spins, "R does nothing now")
	t.ok(t_spins, "K held spins it")
	t.ok(not r_lets_go, "letting go of R doesn't stop it")
	t.ok(t_lets_go, "letting go of K does")
	press(KEY_B)
	close_main()


func test_ctrl_z_never_fires_what_is_on_z(t):
	await open_main()
	bind("craft", {"key": KEY_Z})
	press_ctrl(KEY_Z)
	var crafting: bool = main.crafting() != null
	# And in build mode, with Top-down on Z.
	bind("top_down", {"key": KEY_Z})
	press(KEY_B)
	var was: bool = main.build_mode.top_down
	press_ctrl(KEY_Z)
	var turned: bool = main.build_mode.top_down != was
	Keys.start()
	t.ok(not crafting, "Ctrl+Z leaves crafting shut")
	t.eq(main._to_bed, null, "and doesn't go to bed")
	t.ok(main.build_mode.is_on, "build mode's open")
	t.ok(not turned, "and Ctrl+Z doesn't look straight down")
	press(KEY_B)
	close_main()


# Review Focus 4.
func test_mouse4_map_closes_map(t):
	# A run with no screen has a 64 pixel window, too small for the map. This is the smallest a real one goes.
	(Engine.get_main_loop() as SceneTree).root.size = Main.SMALLEST_WINDOW
	await open_main()
	bind("map", {"mouse": MOUSE_BUTTON_XBUTTON1})
	main.toggle_map()
	await frames()
	var opened: bool = main.map.visible
	click(MOUSE_BUTTON_XBUTTON1, middle_of_screen())
	var closed: bool = not main.map.visible
	Keys.start()
	t.ok(opened, "the map's open")
	t.ok(closed, "Mouse 4 shuts it, with the pointer over it")
	close_main()


# Review Focus 4.
func test_mouse4_craft_over_panel(t):
	await open_main()
	bind("craft", {"mouse": MOUSE_BUTTON_XBUTTON1})
	press(KEY_I)
	await frames()
	var backpack: bool = main.panel is CharacterPanel
	var over: Vector2 = main.panel.get_global_rect().get_center() if main.panel != null else middle_of_screen()
	click(MOUSE_BUTTON_XBUTTON1, over)
	await frames()
	var crafting: bool = main.crafting() != null
	Keys.start()
	t.ok(backpack, "the backpack's open")
	t.ok(crafting, "Mouse 4 over it crafts")
	close_main()


func test_mouse4_use_facing_moves_chat_on(t):
	await open_main()
	bind("use_facing", {"mouse": MOUSE_BUTTON_XBUTTON1})
	main.start_talk(Chats.BY_MOOD.happy)
	await frames()
	var first: Dictionary = main.talk.line_now()
	# Once to write it all out, and again for the next line.
	click(MOUSE_BUTTON_XBUTTON1, middle_of_screen())
	click(MOUSE_BUTTON_XBUTTON1, middle_of_screen())
	await frames()
	var now: Dictionary = main.talk.line_now() if main.talk != null else {}
	Keys.start()
	t.eq(now.get("says", ""), Chats.BY_MOOD.happy[1].says, "on to the second line, from %s" % first.get("says", ""))
	main.end_talk()
	close_main()


func test_middle_still_opens_expressions_and_map_keeps_middle_drag(t):
	await open_main()
	# A window as big as a player's, so the HUD sits where it does in the game, not over the map.
	var size_was := main.get_window().size
	main.get_window().size = Vector2i(1280, 720)
	await frames(3)
	var at := middle_of_screen()
	main._pointer = at
	button(MOUSE_BUTTON_MIDDLE, true, at)
	t.ok(main._wheel != null, "the middle button opens the wheel")
	button(MOUSE_BUTTON_MIDDLE, false, at)
	t.eq(main._wheel, null, "and letting go shuts it")
	main.toggle_map()
	await frames()
	button(MOUSE_BUTTON_MIDDLE, true, at)
	t.eq(main._wheel, null, "the map keeps the middle button")
	t.eq(main.map._dragged_by, MOUSE_BUTTON_MIDDLE, "to drag")
	button(MOUSE_BUTTON_MIDDLE, false, at)
	t.eq(main.map._dragged_by, MOUSE_BUTTON_NONE, "and lets go")
	main.map.close()
	main.get_window().size = size_was
	close_main()


func test_unbound_key_stops_going_to_bed(t):
	await open_main()
	var going := func(): return ToBed.new({"bed": 0, "where": [], "way": [main.folks.spot]})
	main._to_bed = going.call()
	press(KEY_K)
	t.eq(main._to_bed, null, "K isn't anything, and stops it")
	main._to_bed = going.call()
	press(KEY_Q)
	t.ok(main._to_bed != null, "Q only turns the view")
	main._to_bed = null
	await wait_for_turning()
	# Turning moved to K: K looks, and Q is just a key.
	bind("turn_left", {"key": KEY_K})
	main._to_bed = going.call()
	press(KEY_K)
	var k_looks: bool = main._to_bed != null
	main._to_bed = going.call()
	press(KEY_Q)
	var q_stops: bool = main._to_bed == null
	Keys.start()
	main._to_bed = null
	t.ok(k_looks, "K only turns the view now")
	t.ok(q_stops, "and Q stops it")
	await wait_for_turning()
	close_main()


# A plan of mine in Plan, picked out, for the take-down key to clear.
func _pick_a_plan() -> void:
	var cell := Vector2i(main.folks.spot.floor()) + Vector2i(3, 3)
	land.change({"do": "plans", "what": "timber_floor", "by": SAM, "list": [Edges.of_cell(cell)]})
	for change in land.take_changes():
		Session.changed.emit(change)
	main.hands._hold(Selection.of_box(Session.state, Rect2i(cell, Vector2i.ONE)))


func test_build_keys_by_action(t):
	PieceKinds.forget()
	await open_main()
	press(KEY_B)
	await frames()
	main.build_mode.pick("timber_wall", true)
	await frames()
	press(KEY_TAB)
	t.eq(main.hands.what, "stone_wall", "Tab swaps the kind")
	press(KEY_X)
	t.eq(main.hands.what, "stone_wall", "X does nothing in build mode now")
	main.hands.stop()
	_pick_a_plan()
	var picked: bool = main.hands.has_selection()
	press(KEY_DELETE)
	t.ok(picked, "a plan picked out")
	t.ok(not main.hands.has_selection() and Session.state.plans.is_empty(), "Delete takes down what's picked")
	# Moved: the new key does it, and the old one doesn't.
	bind("delete_picked", {"key": KEY_BACKSPACE})
	_pick_a_plan()
	press(KEY_DELETE)
	var delete_does: bool = Session.state.plans.is_empty()
	press(KEY_BACKSPACE)
	var backspace_does: bool = Session.state.plans.is_empty()
	Keys.start()
	t.ok(not delete_does, "Delete doesn't")
	t.ok(backspace_does, "Backspace takes it down")
	press(KEY_B)
	PieceKinds.forget()
	close_main()


func test_no_hard_coded_keys(t):
	var files := _scripts("res://view")
	var named := {}
	var declared := RegEx.create_from_string("const\\s+(KEY_[A-Z0-9_]+)")
	for path in files:
		for found in declared.search_all(FileAccess.get_file_as_string(path)):
			named[found.get_string(1)] = true
	var keys := RegEx.create_from_string("\\bKEY_[A-Z0-9_]+\\b")
	var bad := []
	for path in files:
		if path == "res://view/keys.gd":
			continue
		var lines := FileAccess.get_file_as_string(path).split("\n")
		for i in lines.size():
			for found in keys.search_all(lines[i]):
				var key := found.get_string()
				if not named.has(key) and not _allowed(path, lines[i], key):
					bad.append("%s:%d %s" % [path, i + 1, key])
	t.ok(files.size() > 50, "it read the view scripts: %d" % files.size())
	t.eq(bad, [], "keys are asked for by action")


func test_scan_rule_on_sample_lines(t):
	var console := "res://view/around/console.gd"
	var other := "res://view/hands.gd"
	t.ok(_allowed(other, "if event.keycode == KEY_ESCAPE:", "KEY_ESCAPE"), "Esc anywhere")
	t.ok(_allowed(MAIN, "if event is InputEventKey and event.ctrl_pressed and event.keycode == KEY_Z:", "KEY_Z"), "Z in main's Ctrl+Z")
	t.ok(not _allowed(MAIN, "if event.physical_keycode == KEY_Z:", "KEY_Z"), "not Z without Ctrl")
	t.ok(not _allowed(other, "if event.ctrl_pressed and event.keycode == KEY_Z:", "KEY_Z"), "nor Ctrl+Z outside main")
	t.ok(_allowed(console, "KEY_TAB:", "KEY_TAB"), "Tab in the console")
	t.ok(not _allowed(other, "if event.physical_keycode == KEY_UP:", "KEY_UP"), "not Up elsewhere")
	t.ok(_allowed(WOUND_IN[0], "if event.physical_keycode == KEY_LEFT:", "KEY_LEFT"), "Left winds the time to wake up at")
	t.ok(not _allowed(other, "if event.physical_keycode == KEY_LEFT:", "KEY_LEFT"), "not Left elsewhere")
	t.ok(_allowed(other, "return Input.is_key_pressed(KEY_SHIFT)", "KEY_SHIFT"), "Shift held, asked")
	t.ok(_allowed(MAIN, "var is_looking: bool = event is InputEventKey and (event.physical_keycode in [KEY_CTRL, KEY_SHIFT, KEY_ALT, KEY_META] or Keys.is_camera(event))", "KEY_ALT"), "main's looking modifiers")
	t.ok(not _allowed(other, "if event.physical_keycode == KEY_SHIFT:", "KEY_SHIFT"), "not Shift pressed as a key")
	t.ok(not _allowed(MAIN, "if event.physical_keycode == KEY_SHIFT:", "KEY_SHIFT"), "not even in main")
	t.ok(not _allowed(other, "if Input.is_key_pressed(KEY_CTRL) and event.physical_keycode == KEY_SHIFT:", "KEY_SHIFT"), "nor beside a held Ctrl")
	t.ok(not _allowed(other, "if event.physical_keycode == KEY_K:", "KEY_K"), "nor any other key")


# Whether a key named on this line of this file is one of the fixed ones, used as the rule says.
func _allowed(path: String, line: String, key: String) -> bool:
	if FIXED.has(key) or key == "KEY_NONE":
		return true
	if key == "KEY_Z":
		return path == MAIN and line.contains("ctrl_pressed")
	if TYPING.has(key):
		return TYPED_IN.has(path)
	if WINDING.has(key):
		return WOUND_IN.has(path)
	if MODIFIERS.has(key):
		return line.contains("Input.is_key_pressed(%s)" % key) or (path == MAIN and line.contains("var is_looking"))
	return false


func _scripts(folder: String) -> Array:
	var out := []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			out.append(folder.path_join(file))
	for sub in DirAccess.get_directories_at(folder):
		out.append_array(_scripts(folder.path_join(sub)))
	return out
