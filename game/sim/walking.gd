class_name Walking
extends RefCounted

# Getting about on foot, round anything solid.

const SPEED := 3.6
# With Shift held.
const STROLL := 1.75
# Half as wide as a person, for bumping into things.
const ELBOW := 0.28
const CLOSE := 0.001
# How fast someone's moved out of a vehicle's way, and how many seconds before it's there.
const NUDGE_SPEED := 3.4
const NUDGES_AHEAD := 0.5
# However long the window froze, nobody gets further than this in one go. Less than a cell, so nothing can be jumped.
const LONGEST_STEP := 0.3
# Clipping a corner by no more than this, someone walking straight at it goes round it. They look this far ahead to see
# it, and try this many ways round.
const SLIP := 0.2
const SLIP_LOOKS := 0.02
const SLIP_STEPS := 5
# No cars near.
const NO_CARS := []


static func step(spot: Vector2, direction: Vector2, seconds: float, blocked: Obstacles, speed := SPEED) -> Vector2:
	var move := _through_door(spot, (direction * speed * blocked.slowing(spot) * seconds).limit_length(LONGEST_STEP), blocked)
	var before := spot
	for axis in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		var next := spot
		next[axis] += move[axis]
		if _is_free_of_tiles(next, blocked):
			spot = next
		elif move[axis] != 0.0:
			spot = _up_against(spot, next, axis, blocked)
	spot = _slip(spot, before, move, blocked)
	var bodies := _bodies_near(spot, blocked)
	if bodies.is_empty():
		return spot
	var out := _round(spot, bodies, blocked)
	return out if is_free(out, blocked) else before


# Whatever's round or at an angle near a spot: [Box, round] for each.
static func _bodies_near(spot: Vector2, blocked: Obstacles) -> Array:
	var out := blocked.bodies_near(spot)
	for box: Box in blocked.boxes.values():
		out.append([box, 0.0])
	# Parked cars only from the tile they're on: no other car is within reach of anywhere on it.
	for space: int in blocked.car_near.get(Vector2i(spot.floor()), NO_CARS):
		out.append([blocked.car_boxes[space], 0.0])
	return out


# Out of anything round or at an angle, straight away from the side of it, so people slide along and round it.
static func _round(spot: Vector2, bodies: Array, blocked: Obstacles) -> Vector2:
	for again in 3:
		var is_clear := true
		for body in bodies:
			var nearest: Vector2 = body[0].nearest(spot)
			var far := spot.distance_to(nearest)
			var reach: float = body[1] + ELBOW
			if far < reach and far > 0.0:
				var out := nearest + (spot - nearest) / far * (reach + CLOSE)
				if not _is_free_of_tiles(out, blocked):
					return spot
				spot = out
				is_clear = false
		if is_clear:
			break
	return spot


# Walking straight at the very corner of something lined up with the tiles, or the end of a wall, goes round it instead of
# stopping dead: sideways, the shorter way, as far as it'd have gone ahead.
static func _slip(spot: Vector2, before: Vector2, move: Vector2, blocked: Obstacles) -> Vector2:
	var ahead := Vector2.AXIS_X if absf(move.x) >= absf(move.y) else Vector2.AXIS_Y
	var side := 1 - ahead
	if move[ahead] == 0.0 or absf(move[side]) > absf(move[ahead]) * 0.5 or absf(spot[ahead] - before[ahead]) > absf(move[ahead]) * 0.5:
		return spot
	var forward := spot
	forward[ahead] += signf(move[ahead]) * maxf(absf(move[ahead]), SLIP_LOOKS)
	if _is_free_of_tiles(forward, blocked):
		return spot
	for far in range(1, SLIP_STEPS + 1):
		var by := SLIP * far / SLIP_STEPS
		var ways := []
		for way in [-1.0, 1.0]:
			var there := forward
			there[side] += way * by
			if _is_free_of_tiles(there, blocked):
				ways.append(way)
		# Square on, it could go either way, so it doesn't.
		if ways.size() == 1:
			var out := spot
			out[side] += ways[0] * minf(by, move.length())
			return out if _is_free_of_tiles(out, blocked) else spot
		if ways.size() == 2:
			return spot
	return spot


