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
	var got := Keys.give("move_up", 0, {"key": KEY_P})
	t.eq(got["moved"], ["phone"] as Array[String], "phone let go of P")
	t.eq(Keys.bindings("phone"), [{"key": KEY_TAB}], "phone keeps Tab")
	t.eq(_main("move_up"), {"key": KEY_P}, "walk up is P")
	t.eq(got["clashing"], [] as Array[String], "no clash")
	_done()


func test_swap_mains_when_clean(t):
	_fresh()
	var got := Keys.give("craft", 0, {"key": KEY_I})
	t.eq(_main("backpack"), {"key": KEY_C}, "backpack took craft's old key")
	t.eq(_main("craft"), {"key": KEY_I}, "craft is I")
	t.eq(got["moved"], ["backpack"] as Array[String], "backpack moved")
	t.eq(Keys.clashes(), [], "no clashes")
	_done()


func test_swap_that_would_clash_marks_instead(t):
	_fresh()
	# Turn left is heard in build mode too, where Space is Back to me's, so it can't have Use ahead's.
	var got := Keys.give("use_ahead", 0, {"key": KEY_Q})
	t.eq(_main("turn_left"), {"key": KEY_Q}, "turn left stays on Q")
	t.eq(_main("use_ahead"), {"key": KEY_Q}, "use ahead is Q")
	t.ok(got["clashing"].has("use_ahead") and got["clashing"].has("turn_left"), "both reported")
	t.eq(got["moved"], [] as Array[String], "nothing moved")
	t.eq(Keys.clashes(), [["turn_left", "use_ahead"]], "one clash, sorted")
	_done()


func test_shared_pair_doesnt_clash(t):
	_fresh()
	t.eq(Keys.clashes(), [], "defaults have no clashes")
	t.ok(not Keys.heard_together("walk", "place_freely"), "Shift is shared")
	t.ok(not Keys.heard_together("place_freely", "walk"), "either way round")
	t.ok(Keys.heard_together("craft", "phone"), "two on-foot actions")
	t.ok(not Keys.heard_together("phone", "next_kind"), "on foot and build never meet")
	_done()


func test_reset_never_moves_others(t):
	_fresh()
	Keys.give("craft", 0, {"key": KEY_I})
	Keys.reset(["craft"])
	t.eq(_main("craft"), {"key": KEY_C}, "craft back on C")
	t.eq(_main("backpack"), {"key": KEY_C}, "backpack stays where it was")
	t.eq(Keys.clashes(), [["backpack", "craft"]], "marked, not moved")
	Keys.reset_all()
	t.eq(Keys.clashes(), [], "all reset")
	t.eq(_main("backpack"), {"key": KEY_I}, "backpack default")
	_done()


func test_main_never_empty(t):
	_fresh()
	Keys.clear_spare("craft")
	t.eq(Keys.bindings("craft"), [{"key": KEY_C}], "no spare, nothing happens")
	Keys.clear_spare("phone")
	t.eq(Keys.bindings("phone"), [{"key": KEY_TAB}], "spare cleared")
	Keys.give("move_up", 0, {"key": KEY_P})
	Keys.give("craft", 0, {"key": KEY_I})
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
	Keys.give("craft", 0, {"key": KEY_I})
	var file := ConfigFile.new()
	t.eq(file.load(MINE), OK, "file written")
	var keys := file.get_section_keys("keys")
	keys.sort()
	t.eq(Array(keys), ["backpack", "craft", "version"], "craft and the backpack it swapped with, and the version")
	t.eq(file.get_value("keys", "version"), Keys.VERSION, "this version")
	Keys.start()
	t.eq(_main("craft"), {"key": KEY_I}, "read back")
	t.eq(_main("backpack"), {"key": KEY_C}, "swap read back")
	t.ok(InputMap.action_has_event("craft", Keys.event_for({"key": KEY_I})), "and in the input map")
	_done()


func test_load_bad_entries_falls_back_and_keeps_unknown(t):
	DirAccess.remove_absolute(MINE)
	var file := ConfigFile.new()
	file.set_value("keys", "craft", "C")
	file.set_value("keys", "phone", [{"mouse": 1}])
	file.set_value("keys", "old_thing", [{"key": 75}])
	file.set_value("keys", "private_seat", [{"key": 99999999999}])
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
	t.eq(Keys.bindings("phone"), [{"key": KEY_TAB}, {"key": KEY_P}], "phone default")
	for id in ["private_seat", "stop", "sleep", "map", "build_mode", "show_names", "top_down"]:
		t.eq(Keys.bindings(id), Keys.defaults(id), "%s default" % id)
	Keys.give("private_seat", 0, {"key": KEY_J})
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
	Keys.clear_spare("phone")
	t.ok(Keys.version > before, "clear_spare bumps version")
	var file := ConfigFile.new()
	file.load(MINE)
	t.eq(file.get_value("keys", "phone", null), [{"key": KEY_TAB}], "spare gone on disk")
	before = Keys.version
	Keys.reset(["phone"])
	t.ok(Keys.version > before, "reset bumps version")
	file = ConfigFile.new()
	file.load(MINE)
	t.ok(not file.has_section_key("keys", "phone"), "back to default on disk")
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
	var got := Keys.give("phone", 1, {"key": KEY_TAB})
	t.eq(Keys.bindings("phone"), [{"key": KEY_P}, {"key": KEY_TAB}], "traded")
	t.eq(got["moved"], [] as Array[String], "nobody else moved")
	_done()


