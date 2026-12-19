extends "res://tests/helper.gd"

# Changing a key: taking it from a spare, swapping mains when that's clean, marking the clash when it isn't, and keys.cfg.

const MINE := "user://test_keys_changing.cfg"
const RUN := "user://test_keys.cfg"


func _fresh() -> void:
	DirAccess.remove_absolute(MINE)
	Keys.kept_in = MINE
	Keys.start()


func _done() -> void:
	DirAccess.remove_absolute(MINE)
	Keys.kept_in = RUN
	DirAccess.remove_absolute(RUN)
	Keys.start()


func _key(code: Key, pressed := true, echo := false) -> InputEventKey:
	var out := InputEventKey.new()
	out.physical_keycode = code
	out.keycode = code
	out.pressed = pressed
	out.echo = echo
	return out


func _click(button: MouseButton) -> InputEventMouseButton:
	var out := InputEventMouseButton.new()
	out.button_index = button
	out.pressed = true
	return out


func _main(id: String) -> Dictionary:
	return Keys.bindings(id)[0]


func test_take_from_a_spare(t):
	_fresh()
	var got := Keys.give("move_up", 0, {"key": KEY_I})
	t.eq(got["moved"], ["backpack"] as Array[String], "backpack let go of I")
	t.eq(Keys.bindings("backpack"), [{"key": KEY_TAB}], "backpack keeps Tab")
	t.eq(_main("move_up"), {"key": KEY_I}, "walk up is I")
	t.eq(got["clashing"], [] as Array[String], "no clash")
	_done()


func test_swap_mains_when_clean(t):
	_fresh()
	var got := Keys.give("craft", 0, {"key": KEY_P})
	t.eq(_main("phone"), {"key": KEY_C}, "phone took craft's old key")
	t.eq(_main("craft"), {"key": KEY_P}, "craft is P")
	t.eq(got["moved"], ["phone"] as Array[String], "phone moved")
	t.eq(Keys.clashes(), [], "no clashes")
	_done()


func test_swap_that_would_clash_marks_instead(t):
	_fresh()
	var got := Keys.give("craft", 0, {"key": KEY_Q})
	t.eq(_main("turn_left"), {"key": KEY_Q}, "turn left stays on Q")
	t.eq(_main("craft"), {"key": KEY_Q}, "craft is Q")
	t.ok(got["clashing"].has("craft") and got["clashing"].has("turn_left"), "both reported")
	t.eq(got["moved"], [] as Array[String], "nothing moved")
	t.eq(Keys.clashes(), [["craft", "turn_left"]], "one clash, sorted")
	_done()


func test_shared_pair_doesnt_clash(t):
	_fresh()
	t.eq(Keys.clashes(), [], "defaults have no clashes")
	t.ok(not Keys.heard_together("walk", "place_freely"), "Shift is shared")
	t.ok(not Keys.heard_together("place_freely", "walk"), "either way round")
	t.ok(Keys.heard_together("craft", "phone"), "two on-foot actions")
	t.ok(not Keys.heard_together("craft", "plan_build"), "on foot and build never meet")
	_done()


func test_reset_never_moves_others(t):
	_fresh()
	Keys.give("craft", 0, {"key": KEY_P})
	Keys.reset(["craft"])
	t.eq(_main("craft"), {"key": KEY_C}, "craft back on C")
	t.eq(_main("phone"), {"key": KEY_C}, "phone stays where it was")
	t.eq(Keys.clashes(), [["craft", "phone"]], "marked, not moved")
	Keys.reset_all()
	t.eq(Keys.clashes(), [], "all reset")
	t.eq(_main("phone"), {"key": KEY_P}, "phone default")
	_done()


func test_main_never_empty(t):
	_fresh()
	Keys.clear_spare("craft")
	t.eq(Keys.bindings("craft"), [{"key": KEY_C}], "no spare, nothing happens")
	Keys.clear_spare("backpack")
	t.eq(Keys.bindings("backpack"), [{"key": KEY_TAB}], "spare cleared")
	Keys.give("move_up", 0, {"key": KEY_I})
	Keys.give("craft", 0, {"key": KEY_P})
	Keys.give("craft", 0, {"key": KEY_Q})
	for action in Keys.ACTIONS:
		t.ok(not Keys.bindings(action["id"]).is_empty(), "%s has a main" % action["id"])
	Keys.give("craft", 0, {})
	t.eq(_main("craft"), {"key": KEY_Q}, "an empty binding changes nothing")
	_done()


