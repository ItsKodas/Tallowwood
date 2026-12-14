class_name Clicks
extends RefCounted

# How many a click means, the same everywhere: Shift for 10, and Ctrl + Shift for 100.

static var _at_press := 1

const HINT := "Shift for 10, Ctrl + Shift for 100"


# 1 with neither held.
static func times() -> int:
	if not Input.is_key_pressed(KEY_SHIFT):
		return 1
	return 100 if Input.is_key_pressed(KEY_CTRL) else 10


# Moving goods waits for the button to come up, but it's what was held as it went down that counts.
static func remember() -> void:
	_at_press = times()


static func at_press() -> int:
	return _at_press


# For moving goods. A plain click takes the whole stack, and the right button takes one.
static func of_stack(count: int, is_right: bool) -> int:
	return _at_press if _at_press > 1 or is_right else count