func test_giving_a_spare_a_key_that_is_anothers_main(t):
	_fresh()
	# Craft's spare takes the backpack's I. Craft has no spare to swap with, so it's marked.
	var got := Keys.give("craft", 1, {"key": KEY_I})
	t.eq(Keys.bindings("craft"), [{"key": KEY_C}, {"key": KEY_I}], "craft has a spare")
	t.eq(_main("backpack"), {"key": KEY_I}, "backpack stays")
	t.ok(got["clashing"].has("craft") and got["clashing"].has("backpack"), "marked")
	t.eq(Keys.clashes(), [["backpack", "craft"]], "one clash")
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
	file.set_value("keys", "version", Keys.VERSION + 1)
	file.set_value("keys", "craft", {"chord": [KEY_C, KEY_CTRL]})
	file.save(MINE)
	Keys.kept_in = MINE
	Keys.start()
	t.eq(_main("craft"), {"key": KEY_C}, "default for now")
	Keys.give("private_seat", 0, {"key": KEY_J})
	var after := ConfigFile.new()
	after.load(MINE)
	t.eq(after.get_value("keys", "craft", null), {"chord": [KEY_C, KEY_CTRL]}, "kept for the later build")
	t.eq(after.get_value("keys", "version"), Keys.VERSION + 1, "its version kept")
	Keys.give("craft", 0, {"key": KEY_L})
	after = ConfigFile.new()
	after.load(MINE)
	t.eq(after.get_value("keys", "craft", null), [{"key": KEY_L}], "my own choice replaces it")
	_done()


func _old_file(entries: Dictionary, written := 1) -> void:
	DirAccess.remove_absolute(MINE)
	var file := ConfigFile.new()
	file.set_value("keys", "version", written)
	for id in entries:
		file.set_value("keys", id, entries[id])
	file.save(MINE)
	Keys.kept_in = MINE
	Keys.start()


# keys.cfg from 0.6.0, when Tab and I were the backpack's and P the phone's. Only changed keys were written, so someone
# who never changed the backpack gets Tab and P on the phone and, since version 7, I on the backpack.
func test_an_old_file_gets_the_new_keys(t):
	_old_file({"craft": [{"key": KEY_K}]})
	t.eq(Keys.bindings("backpack"), [{"key": KEY_I}], "the backpack's on I")
	t.eq(Keys.bindings("phone"), [{"key": KEY_TAB}, {"key": KEY_P}], "the phone's on Tab and P")
	t.eq(_main("craft"), {"key": KEY_K}, "craft as it was set")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_old_file({"backpack": [{"key": KEY_K}, {"key": KEY_I}]})
	t.eq(Keys.bindings("phone"), [{"key": KEY_TAB}, {"key": KEY_P}], "a backpack moved off Tab leaves Tab to the phone")
	t.eq(Keys.clashes(), [], "")
	_done()


# Someone who gave Tab to something else in 0.6.0 keeps it there: the phone stays on P alone, so nothing clashes and their
# own key still works.
func test_an_old_file_with_tab_on_something_else_keeps_it(t):
	_old_file({"backpack": [{"key": KEY_C}, {"key": KEY_I}], "craft": [{"key": KEY_TAB}]})
	t.eq(_main("craft"), {"key": KEY_TAB}, "craft keeps Tab")
	t.eq(Keys.bindings("phone"), [{"key": KEY_P}], "the phone stays on P")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_old_file({"stop": [{"key": KEY_TAB}]})
	t.eq(Keys.bindings("phone"), [{"key": KEY_P}], "the same for a key heard after the phone")
	t.eq(Keys.clashes(), [], "")
	_done()


