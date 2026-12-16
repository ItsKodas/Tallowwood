class_name Box
extends RefCounted

# The room something takes up on the map when it isn't lined up with the tiles. angle goes clockwise, as turns do.

# Things can touch, and go over the edge of each other by this much.
const SLACK := 0.03

var middle := Vector2.ZERO
var half := Vector2.ZERO
var angle := 0.0


static func of(at: Vector2, size: Vector2, turned := 0.0) -> Box:
	var out := Box.new()
	out.middle = at
	out.half = size / 2.0
	out.angle = turned
	return out


static func of_rect(rect: Rect2) -> Box:
	return of(rect.get_center(), rect.size)


func corners() -> Array[Vector2]:
	var out: Array[Vector2] = []
	for way in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		out.append(middle + (half * way).rotated(angle))
	return out


# The nearest part of it to a spot, which is the spot itself if that's inside.
func nearest(spot: Vector2) -> Vector2:
	return middle + (spot - middle).rotated(-angle).clamp(-half, half).rotated(angle)


func far_from(spot: Vector2) -> float:
	return spot.distance_to(nearest(spot))


func overlaps(other: Box) -> bool:
	var apart := other.middle - middle
	for one: Box in [self, other]:
		for axis in [Vector2.RIGHT.rotated(one.angle), Vector2.DOWN.rotated(one.angle)]:
			if absf(apart.dot(axis)) >= _reach(axis) + other._reach(axis) - SLACK:
				return false
	return true


func _reach(axis: Vector2) -> float:
	return absf(Vector2.RIGHT.rotated(angle).dot(axis)) * half.x + absf(Vector2.DOWN.rotated(angle).dot(axis)) * half.y


# The tiles any of it is on.
func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for cell in around(0):
		if overlaps(of_rect(Rect2(cell, Vector2.ONE))):
			out.append(cell)
	return out


# Every tile that could be, and this many more each way.
func around(more: int) -> Array[Vector2i]:
	var reach := Vector2(_reach(Vector2.RIGHT), _reach(Vector2.DOWN))
	var from := Vector2i((middle - reach).floor()) - Vector2i.ONE * more
	return Plot.cells(Rect2i(from, Vector2i((middle + reach).floor()) + Vector2i.ONE * (more + 1) - from))
