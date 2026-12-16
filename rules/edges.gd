class_name Edges
extends RefCounted

# Names every place a piece of a building can go, in half tiles. The middle of a tile has two odd numbers, and an edge
# between two tiles has one, so both tiles call it the same. Two even numbers is a corner, where nothing goes.

# Half as thick as a wall.
const THIN := 0.08


static func of_cell(cell: Vector2i) -> Vector2i:
	return cell * 2 + Vector2i.ONE


static func cell_of(at: Vector2i) -> Vector2i:
	return Vector2i(at.x >> 1, at.y >> 1)


static func is_cell(at: Vector2i) -> bool:
	return at.x & 1 == 1 and at.y & 1 == 1


static func is_edge(at: Vector2i) -> bool:
	return (at.x + at.y) & 1 == 1


# For two tiles side by side.
static func between(a: Vector2i, b: Vector2i) -> Vector2i:
	return a + b + Vector2i.ONE


# Its two tiles, the one nearest 0, 0 first.
static func sides(edge: Vector2i) -> Array[Vector2i]:
	var high := cell_of(edge)
	return [high - (Vector2i.RIGHT if edge.x & 1 == 0 else Vector2i.DOWN), high]


static func around(cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for side in Plot.SIDES:
		out.append(of_cell(cell) + side)
	return out


# The edge of its tile that a spot is closest to.
static func nearest(spot: Vector2) -> Vector2i:
	var cell := Vector2i(spot.floor())
	var off := spot - Vector2(cell) - Vector2.ONE * 0.5
	var side := Vector2i(signi(roundi(signf(off.x))), 0) if absf(off.x) > absf(off.y) else Vector2i(0, 1 if off.y >= 0.0 else -1)
	return of_cell(cell) + side


static func middle(at: Vector2i) -> Vector2:
	return Vector2(at) / 2.0


# How much room a wall here takes up, with its corners.
static func rect(edge: Vector2i) -> Rect2:
	var along := Vector2(0.0, 0.5) if edge.x & 1 == 0 else Vector2(0.5, 0.0)
	var half := along + Vector2.ONE * THIN
	return Rect2(middle(edge) - half, half * 2.0)


# Whether a straight line gets from one spot to another without crossing a wall, or the very end of one.
static func is_clear(from: Vector2, to: Vector2, walls: Dictionary) -> bool:
	if walls.is_empty():
		return true
	for axis in 2:
		var low := minf(from[axis], to[axis])
		var high := maxf(from[axis], to[axis])
		for line in range(floori(low) + 1, ceili(high)):
			var crosses: float = lerpf(from[1 - axis], to[1 - axis], (line - from[axis]) / (to[axis] - from[axis]))
			for end in [-THIN, THIN]:
				var edge := Vector2i.ZERO
				edge[axis] = line * 2
				edge[1 - axis] = floori(crosses + end) * 2 + 1
				if walls.has(edge):
					return false
	return true
