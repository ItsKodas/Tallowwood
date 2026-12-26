extends "res://tests/helper.gd"

# Every action the game listens for, and how its key is written on a cap.

const DEFAULTS := {
	"move_up": [KEY_W], "move_left": [KEY_A], "move_down": [KEY_S], "move_right": [KEY_D], "walk": [KEY_SHIFT],
	"use_ahead": [KEY_SPACE], "use_facing": [KEY_F], "turn": [KEY_R], "place_freely": [KEY_SHIFT], "stop": [KEY_X], "eat": [KEY_T],
	"off_hand": [KEY_H], "private_seat": [KEY_G], "undo_string": [KEY_BACKSPACE],
	"backpack": [KEY_I], "craft": [KEY_C], "phone": [KEY_TAB, KEY_P], "phone_back": [KEY_BACKSPACE], "business": [KEY_Y], "map": [KEY_M], "build_mode": [KEY_B], "sleep": [KEY_Z],
	"turn_left": [KEY_Q], "turn_right": [KEY_E], "zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT], "zoom_in": [KEY_EQUAL, KEY_KP_ADD],
	"show_names": [KEY_N], "back_to_me": [KEY_SPACE], "top_down": [KEY_V],
	"next_kind": [KEY_TAB], "delete_picked": [KEY_DELETE], "pan_up": [KEY_UP], "pan_left": [KEY_LEFT], "pan_down": [KEY_DOWN],
	"pan_right": [KEY_RIGHT],
}


func _key(code: Key, shift := false, ctrl := false) -> InputEventKey:
	var out := InputEventKey.new()
	out.physical_keycode = code
	out.shift_pressed = shift
	out.ctrl_pressed = ctrl
	out.pressed = true
	return out


func test_every_action_is_in_the_input_map_with_its_defaults(t):
	var ids := Keys.ACTIONS.map(func(a): return a["id"])
	for n in range(1, 10):
		t.ok(ids.has("hotbar_%d" % n), "hotbar_%d is listed" % n)
	t.eq(ids.size(), DEFAULTS.size() + 10, "every action once (hotbar 1-9, expressions)")
	for action in Keys.ACTIONS:
		var id: String = action["id"]
		t.ok(InputMap.has_action(id), "%s is in the input map" % id)
		var got := []
		for event in InputMap.action_get_events(id):
			if event is InputEventKey:
				got.append(event.physical_keycode)
				t.eq(event.keycode, 0 as Key, "%s is read by position" % id)
			elif event is InputEventMouseButton:
				got.append(-event.button_index)
		var want := []
		if id.begins_with("hotbar_"):
			want = [KEY_1 + int(id.substr(7)) - 1]
		elif id == "expressions":
			want = [-MOUSE_BUTTON_MIDDLE]
		else:
			want = DEFAULTS[id]
		t.eq(got, want, "%s default" % id)


func test_walk_matches_by_position_with_shift_held(t):
	t.ok(_key(KEY_SHIFT, true).is_action("walk"), "Shift walks with Shift held")
	t.ok(_key(KEY_C, false, true).is_action("craft"), "Ctrl+C is still craft")


func test_number_row_shows_digits(t):
	t.eq(Keys.label({"key": KEY_2}), "2", "")
	t.eq(Keys.label({"key": KEY_MINUS}), "-", "")
	t.eq(Keys.label({"key": KEY_KP_ADD}), "Num+", "")


# Headless can't ask the keyboard what's printed: the US marks, never Minus or Equal.
func test_minus_and_equal_fall_back_to_marks(t):
	t.eq(Keys.label({"key": KEY_MINUS}), "-", "")
	t.eq(Keys.label({"key": KEY_EQUAL}), "=", "")
	t.ok(Keys._printable("-") and Keys._printable("="), "the font draws both")


func test_label_falls_back_to_us_name_for_letters_the_font_lacks(t):
	t.eq(Keys.label({"key": KEY_Q}), "Q", "")
	t.ok(not Keys._printable("ß"), "ß isn't drawn")
	t.ok(Keys._printable("Q"), "Q is drawn")


func test_mouse_labels(t):
	t.eq(Keys.label({"mouse": MOUSE_BUTTON_MIDDLE}), "Middle", "")
	t.eq(Keys.label({"mouse": MOUSE_BUTTON_XBUTTON1}), "Mouse 4", "")
	t.eq(Keys.label({"mouse": MOUSE_BUTTON_XBUTTON2}), "Mouse 5", "")


func test_parts(t):
	t.eq(Keys.part("use_facing", true), {"key": "Hold F"}, "")
	t.eq(Keys.part("use_facing"), {"key": "F"}, "")
	t.eq(Keys.walk_caps(), "WASD", "")


func test_action_for_respects_places(t):
	t.eq(Keys.action_for(_key(KEY_C), [Keys.ON_FOOT]), "craft", "")
	t.eq(Keys.action_for(_key(KEY_C), [Keys.BUILD]), "", "C does nothing in build mode")
	t.eq(Keys.action_for(_key(KEY_TAB), [Keys.BUILD]), "next_kind", "")
	t.eq(Keys.action_for(_key(KEY_TAB), [Keys.ON_FOOT]), "phone", "Tab is the phone on foot")
	t.eq(Keys.action_for(_key(KEY_P), [Keys.ON_FOOT]), "phone", "and so is P")
	t.eq(Keys.action_for(_key(KEY_I), [Keys.ON_FOOT]), "backpack", "I is the backpack")
	t.eq(Keys.action_for(_key(KEY_TAB), [Keys.MAP]), "", "Tab does nothing on the map")
