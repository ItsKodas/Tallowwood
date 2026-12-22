class_name DigHands
extends RefCounted

# Digging with the mouse, and hanging lanterns. MineHands has the slabs, and asks here for the rock itself.
#
# What I mean is the first tile of rock between me and the mouse, not the exact tile under it, as a wall near the camera's cut low and
# hard to be exact about. Held down, I swing till it gives way. If the mouse is past it I walk on into the gap and start on the next, along
# one straight line from where I began, so a tunnel's one long go. With the mouse on the tile itself I stay put, for widening a room. A go
# ends at a slab, or on breaking into somewhere old, till the button's pressed again. The keys I walk with always win.

const DIG := "Hold click to dig"
const TOO_HARD := "Too hard to dig"
const HANG_IT := "Click to hang the lantern"
const STAND_IT := "Click to stand the lantern here"
const TAKE_IT := "Take the lantern down"
const SHAFT := "%s broken into an old shaft."
const POCKET := "%s broken into a hollow in the rock."

# Before a go, how far past the mouse the rock can be and still be what I mean.
const NEAR_ENOUGH := 0.6
# A go this near to straight along the tiles is straight, in degrees, and one stays on its line till the mouse is this far off it.
const STRAIGHT := 13.0
const VEERS := 17.0
# Nearer than this the mouse is on me, and no way to go.
const ON_ME := 0.35
# Near enough to the middle of a tile, walking on.
const THERE := 0.07
# How far ahead of me a key digs, instead of the mouse.
const KEY_AHEAD := 2.6
# How far round from the way I face a lantern can be and still be the one F takes down, in degrees.
const TAKES_WITHIN := 60.0

# Which way a go's walking me on, or nothing. Folks walks me there when no keys are down.
var walks := Vector2.ZERO
# What I mean now: {"cell", "side"}, the rock and the side of it I'd hit, or {} for nothing in reach.
var meant := {}

var _folks: Folks
# The line a go's along: {"from", "way", "mouse"}, or {} before its first tile's down. mouse is which way the mouse was from me.
var _go := {}
# It's over till the button's let go.
var _is_spent := false
var _has_said := false


func _init(folks: Folks) -> void:
	_folks = folks


# Nothing's held down any more.
func let_go() -> void:
	_go = {}
	_is_spent = false
	_has_said = false
	walks = Vector2.ZERO


# Once a frame while the button isn't what's digging: only what I'd mean.
func look(at: Variant) -> void:
	walks = Vector2.ZERO
	meant = {} if at == null else _first_in_reach(_folks.spot, _past(at))


# Once a frame while I'm digging. at is where the mouse is on the rock or the ground, or null. Whether there's something to swing at.
func step(at: Variant) -> bool:
	walks = Vector2.ZERO
	meant = {}
	if at == null or _is_spent:
		return false
	var to: Vector2 = at - _folks.spot
	if to.length() < ON_ME:
		return false
	if not _go.is_empty() and rad_to_deg(absf(to.angle_to(_go.mouse))) > VEERS:
		_set_off(to)
	var cells := _cells_to(at)
	var i := cells.find_custom(func(cell: Vector2i) -> bool: return Mine.is_rock(cell))
	if i < 0:
		return false
	if i > 0:
		meant = {"cell": cells[i], "side": cells[i - 1] - cells[i]}
	if not _go.is_empty() and Mine.can_dig(cells[i]):
		_walk_on(cells.slice(0, i))
	if not _is_in_reach(cells[i]):
		meant = {}
	return can_dig()


# Whether what I mean is something a pickaxe gets through.
func can_dig() -> bool:
	return not meant.is_empty() and Mine.can_dig(meant.cell)


# Whether it's rock I'd be digging, or would be if I could, and not a slab's.
func is_rock() -> bool:
	return not meant.is_empty() and Mine.kind(meant.cell) != Hill.SLAB


# A tile I was digging has given way. From here on it's a go.
func opened(at: Variant, breaks_in: int) -> void:
	if breaks_in > 0:
		_is_spent = true
		_go = {}
	elif _go.is_empty() and at != null:
		_set_off(at - _folks.spot)


# Why I can't dig what I mean, once for each time the button's pressed, or "".
func why_not() -> String:
	if _has_said or meant.is_empty() or can_dig():
		return ""
	_has_said = true
	return Digging.SLABS_COME if Mine.kind(meant.cell) == Hill.SLAB else Digging.TOO_HARD