# A doorway is barely wider than a person, so walking at one leads into the middle of it.
static func _through_door(spot: Vector2, move: Vector2, blocked: Obstacles) -> Vector2:
	if blocked.doors.is_empty():
		return move
	for axis in 2:
		var side := Vector2i.ZERO
		side[axis] = int(signf(move[axis]))
		var door := Edges.of_cell(Vector2i(spot.floor())) + side
		var middle := Edges.middle(door)
		if side[axis] != 0 and blocked.doors.has(door) and absf(middle[axis] - spot[axis]) < ELBOW + Edges.THIN + absf(move[axis]) + CLOSE:
			var out := move
			out[1 - axis] = clampf(middle[1 - axis] - spot[1 - axis], -move.length(), move.length())
			return out
	return move


# As far as it goes before whatever's in the way.
static func _up_against(spot: Vector2, next: Vector2, axis: int, blocked: Obstacles) -> Vector2:
	var way := signf(next[axis] - spot[axis])
	var stops := [ceilf(spot[axis] + ELBOW - CLOSE) - ELBOW if way > 0.0 else floorf(spot[axis] - ELBOW + CLOSE) + ELBOW]
	for wall in _walls_at(next, blocked):
		stops.append(wall.position[axis] - ELBOW if way > 0.0 else wall.end[axis] + ELBOW)
	var best := spot
	for stop in stops:
		var there := spot
		there[axis] = stop
		var gets := (there[axis] - spot[axis]) * way
		if gets > (best[axis] - spot[axis]) * way and gets <= absf(next[axis] - spot[axis]) and _is_free_of_tiles(there, blocked):
			best = there
	return best


# The walls someone standing here would be touching.
static func _walls_at(spot: Vector2, blocked: Obstacles) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if blocked.edges.is_empty():
		return out
	var body := Rect2(spot, Vector2.ZERO).grow(ELBOW - CLOSE)
	for x in range(floori(body.position.x * 2.0 - 1.0), ceili(body.end.x * 2.0 + 1.0) + 1):
		for y in range(floori(body.position.y * 2.0 - 1.0), ceili(body.end.y * 2.0 + 1.0) + 1):
			if blocked.edges.has(Vector2i(x, y)):
				var wall := Edges.rect(Vector2i(x, y))
				if wall.intersects(body):
					out.append(wall)
	return out


# Vehicles are as solid as anything when someone walks up to one. One that's coming moves them gently aside, off the road,
# from a moment before it gets there. was is where they stood before they walked to spot, and vehicles are from Highway.
static func round_vehicles(was: Vector2, spot: Vector2, seconds: float, vehicles: Array, blocked: Obstacles) -> Vector2:
	for one in vehicles:
		var box: Box = one.box
		# On the road it's a hit, not a nudge. See hit_by().
		# A car backing out has a negative speed: how fast is what counts.
		var fast := absf(one.speed)
		if spot.y < Plot.ROAD_EDGE and fast >= Rescue.HURTS_FROM:
			continue
		# In a car park, aside is out of the nearest long side of it, and one reversing sweeps ahead of its back.
		var off_road: bool = one.get("off_road", false)
		var aside_way := Vector2.DOWN
		if off_road:
			var side := signf((spot - box.middle).rotated(-box.angle).y)
			aside_way = Vector2.DOWN.rotated(box.angle) * (side if side != 0.0 else 1.0)
		if fast > 0.0:
			var ahead: float = fast * NUDGES_AHEAD
			var goes := Vector2.from_angle(box.angle) * (-1.0 if off_road and one.get("backwards", false) else 1.0)
			var all := Box.of(box.middle + goes * ahead / 2.0, box.half * 2.0 + Vector2(ahead, 0.0), box.angle)
			if all.far_from(spot) < ELBOW:
				spot = _steps_aside(spot, aside_way, seconds, blocked, box)
		var near := box.nearest(spot)
		var far := spot.distance_to(near)
		if far >= ELBOW:
			continue
		if box.far_from(was) >= ELBOW - CLOSE * 2.0 and far > 0.0:
			# Along the side of it.
			var out := near + (spot - near) / far * ELBOW
			spot = out if is_free(out, blocked) and box.far_from(out) >= ELBOW - CLOSE else was
		elif fast <= 0.0:
			# It stopped on them, or they came in beside it.
			spot = _steps_aside(spot, aside_way, seconds, blocked, box)
	return spot