func test_binding_from_rebuilds_and_refuses(t):
	var shifted := _key(KEY_K)
	shifted.shift_pressed = true
	t.eq(Keys.binding_from(shifted), {"key": KEY_K}, "modifiers dropped")
	for code in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_QUOTELEFT, KEY_CTRL, KEY_ALT, KEY_META]:
		t.eq(Keys.binding_from(_key(code)), {}, "%d isn't bindable" % code)
		t.eq(Keys.refusal(_key(code)), "That key's fixed", "%d is fixed" % code)
	for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		t.eq(Keys.binding_from(_click(button)), {}, "button %d isn't bindable" % button)
		t.eq(Keys.refusal(_click(button)), "That key's fixed", "button %d is refused" % button)
	t.eq(Keys.binding_from(_click(MOUSE_BUTTON_MIDDLE)), {"mouse": MOUSE_BUTTON_MIDDLE}, "middle")
	t.eq(Keys.binding_from(_click(MOUSE_BUTTON_XBUTTON1)), {"mouse": MOUSE_BUTTON_XBUTTON1}, "mouse 4")
	t.eq(Keys.binding_from(_click(MOUSE_BUTTON_XBUTTON2)), {"mouse": MOUSE_BUTTON_XBUTTON2}, "mouse 5")
	t.eq(Keys.binding_from(_key(KEY_BACKSPACE)), {"key": KEY_BACKSPACE}, "backspace")
	t.eq(Keys.binding_from(_key(KEY_SHIFT)), {"key": KEY_SHIFT}, "Shift itself")
	t.eq(Keys.binding_from(_key(KEY_K, false)), {}, "a release")
	t.eq(Keys.binding_from(_key(KEY_K, true, true)), {}, "an echo")
	t.eq(Keys.binding_from(InputEventMouseMotion.new()), {}, "other events")
	t.eq(Keys.refusal(_key(KEY_K)), "", "K is fine")


func test_saves_only_changes_and_loads_them(t):
	_fresh()
	Keys.give("craft", 0, {"key": KEY_P})
	var file := ConfigFile.new()
	t.eq(file.load(MINE), OK, "file written")
	var keys := file.get_section_keys("keys")
	keys.sort()
	t.eq(Array(keys), ["craft", "phone", "version"], "craft and the phone it swapped with, and the version")
	t.eq(file.get_value("keys", "version"), 1, "version 1")
	Keys.start()
	t.eq(_main("craft"), {"key": KEY_P}, "read back")
	t.eq(_main("phone"), {"key": KEY_C}, "swap read back")
	t.ok(InputMap.action_has_event("craft", Keys.event_for({"key": KEY_P})), "and in the input map")
	_done()


func test_load_bad_entries_falls_back_and_keeps_unknown(t):
	DirAccess.remove_absolute(MINE)
	var file := ConfigFile.new()
	file.set_value("keys", "craft", "C")
	file.set_value("keys", "phone", [{"mouse": 1}])
	file.set_value("keys", "old_thing", [{"key": 75}])
	file.set_value("keys", "flashlight", [{"key": 99999999999}])
	file.set_value("keys", "stop", [{"key": KEY_K | KEY_MASK_CTRL}])
	file.set_value("keys", "sleep", [{"key": -5}])
	file.set_value("keys", "map", [{"mouse": 5}])
	file.set_value("keys", "build_mode", [{"key": KEY_B}, "x"])
	file.set_value("keys", "show_names", [5])
	file.set_value("keys", "top_down", [{"key": "V"}])
	file.save(MINE)
	Keys.kept_in = MINE
	Keys.start()
	t.eq(_main("craft"), {"key": KEY_C}, "craft default")
	t.eq(_main("phone"), {"key": KEY_P}, "phone default")
	for id in ["flashlight", "stop", "sleep", "map", "build_mode", "show_names", "top_down"]:
		t.eq(Keys.bindings(id), Keys.defaults(id), "%s default" % id)
	Keys.give("flashlight", 0, {"key": KEY_J})
	var after := ConfigFile.new()
	after.load(MINE)
	t.eq(after.get_value("keys", "old_thing", null), [{"key": 75}], "unknown entry kept")
	t.ok(not after.has_section_key("keys", "craft"), "bad entry not written back")
	_done()


func test_loaded_clash_is_marked_not_moved(t):
	DirAccess.remove_absolute(MINE)
	var file := ConfigFile.new()
	file.set_value("keys", "zoom_in", [{"key": KEY_C}])
	file.set_value("keys", "version", 1)
	file.save(MINE)
	Keys.kept_in = MINE
	Keys.start()
	t.eq(_main("craft"), {"key": KEY_C}, "craft still C")
	t.eq(_main("zoom_in"), {"key": KEY_C}, "zoom in still C")
	t.ok(Keys.clashes().has(["craft", "zoom_in"]), "marked")
	_done()


