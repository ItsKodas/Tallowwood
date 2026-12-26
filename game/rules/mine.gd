class_name Mine
extends RefCounted

# The old mine: a yard in daylight with a track past it, a timbered mouth, and a hill behind them that people dig out themselves. The
# yard's fixed data every PC has, like Town's, and so is what the hill opens with: a tunnel in that forks to two chambers. The rest of
# the hill is this game's own, in state.mine.hill (see Hill), and use() has it here for everything that asks what's rock. The hill goes on
# for thousands of tiles to the left, the right and back, so cells go well below 0, and nothing here ever looks over all of it.
# The host keeps people in it at OFFSET plus their place in it.

const IN_MINE := "mine"
# The land in front of the hill, the yard's and the track's, as far as it's drawn.
const FRONT := Rect2i(0, 50, 88, 17)
# All the cells there are: the hill's, and on past the front of it.
const AREA := Rect2i(Hill.ALL.position, Vector2i(Hill.ALL.size.x, Hill.ALL.size.y + FRONT.size.y))
# Far enough down the map that all of it's clear of the stop and town, and near enough that a spot anywhere in it is still good to a
# thousandth of a tile.
const OFFSET := Vector2(0.0, 6000.0)
# Which way round the camera is as the mine opens. Up the screen is in.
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
# What there is past the mouth before anyone digs, though the first row of it's under the rocks (see Hill.FALLEN), in the order it's walked: in, round the bend, then a way to each chamber.
const DRIFTS: Array[Rect2i] = [Rect2i(42, 43, 3, 7), Rect2i(45, 43, 6, 3), Rect2i(49, 37, 2, 6), Rect2i(51, 43, 5, 2)]
const CHAMBERS: Array[Rect2i] = [Rect2i(45, 30, 8, 7), Rect2i(56, 40, 8, 7)]
# Underground from here in: the mouth's timbers stand along it, from MOUTH_FROM to MOUTH_TO.
const MOUTH_Y := 50.0
const MOUTH_FROM := 42.0
const MOUTH_TO := 45.0
# What's been left in the yard since the mine shut: a boarded-up hut, and an ore cart on its side.
const HUT := Rect2i(35, 50, 3, 2)
const CART := Rect2i(47, 51, 2, 1)
# The lamp on the mouth's middle beam, a little out from the rock, so it lights the yard and the way in once somebody's lit it.
const MOUTH_LAMP := Vector2(43.5, 50.2)

# One for each player, by the cab, at least Taxi.LANDS_APART from each other.
const ARRIVES: Array[Vector2] = [
	Vector2(46.0, 56.3), Vector2(47.5, 56.3), Vector2(44.8, 55.6), Vector2(49.0, 56.3), Vector2(46.7, 54.9),
	Vector2(48.2, 54.9), Vector2(45.3, 54.2), Vector2(43.5, 56.3), Vector2(47.4, 53.5), Vector2(48.9, 53.5),
]

# How far off a lump of ore there are flecks of it in the rock, in tiles.
const FLECKS_WITHIN := 2
# Further than any way out could be.
const FAR := 100000
# How far along the way out is looked at, for which way to point.
const LOOKS_ALONG := 6
# No tile there could ever be.
const NOWHERE := Vector2i(99999, 99999)
# How many tiles of rock off somewhere hollow can be heard from.
const HEARD_WITHIN := 3

# The old rails, cell by cell from the mouth: the way in, then on to each chamber.
static var RAILS: Array[Vector2i] = _rails()

# The hill as it is now: see Hill. which counts the ones there have been, so whatever's drawn knows it's of another.
static var which := 0
# How many times its floor has changed, for what's only worked out again when it has.
static var floors := 0
# The same for anything at all about its rock.
static var changes := 0
static var _hill := {}
# Which layer each tile of it is in: see Layers.
static var _layers := {}
# {tile: how many steps it is from the mouth, by the shortest way, or FAR if nobody can get there} for every tile of its floor, and no other.
static var _steps := {}
# The same to the nearest place the ore cart stops, the mouth among them (see Landings), or empty while the mouth is the only one.
static var _to_stop := {}
# {tile: true} for the winding house's shaft, which nobody walks over (see Winding).
static var _shaft := {}
# {tile: the first tile of the deposit it's part of} for every deposit with floor beside it, which all of shows. The rest are only rock, as far as
# anyone can tell.
static var _shown := {}
static var _layout := {}
static var _blocked: Obstacles = null


