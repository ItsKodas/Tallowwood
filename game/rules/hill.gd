class_name Hill
extends RefCounted

# The rock over the mine, which people dig out a tile at a time: what it's made of, how it's made, and what digging takes. Mine keeps
# the one I'm in. The host makes it once from the save's number and it's saved whole, in state.mine.hill, so no later version of the
# game ever changes a hill somebody's dug. Nobody else makes one: they're sent it as they join.
#
# It's a byte a tile, row by row from the back of the hill to its front, each one of the kinds below. Floor never turns back into
# rock, whatever happens: the drawing counts on it.

const FLOOR := 0
const ROCK := 1
# Dug in two swings, in bands that wind through the rest.
const CRUMBLY := 2
# Nothing gets through it: along the hill's edges and front, and round the mouth's timbers.
const HARD := 3
# Where today's slabs come up (see Mine.FACES), which can't be dug yet. Once slabs come from seams in the rock, these turn to ROCK.
const SLAB := 4
# An old shaft or a pocket nobody's broken into. It's as good as rock till someone does, and then all of it's floor. Kept apart from
# FLOOR so nothing gives it away: not the walls round it being cut low, nor Brighter underground.
const HOLLOW := 5

const SIZE := Vector2i(88, 50)
# How many swings each takes, everyone's together.
const SWINGS := {ROCK: 5, CRUMBLY: 2}

# How deep the hard rock is along the edges, and how much deeper it is in places. The front's always this deep.
const EDGE := 2
const EDGE_ROUGH := 2.0
const FRONT := 2
# Round the way in, this far to either side and this far back from the front.
const MOUTH_SIDE := 2
const MOUTH_BACK := 4
# Bands of crumbly rock: how wide they are, and how tight they wind.
const BAND := 0.085
const WINDS := 0.045

# A shaft or pocket is at least this many tiles of rock from the way in, from the next one, and from the hill's edge.
const FROM_OPEN := 4
const APART := 5
const FROM_EDGE := 5
# This many of each, shafts and pockets, are this near the open tunnels, so somebody's first tunnel has a fair chance of one.
const NEAR_BY := 3
const NEAR_WITHIN := 8
const TRIES := 400
# A hollow with this many tiles is called a shaft, and any smaller a pocket.
const SHAFT_FROM := 14


static func at(cell: Vector2i) -> int:
	return cell.y * SIZE.x + cell.x


static func cell_of(i: int) -> Vector2i:
	return Vector2i(i % SIZE.x, i / SIZE.x)


