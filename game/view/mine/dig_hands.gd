class_name DigHands
extends RefCounted

# Digging with the mouse, and hanging lanterns. MineHands has the slabs, and asks here for the rock itself.
#
# What I mean is the first tile of rock between me and the mouse, not the exact tile under it, as a wall near the camera's cut low and
# hard to be exact about. If it's further off than I can reach, I walk up to it. Held down, I swing till it gives way. If the mouse is past it I walk on into the gap and start on the next, along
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
# How near to straight up the screen a go is when I'd be in the way of what I'm digging, in degrees, and how far aside I keep then, which is as
# far as there's room for in a tunnel.
const UP_THE_SCREEN := 30.0
const ASIDE := 0.21
# Nearer than this the mouse is on me, and no way to go.
const ON_ME := 0.35
# Near enough to the middle of a tile, walking on.
const THERE := 0.07
# How far ahead of me a key digs, instead of the mouse.
const KEY_AHEAD := 2.6
# How far round from the way I face a lantern can be and still be the one F takes down, in degrees.
const TAKES_WITHIN := 60.0
# One nearer than this I'm all but standing on, so it can be any way round.
const BY_ME := 0.7

# Which way a go's walking me on, or nothing. Folks walks me there when no keys are down.
var walks := Vector2.ZERO
# What I mean now: {"cell", "side"}, the rock and the side of it I'd hit, or {} for nothing. It may be further off than I can reach.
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
	meant = {} if at == null else first_rock(_folks.spot, _past(at))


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
	var i := _rock_in(cells)
	if i < 0 and not _go.is_empty():
		# Widening a room, the mouse has gone on to a tile that the line misses.
		cells = Mine.cells_along(_folks.spot, at)
		i = _rock_in(cells)
		if i > 0:
			_go = {}
	if i <= 0:
		return false
	meant = {"cell": cells[i], "side": cells[i - 1] - cells[i]}
	if not _go.is_empty() or can_dig() and not is_near():
		# Whatever's ahead, or I'd stop short of the end of a tunnel.
		_walk_on(cells.slice(0, i))
	return can_dig() and is_near()


# Whether what I mean is something a pickaxe gets through.
func can_dig() -> bool:
	return not meant.is_empty() and Mine.can_dig(meant.cell)


# Whether I can reach it from here.
func is_near() -> bool:
	return not meant.is_empty() and _is_in_reach(meant.cell)


# Whether it's rock I'd be digging, or would be if I could, and not a slab's.
func is_rock() -> bool:
	return not meant.is_empty() and Mine.kind(meant.cell) != Hill.SLAB


# Whether it's the slabs' own rock, with no slab on that side of it to work at.
func is_bare() -> bool:
	return not meant.is_empty() and Mine.kind(meant.cell) == Hill.SLAB and not _is_a_slab()


# Whether it's a slab that's there now, from in front.
func _is_a_slab() -> bool:
	for face in Mine.FACES.size():
		var about: Dictionary = Mine.FACES[face]
		var foot := Vector2i((about.at - about.out * 0.5).floor())
		if Vector2(meant.side) == about.out and Vector2(meant.cell - foot).length() <= 1.0:
			return not Slabs.at(Session.state, face).is_empty()
	return false


# A tile I was digging has given way. From here on it's a go.
func opened(at: Variant, breaks_in: int) -> void:
	if breaks_in > 0:
		_is_spent = true
		_go = {}
	elif _go.is_empty() and at != null:
		_set_off(at - _folks.spot)


# Why I can't dig what I mean, once for each time the button's pressed, or "". Walking on, it waits till I'm there.
func why_not() -> String:
	if _has_said or meant.is_empty() or can_dig() or walks != Vector2.ZERO:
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


# Going straight up the screen along the tiles, I'd stand right in front of the cracks, so I keep a little to one side. It's the same side
# all the way, so the walk's as straight as ever.
func _aside() -> Vector2:
	var into := -Vector2(meant.side)
	if _go.is_empty() or _go.way != into or rad_to_deg(absf(into.angle_to(Iso.up()))) > UP_THE_SCREEN:
		return Vector2.ZERO
	return into.orthogonal() * ASIDE


static func _rock_in(cells: Array[Vector2i]) -> int:
	return cells.find_custom(func(cell: Vector2i) -> bool: return Mine.is_rock(cell))


# On to the middle of the last tile of floor before the rock: straight there with room to, or by way of the middles of those between.
func _walk_on(open: Array[Vector2i]) -> void:
	var i := open.find(Vector2i(_folks.spot.floor()))
	if i < 0:
		return
	var next: Vector2i = open[-1] if Mine.has_room_to(_folks.spot, open[-1]) else open[mini(i + 1, open.size() - 1)]
	var there := Vector2(next) + Vector2.ONE * 0.5 + (_aside() if next == open[-1] else Vector2.ZERO)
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


# The lantern F takes down: the one in reach that's most in front of me, as {"lantern": its place, "score"} (see MineHands.score), or {}.
func lantern_ahead() -> Dictionary:
	var best := {}
	var least := INF
	var all := Lanterns.all(Session.state)
	for i: int in all:
		var cell := Hill.cell_of(i)
		var at := Lanterns.spot_of(i, all[i])
		var far := at.distance_to(_folks.spot)
		var score := MineHands.score(_folks.spot, _folks.facing, at)
		if score < least and _is_in_reach(cell) and (far < BY_ME or rad_to_deg(absf(angle_difference(_folks.facing, (at - _folks.spot).angle()))) < TAKES_WITHIN) \
				and Mine.clear_line(_folks.spot, Vector2(cell) + Vector2.ONE * 0.5):
			least = score
			best = {"lantern": i, "score": score}
	return best


# What breaking into somewhere is told as.
static func broke_in(by: String, breaks_in: int) -> String:
	return (SHAFT if breaks_in >= Hill.SHAFT_FROM else POCKET) % ("You've" if by == Session.me else by + " has")
