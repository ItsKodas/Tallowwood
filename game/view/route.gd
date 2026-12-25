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
	var planning := Planning.new(from, goals, blocked)
	planning.look()
	return planning.route


# The same, worked out a bit each frame, so a long way never holds a frame up.
class Planning:
	# The way once it's over, or null if there's none.
	var route: Route = null
	# What was in the way when it began.
	var blocked: Obstacles
	var _search: Plot.Search
	var _from: Vector2
	var _all: Array[Vector2] = []
	# The corner it's got to, the tile it's seeing about going straight to, and how many parts of the way there are clear.
	var _at := 0
	var _next := 0
	var _parts := 0
	var _corners: Array[Vector2] = []


	func _init(from: Vector2, goals: Dictionary, in_the_way: Obstacles) -> void:
		blocked = in_the_way
		_from = from
		_search = Plot.Search.new(Vector2i(from.floor()), goals, in_the_way)


	# Goes on till it's over, or till this time (Time.get_ticks_usec). Gives whether it's over.
	func look(until := 1 << 62) -> bool:
		if not _search.look(until):
			return false
		if _search.found == null:
			return true
		if _all.is_empty():
			_all = Route._middles(_from, _search.found)
			_corners = [_from]
			_next = _all.size() - 1
		# As straighten does.
		while _at < _all.size() - 1:
			if Time.get_ticks_usec() >= until:
				return false
			if _next > _at + 1 and _parts < Arrival.PARTS:
				if Arrival.is_part_clear(_all[_at], _all[_next], blocked, _parts):
					_parts += 1
				else:
					_next -= 1
					_parts = 0
				continue
			_at = _next
			_corners.append(_all[_at])
			_next = _all.size() - 1
			_parts = 0
		route = Route.new(_corners)
		return true


# Straight to the furthest corner that can be walked to, then on from there. It starts where I am.
static func straighten(from: Vector2, cells: Array, blocked: Obstacles) -> Array[Vector2]:
	var all := _middles(from, cells)
	var out: Array[Vector2] = [from]
	var at := 0
	while at < all.size() - 1:
		var next := all.size() - 1
		while next > at + 1 and not Arrival._is_clear(all[at], all[next], blocked):
			next -= 1
		at = next
		out.append(all[at])
	return out


static func _middles(from: Vector2, cells: Array) -> Array[Vector2]:
	var out: Array[Vector2] = [from]
	for cell in cells:
		out.append(Vector2(cell) + Vector2.ONE * 0.5)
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