# A step out of the way: out of the side they're nearer, or if there's no room to stand clear of the car on that side, out of
# the other. Whether there's room is worked out from the car, not from where they are, so they don't shuffle back and forth
# against a wall. If neither, any step that's free, else none.
static func _steps_aside(spot: Vector2, aside_way: Vector2, seconds: float, blocked: Obstacles, box: Box) -> Vector2:
	var across := (spot - box.middle).rotated(-box.angle).y
	for need_room in [true, false]:
		for way in [aside_way, -aside_way]:
			var aside: Vector2 = spot + way * NUDGE_SPEED * seconds
			if not is_free(aside, blocked):
				continue
			var goes := signf(way.rotated(-box.angle).y)
			var clear := maxf(box.half.y + ELBOW - goes * across, 0.0)
			if not need_room or is_free(spot + way * clear, blocked):
				return aside
	return spot


# Whichever of Highway's vehicles just ran into someone out on the road, or 0.
static func hit_by(spot: Vector2, vehicles: Array) -> int:
	if spot.y >= Plot.ROAD_EDGE:
		return 0
	for one in vehicles:
		if absf(one.speed) >= Rescue.HURTS_FROM and one.box.far_from(spot) < ELBOW:
			return one.id
	return 0


static func is_free(spot: Vector2, blocked: Obstacles) -> bool:
	return _is_free_of_tiles(spot, blocked) and not _bodies_near(spot, blocked).any(func(body): return body[0].far_from(spot) < body[1] + ELBOW - CLOSE)


static func _is_free_of_tiles(spot: Vector2, blocked: Obstacles) -> bool:
	var reach := ELBOW - CLOSE
	for corner in [Vector2(-reach, -reach), Vector2(reach, -reach), Vector2(-reach, reach), Vector2(reach, reach)]:
		var cell := Vector2i((spot + corner).floor())
		if blocked.is_solid(cell) or not blocked.can_wander_to(cell):
			return false
	return _walls_at(spot, blocked).is_empty()


# The nearest place to stand, for anyone something landed on, on this side of any wall if there is one.
static func way_out(spot: Vector2, blocked: Obstacles) -> Vector2:
	if is_free(spot, blocked):
		return spot
	# Just inside something round, like the stump left by a tree they were up against: the shortest way out of it.
	var pushed := _round(spot, _bodies_near(spot, blocked), blocked)
	if pushed != spot and is_free(pushed, blocked) and blocked.can_walk_on(Vector2i(pushed.floor())) and Edges.is_clear(spot, pushed, blocked.edges):
		return pushed
	var home := Vector2i(spot.floor())
	var furthest := 12
	for walls in [blocked.edges, {}]:
		for far in range(1, furthest):
			var free := Plot.cells(Rect2i(home, Vector2i.ONE).grow(far)).map(func(cell): return Vector2(cell) + Vector2.ONE * 0.5).filter(
				func(there): return blocked.can_walk_on(Vector2i(there.floor())) and is_free(there, blocked) and Edges.is_clear(spot, there, walls))
			if not free.is_empty():
				return free.reduce(func(best, there): return there if there.distance_to(spot) < best.distance_to(spot) else best)
	return Plot.START
