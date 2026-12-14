class_name ArrowPlace
extends RefCounted

# Where my arrow goes. Over something in sight it points down at it. Otherwise it waits at the edge of the screen, on the
# way there from where I'm standing, and points that way.

# Room at the edge, so all of the arrow shows.
const INSET := 22.0
# An arrow and its icon have to fit above what they point at.
const HEADROOM := 84.0
# In chunky pixels, dark edges and all.
const ARROW := Vector2(13.0, 11.0)
const DIAGONAL := Vector2(11.0, 11.0)
const ICON := Vector2(13.0, 13.0)


# {tip, toward}: where the arrow's point is, and which of eight ways it points.
static func point(target: Vector2, me: Vector2, screen: Vector2) -> Dictionary:
	var room := Rect2(Vector2.ZERO, screen).grow(-INSET)
	if room.grow_side(SIDE_TOP, INSET - HEADROOM).has_point(target):
		return {"tip": target, "toward": Vector2.DOWN}
	var from := me.clamp(room.position, room.end)
	var way := target - from
	var share := 1.0
	for axis in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		if way[axis] != 0.0:
			var edge: float = room.end[axis] if way[axis] > 0.0 else room.position[axis]
			share = minf(share, (edge - from[axis]) / way[axis])
	var turn := snappedf(way.angle(), PI / 4.0)
	return {"tip": from + way * share, "toward": Vector2(roundf(cos(turn)), roundf(sin(turn)))}


# {arrow, icon}: where each is drawn. each is how big a chunky pixel is. The icon sits behind the arrow.
static func parts(tip: Vector2, toward: Vector2, each: float) -> Dictionary:
	var is_diagonal := toward.x != 0.0 and toward.y != 0.0
	var arrow := (DIAGONAL if is_diagonal else (ARROW if toward.y != 0.0 else Vector2(ARROW.y, ARROW.x))) * each
	var icon := ICON * each
	var middle := tip - toward * arrow / 2.0
	var behind := middle - toward * (arrow + icon) / 2.0
	return {"arrow": Rect2(middle - arrow / 2.0, arrow), "icon": Rect2(behind - icon / 2.0, icon)}
