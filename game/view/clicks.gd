class_name Clicks
extends RefCounted

# How many a click means, the same everywhere: Shift for 10, and Ctrl + Shift for 100.

const HINT := "Shift for 10, Ctrl + Shift for 100"


# 1 with neither held.
static func times() -> int:
	if not Input.is_key_pressed(KEY_SHIFT):
		return 1
	return 100 if Input.is_key_pressed(KEY_CTRL) else 10


# For moving goods. A plain click takes the whole stack, and the right button takes one.
static func of_stack(count: int, is_right: bool) -> int:
	return times() if times() > 1 or is_right else count
