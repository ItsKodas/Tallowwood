class_name Clicks
extends RefCounted

# How many a click means, the same everywhere: Ctrl for 10, Shift for 100, and both for 1,000.

static var _at_press := 1

const HINT := "Ctrl for 10, Shift for 100, both for 1,000"


# 1 with neither held.
static func times() -> int:
	return (10 if Input.is_key_pressed(KEY_CTRL) else 1) * (100 if Input.is_key_pressed(KEY_SHIFT) else 1)


# Moving goods waits for the button to come up, but it's what was held as it went down that counts.
static func remember() -> void:
	_at_press = times()


static func at_press() -> int:
	return _at_press


# For moving goods. A plain click takes the whole stack, and the right button takes one.
static func of_stack(count: int, is_right: bool) -> int:
	return _at_press if _at_press > 1 or is_right else count
