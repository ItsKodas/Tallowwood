class_name DigHands
extends RefCounted

# Digging with the mouse, and hanging lanterns. MineHands has the deposits, and asks here for the rock itself.
#
# What I mean is the first tile of rock between me and the mouse, not the exact tile under it, as a wall near the camera's cut low and
# hard to be exact about. If it's further off than I can reach, I walk up to it. Held down, I swing till it gives way. If the mouse is past
# it I walk on into the gap and start on the next, along one straight line from where I began, so a tunnel's one long go. With the mouse on
# the tile itself I stay put, for widening a room. A go ends at a deposit, on breaking into somewhere old, or as one of the rocks across the way in goes, till the button's pressed again.
# The keys I walk with always win.
#
# The camera comes along with me, so as I walk a mouse nobody's touched slides over the rock. What it was on is only looked at as the button
# goes down and whenever the mouse is moved, and kept till then.

const DIG := "Hold click to dig"
const HANG_IT := "Click to hang the lantern"
const STAND_IT := "Click to stand the lantern here"
const TAKE_IT := "Take the lantern down"
const TAKE_FIRST := "Take the lantern down first"
const SHAFT := "%s broken into an old shaft."
const CAVERN := "%s broken into a cavern."
const POCKET := "%s broken into a hollow in the rock."
const CRACKED := "That's cracked it. Any pickaxe can clear the rest."
const MINE_OPEN := "The rocks are gone, and the mine's open!"
# As one of the rocks goes, by how many are still there.
const ROCKS_LEFT := {1: "Two down, one to go.", 2: "One down, two to go."}
const CART_EMPTIED := "%s took the ore out of the old cart."

# Before a go, how far past the mouse the rock can be and still be what I mean.
const NEAR_ENOUGH := 0.6
# A go this near to straight along the tiles is straight, in degrees, and one stays on its line till the mouse is this far off it.
const STRAIGHT := 13.0
const VEERS := 17.0
# With a tile gone, what the mouse is on now is still this near the way it was, in degrees, or I don't go on after it.
const STILL_ON := 30.0
# How near to straight up the screen a go is when I'd be in the way of what I'm digging, in degrees, and how far aside I keep then, which is as
# far as there's room for in a tunnel.
const UP_THE_SCREEN := 30.0
const ASIDE := 0.21
# Nearer than this the mouse is on me, and no way to go. It's less than how near I can stand to rock, or a wall I'm right up against
# couldn't be dug.
const ON_ME := 0.25
# Near enough to the middle of a tile, walking on.
const THERE := 0.07
# How far the mouse goes before it's been moved, and hasn't only shaken in my hand: a fifth of a tile, about.
const MOVES := 8.0
# Walking up to something and getting less far than this in this long, I can't get there.
const GETS_ON := 0.2
const GIVES_UP := 0.7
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
# As the mouse was last moved: {"pointer", "turn", "to"}, where it was in the window, which way round the camera was, and how far it was
# from me on the ground.
var _held := {}
# The rock that was on, with the floor between me and it as "open", till it's dug: see meant.
var _kept := {}
# There's nothing left to dig where the mouse is, till it's moved.
var _is_done := false
# The line a go's along: {"lead", "from", "way", "mouse"}, or {} before its first tile's down. lead is the floor on the way to where it starts,
# and mouse is which way the mouse was from me.
var _go := {}
# Where I last got on to, walking, and how long ago.
var _got_to := Vector2.ZERO
var _stuck_for := 0.0
# It's over till the button's let go.
var _is_spent := false
var _has_said := false


func _init(folks: Folks) -> void:
	_folks = folks


# Nothing's held down any more.
func let_go() -> void:
	_go = {}
	_held = {}
	_kept = {}
	_is_done = false
	_stuck_for = 0.0
	_is_spent = false
	_has_said = false
	walks = Vector2.ZERO


# Once a frame while the button isn't what's digging: only what I'd mean.
func look(at: Variant) -> void:
	walks = Vector2.ZERO
	meant = {} if at == null else first_rock(_folks.spot, _past(at))


