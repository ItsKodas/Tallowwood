class_name GoalWords
extends RefCounted

# The words of my goal, for a few seconds when it changes. The arrow says the rest.

const SECONDS := 6.0

var _text := ""
var _left := 0.0


func hear(text: String) -> void:
	if text != _text:
		_text = text
		_left = SECONDS


# Only while they can be seen, so nobody misses a goal that changed while they were busy.
func step(seconds: float) -> void:
	_left = maxf(_left - seconds, 0.0)


func showing() -> String:
	return _text if _left > 0.0 else ""


# A new game.
func forget() -> void:
	_text = ""
	_left = 0.0
