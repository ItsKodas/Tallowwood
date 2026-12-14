class_name Walking
extends RefCounted

# Getting about on foot, round anything solid.

const SPEED := 3.6
# Half as wide as a person, for bumping into things.
const ELBOW := 0.28
const CLOSE := 0.001
# However long the window froze, nobody gets further than this in one go. Less than a cell, so nothing can be jumped.
const LONGEST_STEP := 0.3


static func step(spot: Vector2, direction: Vector2, seconds: float, blocked: Dictionary) -> Vector2:
	var move := (direction * SPEED * seconds).limit_length(LONGEST_STEP)
	for axis in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		var next := spot
		next[axis] += move[axis]
		if is_free(next, blocked):
			spot = next
		elif move[axis] > 0.0:
			spot[axis] = maxf(spot[axis], ceilf(spot[axis] + ELBOW - CLOSE) - ELBOW)
		elif move[axis] < 0.0:
			spot[axis] = minf(spot[axis], floorf(spot[axis] - ELBOW + CLOSE) + ELBOW)
	return spot


static func is_free(spot: Vector2, blocked: Dictionary) -> bool:
	var reach := ELBOW - CLOSE
	for corner in [Vector2(-reach, -reach), Vector2(reach, -reach), Vector2(-reach, reach), Vector2(reach, reach)]:
		var cell := Vector2i((spot + corner).floor())
		if blocked.has(cell) or not Plot.can_walk_on(cell):
			return false
	return true


# The nearest place to stand, for anyone something landed on.
static func way_out(spot: Vector2, blocked: Dictionary) -> Vector2:
	if is_free(spot, blocked):
		return spot
	var home := Vector2i(spot.floor())
	for far in range(1, 12):
		var free := Plot.cells(Rect2i(home, Vector2i.ONE).grow(far)).map(func(cell): return Vector2(cell) + Vector2.ONE * 0.5).filter(
			func(there): return is_free(there, blocked))
		if not free.is_empty():
			return free.reduce(func(best, there): return there if there.distance_to(spot) < best.distance_to(spot) else best)
	return Plot.START
