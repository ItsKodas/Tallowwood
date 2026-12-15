class_name Iso
extends RefCounted

# The fixed camera: which way it looks, how big a cell is on the screen, and where it may stop.
# It looks away from the highway, so the road crosses the bottom right of the screen with the land above it.
# At this slope the edges of the map's cells climb one pixel for every two across.

const SLOPE := PI / 6.0
# Units of the map from the top of the screen to the bottom, about.
const VIEW_HEIGHT := 12.0
const RIGHT := Vector2(-1.0, -1.0) / sqrt(2.0)
const UP := Vector2(-1.0, 1.0) / sqrt(2.0)

# Quarter turns of the camera about the vertical, 0 to 3. RIGHT and UP above are the turn 0 directions.
static var turn := 0


# Which way is right and up the screen on the map, at a turn (-1 is the current one).
static func right(at_turn := -1) -> Vector2:
	return RIGHT.rotated(_angle(at_turn))


static func up(at_turn := -1) -> Vector2:
	return UP.rotated(_angle(at_turn))


static func _angle(at_turn: int) -> float:
	return (turn if at_turn < 0 else at_turn) * PI / 2.0


static func camera_basis(at_turn := -1) -> Basis:
	var ahead := up(at_turn)
	return Basis.looking_at(Vector3(ahead.x * cos(SLOPE), -sin(SLOPE), ahead.y * cos(SLOPE)))


# From keys or a stick, where y points down the screen, to a direction on the map.
static func map_direction(keys: Vector2) -> Vector2:
	return right() * keys.x - up() * keys.y


# Chosen so each cell is a whole number of pixels, and straight edges look the same all the way along.
static func pixels_per_unit(screen_height: int, view_height := VIEW_HEIGHT) -> float:
	return maxf(roundf(screen_height / view_height * sqrt(0.5)), 3.0) / sqrt(0.5)


# The nearest place the camera can look at without anything shimmering, and what's left over, in pixels right and down.
static func snap(spot: Vector3, each_unit: float) -> Dictionary:
	var camera := camera_basis()
	var seen := camera.inverse() * spot * each_unit
	var whole := Vector3(roundf(seen.x), roundf(seen.y), seen.z)
	return {"at": camera * (whole / each_unit), "left_over": Vector2(seen.x - whole.x, whole.y - seen.y)}