func _set_off(to: Vector2) -> void:
	var way := to.normalized()
	var from := _folks.spot
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		if rad_to_deg(absf(way.angle_to(axis))) < STRAIGHT:
			way = axis
			from = from.floor() + Vector2.ONE * 0.5
	_go = {"from": from, "way": way, "mouse": to}


# The tiles from me to the mouse, or along the line of the go as far as that.
func _cells_to(at: Vector2) -> Array[Vector2i]:
	if _go.is_empty():
		return Mine.cells_along(_folks.spot, _past(at))
	var far: float = maxf((_folks.spot - _go.from).dot(_go.way), 0.0) + at.distance_to(_folks.spot)
	var cells := Mine.cells_along(_go.from, _go.from + _go.way * far)
	if not Vector2i(_folks.spot.floor()) in cells:
		# Knocked off it, or walked off it with the keys: a new line from here.
		_set_off(at - _folks.spot)
		cells = Mine.cells_along(_go.from, _go.from + _go.way * at.distance_to(_folks.spot))
	return cells


# On to the middle of the last tile of floor before the rock, by way of the middles of those between.
func _walk_on(open: Array[Vector2i]) -> void:
	var i := open.find(Vector2i(_folks.spot.floor()))
	if i < 0:
		return
	var there := Vector2(open[mini(i + 1, open.size() - 1)]) + Vector2.ONE * 0.5
	if there.distance_to(_folks.spot) > THERE:
		walks = (there - _folks.spot).normalized()


func _past(at: Vector2) -> Vector2:
	var to := at - _folks.spot
	return at + to.normalized() * NEAR_ENOUGH if to.length() >= ON_ME else at


# The first rock from a spot towards another, if it's in reach: {"cell", "side"}, or {}.
static func first_rock(from: Vector2, to: Vector2) -> Dictionary:
	var cells := Mine.cells_along(from, to)
	for i in range(1, cells.size()):
		if Mine.is_rock(cells[i]):
			return {"cell": cells[i], "side": cells[i - 1] - cells[i]}
	return {}


func _first_in_reach(from: Vector2, to: Vector2) -> Dictionary:
	var out := first_rock(from, to)
	return out if not out.is_empty() and _is_in_reach(out.cell) else {}


func _is_in_reach(cell: Vector2i) -> bool:
	return Plot.far_from(_folks.spot, Rect2i(cell, Vector2i.ONE)) <= Digging.DIGS_WITHIN


# Lanterns.

# Where the lantern in my hand would go with the mouse there: {"cell", "way", "why"} for the host, with the "mark" for DigLook, or {}.
func would_hang(at: Variant) -> Dictionary:
	if at == null:
		return {}
	var rock := _first_in_reach(_folks.spot, at)
	var cell := Vector2i((at as Vector2).floor())
	var way := Lanterns.STANDS
	var mark := {"cell": cell, "side": Vector2i.ZERO}
	if not rock.is_empty():
		cell = rock.cell + rock.side
		way = Plot.SIDES.find(-rock.side) + 1
		mark = rock
	elif not Mine.is_floor(cell) or not _is_in_reach(cell):
		return {}
	return {"cell": cell, "way": way, "why": Lanterns.why_not(Session.state, cell, way), "mark": mark}


# The lantern F takes down: the nearest in reach that I'm turned to, by its place, or -1.
func lantern_ahead() -> int:
	var best := -1
	var least := INF
	var all := Lanterns.all(Session.state)
	for i: int in all:
		var cell := Hill.cell_of(i)
		var at := Lanterns.spot_of(i, all[i])
		var far := at.distance_to(_folks.spot)
		if far < least and _is_in_reach(cell) and (far < 0.7 or rad_to_deg(absf(angle_difference(_folks.facing, (at - _folks.spot).angle()))) < TAKES_WITHIN) \
				and Mine.clear_line(_folks.spot, Vector2(cell) + Vector2.ONE * 0.5):
			least = far
			best = i
	return best


# What breaking into somewhere is told as.
static func broke_in(by: String, breaks_in: int) -> String:
	return (SHAFT if breaks_in >= Hill.SHAFT_FROM else POCKET) % ("You've" if by == Session.me else by + " has")
