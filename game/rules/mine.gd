class_name Mine
extends RefCounted

# The old mine: a yard in daylight with a track past it, a timbered mouth, and a hill behind them that people dig out themselves. The
# yard's fixed data every PC has, like Town's, and so is what the hill opens with: a tunnel in that forks to two chambers. The rest of
# the hill is this game's own, in state.mine.hill (see Hill), and use() has it here for everything that asks what's rock. It's drawn at
# local cells 0..SIZE, and the host keeps people in it at OFFSET plus their place in it. Every cell inside SIZE is floor or rock.

const IN_MINE := "mine"
# Local cells, inside Plot.SIZE so the shader maps hold it: the hill's (Hill.SIZE), then the yard's in front of it.
const SIZE := Vector2i(88, 67)
# Further along than town, so nothing at the stop or in town is ever in reach.
const OFFSET := Vector2(2000.0, 0.0)
# Which way round the camera is as the mine opens. Up the screen is in, and every face shows (see FACES).
const TURN := 4

# The yard, in daylight.
const YARD := Rect2i(34, 50, 16, 9)
# The gravel track along the front of it, which Wal's cab comes in on from the west and goes out on to the east. It runs on past both
# ends. A cattle grid across it either side of the yard is as far as anyone walks.
const TRACK := Rect2i(0, 59, 88, 4)
const GRIDS: Array[Rect2i] = [Rect2i(30, 59, 2, 4), Rect2i(52, 59, 2, 4)]
# Cabs drive along the track here, in the ruts, and between the rails of the grids.
const CAB_LANE := 60.05
# Where the cab home waits, nose east: in the yard, clear of the track, with room to turn in past the west grid, for another to stop
# behind it, and to be back on the track by the east one. The way to the mouth is between the two.
const RANK := Vector2(45.95, 57.95)
# What's open past the mouth before anyone digs, in the order it's walked: in, round the bend, then a way to each chamber.
const DRIFTS: Array[Rect2i] = [Rect2i(42, 43, 3, 7), Rect2i(45, 43, 6, 3), Rect2i(49, 37, 2, 6), Rect2i(51, 43, 5, 2)]
# By FACES' end.
const CHAMBERS: Array[Rect2i] = [Rect2i(45, 30, 8, 7), Rect2i(56, 40, 8, 7)]
# Underground from here in: the mouth's timbers stand along it, from MOUTH_FROM to MOUTH_TO.
const MOUTH_Y := 50.0
const MOUTH_FROM := 42.0
const MOUTH_TO := 45.0
# The lamp that's always lit, on the mouth's middle beam: a little out from the rock, so it lights the yard and the way in.
const MOUTH_LAMP := Vector2(43.5, 50.2)

# One for each player, by the cab, at least Taxi.LANDS_APART from each other.
const ARRIVES: Array[Vector2] = [
	Vector2(46.0, 56.3), Vector2(47.5, 56.3), Vector2(44.8, 55.6), Vector2(49.0, 56.3), Vector2(46.7, 54.9),
	Vector2(48.2, 54.9), Vector2(45.3, 54.2), Vector2(43.5, 56.3), Vector2(47.4, 53.5), Vector2(48.9, 53.5),
]

# Where a slab can be: at is the middle of its foot, against the wall, out the way it faces, into the chamber, and end the chamber.
# All are on the two walls the camera sees at TURN, and far enough from the corners that someone two tiles off can stand square on
# to one, and 60 degrees round to either side of it. A face is known by its place in this list, so it only ever grows at the end.
const FACES: Array[Dictionary] = [
	{"at": Vector2(47.5, 30.0), "out": Vector2(0.0, 1.0), "end": 0},
	{"at": Vector2(50.5, 30.0), "out": Vector2(0.0, 1.0), "end": 0},
	{"at": Vector2(53.0, 33.5), "out": Vector2(-1.0, 0.0), "end": 0},
	{"at": Vector2(58.5, 40.0), "out": Vector2(0.0, 1.0), "end": 1},
	{"at": Vector2(61.5, 40.0), "out": Vector2(0.0, 1.0), "end": 1},
	{"at": Vector2(64.0, 43.5), "out": Vector2(-1.0, 0.0), "end": 1},
]

# Further than any way out could be.
const FAR := 100000
# How far along the way out is looked at, for which way to point.
const LOOKS_ALONG := 6
const NOWHERE := Vector2i(-1, -1)
# How many tiles of rock off somewhere hollow can be heard from.
const HEARD_WITHIN := 3

