class_name SmoothWalk
extends RefCounted

# Where to draw someone else. Their news arrives unevenly, so they're drawn a moment late, sliding
# between the places they were heard at.

const BEHIND_SECONDS := 0.12
# How quickly the drawing closes in on that. Hides the odd repeated or skipped place.
const SETTLE_SECONDS := 0.08

var _heard: Array[Dictionary] = []
var _drawn := {}


func is_known() -> bool:
	return not _heard.is_empty()


func hear(now: float, position: Vector2, facing: float) -> void:
	_heard.append({"at": now, "position": position, "facing": facing})


# The last place they were heard at, which the drawing hasn't caught up with yet.
func latest() -> Vector2:
	return _heard.back().position


# Starts the drawing from here, rather than from where it was first heard: for something already drawn, so it carries on
# from where it is.
func draw_from(position: Vector2, facing: float) -> void:
	_drawn = {"position": position, "facing": facing}


# Once a frame, after the first hear. Returns {position, facing}.
func step(now: float, seconds: float) -> Dictionary:
	var target := _place_at(now - BEHIND_SECONDS)
	if _drawn.is_empty():
		_drawn = target
	var share := 1.0 - exp(-seconds / SETTLE_SECONDS)
	_drawn = {
		"position": _drawn.position.lerp(target.position, share),
		"facing": lerp_angle(_drawn.facing, target.facing, share),
	}
	return _drawn


func _place_at(time: float) -> Dictionary:
	while _heard.size() > 1 and _heard[1].at <= time:
		_heard.pop_front()
	var from := _heard[0]
	if _heard.size() == 1 or time <= from.at:
		return {"position": from.position, "facing": from.facing}
	var share: float = (time - from.at) / (_heard[1].at - from.at)
	return {
		"position": from.position.lerp(_heard[1].position, share),
		"facing": lerp_angle(from.facing, _heard[1].facing, share),
	}