# Once a frame while I'm digging. at is where the mouse is on the rock or the ground, or null, and pointer where it is in the window, or
# anything that stays the same for a key. Whether there's something to swing at.
func step(at: Variant, pointer: Vector2, seconds: float) -> bool:
	walks = Vector2.ZERO
	meant = {}
	if at == null or _is_spent:
		return false
	var to: Vector2 = at - _folks.spot
	# Once there's nothing left to dig there, the least nudge will do.
	var is_moved: bool = _held.is_empty() or _held.turn != Iso.turn or _folks.walking_keys() != Vector2.ZERO \
		or pointer.distance_to(_held.pointer) > (0.0 if _is_done else MOVES)
	if not _kept.is_empty() and Mine.is_floor(_kept.cell) and not _is_done:
		# It's given way. From here on it's a go, unless what it hid under the mouse is off some other way.
		if is_moved or rad_to_deg(absf(to.angle_to(_held.to))) < STILL_ON:
			_set_off(_kept.cell, _kept.open, to)
		else:
			_is_done = true
			return false
	if is_moved:
		_held = {"pointer": pointer, "turn": Iso.turn, "to": to}
		_kept = {}
		if not _go.is_empty() and rad_to_deg(absf(to.angle_to(_go.mouse))) > VEERS:
			_set_off(Vector2i(_folks.spot.floor()), [], to)
	if _held.to.length() < ON_ME:
		return false
	var found := {} if _go.is_empty() else _rock_in(_cells_on(to))
	if found.is_empty() and _kept.is_empty() and (is_moved or _go.is_empty()):
		# Widening a room, the mouse has gone on to a tile that the line misses.
		found = _rock_in(Mine.cells_along(_folks.spot, _past(at) if _go.is_empty() else at))
		if not found.is_empty():
			_go = {}
			_kept = found
			_held.to = to
	elif found.is_empty() and not _kept.is_empty() and Mine.is_rock(_kept.cell):
		found = _kept
	_is_done = found.is_empty()
	if _is_done:
		return false
	meant = {"cell": found.cell, "side": found.side}
	if not _go.is_empty() or can_dig() and not is_near():
		# Whatever's ahead, or I'd stop short of the end of a tunnel.
		_walk_on(found.open)
	if _is_stuck(seconds):
		_held = {}
	return can_dig() and is_near()


# Whether I've been walking and getting nowhere, so what I was walking up to can't be got to.
func _is_stuck(seconds: float) -> bool:
	if walks == Vector2.ZERO or is_near() or _folks.spot.distance_to(_got_to) > GETS_ON:
		_got_to = _folks.spot
		_stuck_for = 0.0
		return false
	_stuck_for += seconds
	if _stuck_for < GIVES_UP:
		return false
	_stuck_for = 0.0
	return true


# Whether what I mean is something a pickaxe gets through.
func can_dig() -> bool:
	return not meant.is_empty() and Mine.can_dig(meant.cell)


# Whether I can reach it from here, as the host will have it.
func is_near() -> bool:
	return not meant.is_empty() and is_in_reach(meant.cell) and Mine.can_reach_into(_folks.spot, meant.cell)


# Whether it's rock I'd be digging, or would be if I could, and not a deposit.
func is_rock() -> bool:
	return not meant.is_empty() and Mine.is_rock(meant.cell) and Mine.deposit_at(meant.cell) == Mine.NOWHERE


# I've broken into somewhere old or had one of the rocks across the way in down, or a friend has through what I was digging.
func broke_through() -> void:
	_is_spent = true
	_go = {}
	_kept = {}


# Why I can't dig what I mean, once for each time the button's pressed, or "". Walking on, it waits till I'm there.
func why_not() -> String:
	if _has_said or meant.is_empty() or can_dig() or walks != Vector2.ZERO:
		return ""
	_has_said = true
	return Digging.why_not_dig(meant.cell, _folks.spot)


# A go starts through a tile, the way the mouse is from me. lead is the floor on the way there.
func _set_off(cell: Vector2i, lead: Array[Vector2i], to: Vector2) -> void:
	_kept = {}
	var way := to.normalized()
	for axis: Vector2 in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
		if rad_to_deg(absf(way.angle_to(axis))) < STRAIGHT:
			_go = {"lead": lead, "from": Vector2(cell) + Vector2.ONE * 0.5, "way": axis, "mouse": to}
			return
	_go = {"lead": [] as Array[Vector2i], "from": _folks.spot, "way": way, "mouse": to}