# This game's hill from now on, as the host made it or as I was sent it. An empty one is for being in no game: only what's always there.
static func use(hill: Dictionary, layers := {}) -> void:
	_hill = Hill.blank() if hill.is_empty() else hill.duplicate(true)
	_layers = layers.duplicate(true)
	which += 1
	floors += 1
	changes += 1
	if hill.is_empty():
		MineXray.is_on = false
	_steps.clear()
	_to_stop.clear()
	_shaft.clear()
	_shown.clear()
	for block: Vector2i in _hill:
		for cell in Hill.floor_in(block, _hill[block]):
			_steps[cell] = FAR
	# With rocks across it there's no way out by them.
	var ways_out: Array[Vector2i] = []
	for cell in mouth():
		if _steps.has(cell):
			_steps[cell] = 1
			ways_out.append(cell)
	_spread(ways_out, _steps)
	for block: Vector2i in _hill:
		for first in Hill.deposits_in(block, _hill[block]):
			_show_deposit(first)


static func _have_one() -> void:
	if _hill.is_empty():
		use({})


# A new block of the hill. The host's have just been made and are only rock and hollows, but one that's sent to someone who's just come in
# may have been dug. One that's here already may have been dug since, so it stays.
static func add_block(block: Vector2i, rock: PackedByteArray, layers := PackedByteArray()) -> void:
	_have_one()
	if _hill.has(block):
		return
	if not layers.is_empty():
		_layers[block] = layers
	_hill[block] = rock.duplicate()
	changes += 1
	var dug := Hill.floor_in(block, rock)
	if not dug.is_empty():
		open_up(dug)
	for first in Hill.deposits_in(block, rock):
		_show_deposit(first)


# These tiles have just been opened up. Only ever told of rock turning to floor, so everything's mended for those tiles alone.
static func open_up(cells: Array[Vector2i]) -> void:
	_have_one()
	floors += 1
	changes += 1
	for cell in cells:
		Hill.open_up(_hill, cell)
		_steps.get_or_add(cell, FAR)
		if not _to_stop.is_empty():
			_to_stop.get_or_add(cell, FAR)
		_shown.erase(cell)
	var next: Array[Vector2i] = []
	for cell in cells:
		if is_mouth(cell):
			_steps[cell] = 1
			next.append(cell)
	for cell in cells:
		for way: Vector2i in Plot.SIDES:
			var first := Deposits.first_of(_hill, cell + way)
			if first != NOWHERE and not _shown.has(first):
				_show_deposit(first)
	for cell in cells:
		for way: Vector2i in Plot.SIDES:
			if _steps.get(cell + way, FAR) < FAR:
				next.append(cell + way)
	_spread(next, _steps)
	if not _to_stop.is_empty():
		var by: Array[Vector2i] = []
		for cell in cells:
			for way: Vector2i in Plot.SIDES:
				if _to_stop.get(cell + way, FAR) < FAR:
					by.append(cell + way)
		_spread(by, _to_stop)


# Everywhere the ore cart stops but the mouth, by the tile it's at, and the winding house's shaft, or no tiles if nobody's found it. Told whenever either
# changes, after the hill.
static func stops_at(tiles: Array[Vector2i], shaft := Rect2i()) -> void:
	_have_one()
	floors += 1
	if shaft.has_area() and _shaft.is_empty():
		# The ways round it are longer than through it was.
		for cell in Plot.cells(shaft):
			_shaft[cell] = true
		for cell: Vector2i in _steps:
			_steps[cell] = FAR
		var ways_out: Array[Vector2i] = []
		for cell in mouth():
			if _steps.has(cell):
				_steps[cell] = 1
				ways_out.append(cell)
		_spread(ways_out, _steps)
		_to_stop.clear()
	if tiles.is_empty():
		_to_stop.clear()
		return
	if _to_stop.is_empty():
		_to_stop = _steps.duplicate()
	var next: Array[Vector2i] = []
	for cell in tiles:
		if _to_stop.get(cell, 0) > 1:
			_to_stop[cell] = 1
			next.append(cell)
	_spread(next, _to_stop)