# The old rails, cell by cell from the mouth: the way in, then on to each chamber.
static var RAILS: Array[Vector2i] = _rails()

# The hill as it is now: see Hill. which counts the ones there have been, so whatever's drawn knows it's of another.
static var which := 0
# How many times its floor has changed, for what's only worked out again when it has.
static var floors := 0
static var _hill := PackedByteArray()
# How many steps each tile of its floor is from the mouth, by the shortest way, or FAR if nobody can get there.
static var _steps := PackedInt32Array()
static var _layout := {}
static var _blocked: Obstacles = null


# This game's hill from now on, as the host made it or as I was sent it. An empty one is for being in no game: only what's always there.
static func use(hill: PackedByteArray) -> void:
	_hill = hill.duplicate() if hill.size() == Hill.SIZE.x * Hill.SIZE.y else Hill.blank()
	which += 1
	floors += 1
	_blocked = null
	_steps.resize(_hill.size())
	_steps.fill(FAR)
	var mouth: Array[Vector2i] = []
	for x in range(int(MOUTH_FROM), int(MOUTH_TO)):
		var cell := Vector2i(x, int(MOUTH_Y) - 1)
		_steps[Hill.at(cell)] = 1
		mouth.append(cell)
	_spread(mouth)


static func _have_one() -> void:
	if _hill.is_empty():
		use(PackedByteArray())


# These tiles have just been opened up. Only ever told of rock turning to floor, so everything's mended for those tiles alone.
static func open_up(cells: Array[Vector2i]) -> void:
	_have_one()
	floors += 1
	var next: Array[Vector2i] = []
	for cell in cells:
		_hill[Hill.at(cell)] = Hill.FLOOR
		if _blocked != null:
			_blocked.cells.erase(cell)
	for cell in cells:
		for way: Vector2i in Plot.SIDES:
			var beside := cell + way
			if Hill.has(beside) and _hill[Hill.at(beside)] == Hill.FLOOR and _steps[Hill.at(beside)] < FAR:
				next.append(beside)
	_spread(next)


# Works out the way to the mouth from here on: any tile that's nearer by one of these goes by it, and so on out.
static func _spread(next: Array[Vector2i]) -> void:
	var i := 0
	while i < next.size():
		var cell := next[i]
		i += 1
		var steps := _steps[Hill.at(cell)] + 1
		for way: Vector2i in Plot.SIDES:
			var beside := cell + way
			if Hill.has(beside) and _hill[Hill.at(beside)] == Hill.FLOOR and _steps[Hill.at(beside)] > steps:
				_steps[Hill.at(beside)] = steps
				next.append(beside)


# How many steps it is to the mouth from a tile, or FAR. The yard's none.
static func steps_out(cell: Vector2i) -> int:
	_have_one()
	if cell.y >= int(MOUTH_Y):
		return 0
	return _steps[Hill.at(cell)] if Hill.has(cell) else FAR


# The tile to walk straight at to get out from a spot underground: the furthest along the way there with room for a whole person to walk
# straight at the middle of it, so nobody's sent into a corner. With no room for that even to the next, it's the middle of the tile
# they're in. to is what it was a moment ago, which it only moves on from, so it never dithers between two ways. The way out ends in the
# yard. NOWHERE if they're not in the tunnels.
static func way_out(spot: Vector2, to := NOWHERE) -> Vector2i:
	var here := Vector2i(spot.floor())
	if not is_underground(spot) or steps_out(here) >= FAR:
		return NOWHERE
	var best := to if to != NOWHERE and steps_out(to) < steps_out(here) and has_room_to(spot, to) else here
	var next := best
	for i in LOOKS_ALONG:
		next = _next_out(next)
		if has_room_to(spot, next):
			best = next
	return best


# The tile beside this one that's a step nearer out, and past the mouth, the first of the yard.
static func _next_out(cell: Vector2i) -> Vector2i:
	if steps_out(cell) <= 1:
		return Vector2i(cell.x, int(MOUTH_Y) + 1)
	for way: Vector2i in Plot.SIDES:
		if steps_out(cell + way) < steps_out(cell):
			return cell + way
	return cell


# Whether someone at a spot can walk straight at the middle of a tile without catching an elbow on any rock: each corner of them gets there.
static func has_room_to(spot: Vector2, cell: Vector2i) -> bool:
	var there := Vector2(cell) + Vector2.ONE * 0.5
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		var off := corner * (Walking.ELBOW - 0.01)
		if not clear_line(spot + off, there + off):
			return false
	return true


