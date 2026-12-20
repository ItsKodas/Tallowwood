extends "res://tests/build_main.gd"

# Settings → Controls → Build mode → "Swap with walking": in build mode the walking keys pan and the Pan keys walk. Kept in
# keys.cfg; the old Esc menu's "Camera keys" in view.cfg comes over once.

const MINE := "user://test_swap_with_walking_keys.cfg"
const RUN := "user://test_keys.cfg"
const VIEW := "user://test_swap_with_walking_view.cfg"

var _size_was := Vector2i.ZERO


func _fresh() -> void:
	DirAccess.remove_absolute(MINE)
	Keys.kept_in = MINE
	Keys.start()


func _done() -> void:
	DirAccess.remove_absolute(MINE)
	DirAccess.remove_absolute(VIEW)
	Keys.kept_in = RUN
	DirAccess.remove_absolute(RUN)
	Keys.start()


func _kept() -> Variant:
	var file := ConfigFile.new()
	if file.load(MINE) != OK or not file.has_section_key("keys", "build_swap"):
		return null
	return file.get_value("keys", "build_swap")


func _old_view(camera_keys: Variant, path := VIEW) -> void:
	var file := ConfigFile.new()
	file.set_value(ViewSettings.PART, "turn", 3)
	if camera_keys != null:
		file.set_value(ViewSettings.PART, "camera_keys", camera_keys)
	file.save(path)


# Esc, Settings, Controls, as a player gets there.
func _open() -> ControlsPage:
	await open_main(null)
	_size_was = main.get_window().size
	main.get_window().size = Vector2i(1280, 720)
	main.around.press_esc()
	main.around._menu.settings_pressed.emit()
	await frames(2)
	main.around._settings.show_tab("Controls")
	await frames(3)
	return main.around._settings.controls()


func _close() -> void:
	SettingsPanel.last_tab = "Sound"
	main.get_window().size = _size_was
	close_main()


func _labels(under: Node) -> Array:
	var out := []
	for child in under.get_children():
		if child is PixelLabel:
			out.append(child.text)
		out += _labels(child)
	return out


# On for anyone who never set it: the walking keys move the view in build mode, and the Pan keys walk.
func test_on_to_start_with(t):
	_fresh()
	t.ok(Keys.build_swap, "on")
	Keys.save()
	t.eq(_kept(), null, "the default isn't written down")
	_done()


# Someone who turned it off keeps it off. Someone who turned it on before it was the default is on either way.
func test_a_kept_choice_stays(t):
	_fresh()
	var file := ConfigFile.new()
	file.set_value("keys", "build_swap", false)
	file.save(MINE)
	Keys.start(MINE)
	t.ok(not Keys.build_swap, "off stays off")
	file.set_value("keys", "build_swap", true)
	file.save(MINE)
	Keys.start(MINE)
	t.ok(Keys.build_swap, "on stays on")
	_done()


func test_the_pan_keys_are_build_mode_actions(t):
	for id in ["pan_up", "pan_left", "pan_down", "pan_right"]:
		var action: Dictionary = Keys.ACTIONS.filter(func(a): return a["id"] == id)[0]
		t.eq([action["group"], action["heard"]], ["Build mode", [Keys.BUILD]], "%s is build mode's alone" % id)
		t.ok(Keys.heard_together(id, id.replace("pan_", "move_")), "and heard with walking, so a shared key clashes")
	t.eq(["pan_up", "pan_left", "pan_down", "pan_right"].map(Keys.cap), ["Up", "Left", "Down", "Right"], "the arrows")
	t.ok(not Keys.ACTIONS.any(func(a): return a["id"] == "take_down"), "and there's no Take down tool's key")
	t.eq(Keys.clashes(), [], "nothing clashes")


func test_old_camera_keys_reads(t):
	DirAccess.remove_absolute(VIEW)
	t.eq(ViewSettings.load_camera_keys(VIEW), null, "nothing with no file")
	_old_view(null)
	t.eq(ViewSettings.load_camera_keys(VIEW), null, "nor with none kept")
	_old_view("wasd")
	t.eq(ViewSettings.load_camera_keys(VIEW), true, "WASD panned: the swap")
	_old_view("arrows")
	t.eq(ViewSettings.load_camera_keys(VIEW), false, "the arrows panned: no swap")
	for odd in ["mouse", 7, true]:
		_old_view(odd)
		t.eq(ViewSettings.load_camera_keys(VIEW), null, "anything odd is nothing: %s" % [odd])
	DirAccess.remove_absolute(VIEW)