# The tiles along the line of the go, as far as the mouse, which comes along with me.
func _cells_on(to: Vector2) -> Array[Vector2i]:
	for go in 2:
		var far: float = maxf((_folks.spot - _go.from).dot(_go.way) + to.length(), 0.0)
		var cells: Array[Vector2i] = _go.lead + Mine.cells_along(_go.from, _go.from + _go.way * far)
		var open: Array[Vector2i] = _rock_in(cells).get("open", cells)
		if Vector2i(_folks.spot.floor()) in cells or go == 1 or Mine.has_room_to(_folks.spot, open[-1]):
			return cells
		# Knocked off it, or walked off it with the keys: a new line from here.
		_set_off(Vector2i(_folks.spot.floor()), [], to)
	return []


# Going straight up the screen along the tiles, I'd stand right in front of the cracks, so I keep a little to one side. It's the same side
# all the way, so the walk's as straight as ever.
func _aside() -> Vector2:
	var into := -Vector2(meant.side)
	if _go.is_empty() or _go.way != into or rad_to_deg(absf(into.angle_to(Iso.up()))) > UP_THE_SCREEN:
		return Vector2.ZERO
	return into.orthogonal() * ASIDE


# The first rock along some tiles, the side it's come at from, and the floor before it: {"cell", "side", "open"}, or {}.
static func _rock_in(cells: Array[Vector2i]) -> Dictionary:
	var i := cells.find_custom(func(cell: Vector2i) -> bool: return Mine.is_rock(cell))
	return {"cell": cells[i], "side": cells[i - 1] - cells[i], "open": cells.slice(0, i)} if i > 0 else {}


# On to the middle of the last tile of floor before the rock: straight there with room to, or as far along the way there as there is.
func _walk_on(open: Array[Vector2i]) -> void:
	var next := _furthest(open)
	if next == Mine.NOWHERE:
		return
	var there := Vector2(next) + Vector2.ONE * 0.5 + (_aside() if next == open[-1] else Vector2.ZERO)
	if there.distance_to(_folks.spot) > THERE:
		walks = (there - _folks.spot).normalized()


# The furthest along a way that I can walk straight to, or the next along it if I'm on it with no room for that, or NOWHERE.
func _furthest(open: Array[Vector2i]) -> Vector2i:
	for i in range(open.size() - 1, -1, -1):
		if Mine.has_room_to(_folks.spot, open[i]):
			return open[i]
	var here := open.find(Vector2i(_folks.spot.floor()))
	return open[mini(here + 1, open.size() - 1)] if here >= 0 else Mine.NOWHERE


func _past(at: Vector2) -> Vector2:
	var to := at - _folks.spot
	return at + to.normalized() * NEAR_ENOUGH if to.length() >= ON_ME else at


# The first rock from a spot towards another: {"cell", "side"}, or {}.
static func first_rock(from: Vector2, to: Vector2) -> Dictionary:
	var found := _rock_in(Mine.cells_along(from, to))
	found.erase("open")
	return found


func _first_in_reach(from: Vector2, to: Vector2) -> Dictionary:
	var out := first_rock(from, to)
	return out if not out.is_empty() and is_in_reach(out.cell) else {}


func is_in_reach(cell: Vector2i) -> bool:
	return Plot.far_from(_folks.spot, Mine.takes_up(cell)) <= Digging.DIGS_WITHIN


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
	elif not Mine.is_floor(cell) or not is_in_reach(cell):
		return {}
	return {"cell": cell, "way": way, "why": Lanterns.why_not(Session.state, cell, way), "mark": mark}


# The lantern F takes down: the one in reach that's most in front of me, as {"lantern": its tile, "score"} (see MineHands.score), or {}.
func lantern_ahead() -> Dictionary:
	var best := {}
	var least := INF
	var all := Lanterns.all(Session.state)
	for cell in Lanterns.around(Session.state, _folks.spot, Digging.DIGS_WITHIN):
		var at := Lanterns.spot_of(cell, all[cell])
		var far := at.distance_to(_folks.spot)
		var score := MineHands.score(_folks.spot, _folks.facing, at)
		if score < least and is_in_reach(cell) and (far < BY_ME or rad_to_deg(absf(angle_difference(_folks.facing, (at - _folks.spot).angle()))) < TAKES_WITHIN) \
				and Mine.clear_line(_folks.spot, Vector2(cell) + Vector2.ONE * 0.5):
			least = score
			best = {"lantern": cell, "score": score}
	return best


# What breaking into somewhere is told as. into is which of Hill.HOLLOWS it was.
static func broke_in(by: String, breaks_in: int, into: int) -> String:
	return (CAVERN if into == Hill.CAVERN else SHAFT if breaks_in >= Hill.SHAFT_FROM else POCKET) % ("You've" if by == Session.me else by + " has")