static func is_in_shaft(cell: Vector2i) -> bool:
	return _shaft.has(cell)


# These tiles were a deposit, and are only rock now.
static func make_plain(cells: Array[Vector2i]) -> void:
	_have_one()
	changes += 1
	for cell in cells:
		Hill.make_it(_hill, cell, Hill.ROCK)
		_shown.erase(cell)


# Shows a deposit, if there's floor beside any of it. Nobody's told of quartz.
static func _show_deposit(first: Vector2i) -> void:
	var byte := Hill.kind_at(_hill, first)
	if Deposits.kind_of(byte) == Deposits.QUARTZ:
		return
	var cells := Plot.cells(Deposits.tiles(first, byte))
	if cells.any(func(cell: Vector2i) -> bool: return Plot.SIDES.any(func(way: Vector2i) -> bool: return is_floor(cell + way))):
		for cell in cells:
			_shown[cell] = first


# The first tile of the deposit that shows at a tile, or NOWHERE.
static func deposit_at(cell: Vector2i) -> Vector2i:
	_have_one()
	return _shown.get(cell, NOWHERE)


# Every deposit that shows, by its first tile.
static func deposits() -> Array[Vector2i]:
	_have_one()
	var out: Array[Vector2i] = []
	for cell: Vector2i in _shown:
		if _shown[cell] == cell:
			out.append(cell)
	return out


# How far a spot is from the nearest side of a deposit, in tiles.
static func far_from_deposit(spot: Vector2, first: Vector2i) -> float:
	return Plot.far_from(spot, Deposits.tiles(first, kind(first)))


# Where someone at a spot can see and get at a deposit, as near them as there is, or null if there's rock in the way of all of it.
static func way_to_deposit(from: Vector2, first: Vector2i) -> Variant:
	var tiles := Deposits.tiles(first, kind(first))
	var inside := Rect2(tiles).grow(-0.05)
	var nearest := from.clamp(inside.position, inside.end)
	if clear_line(from, nearest):
		return nearest
	var best: Variant = null
	for cell in Plot.cells(tiles):
		var middle := Vector2(cell) + Vector2.ONE * 0.5
		if (best == null or from.distance_to(middle) < from.distance_to(best)) and clear_line(from, middle):
			best = middle
	return best


# The deposit that shows within this far of a spot, by its first tile, for each there is.
static func deposits_by(spot: Vector2, within: float) -> Array[Vector2i]:
	_have_one()
	var out: Array[Vector2i] = []
	var from := Vector2i((spot - Vector2.ONE * within).floor())
	for cell in Plot.cells(Rect2i(from, Vector2i((spot + Vector2.ONE * within).floor()) - from + Vector2i.ONE)):
		var first: Vector2i = _shown.get(cell, NOWHERE)
		if first != NOWHERE and not first in out:
			out.append(first)
	return out


# Works out the way to the mouth from here on: any tile that's nearer by one of these goes by it, and so on out.
static func _spread(next: Array[Vector2i], steps_to: Dictionary) -> void:
	var i := 0
	while i < next.size():
		var cell := next[i]
		i += 1
		var steps: int = steps_to[cell] + 1
		for way: Vector2i in Plot.SIDES:
			if steps_to.get(cell + way, 0) > steps and not _shaft.has(cell + way):
				steps_to[cell + way] = steps
				next.append(cell + way)


# How many steps it is to the mouth from a tile, or FAR. The yard's none.
static func steps_out(cell: Vector2i) -> int:
	_have_one()
	if cell.y >= int(MOUTH_Y):
		return 0
	return _steps.get(cell, FAR)