static func has(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < SIZE.x and cell.y < SIZE.y


# Only the way in, the two old chambers and the slabs' own rock, for before there's a game.
static func blank() -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(SIZE.x * SIZE.y)
	out.fill(ROCK)
	_open_up(out)
	return out


# What's always there, however the rest's made: the tunnels it opens with, and the rock the slabs come up in.
static func _open_up(hill: PackedByteArray) -> void:
	for rect: Rect2i in Mine.DRIFTS + Mine.CHAMBERS:
		for cell in Plot.cells(rect):
			hill[at(cell)] = FLOOR
	for cell in slab_rock():
		hill[at(cell)] = SLAB


# The rock each of today's slabs stands in: its own tile, one to each side, and the three behind them.
static func slab_rock() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for face: Dictionary in Mine.FACES:
		var into := -Vector2i(face.out)
		var along := Vector2i(-into.y, into.x)
		var foot := Vector2i((face.at - face.out * 0.5).floor())
		for back in 2:
			for side in [-1, 0, 1]:
				out.append(foot + into * back + along * side)
	return out


# A new hill. The same number always makes the same one, in this version of the game.
static func make(number: int) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(SIZE.x * SIZE.y)
	out.fill(ROCK)
	var luck := RandomNumberGenerator.new()
	luck.seed = number * 7919 + 17
	var bands := FastNoiseLite.new()
	bands.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bands.fractal_octaves = 2
	bands.frequency = WINDS
	bands.seed = luck.randi() & 0x7fffffff
	for y in SIZE.y:
		for x in SIZE.x:
			# Where the noise crosses nothing is a line that winds, so near it is a band.
			if absf(bands.get_noise_2d(x, y)) < BAND:
				out[y * SIZE.x + x] = CRUMBLY
			var edge := mini(mini(x, SIZE.x - 1 - x), y)
			if edge < EDGE + int((bands.get_noise_2d(x * 3.0 + 500.0, y * 3.0) + 0.5) * EDGE_ROUGH) or y >= SIZE.y - FRONT:
				out[y * SIZE.x + x] = HARD
	for x in range(int(Mine.MOUTH_FROM) - MOUTH_SIDE, int(Mine.MOUTH_TO) + MOUTH_SIDE):
		for y in range(SIZE.y - MOUTH_BACK, SIZE.y):
			out[at(Vector2i(x, y))] = HARD
	_open_up(out)
	_hide_hollows(out, luck)
	return out


# The old shafts, each of its own kind, and a few pockets. The first few of each go in near the way in, as long as there's room, and
# anywhere there is if not.
static func _hide_hollows(hill: PackedByteArray, luck: RandomNumberGenerator) -> void:
	var shapes := [_long_shaft(luck), _bent_shaft(luck), _crossed_shaft(luck), _old_room(luck)]
	for i in range(shapes.size() - 1, 0, -1):
		var other := luck.randi_range(0, i)
		var was: Array = shapes[i]
		shapes[i] = shapes[other]
		shapes[other] = was
	for i in luck.randi_range(4, 6):
		shapes.insert(NEAR_BY, _pocket(luck))
	var open := _far_from_open()
	# {cell: true} for everywhere too near one that's in already.
	var taken := {}
	for i in shapes.size():
		var at_spot: Variant = _room_for(shapes[i], hill, open, taken, luck, NEAR_WITHIN) if i < NEAR_BY * 2 else null
		if at_spot == null:
			at_spot = _room_for(shapes[i], hill, open, taken, luck, 1000)
		if at_spot == null:
			continue
		for one: Vector2i in shapes[i]:
			var cell: Vector2i = one + at_spot
			hill[at(cell)] = HOLLOW
			for near in Plot.cells(Rect2i(cell - Vector2i.ONE * APART, Vector2i.ONE * (APART * 2 + 1))):
				taken[near] = true


# Somewhere a hollow of this shape fits, no further than this from the open tunnels, or null: by luck, and if that doesn't find it any,
# the first there is.
static func _room_for(shape: Array, hill: PackedByteArray, open: PackedInt32Array, taken: Dictionary, luck: RandomNumberGenerator, within: int) -> Variant:
	for go in TRIES:
		var by := Vector2i(luck.randi_range(0, SIZE.x - 1), luck.randi_range(0, SIZE.y - 1))
		if _fits(shape, by, hill, open, taken, within):
			return by
	var from := luck.randi_range(0, SIZE.x * SIZE.y - 1)
	for i in SIZE.x * SIZE.y:
		var by := cell_of((from + i) % (SIZE.x * SIZE.y))
		if _fits(shape, by, hill, open, taken, within):
			return by
	return null


static func _fits(shape: Array, by: Vector2i, hill: PackedByteArray, open: PackedInt32Array, taken: Dictionary, within: int) -> bool:
	var inside := Rect2i(Vector2i.ZERO, SIZE).grow(-FROM_EDGE)
	var least := 1000
	for one: Vector2i in shape:
		var cell := one + by
		if not inside.has_point(cell) or taken.has(cell) or not hill[at(cell)] in SWINGS:
			return false
		least = mini(least, open[at(cell)])
		if least <= FROM_OPEN:
			return false
	return least <= within


# How many tiles each is, across and down, from the nearest that's open at first.
static func _far_from_open() -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(SIZE.x * SIZE.y)
	out.fill(1000)
	var next: Array[Vector2i] = []
	for rect: Rect2i in Mine.DRIFTS + Mine.CHAMBERS:
		for cell in Plot.cells(rect):
			out[at(cell)] = 0
			next.append(cell)
	var i := 0
	while i < next.size():
		var cell := next[i]
		i += 1
		for way: Vector2i in Plot.SIDES:
			var beside := cell + way
			if has(beside) and out[at(beside)] == 1000:
				out[at(beside)] = out[at(cell)] + 1
				next.append(beside)
	return out


# Two wide and straight, running off into the dark.
static func _long_shaft(luck: RandomNumberGenerator) -> Array:
	var long := luck.randi_range(12, 16)
	return _turned(Plot.cells(Rect2i(0, 0, long, 2)), luck)


# One wide, round two corners. The shortest is still long enough for a shaft: see SHAFT_FROM.
static func _bent_shaft(luck: RandomNumberGenerator) -> Array:
	var first := luck.randi_range(6, 8)
	var down := luck.randi_range(4, 6)
	var out := {}
	for rect: Rect2i in [Rect2i(0, 0, first, 1), Rect2i(first - 1, 0, 1, down), Rect2i(first - 1, down - 1, luck.randi_range(6, 8), 1)]:
		for cell in Plot.cells(rect):
			out[cell] = true
	return _turned(out.keys(), luck)


# One wide, with short ways off it to either side that never found anything.
static func _crossed_shaft(luck: RandomNumberGenerator) -> Array:
	var long := luck.randi_range(10, 13)
	var out := {}
	for cell in Plot.cells(Rect2i(0, 0, long, 1)):
		out[cell] = true
	for x in range(2, long - 1, 3):
		var off := luck.randi_range(2, 3)
		for cell in Plot.cells(Rect2i(x, -off, 1, off) if (x / 3) % 2 == 0 else Rect2i(x, 1, 1, off)):
			out[cell] = true
	return _turned(out.keys(), luck)


# A worked-out room with a pillar left standing in the middle, to hold the roof.
static func _old_room(luck: RandomNumberGenerator) -> Array:
	var size := Vector2i(luck.randi_range(6, 7), luck.randi_range(5, 6))
	var out := []
	for cell in Plot.cells(Rect2i(Vector2i.ZERO, size)):
		var is_corner := cell.x in [0, size.x - 1] and cell.y in [0, size.y - 1]
		if not is_corner and cell != Vector2i(size.x / 2, size.y / 2):
			out.append(cell)
	return _turned(out, luck)


# A gap in the rock no bigger than a cupboard, that grows a tile at a time.
static func _pocket(luck: RandomNumberGenerator) -> Array:
	var out := [Vector2i.ZERO]
	var many := luck.randi_range(5, 9)
	while out.size() < many:
		var next: Vector2i = out[luck.randi() % out.size()] + Plot.SIDES[luck.randi() % 4]
		if not next in out:
			out.append(next)
	return out


static func _turned(cells: Array, luck: RandomNumberGenerator) -> Array:
	return cells.map(func(cell: Vector2i) -> Vector2i: return Vector2i(-cell.y, cell.x)) if luck.randf() < 0.5 else cells


# As it's saved, squeezed small.
static func pack(hill: PackedByteArray) -> PackedByteArray:
	return hill.compress(FileAccess.COMPRESSION_ZSTD)


# A hill out of a save, whether or not it was squeezed, or an empty one if there's anything wrong with it. The way in and the slabs'
# rock are always there.
static func unpack(saved: Variant) -> PackedByteArray:
	var many := SIZE.x * SIZE.y
	if not saved is PackedByteArray or saved.is_empty():
		return PackedByteArray()
	var out: PackedByteArray = saved.duplicate() if saved.size() == many else saved.decompress(many, FileAccess.COMPRESSION_ZSTD)
	if out.size() != many:
		return PackedByteArray()
	for kind in out:
		if kind > HOLLOW:
			return PackedByteArray()
	_open_up(out)
	return out


# All of the hollow that a tile's part of, side to side.
static func hollow_at(hill: PackedByteArray, cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not has(cell) or hill[at(cell)] != HOLLOW:
		return out
	out.append(cell)
	var seen := {cell: true}
	var i := 0
	while i < out.size():
		for way: Vector2i in Plot.SIDES:
			var next := out[i] + way
			if not seen.has(next) and has(next) and hill[at(next)] == HOLLOW:
				seen[next] = true
				out.append(next)
		i += 1
	return out


# Every tile that's floor once this one's dug: itself, and all of any hollow it breaks into.
static func opens(hill: PackedByteArray, cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [cell]
	for way: Vector2i in Plot.SIDES:
		for one in hollow_at(hill, cell + way):
			if not one in out:
				out.append(one)
	return out