# What the hill's made of at a tile (see Hill's kinds). Off the hill, and in front of it, nothing can be dug.
static func kind(cell: Vector2i) -> int:
	_have_one()
	if Hill.has(cell):
		return _hill[Hill.at(cell)]
	return Hill.FLOOR if is_floor(cell) else Hill.HARD


# How near a tile is to a hollow nobody's found: 1 right beside one, less further off, and 0 from past HEARD_WITHIN.
static func hollow_near(cell: Vector2i) -> float:
	var least := INF
	for off in Plot.cells(Rect2i(-Vector2i.ONE * HEARD_WITHIN, Vector2i.ONE * (HEARD_WITHIN * 2 + 1))):
		if kind(cell + off) == Hill.HOLLOW:
			least = minf(least, Vector2(off).length())
	return clampf(1.0 - (least - 1.0) / HEARD_WITHIN, 0.0, 1.0)


# Whether a tile's rock that a pickaxe gets through, and has floor on a side of it to swing from.
static func can_dig(cell: Vector2i) -> bool:
	return kind(cell) in Hill.SWINGS and Plot.SIDES.any(func(way: Vector2i) -> bool: return is_floor(cell + way))


static func to_sim(local: Vector2) -> Vector2:
	return local + OFFSET


static func to_local(sim: Vector2) -> Vector2:
	return sim - OFFSET


static func is_mine_spot(sim: Vector2) -> bool:
	return Rect2(OFFSET, Vector2(SIZE)).has_point(sim)


# Not rock: somewhere to walk, the yard included, and the track, all of it.
static func is_floor(cell: Vector2i) -> bool:
	if cell.y < int(MOUTH_Y):
		_have_one()
		return Hill.has(cell) and _hill[Hill.at(cell)] == Hill.FLOOR
	return YARD.has_point(cell) or TRACK.has_point(cell)


# Solid. Past the mine's edge it's rock too, so no light gets out of it.
static func is_rock(cell: Vector2i) -> bool:
	return not is_floor(cell)


# Past the mouth, in the dark.
static func is_underground(spot: Vector2) -> bool:
	return spot.y < MOUTH_Y and is_floor(Vector2i(spot.floor()))


# Every tile a line goes through, in order, each one beside the last. Through a corner it goes round by floor if it can.
static func cells_along(from: Vector2, to: Vector2) -> Array[Vector2i]:
	var cell := Vector2i(from.floor())
	var last := Vector2i(to.floor())
	var out: Array[Vector2i] = [cell]
	var way := to - from
	var step := Vector2i(signi(last.x - cell.x), signi(last.y - cell.y))
	while cell != last:
		var across := INF if cell.x == last.x else (cell.x + (1 if step.x > 0 else 0) - from.x) / way.x
		var down := INF if cell.y == last.y else (cell.y + (1 if step.y > 0 else 0) - from.y) / way.y
		if is_equal_approx(across, down):
			cell += Vector2i(step.x, 0) if is_floor(cell + Vector2i(step.x, 0)) or is_rock(cell + Vector2i(0, step.y)) else Vector2i(0, step.y)
		elif across < down:
			cell.x += step.x
		else:
			cell.y += step.y
		out.append(cell)
	return out


# Whether someone at a spot can get at a rock tile: there's a clear line to somewhere just off one of its sides.
static func can_reach_into(from: Vector2, cell: Vector2i) -> bool:
	for way: Vector2i in Plot.SIDES:
		if is_floor(cell + way):
			var face := Vector2(cell) + Vector2.ONE * 0.5 + Vector2(way) * 0.55
			for off: float in [0.0, -0.4, 0.4]:
				if clear_line(from, face + Vector2(way.y, way.x) * off):
					return true
	return false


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


# What nobody can walk through, as the hill is now (see open_up): the rock, a ring of tiles round SIZE as Town.blocked has, and the cattle grids.
static func blocked() -> Obstacles:
	if _blocked == null:
		_blocked = Plot.blocked(layout())
		for cell in Plot.cells(Rect2i(Vector2i(-1, -1), SIZE + Vector2i(2, 2))):
			if is_rock(cell):
				_blocked.cells[cell] = true
		for grid in GRIDS:
			for cell in Plot.cells(grid):
				_blocked.cells[cell] = true
	return _blocked


static func _rails() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(49, 43, -1):
		out.append(Vector2i(43, y))
	for x in range(43, 59):
		if not Vector2i(x, 44) in out:
			out.append(Vector2i(x, 44))
	for y in range(43, 33, -1):
		out.append(Vector2i(49, y))
	return out
