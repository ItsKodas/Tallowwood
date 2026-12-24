class_name Iso
extends RefCounted

# The fixed camera: which way it looks, how big a cell is on the screen, and where it may stop.
# It looks away from the highway, so the road crosses the bottom right of the screen with the land above it.
# At this slope the edges of the map's cells climb one pixel for every two across.

const SLOPE := PI / 6.0
# Build mode's top-down view looks straight down.
const TOP_DOWN := PI / 2.0
# Units of the map from the top of the screen to the bottom, about.
const VIEW_HEIGHT := 12.0
const RIGHT := Vector2(-1.0, -1.0) / sqrt(2.0)
const UP := Vector2(-1.0, 1.0) / sqrt(2.0)

# Eighths of a turn the camera can look from: the even ones from a corner, the odd ones straight on to a side.
const TURNS := 8
# Which of them the camera looks from, 0 to 7. RIGHT and UP above are the turn 0 directions.
static var turn := 0
# Where the camera really is, in eighths of a turn, which is partway between two while it glides round.
static var camera_turns := 0.0
# How steeply the camera looks down: SLOPE as we play, TOP_DOWN from above, or between while it glides.
static var slope := SLOPE
# How far round the camera is turned past turn, in quarter turns. From above at a corner view it's half of one back, an eighth of
# a whole turn, so the tiles are square to the screen; straight on to a side they already are, and it's 0. Everything that
# goes by which way the screen faces turns with it.
static var eighth := 0.0
# Which way I'm looking in first person (the console's fpv), or null for the camera I play with. See PixelScreen.look_out.
static var eyes: Variant = null


# Which way is right and up the screen on the map, at a turn (-1 is the current one).
static func right(at_turn := -1) -> Vector2:
	return RIGHT.rotated(angle(at_turn) + eighth * PI / 2.0)


static func up(at_turn := -1) -> Vector2:
	return UP.rotated(angle(at_turn) + eighth * PI / 2.0)


# Which way on the map is right of me, for what's heard: of the screen, or of me in first person.
static func heard_right() -> Vector2:
	return right() if eyes == null else Vector2(eyes.x.x, eyes.x.z).normalized()


# How far round the camera is from turn 0.
static func angle(at_turn := -1) -> float:
	return (turn if at_turn < 0 else at_turn) * TAU / TURNS


static func camera_basis(at_turn := -1) -> Basis:
	if at_turn < 0 and eyes != null:
		return eyes
	return camera_basis_at(turn if at_turn < 0 else at_turn)


# Partway round, while the camera glides from one turn to the next. The top of the screen is always the way ahead, which
# still says which way is up when the camera looks straight down.
static func camera_basis_at(turns: float, at_slope := slope, at_eighth := eighth) -> Basis:
	var ahead := UP.rotated(turns * TAU / TURNS + at_eighth * PI / 2.0)
	return Basis.looking_at(Vector3(ahead.x * cos(at_slope), -sin(at_slope), ahead.y * cos(at_slope)), Vector3(ahead.x, 0.0, ahead.y))


# A whole step on the map as it is at turn 0, turned with the camera, so it stays the same way round on the screen. A
# step can only turn by quarters, so straight on it turns as the corner view just before. For towards the camera,
# use nearer().
static func way(at_turn0: Vector2i, at_turn := -1) -> Vector2i:
	var out := at_turn0
	for i in posmod(turn if at_turn < 0 else at_turn, TURNS) / 2:
		out = Vector2i(-out.y, out.x)
	return out


# One step towards the camera: diagonal from a corner, (1, -1) at turn 0, which looks from high x and low y, and
# straight along a side from straight on.
static func nearer(at_turn := -1) -> Vector2i:
	var towards := -up(at_turn)
	return Vector2i(roundi(towards.x), roundi(towards.y))


# A way in the world as it is at turn 0, turned with the camera.
static func turned(at_turn0: Vector3, at_turn := -1) -> Vector3:
	return Basis(Vector3.UP, -angle(at_turn)) * at_turn0


# From keys or a stick, where y points down the screen, to a direction on the map.
static func map_direction(keys: Vector2) -> Vector2:
	return right() * keys.x - up() * keys.y


# Chosen so each cell is a whole number of pixels from a corner, and straight edges look the same all the way along.
# Straight on, cells alternate by a pixel across, but the camera still moves by whole pixels, so nothing crawls. Square to
# the screen from above, a cell is as many pixels across as a unit is.
static func pixels_per_unit(screen_height: int, view_height := VIEW_HEIGHT, is_square := false) -> float:
	if is_square:
		return maxf(roundf(screen_height / view_height), 3.0)
	return maxf(roundf(screen_height / view_height * sqrt(0.5)), 3.0) / sqrt(0.5)


# The nearest place the camera can look at without anything shimmering, and what's left over, in pixels right and down.
static func snap(spot: Vector3, each_unit: float, camera := camera_basis()) -> Dictionary:
	var seen := camera.inverse() * spot * each_unit
	var whole := Vector3(roundf(seen.x), roundf(seen.y), seen.z)
	return {"at": camera * (whole / each_unit), "left_over": Vector2(seen.x - whole.x, whole.y - seen.y)}
