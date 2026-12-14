class_name GoalMemory
extends RefCounted

# What the goals remember from one moment to the next: how long each piece of work has been waiting, so whoever has the
# job goes first, and whether the bell has had its mention today. Every PC works this out from what it sees.

const OWNER_GOES_FIRST := 10.0
const BELL_SECONDS := 10.0

# When each piece of work first wanted doing: {key: view.now}. See Goals.key().
var _since := {}
var _bell_day := 0
var _bell_until := 0.0


# My goal now. mine is what only this PC knows. See Hands.mine().
func goal(view: Dictionary, me: String, mine := {}) -> Dictionary:
	var waiting := Goals.waiting(view, mine)
	for key in _since.keys():
		# The clock goes back for a new game.
		if not waiting.has(key) or _since[key] > view.now:
			_since.erase(key)
	for key in waiting:
		_since.get_or_add(key, view.now)
	var out := Goals.goal(view, me, mine.merged({
		"waited": waiting.filter(func(key): return view.now - _since[key] >= OWNER_GOES_FIRST),
		"knows_the_bell": _bell_day == view.day and view.now > _bell_until,
	}))
	if out.get("ask", "") == "bell" and _bell_day != view.day:
		_bell_day = view.day
		_bell_until = view.now + BELL_SECONDS
	return out


# A new game.
func forget() -> void:
	_since.clear()
	_bell_day = 0