# The same to the nearest place the ore cart stops, and whether that's a landing and not the mouth.
static func steps_to_stop(cell: Vector2i) -> int:
	return steps_out(cell) if _to_stop.is_empty() or cell.y >= int(MOUTH_Y) else _to_stop.get(cell, FAR)


static func is_by_landing(cell: Vector2i) -> bool:
	return steps_to_stop(cell) < steps_out(cell)


# The tile to walk straight at to get out from a spot underground, or to a landing if one's nearer: the furthest along the way there with room for a whole person to walk
# straight at the middle of it, so nobody's sent into a corner. With no room for that even to the next, it's the middle of the tile
# they're in. to is what it was a moment ago, which it only moves on from, so it never dithers between two ways. The way out ends in the
# yard. NOWHERE if they're not in the tunnels.
static func way_out(spot: Vector2, to := NOWHERE) -> Vector2i:
	var here := Vector2i(spot.floor())
	if not is_underground(spot) or steps_to_stop(here) >= FAR:
		return NOWHERE
	var best := to if to != NOWHERE and _is_on_the_way(here, to) and has_room_to(spot, to) else here
	var next := best
	for i in LOOKS_ALONG:
		next = _next_out(next)
		if has_room_to(spot, next):
			best = next
	return best


# Whether going by one tile's about as short a way to the nearest stop from another as there is. Past halfway between two stops the one behind is still in
# plain sight and only a few steps off, and nobody should be sent back to it.
static func _is_on_the_way(here: Vector2i, to: Vector2i) -> bool:
	return steps_to_stop(to) < steps_to_stop(here) and absi(to.x - here.x) + absi(to.y - here.y) + steps_to_stop(to) <= steps_to_stop(here) + 2


# The tile beside this one that's a step nearer out, and past the mouth, the first of the yard.
static func _next_out(cell: Vector2i) -> Vector2i:
	if steps_to_stop(cell) <= 1:
		return Vector2i(cell.x, int(MOUTH_Y) + 1) if is_mouth(cell) else cell
	for way: Vector2i in Plot.SIDES:
		if steps_to_stop(cell + way) < steps_to_stop(cell):
			return cell + way
	return cell


# Whether someone at a spot can walk straight at the middle of a tile without catching an elbow on any rock: each corner of them gets there.
static func has_room_to(spot: Vector2, cell: Vector2i) -> bool:
	var there := Vector2(cell) + Vector2.ONE * 0.5
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		var off := corner * (Walking.ELBOW - 0.01)
		if not clear_line(spot + off, there + off, true):
			return false
	return true


# How many steps' walk it is from one tile to every other that's within so many, over floor anyone can walk on: {tile: steps}.
static func steps_from(cell: Vector2i, most: int) -> Dictionary:
	_have_one()
	var out := {cell: 0}
	var next: Array[Vector2i] = [cell]
	var i := 0
	while i < next.size():
		var here := next[i]
		i += 1
		if out[here] >= most:
			continue
		for way: Vector2i in Plot.SIDES:
			var there := here + way
			if not out.has(there) and is_floor(there) and not _shaft.has(there):
				out[there] = out[here] + 1
				next.append(there)
	return out


# The tile to walk straight at from a spot to get to where steps (see steps_from) were counted from, as way_out does for the way out, or NOWHERE if it's
# not among them.
static func way_to(spot: Vector2, steps: Dictionary) -> Vector2i:
	var next := Vector2i(spot.floor())
	if not steps.has(next):
		return NOWHERE
	var best := next
	for i in LOOKS_ALONG:
		for way: Vector2i in Plot.SIDES:
			if steps.get(next + way, FAR) < steps[next]:
				next += way
				break
		if has_room_to(spot, next):
			best = next
	return best


# What the hill's made of at a tile (see Hill's kinds), as far as anyone's told: quartz is only rock. Past the end of it, and in front of it,
# nothing can be dug.
static func kind(cell: Vector2i) -> int:
	if is_floor(cell):
		return Hill.FLOOR
	var out := Hill.kind_at(_hill, cell)
	return Hill.ROCK if out >= Deposits.PART and out != Hill.FALLEN and is_quartz(Deposits.first_of(_hill, cell)) else out


