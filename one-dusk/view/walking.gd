class_name Walking
extends RefCounted

# Where people can walk, in map cells. Stations, benches and parked vehicles all fill whole cells.

const SPEED := 3.0
# Half as wide as a person, for bumping into things.
const ELBOW := 0.3
const CLOSE := 0.001
# However long the window froze, nobody gets further than this in one go. Less than a cell, so nothing can be jumped.
const LONGEST_STEP := 0.3
const SIDES := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
const START_SPOTS := [
	Vector2(12.5, 7.0), Vector2(14.0, 7.0), Vector2(12.5, 5.5), Vector2(15.5, 7.0), Vector2(14.0, 8.4), Vector2(12.5, 8.4),
	Vector2(15.5, 8.4), Vector2(17.0, 7.0), Vector2(17.0, 8.4), Vector2(18.5, 7.0),
]
const ROOM_EACH := 1.0


static func blocked_cells(view: Dictionary) -> Dictionary:
	var cells := {}
	for name in Layout.STATIONS:
		_fill(cells, Layout.STATIONS[name])
	for build in view.builds:
		if build.what == "bench":
			cells[build.cell] = true
	for vehicle in view.yard.vehicles:
		if vehicle.square > 0:
			_fill(cells, Rect2i(Layout.yard_cell(vehicle.square), Vector2i(vehicle.squares, 1)))
	return cells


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
		if blocked.has(cell) or not _is_on_the_map(cell):
			return false
	return true


# Every cell that can be reached from the middle of the kitchen.
static func open_ground(blocked: Dictionary) -> Dictionary:
	var start := Vector2i(START_SPOTS[0])
	var open := {start: true}
	var next := [start]
	for look in Tuning.GRID_WIDTH * Tuning.GRID_HEIGHT:
		if next.is_empty():
			break
		var cell: Vector2i = next.pop_back()
		for side in SIDES:
			var beside: Vector2i = cell + side
			if _is_on_the_map(beside) and not blocked.has(beside) and not open.has(beside):
				open[beside] = true
				next.append(beside)
	return open


# Something landed on them, or walled them in.
static func is_stuck(spot: Vector2, blocked: Dictionary, open: Dictionary) -> bool:
	return not is_free(spot, blocked) or not open.has(Vector2i(spot.floor()))


# The nearest spot they can walk away from.
static func way_out(spot: Vector2, blocked: Dictionary, open: Dictionary) -> Vector2:
	if not is_stuck(spot, blocked, open):
		return spot
	var nearest: Vector2 = START_SPOTS[0]
	for cell: Vector2i in open:
		var there := spot.clamp(Vector2(cell) + Vector2.ONE * ELBOW, Vector2(cell + Vector2i.ONE) - Vector2.ONE * ELBOW)
		if there.distance_squared_to(spot) < nearest.distance_squared_to(spot):
			nearest = there
	return nearest


# Where I should start. standing says where everyone who has picked a spot is. The rest pick in the crew's
# order, so people arriving together all come to the same answer on their own PCs.
static func start_for(me: String, crew: Array, standing: Dictionary) -> Vector2:
	var taken := standing.values()
	for player in crew:
		if player == me:
			break
		if not standing.has(player):
			taken.append(free_start(taken))
	return free_start(taken)


# The first spot with nobody on it.
static func free_start(others: Array) -> Vector2:
	for spot in START_SPOTS:
		if others.all(func(other): return spot.distance_to(other) >= ROOM_EACH):
			return spot
	return START_SPOTS[0]


static func _is_on_the_map(cell: Vector2i) -> bool:
	return Rect2i(0, 0, Tuning.GRID_WIDTH, Tuning.GRID_HEIGHT).has_point(cell)


static func _fill(cells: Dictionary, rect: Rect2i) -> void:
	for x in range(rect.position.x, rect.end.x):
		for y in range(rect.position.y, rect.end.y):
			cells[Vector2i(x, y)] = true