# Someone who changed the backpack in 0.6.0 and kept Tab on it keeps their keys: the phone stays on P alone, so Tab
# isn't on both.
func test_an_old_file_with_tab_on_the_backpack_keeps_it(t):
	_old_file({"backpack": [{"key": KEY_TAB}]})
	t.eq(Keys.bindings("backpack"), [{"key": KEY_TAB}], "the backpack keeps Tab")
	t.eq(Keys.bindings("phone"), [{"key": KEY_P}], "the phone stays on P")
	t.eq(Keys.clashes(), [], "nothing clashes")
	Keys.give("private_seat", 0, {"key": KEY_J})
	var file := ConfigFile.new()
	file.load(MINE)
	t.eq([file.get_value("keys", "phone", null), file.get_value("keys", "version")], [[{"key": KEY_P}], Keys.VERSION], "written down at the next change")
	Keys.start()
	t.eq(Keys.bindings("phone"), [{"key": KEY_P}], "and read back")
	_old_file({"backpack": [{"key": KEY_I}, {"key": KEY_TAB}], "phone": [{"key": KEY_O}]})
	t.eq([Keys.bindings("backpack"), Keys.bindings("phone")], [[{"key": KEY_I}, {"key": KEY_TAB}], [{"key": KEY_O}]], "a phone they'd set is left alone")
	_done()


# Only old files are changed: a clash made in this version, by Reset, stays marked.
func test_a_new_file_keeps_its_clash(t):
	_fresh()
	Keys.give("backpack", 0, {"key": KEY_TAB})
	t.eq(Keys.bindings("phone"), [{"key": KEY_I}, {"key": KEY_P}], "the phone took I")
	Keys.reset(["phone"])
	t.eq(Keys.clashes(), [["backpack", "phone"]], "Reset makes a clash")
	Keys.start()
	t.eq(Keys.bindings("phone"), [{"key": KEY_TAB}, {"key": KEY_P}], "read back as it was")
	t.eq(Keys.clashes(), [["backpack", "phone"]], "still marked")
	_done()



# keys.cfg from before H was the Off hand's, when the Off hand was 0 and H the flashlight's. Someone who never changed
# them gets H on the Off hand, and an old Flashlight entry is dropped.
func test_an_old_file_gets_h_for_the_off_hand(t):
	_old_file({"flashlight": [{"key": KEY_L}]})
	t.eq(Keys.bindings("off_hand"), [{"key": KEY_H}], "the Off hand's on H")
	t.eq(Keys.clashes(), [], "nothing clashes")
	Keys.give("private_seat", 0, {"key": KEY_J})
	var file := ConfigFile.new()
	file.load(MINE)
	t.ok(not file.has_section_key("keys", "flashlight"), "the old Flashlight key isn't written back")
	_done()


# Someone who'd put something else on H keeps it there, and the Off hand stays on 0.
func test_an_old_file_with_h_on_something_else_keeps_it(t):
	_old_file({"flashlight": [{"key": KEY_L}], "stop": [{"key": KEY_H}]})
	t.eq(Keys.bindings("stop"), [{"key": KEY_H}], "Stop keeps H")
	t.eq(Keys.bindings("off_hand"), [{"key": KEY_0}], "the Off hand stays on 0")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()


# An Off hand someone set themselves stays where they set it.
func test_an_old_file_with_the_off_hand_set_keeps_it(t):
	_old_file({"off_hand": [{"key": KEY_O}]})
	t.eq(Keys.bindings("off_hand"), [{"key": KEY_O}], "the Off hand keeps O")
	_done()


# Business came after keys.cfg version 3. A file from any version before it never mentions Business, so Business takes Y,
# and Y and Backspace (Phone back) don't clash.
func test_an_old_file_gets_y_for_business(t):
	for written in [1, 2, 3]:
		DirAccess.remove_absolute(MINE)
		var file := ConfigFile.new()
		file.set_value("keys", "version", written)
		file.set_value("keys", "craft", [{"key": KEY_K}])
		file.save(MINE)
		Keys.kept_in = MINE
		Keys.start()
		t.eq(Keys.bindings("business"), [{"key": KEY_Y}], "version %d: Business is on Y" % written)
		t.eq(Keys.bindings("phone_back"), [{"key": KEY_BACKSPACE}], "version %d: Phone back is on Backspace" % written)
		t.eq(Keys.clashes(), [], "version %d: nothing clashes" % written)
		t.ok(InputMap.action_has_event("business", Keys.event_for({"key": KEY_Y})), "version %d: Y is in the input map" % written)
		t.ok(not InputMap.action_has_event("phone_back", Keys.event_for({"key": KEY_Y})), "version %d: Y isn't Phone back" % written)
	_done()


