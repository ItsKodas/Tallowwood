class_name Mine
extends RefCounted

# The old mine, as fixed data every PC has, like Town's: a yard in daylight, a timbered mouth, and a tunnel in that forks to two
# chambers. It's never in the shared state: what's been dug is state.mine (see Slabs). It's drawn at local cells 0..SIZE, and the
# host keeps people in it at OFFSET plus their place in it. Every cell inside SIZE is floor or rock.

const IN_MINE := "mine"
# Local cells, inside Plot.SIZE so the shader maps hold it.
const SIZE := Vector2i(56, 44)
# Further along than town, so nothing at the stop or in town is ever in reach.
const OFFSET := Vector2(2000.0, 0.0)
# Which way round the camera is as the mine opens. Up the screen is in, and every face shows (see FACES).
const TURN := 4

# The yard, in daylight.
const YARD := Rect2i(14, 27, 16, 9)
# Everything past the mouth, in the order it's walked: in, round the bend, then a way to each chamber.
const DRIFTS: Array[Rect2i] = [Rect2i(22, 20, 3, 7), Rect2i(25, 20, 6, 3), Rect2i(29, 14, 2, 6), Rect2i(31, 20, 5, 2)]
# By FACES' end.
const CHAMBERS: Array[Rect2i] = [Rect2i(25, 7, 8, 7), Rect2i(36, 17, 8, 7)]
# Underground from here in: the mouth's timbers stand along it, from MOUTH_FROM to MOUTH_TO.
const MOUTH_Y := 27.0
const MOUTH_FROM := 22.0
const MOUTH_TO := 25.0
# The lamp that's always lit, on the mouth's middle beam: a little out from the rock, so it lights the yard and the way in.
const MOUTH_LAMP := Vector2(23.5, 27.2)
# F here goes home. It stands off to one side, out of reach from the way in, so F there is never for this.
const SIGNPOST := Vector2(18.5, 29.0)
const POST := Vector2(0.16, 0.16)

# One for each player, nearest the mouth first, at least Taxi.LANDS_APART from each other and clear of the way in and the signpost.
const ARRIVES: Array[Vector2] = [
	Vector2(23.5, 31.0), Vector2(22.0, 31.0), Vector2(25.0, 31.0), Vector2(20.5, 31.0), Vector2(26.5, 31.0),
	Vector2(22.7, 32.5), Vector2(24.3, 32.5), Vector2(21.2, 32.5), Vector2(25.8, 32.5), Vector2(23.5, 34.0),
]

# Where a slab can be: at is the middle of its foot, against the wall, out the way it faces, into the chamber, and end the chamber.
# All are on the two walls the camera sees at TURN, and far enough from the corners that someone two tiles off can stand square on
# to one, and 60 degrees round to either side of it. A face is known by its place in this list, so it only ever grows at the end.
const FACES: Array[Dictionary] = [
	{"at": Vector2(27.5, 7.0), "out": Vector2(0.0, 1.0), "end": 0},
	{"at": Vector2(30.5, 7.0), "out": Vector2(0.0, 1.0), "end": 0},
	{"at": Vector2(33.0, 10.5), "out": Vector2(-1.0, 0.0), "end": 0},
	{"at": Vector2(38.5, 17.0), "out": Vector2(0.0, 1.0), "end": 1},
	{"at": Vector2(41.5, 17.0), "out": Vector2(0.0, 1.0), "end": 1},
	{"at": Vector2(44.0, 20.5), "out": Vector2(-1.0, 0.0), "end": 1},
]

# The old rails, cell by cell from the mouth: the way in, then on to each chamber.
static var RAILS: Array[Vector2i] = _rails()

static var _floor := {}
static var _layout := {}
static var _blocked: Obstacles = null


static func to_sim(local: Vector2) -> Vector2:
	return local + OFFSET


static func to_local(sim: Vector2) -> Vector2:
	return sim - OFFSET


static func is_mine_spot(sim: Vector2) -> bool:
	return Rect2(OFFSET, Vector2(SIZE)).has_point(sim)


# Somewhere to walk, the yard included.
static func is_floor(cell: Vector2i) -> bool:
	if _floor.is_empty():
		for rect: Rect2i in [YARD] + DRIFTS + CHAMBERS:
			for one in Plot.cells(rect):
				_floor[one] = true
	return _floor.has(cell)


# Solid. Past the mine's edge it's rock too, so no light gets out of it.
static func is_rock(cell: Vector2i) -> bool:
	return not is_floor(cell)


# Past the mouth, in the dark.
static func is_underground(spot: Vector2) -> bool:
	return spot.y < MOUTH_Y and is_floor(Vector2i(spot.floor()))


# Whether a line crosses no rock: what a light does, and whether someone can see a face. Both ends count, so one that's on a wall
# should be stepped off it first. A line through the very corner where two rocks meet doesn't get through.
static func clear_line(from: Vector2, to: Vector2) -> bool:
	var cell := Vector2i(from.floor())
	var last := Vector2i(to.floor())
	if is_rock(cell) or is_rock(last):
		return false
	var way := to - from
	var step := Vector2i(signi(last.x - cell.x), signi(last.y - cell.y))
	# How far along the line, from 0 to 1, until the next cell across and down, and how much further each one after is.
	var next := Vector2(INF, INF)
	var each := Vector2(INF, INF)
	for axis in 2:
		if step[axis] != 0:
			each[axis] = absf(1.0 / way[axis])
			next[axis] = (float(cell[axis] + (1 if step[axis] > 0 else 0)) - from[axis]) / way[axis]
	while cell != last:
		if is_equal_approx(next.x, next.y):
			if is_rock(cell + Vector2i(step.x, 0)) and is_rock(cell + Vector2i(0, step.y)):
				return false
			cell += step
			next += each
		else:
			var axis := 0 if next.x < next.y else 1
			# Rounding could step past the end.
			if cell[axis] == last[axis]:
				axis = 1 - axis
			cell[axis] += step[axis]
			next[axis] += each[axis]
		if is_rock(cell):
			return false
	return true


# In the stop's own format, for everything that draws a place: nothing's built here.
static func layout() -> Dictionary:
	if _layout.is_empty():
		_layout = {"floors": {}, "walls": {}, "roofs": {}, "builds": {}, "wild": {}, "soil": {}, "plans": {}, "wanted": {}, "strings": {}}
	return _layout


# What nobody can walk through: the rock, a ring of tiles round SIZE as Town.blocked has, and the signpost.
static func blocked() -> Obstacles:
	if _blocked == null:
		_blocked = Plot.blocked(layout())
		for cell in Plot.cells(Rect2i(Vector2i(-1, -1), SIZE + Vector2i(2, 2))):
			if is_rock(cell):
				_blocked.cells[cell] = true
		_blocked.add_box(-1, Box.of(SIGNPOST, POST))
	return _blocked


static func _rails() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(26, 20, -1):
		out.append(Vector2i(23, y))
	for x in range(23, 39):
		if not Vector2i(x, 21) in out:
			out.append(Vector2i(x, 21))
	for y in range(20, 10, -1):
		out.append(Vector2i(29, y))
	return out