# The three tiles just inside the mouth, where the rocks came down: see Hill.FALLEN.
static func mouth() -> Array[Vector2i]:
	return Plot.cells(Rect2i(int(MOUTH_FROM), int(MOUTH_Y) - 1, int(MOUTH_TO - MOUTH_FROM), 1))


static func is_mouth(cell: Vector2i) -> bool:
	return cell.y == int(MOUTH_Y) - 1 and cell.x >= int(MOUTH_FROM) and cell.x < int(MOUTH_TO)


# Whether nobody can get in at all, with all three rocks still there. One gone's enough to squeeze past.
static func is_shut() -> bool:
	return mouth().all(is_fallen)


# Whether there's still one of those rocks on a tile.
static func is_fallen(cell: Vector2i) -> bool:
	return is_mouth(cell) and kind(cell) == Hill.FALLEN


# Whether it's the yard right in front of one of them, which it's spilled out over: solid as long as the rock's there.
static func is_spill(cell: Vector2i) -> bool:
	return cell.y == int(MOUTH_Y) and is_fallen(cell + Vector2i.UP)


# What a tile of rock takes up, for how near someone is to it: one of those takes in where it's spilled to.
static func takes_up(cell: Vector2i) -> Rect2i:
	return Rect2i(cell, Vector2i(1, 2) if is_fallen(cell) else Vector2i.ONE)


# Whether a deposit's quartz, from its first tile.
static func is_quartz(first: Vector2i) -> bool:
	return first != NOWHERE and Deposits.kind_of(Hill.kind_at(_hill, first)) == Deposits.QUARTZ


# The first tile of the quartz a tile's part of, or NOWHERE. Only the host asks.
static func quartz_at(cell: Vector2i) -> Vector2i:
	var first := Deposits.first_of(_hill, cell)
	return first if is_quartz(first) else NOWHERE


# The same for all of a stretch at once, as a picture for the shaders (see Hill.picture), with the yard and the track as floor. A deposit
# that shows is floor there too, as light gets over it (see DepositLook), and one that doesn't is only rock.
static func picture(rect: Rect2i) -> Image:
	_have_one()
	var out := Hill.picture(_hill, rect)
	for open: Rect2i in [YARD, TRACK]:
		out.fill_rect(Rect2i(open.position - rect.position, open.size), Hill.kind_dot(Hill.FLOOR))
	for first in Hill.deposits_within(_hill, rect):
		var tiles := Deposits.tiles(first, Hill.kind_at(_hill, first))
		out.fill_rect(Rect2i(tiles.position - rect.position, tiles.size), Hill.kind_dot(Hill.FLOOR if _shown.has(first) else Hill.ROCK))
	return out


# Where flecks of ore show in the rock, over a stretch, as a picture for mine_ground.gdshader with a dot a tile: which of Deposits' kinds is
# near there and 1, out of 255, or 0. Nobody's told of quartz.
static func flecks(rect: Rect2i) -> Image:
	_have_one()
	var out := Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_R8)
	for first in Hill.deposits_within(_hill, rect.grow(FLECKS_WITHIN + 2)):
		var byte := Hill.kind_at(_hill, first)
		if Deposits.kind_of(byte) != Deposits.QUARTZ:
			var over := Deposits.tiles(first, byte).grow(FLECKS_WITHIN)
			over.position -= rect.position
			out.fill_rect(over.intersection(Rect2i(Vector2i.ZERO, rect.size)), Hill.kind_dot(Deposits.kind_of(byte) + 1))
	return out


# Which layer of the hill a tile's in: see Layers.
static func layer(cell: Vector2i) -> int:
	return Layers.at(_layers, cell)


# The same over a stretch, as a picture for mine_ground.gdshader with a dot a tile.
static func layers_picture(rect: Rect2i) -> Image:
	return Hill.blocks_picture(_layers, rect, Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_R8))