func test_clear_spare_and_reset_write_the_file_and_bump_version(t):
	_fresh()
	var before := Keys.version
	Keys.clear_spare("backpack")
	t.ok(Keys.version > before, "clear_spare bumps version")
	var file := ConfigFile.new()
	file.load(MINE)
	t.eq(file.get_value("keys", "backpack", null), [{"key": KEY_TAB}], "spare gone on disk")
	before = Keys.version
	Keys.reset(["backpack"])
	t.ok(Keys.version > before, "reset bumps version")
	file = ConfigFile.new()
	file.load(MINE)
	t.ok(not file.has_section_key("keys", "backpack"), "back to default on disk")
	before = Keys.version
	Keys.give("craft", 0, {"key": KEY_J})
	t.ok(Keys.version > before, "give bumps version")
	_done()


func test_give_refuses_nonsense(t):
	_fresh()
	var before := Keys.version
	Keys.give("craft", 0, {"key": KEY_ESCAPE})
	Keys.give("craft", 0, {"mouse": MOUSE_BUTTON_LEFT})
	Keys.give("craft", 0, {"key": "K"})
	Keys.give("nobody", 0, {"key": KEY_K})
	t.eq(_main("craft"), {"key": KEY_C}, "craft unchanged")
	t.eq(Keys.version, before, "nothing changed")
	_done()


func test_bindings_is_a_copy(t):
	_fresh()
	var got := Keys.bindings("craft")
	got[0]["key"] = KEY_Y
	got.append({"key": KEY_U})
	t.eq(Keys.bindings("craft"), [{"key": KEY_C}], "untouched")
	_done()


func test_giving_my_main_into_my_spare_trades_them(t):
	_fresh()
	var got := Keys.give("backpack", 1, {"key": KEY_TAB})
	t.eq(Keys.bindings("backpack"), [{"key": KEY_I}, {"key": KEY_TAB}], "traded")
	t.eq(got["moved"], [] as Array[String], "nobody else moved")
	_done()


func test_giving_a_spare_a_key_that_is_anothers_main(t):
	_fresh()
	# Craft's spare takes phone's P. Craft has no spare to swap with, so it's marked.
	var got := Keys.give("craft", 1, {"key": KEY_P})
	t.eq(Keys.bindings("craft"), [{"key": KEY_C}, {"key": KEY_P}], "craft has a spare")
	t.eq(_main("phone"), {"key": KEY_P}, "phone stays")
	t.ok(got["clashing"].has("craft") and got["clashing"].has("phone"), "marked")
	t.eq(Keys.clashes(), [["craft", "phone"]], "one clash")
	_done()


func test_build_swap_is_copied_once(t):
	var view := "user://test_keys_changing_view.cfg"
	var vf := ConfigFile.new()
	vf.set_value("view", "camera_keys", "wasd")
	vf.save(view)
	_fresh()
	Keys.load_build_swap_from_view(view)
	t.ok(Keys.build_swap, "copied from the view file")
	Keys.build_swap = false
	Keys.save()
	Keys.start()
	Keys.load_build_swap_from_view(view)
	t.ok(not Keys.build_swap, "turned off stays off")
	var file := ConfigFile.new()
	file.load(MINE)
	t.eq(file.get_value("keys", "build_swap", null), false, "false is written")
	DirAccess.remove_absolute(view)
	_done()


func test_a_later_builds_entries_are_kept(t):
	DirAccess.remove_absolute(MINE)
	var file := ConfigFile.new()
	file.set_value("keys", "version", 2)
	file.set_value("keys", "craft", {"chord": [KEY_C, KEY_CTRL]})
	file.save(MINE)
	Keys.kept_in = MINE
	Keys.start()
	t.eq(_main("craft"), {"key": KEY_C}, "default for now")
	Keys.give("flashlight", 0, {"key": KEY_J})
	var after := ConfigFile.new()
	after.load(MINE)
	t.eq(after.get_value("keys", "craft", null), {"chord": [KEY_C, KEY_CTRL]}, "kept for the later build")
	t.eq(after.get_value("keys", "version"), 2, "its version kept")
	Keys.give("craft", 0, {"key": KEY_L})
	after = ConfigFile.new()
	after.load(MINE)
	t.eq(after.get_value("keys", "craft", null), [{"key": KEY_L}], "my own choice replaces it")
	_done()
