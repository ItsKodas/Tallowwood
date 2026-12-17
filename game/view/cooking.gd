class_name Cooking
extends RefCounted

# What someone at a barbecue does with the tongs, so it isn't the same move over and over. They turn the food a few times,
# now and then flip something, and in between they stand and watch it or look about for a bit. It's only for looking at.
# Every PC picks the same moves in the same order for the same cook, whatever its frame rate, though each starts when it
# hears they're cooking, so they can be a moment apart, and anyone who joins midway sees them start again from a turn.

# How long one turn of the tongs takes, and how many come in a row.
const TURN_PACE := Vector2(0.7, 0.95)
const TURNS := Vector2i(1, 3)
const FLIP_PACE := 0.6
# How long they stand between, watching the food or looking about.
const WATCHES := Vector2(1.2, 3.2)
const LOOKS := Vector2(1.6, 3.0)
# After a pause, how likely a flip is instead of turning, and how likely a pause is looking about instead of watching.
const FLIPS := 0.3
const LOOKS_ABOUT := 0.35
# How far round they look, and which way they bend their head to watch.
const LOOKS_ROUND := 0.7
const WATCH_NOD := 0.2

# One of "turn", "flip", "watch" or "look".
var beat := ""
# How far through a turn or a flip, from 0 to 1.
var through := 0.0
# How long since this beat started.
var since := 0.0
var _left := 0.0
var _pace := 1.0
var _swings := 0
var _look_way := 1.0
var _luck := RandomNumberGenerator.new()


# seed is who's cooking, so every PC picks the same.
func _init(seed: int) -> void:
	_luck.seed = hash(seed)
	# They've just got there, so straight into turning the food.
	_turn()


func step(seconds: float) -> void:
	while seconds > 0.0:
		var used := minf(seconds, _left)
		_left -= used
		seconds -= used
		if is_moving():
			through = fposmod(through + used / _pace, 1.0)
		since += used
		if _left <= 0.0:
			var was := beat
			_next()
			if beat != was:
				since = 0.0
			# A swing that's just finished is all the way round, not part way into the next.
			through = 0.0


# Whether the tongs are going, as opposed to standing there.
func is_moving() -> bool:
	return beat in ["turn", "flip"]


# How they stand, as in Moves.
func pose() -> Dictionary:
	match beat:
		"turn":
			return Moves.swinging("tongs", through)
		"flip":
			return Moves.swinging("flip", through)
	return Moves.TONGS_HELD[beat].duplicate()


# Which way their head goes on top of the pose: [nod, look].
func head() -> Vector2:
	match beat:
		"watch":
			return Vector2(WATCH_NOD, 0.0)
		"look":
			# Round one way, a moment there, and back, smoothly.
			var part := 1.0 - _left / _pace
			return Vector2(-0.05, _look_way * LOOKS_ROUND * sin(clampf(part, 0.0, 1.0) * PI))
	return Vector2.ZERO


func _next() -> void:
	if is_moving():
		_swings -= 1
		if _swings > 0:
			_left = _pace
			return
		if _luck.randf() < LOOKS_ABOUT:
			beat = "look"
			_pace = _luck.randf_range(LOOKS.x, LOOKS.y)
			_look_way = -1.0 if _luck.randf() < 0.5 else 1.0
		else:
			beat = "watch"
			_pace = _luck.randf_range(WATCHES.x, WATCHES.y)
		_left = _pace
	elif _luck.randf() < FLIPS:
		beat = "flip"
		_pace = FLIP_PACE
		_swings = 1
		_left = _pace
	else:
		_turn()


func _turn() -> void:
	beat = "turn"
	_pace = _luck.randf_range(TURN_PACE.x, TURN_PACE.y)
	_swings = _luck.randi_range(TURNS.x, TURNS.y)
	_left = _pace