# How near a tile is to a hollow nobody's found: 1 right beside one, less further off, and 0 from past HEARD_WITHIN.
static func hollow_near(cell: Vector2i) -> float:
	var least := INF
	for off in Plot.cells(Rect2i(-Vector2i.ONE * HEARD_WITHIN, Vector2i.ONE * (HEARD_WITHIN * 2 + 1))):
		if kind(cell + off) in Hill.HOLLOWS:
			least = minf(least, Vector2(off).length())
	return clampf(1.0 - (least - 1.0) / HEARD_WITHIN, 0.0, 1.0)


# Whether a tile's rock that a pickaxe gets through, and has floor on a side of it to swing from.
static func can_dig(cell: Vector2i) -> bool:
	return kind(cell) in Hill.DUG and Plot.SIDES.any(func(way: Vector2i) -> bool: return is_floor(cell + way))


static func to_sim(local: Vector2) -> Vector2:
	return local + OFFSET


static func to_local(sim: Vector2) -> Vector2:
	return sim - OFFSET


static func is_mine_spot(sim: Vector2) -> bool:
	return Rect2(AREA).has_point(to_local(sim))


# Not rock: somewhere to walk, the yard included, and the track, all of it.
static func is_floor(cell: Vector2i) -> bool:
	if cell.y < int(MOUTH_Y):
		_have_one()
		return _steps.has(cell)
	return YARD.has_point(cell) or TRACK.has_point(cell)


# Solid. Where nobody's been near it's rock too, so no light gets out there.
static func is_rock(cell: Vector2i) -> bool:
	return not is_floor(cell)


# Somewhere light and a look get over: floor, or a deposit that shows, which is lower than anyone's eyes. Nobody walks over one.
static func is_open(cell: Vector2i) -> bool:
	return is_floor(cell) or _shown.has(cell)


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
# should be stepped off it first. A line through the very corner where two rocks meet doesn't get through. It goes over a deposit, but for
# somebody walking.
static func clear_line(from: Vector2, to: Vector2, is_walking := false) -> bool:
	var cell := Vector2i(from.floor())
	var last := Vector2i(to.floor())
	if _stops(cell, is_walking) or _stops(last, is_walking):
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
		# At a corner. One it ends on isn't gone past, so it's only gone round to the side it's still to get to.
		if is_equal_approx(next.x, next.y) and cell.x != last.x and cell.y != last.y:
			if _stops(cell + Vector2i(step.x, 0), is_walking) and _stops(cell + Vector2i(0, step.y), is_walking):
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
		if _stops(cell, is_walking):
			return false
	return true


static func _stops(cell: Vector2i, is_walking: bool) -> bool:
	return is_rock(cell) and (is_walking or not _shown.has(cell)) or is_walking and (is_spill(cell) or _shaft.has(cell))


# In the stop's own format, for everything that draws a place: nothing's built here.
static func layout() -> Dictionary:
	if _layout.is_empty():
		_layout = {"floors": {}, "walls": {}, "roofs": {}, "builds": {}, "wild": {}, "soil": {}, "plans": {}, "wanted": {}, "strings": {}}
	return _layout


# What nobody can walk through, as the hill is now: the rock, the cattle grids, and what's in the yard.
static func blocked() -> Obstacles:
	if _blocked == null:
		_blocked = InTheWay.new()
		for grid: Rect2i in GRIDS + [HUT, CART, Landings.MOUTH_CART, Landings.MOUTH_BENCH_ON]:
			for cell in Plot.cells(grid):
				_blocked.cells[cell] = true
	return _blocked


# There's far too much rock to list, so it's asked about a tile at a time, and the hill goes far past where the stop's land would end.
class InTheWay extends Obstacles:
	func is_solid(cell: Vector2i) -> bool:
		return Mine.is_rock(cell) or cells.has(cell) or Mine.is_spill(cell) or Mine.is_in_shaft(cell)

	func can_walk_on(cell: Vector2i) -> bool:
		return not is_solid(cell)

	func can_wander_to(cell: Vector2i) -> bool:
		return not is_solid(cell)

	func _sizes() -> Array:
		return [Mine.which, Mine.floors]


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
