class_name Route
extends RefCounted

# A way to walk, the short way round anything solid, one corner after another, and walking it a step at a time. Walking to
# bed and build jobs both use it. It's all in tiles on the land, so turning the camera never changes it.

# This long without getting any nearer to the next corner, and I'm stuck.
const STUCK_SECONDS := 0.75
const ARRIVED := 0.02

var facing := 0.0

# Where I go, one corner after another, not counting where I started.
var _way: Array[Vector2] = []
var _stuck_for := 0.0
# How near I'd got to the next corner, last time I counted it as getting nearer.
var _nearest := INF
var _length := 0.0
var _ends_at := Vector2i.ZERO


# way starts where I am.
func _init(way: Array[Vector2]) -> void:
	for i in way.size() - 1:
		_length += way[i].distance_to(way[i + 1])
	_ends_at = Vector2i(way.back().floor())
	_way = way.duplicate()
	_way.pop_front()


# The quickest way to the middle of any of these tiles, {cell: anything}, or null if there's none.
static func find(from: Vector2, goals: Dictionary, blocked: Obstacles) -> Route:
	var cells: Variant = Plot.way(Vector2i(from.floor()), goals, blocked)
	if cells == null:
		return null
	return Route.new(straighten(from, cells, blocked))


# Straight to the furthest corner that can be walked to, then on from there. It starts where I am.
static func straighten(from: Vector2, cells: Array, blocked: Obstacles) -> Array[Vector2]:
	var all: Array[Vector2] = [from]
	for cell in cells:
		all.append(Vector2(cell) + Vector2.ONE * 0.5)
	var out: Array[Vector2] = [from]
	var at := 0
	while at < all.size() - 1:
		var next := all.size() - 1
		while next > at + 1 and not Arrival._is_clear(all[at], all[next], blocked):
			next -= 1
		at = next
		out.append(all[at])
	return out


# How far it is, along the way.
func length() -> float:
	return _length


# The tile it ends on.
func ends_at() -> Vector2i:
	return _ends_at


# Where I am after walking for this long.
func step(spot: Vector2, seconds: float, blocked: Obstacles) -> Vector2:
	var left := Walking.SPEED * seconds
	while left > 0.0 and not _way.is_empty():
		var to := _way[0]
		var far := spot.distance_to(to)
		if far > ARRIVED:
			facing = (to - spot).angle()
		if far <= left and Walking.is_free(to, blocked):
			spot = to
			left -= far
			_way.pop_front()
			_nearest = INF
			_stuck_for = 0.0
			continue
		spot = Walking.step(spot, (to - spot).normalized(), left / Walking.SPEED, blocked)
		# Measured from the last time I got a bit nearer, not from the last frame, which can be a very short step.
		var now := spot.distance_to(to)
		if now < _nearest - ARRIVED:
			_nearest = now
			_stuck_for = 0.0
		else:
			_stuck_for += seconds
		break
	return spot


func is_there() -> bool:
	return _way.is_empty()


func is_stuck() -> bool:
	return _stuck_for >= STUCK_SECONDS