func test_copied_over_once(t):
	_fresh()
	_old_view("wasd")
	Keys.load_build_swap_from_view(VIEW)
	t.ok(Keys.build_swap, "WASD in the view file is the swap on")
	t.eq(_kept(), true, "and it's in keys.cfg")
	# Turned off in Controls, the view file's WASD never turns it back on.
	Keys.set_build_swap(false)
	Keys.start(MINE)
	Keys.load_build_swap_from_view(VIEW)
	t.ok(not Keys.build_swap, "off stays off")
	t.eq(_kept(), false, "kept off")
	# Arrows in the view file is kept as off, so it's never read again.
	_fresh()
	_old_view("arrows")
	Keys.load_build_swap_from_view(VIEW)
	t.ok(not Keys.build_swap, "arrows: off")
	t.eq(_kept(), false, "written, so it's copied only once")
	# Nothing in the view file writes nothing.
	_fresh()
	_old_view(null)
	Keys.load_build_swap_from_view(VIEW)
	t.eq([Keys.build_swap, _kept()], [true, null], "nothing to copy: it stays at the default, on")
	_done()


func test_main_copies_it_as_the_game_starts(t):
	_fresh()
	_old_view("wasd", "user://test_view.cfg")
	await open_main(null)
	var swapped := Keys.build_swap
	var kept: Variant = _kept()
	press(KEY_B)
	var me := main.folks.spot
	Input.action_press("pan_right")
	await (Engine.get_main_loop() as SceneTree).create_timer(0.3).timeout
	Input.action_release("pan_right")
	var walked := main.folks.spot.distance_to(me) > 0.1
	press(KEY_B)
	close_main()
	t.ok(swapped, "the old WASD comes over")
	t.eq(kept, true, "into keys.cfg")
	t.ok(walked, "so the arrows walk in build mode")
	_done()


func test_the_switch_on_controls(t):
	_fresh()
	var page: ControlsPage = await _open()
	var group: Control = page._groups["Build mode"]
	var rows := group.get_children()
	t.eq(_labels(rows[1]), ["Swap with walking"], "the first row of the Build mode group: %s" % [_labels(rows[1])])
	t.eq(page.swap.parts, [{"words": "On"}], "on to start with")
	t.ok(_labels(group).has("Pan up"), "the Pan keys are in the group too")
	page.swap.pressed.emit()
	await frames()
	t.ok(not Keys.build_swap, "pressed, it's off")
	t.eq(page.swap.parts, [{"words": "Off"}], "and says so")
	t.eq(_kept(), false, "kept in keys.cfg")
	# Build mode's Reset puts it back on, with the keys.
	page.reset_button("Build mode").pressed.emit()
	await frames()
	var after_reset := [Keys.build_swap, page.swap.parts, _kept()]
	page.swap.pressed.emit()
	await frames()
	var pressed_again := Keys.build_swap
	_close()
	t.eq(after_reset, [true, [{"words": "On"}], true], "Reset turns it back on")
	t.ok(not pressed_again, "and it turns off again")
	# A new page says how it's kept.
	Keys.start(MINE)
	t.ok(not Keys.build_swap, "read back from keys.cfg")
	_done()


# With it on, build mode pans on the walking keys and walks on the Pan keys. On foot nothing changes.
func test_the_switch_swaps_build_modes_keys(t):
	_fresh()
	Keys.set_build_swap(true)
	await open_main(null)
	press(KEY_B)
	var me := main.folks.spot
	Input.action_press("move_up")
	await (Engine.get_main_loop() as SceneTree).create_timer(0.3).timeout
	Input.action_release("move_up")
	var walked_on_wasd := main.folks.spot.distance_to(me) > 0.01
	var panned_on_wasd := main.build_mode.eye.distance_to(me) > 0.5
	Keys.set_build_swap(false)
	var eye := main.build_mode.eye
	me = main.folks.spot
	Input.action_press("move_up")
	await (Engine.get_main_loop() as SceneTree).create_timer(0.3).timeout
	Input.action_release("move_up")
	var walked_off := main.folks.spot.distance_to(me) > 0.1
	var panned_off := not main.build_mode.eye.is_equal_approx(eye)
	press(KEY_B)
	close_main()
	t.ok(not walked_on_wasd, "on: WASD doesn't walk")
	t.ok(panned_on_wasd, "it pans")
	t.ok(walked_off, "off: WASD walks")
	t.ok(not panned_off, "and doesn't pan")
	_done()


# As a new player gets it: in build mode WASD moves the view and I stay put, and the arrows walk me.
func test_a_new_player_pans_on_wasd(t):
	_fresh()
	await open_main(null)
	press(KEY_B)
	var me := main.folks.spot
	Input.action_press("move_up")
	await (Engine.get_main_loop() as SceneTree).create_timer(0.3).timeout
	Input.action_release("move_up")
	var stayed := main.folks.spot.distance_to(me) < 0.01
	var panned := main.build_mode.eye.distance_to(me) > 0.5
	me = main.folks.spot
	Input.action_press("pan_up")
	await (Engine.get_main_loop() as SceneTree).create_timer(0.3).timeout
	Input.action_release("pan_up")
	var walked := main.folks.spot.distance_to(me) > 0.1
	press(KEY_B)
	close_main()
	t.ok(stayed, "WASD doesn't walk me")
	t.ok(panned, "it moves the view")
	t.ok(walked, "the arrows walk me")
	_done()