# Someone on a build from before Business who put Stop on Y keeps Stop there, and Business is left with no key, so nothing
# clashes and Stop still works.
func test_an_old_file_with_y_on_something_else_keeps_it(t):
	_old_file({"stop": [{"key": KEY_Y}]}, 3)
	t.eq(Keys.bindings("stop"), [{"key": KEY_Y}], "Stop keeps Y")
	t.eq(Keys.bindings("business"), [], "Business has no key")
	t.eq(Keys.clashes(), [], "nothing clashes")
	t.ok(InputMap.action_has_event("stop", Keys.event_for({"key": KEY_Y})), "Y is Stop in the input map")
	t.ok(not InputMap.action_has_event("business", Keys.event_for({"key": KEY_Y})), "Y isn't Business")
	_done()


# A file that's up to date is left alone: Business with no key stays that way, and Stop keeps Y.
func test_a_new_file_isnt_given_y_twice(t):
	DirAccess.remove_absolute(MINE)
	var file := ConfigFile.new()
	file.set_value("keys", "version", Keys.VERSION)
	file.set_value("keys", "stop", [{"key": KEY_Y}])
	file.save(MINE)
	Keys.kept_in = MINE
	Keys.start()
	t.eq(Keys.bindings("stop"), [{"key": KEY_Y}], "Stop keeps Y")
	t.eq(Keys.clashes().size(), 1, "this version's clash is marked, not moved")
	_done()


# keys.cfg from before 0.5 of the keys (version 4), when Turn was R, Build mode B and the backpack I. Someone who never
# changed them keeps R for Turn and B for build mode, and gets I for the backpack.
func test_a_version_4_file_gets_b_i_and_r(t):
	_old_file({"craft": [{"key": KEY_K}]}, 4)
	t.eq([_main("build_mode"), _main("backpack"), _main("turn")], [{"key": KEY_B}, {"key": KEY_I}, {"key": KEY_R}], "")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()


# Someone who'd given T to something else keeps it there, so the backpack stays on I.
func test_a_version_4_file_with_t_taken_keeps_the_old_keys(t):
	_old_file({"stop": [{"key": KEY_T}]}, 4)
	t.eq([_main("turn"), _main("build_mode"), _main("backpack"), _main("stop")], [{"key": KEY_R}, {"key": KEY_B}, {"key": KEY_I}, {"key": KEY_T}], "")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()


# A Turn and backpack they'd set themselves are left as they were set, and build mode is on B.
func test_a_version_4_file_with_turn_moved(t):
	_old_file({"turn": [{"key": KEY_J}], "backpack": [{"key": KEY_O}]}, 4)
	t.eq([_main("turn"), _main("build_mode"), _main("backpack")], [{"key": KEY_J}, {"key": KEY_B}, {"key": KEY_O}], "")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()


# Turn moved by the player, and R given to something else: build mode's on B and the backpack on I.
func test_a_version_4_file_with_r_taken(t):
	_old_file({"turn": [{"key": KEY_J}], "private_seat": [{"key": KEY_R}]}, 4)
	t.eq([_main("turn"), _main("build_mode"), _main("backpack"), _main("private_seat")], [{"key": KEY_J}, {"key": KEY_B}, {"key": KEY_I}, {"key": KEY_R}], "")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()


# A spare key counts too: T on the map's spare keeps the backpack on I.
func test_a_version_4_file_with_t_on_a_spare(t):
	_old_file({"map": [{"key": KEY_M}, {"key": KEY_T}]}, 4)
	t.eq([_main("turn"), _main("build_mode"), _main("backpack")], [{"key": KEY_R}, {"key": KEY_B}, {"key": KEY_I}], "")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()


# keys.cfg from 0.7.0 (version 5), when Turn was T, build mode R and the backpack B. Someone who never changed them gets R for
# Turn, B for build mode and I for the backpack.
func test_a_version_5_file_gets_r_b_and_i(t):
	_old_file({"craft": [{"key": KEY_K}]}, 5)
	t.eq([_main("turn"), _main("build_mode"), _main("backpack")], [{"key": KEY_R}, {"key": KEY_B}, {"key": KEY_I}], "")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()


# One of the new keys given to something else keeps all three where they were, so nothing lands on a key that's taken.
func test_a_version_5_file_with_b_taken_keeps_the_old_keys(t):
	_old_file({"craft": [{"key": KEY_B}], "backpack": [{"key": KEY_I}]}, 5)
	t.eq([_main("turn"), _main("build_mode"), _main("backpack"), _main("craft")], [{"key": KEY_T}, {"key": KEY_R}, {"key": KEY_I}, {"key": KEY_B}], "")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()


# The ones they'd set are left as they were set, and the rest move.
func test_a_version_5_file_with_turn_moved(t):
	_old_file({"turn": [{"key": KEY_J}]}, 5)
	t.eq([_main("turn"), _main("build_mode"), _main("backpack")], [{"key": KEY_J}, {"key": KEY_B}, {"key": KEY_I}], "")
	t.eq(Keys.clashes(), [], "nothing clashes")
	_done()
