class_name Hill
extends RefCounted

# The rock over the mine, which people dig out a tile at a time: what it's made of, how it's made, and what digging takes. It goes on
# and on to either side and back, so it's made in blocks, BLOCK tiles across, as somebody gets near them (see Digging). Mine keeps the
# hill I'm in.
#
# state.mine.hill is {block: its rock}. A tile is its cell, below 0 to the left and further back, and which block it's in is
# block_of's to say. A block's a byte a tile, row by row, each one of the kinds below. Floor never turns back into rock, whatever
# happens: the drawing counts on it.
#
# The host makes each block once, from state.mine.number and the block's own place, so it doesn't matter which is made first. Then it's
# sent to everyone and saved whole, so no later version of the game ever changes rock somebody's been near. Nobody else makes any.

const FLOOR := 0
const ROCK := 1
# Dug in two swings, in bands that wind through the rest.
const CRUMBLY := 2
# Nothing gets through it: along the front of the hill, round the mouth's timbers, and past FURTHEST.
const HARD := 3
# Where today's slabs come up (see Mine.FACES), which can't be dug yet. Once slabs come from seams in the rock, these turn to ROCK.
const SLAB := 4
# An old shaft or a pocket nobody's broken into. It's as good as rock till someone does, and then all of it's floor. Kept apart from
# FLOOR so nothing gives it away: not the walls round it being cut low, nor Brighter underground.
const HOLLOW := 5

const BLOCK := 64
# How far the hill goes to either side and back, which is hours of digging. Past here it's all hard.
const FURTHEST := 4096
# All of it. The yard's in front.
const ALL := Rect2i(-FURTHEST, -FURTHEST, FURTHEST * 2 + BLOCK, FURTHEST + 50)
# The part round the way in, which was once the whole hill. Its hollows are worked out together, so that some are near the way in.
const FIRST := Rect2i(0, 0, 88, 50)
# The blocks that's in, which every hill has.
const FIRST_BLOCKS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
# How many swings each takes, everyone's together.
const SWINGS := {ROCK: 5, CRUMBLY: 2}

# How deep the hard rock is along the front.
const FRONT := 2
# Round the way in, this far to either side and this far back from the front.
const MOUTH_SIDE := 2
const MOUTH_BACK := 4
# Bands of crumbly rock: how wide they are, and how tight they wind.
const BAND := 0.085
const WINDS := 0.045

# A shaft or pocket in FIRST is at least this many tiles of rock from the way in, and from the edge of FIRST, and one anywhere is this far
# from the next.
const FROM_OPEN := 4
const FROM_EDGE := 5
const APART := 5
# Further out they keep this far inside their own block, so none's ever cut in half and the next block's are as far off.
const FROM_BLOCK_EDGE := 3
# This many of each, shafts and pockets, are this near the open tunnels, so somebody's first tunnel has a fair chance of one.
const NEAR_BY := 3
const NEAR_WITHIN := 8
const TRIES := 400
# A hollow with this many tiles is called a shaft, and any smaller a pocket.
const SHAFT_FROM := 14


static func has(cell: Vector2i) -> bool:
	return ALL.has_point(cell)


static func block_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(cell.x / float(BLOCK)), floori(cell.y / float(BLOCK)))


# Where a tile is in its block. BLOCK's a power of two, so this counts up from the block's own corner below 0 as well.
static func _in_block(cell: Vector2i) -> int:
	return (cell.y & (BLOCK - 1)) * BLOCK + (cell.x & (BLOCK - 1))


static func _cell_in(block: Vector2i, i: int) -> Vector2i:
	return block * BLOCK + Vector2i(i % BLOCK, i / BLOCK)


# What a tile's made of. In a block nobody's been near it's rock, as far as anyone knows.
static func kind_at(hill: Dictionary, cell: Vector2i) -> int:
	var block := block_of(cell)
	if hill.has(block) and cell.y < ALL.end.y:
		return hill[block][_in_block(cell)]
	return ROCK if has(cell) else HARD


# A tile's opened up.
static func open_up(hill: Dictionary, cell: Vector2i) -> void:
	if has(cell) and hill.has(block_of(cell)):
		hill[block_of(cell)][_in_block(cell)] = FLOOR


# Every tile of floor in a block.
static func floor_in(block: Vector2i, rock: PackedByteArray) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var i := rock.find(FLOOR)
	while i >= 0:
		out.append(_cell_in(block, i))
		i = rock.find(FLOOR, i + 1)
	return out


# What each tile in a stretch is made of, as a picture with a dot a tile, for the shaders: its kind out of 255, in red.
static func picture(hill: Dictionary, rect: Rect2i) -> Image:
	var out := Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_R8)
	out.fill(kind_dot(HARD))
	out.fill_rect(Rect2i(ALL.position - rect.position, ALL.size), kind_dot(ROCK))
	var from := block_of(rect.position)
	var to := block_of(rect.end - Vector2i.ONE)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var block := Vector2i(x, y)
			if hill.has(block):
				var whole := Image.create_from_data(BLOCK, BLOCK, false, Image.FORMAT_R8, hill[block])
				out.blit_rect(whole, Rect2i(Vector2i.ZERO, Vector2i.ONE * BLOCK), block * BLOCK - rect.position)
	return out


# Half a step up, as a picture rounds down.
static func kind_dot(kind: int) -> Color:
	return Color((kind + 0.5) / 255.0, 0.0, 0.0)


# A block within this many tiles of a spot that isn't made yet, or null.
static func unmade_near(hill: Dictionary, spot: Vector2, within: float) -> Variant:
	var from := block_of(Vector2i((spot - Vector2.ONE * within).floor()).max(ALL.position))
	var to := block_of(Vector2i((spot + Vector2.ONE * within).floor()).min(ALL.end - Vector2i.ONE))
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if not hill.has(Vector2i(x, y)):
				return Vector2i(x, y)
	return null


# Only the way in, the two old chambers and the slabs' own rock, for before there's a game.
static func blank() -> Dictionary:
	var out := {}
	for block in FIRST_BLOCKS:
		out[block] = PackedByteArray()
		out[block].resize(BLOCK * BLOCK)
		out[block].fill(ROCK)
		_open_first(block, out[block])
	return out


# A new hill: only the blocks round the way in, till somebody digs. The same number always makes the same one, in this version of the game.
static func start(number: int) -> Dictionary:
	var out := {}
	for block in FIRST_BLOCKS:
		out[block] = make(number, block)
	return out


# What's always there, however the rest's made: the tunnels it opens with, and the rock the slabs come up in.
static func _open_first(block: Vector2i, rock: PackedByteArray) -> void:
	for rect: Rect2i in Mine.DRIFTS + Mine.CHAMBERS:
		for cell in Plot.cells(rect):
			if block_of(cell) == block:
				rock[_in_block(cell)] = FLOOR
	for cell in slab_rock():
		if block_of(cell) == block:
			rock[_in_block(cell)] = SLAB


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


# One block. The bands are one pattern all over the hill, so they run on from each block into the next.
static func make(number: int, block: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(BLOCK * BLOCK)
	out.fill(HARD)
	var luck := RandomNumberGenerator.new()
	luck.seed = number * 7919 + 17
	var bands := FastNoiseLite.new()
	bands.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bands.fractal_octaves = 2
	bands.frequency = WINDS
	bands.seed = luck.randi() & 0x7fffffff
	# All but the front, which stays hard.
	var ground := Rect2i(block * BLOCK, Vector2i.ONE * BLOCK).intersection(ALL.grow_individual(0, 0, 0, -FRONT))
	for y in range(ground.position.y, ground.end.y):
		var row := (y & (BLOCK - 1)) * BLOCK
		for x in range(ground.position.x, ground.end.x):
			# Where the noise crosses nothing is a line that winds, so near it is a band.
			out[row + (x & (BLOCK - 1))] = CRUMBLY if absf(bands.get_noise_2d(x, y)) < BAND else ROCK
	if not block in FIRST_BLOCKS:
		_put_hollows(out, _hollows_in(ground, number, block), ground)
		return out
	_put_hollows(out, _first_hollows(luck), ground)
	# What's in the same block past the edge of FIRST.
	var past := Rect2i(FIRST.end.x, ground.position.y, ground.end.x - FIRST.end.x, ground.size.y)
	if past.has_area():
		_put_hollows(out, _hollows_in(past, number, block), ground)
	var mouth := Rect2i(int(Mine.MOUTH_FROM) - MOUTH_SIDE, ALL.end.y - MOUTH_BACK, int(Mine.MOUTH_TO - Mine.MOUTH_FROM) + MOUTH_SIDE * 2, MOUTH_BACK)
	for cell in Plot.cells(mouth):
		if block_of(cell) == block:
			out[_in_block(cell)] = HARD
	_open_first(block, out)
	return out


static func _put_hollows(rock: PackedByteArray, cells: Array[Vector2i], ground: Rect2i) -> void:
	for cell in cells:
		if ground.has_point(cell):
			rock[_in_block(cell)] = HOLLOW


# Four old shafts, each of its own kind and in any order, and a few pockets.
static func _shapes(luck: RandomNumberGenerator) -> Array:
	var out := [_long_shaft(luck), _bent_shaft(luck), _crossed_shaft(luck), _old_room(luck)]
	_shuffle(out, luck)
	for i in luck.randi_range(4, 6):
		out.insert(NEAR_BY, _pocket(luck))
	return out


static func _shuffle(list: Array, luck: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var other := luck.randi_range(0, i)
		var was: Variant = list[i]
		list[i] = list[other]
		list[other] = was


# The hollows round the way in. The first few of each kind go in near the open tunnels, as long as there's room, and anywhere there is if not.
static func _first_hollows(luck: RandomNumberGenerator) -> Array[Vector2i]:
	var shapes := _shapes(luck)
	var open := _far_from_open()
	# {cell: true} for everywhere too near one that's in already.
	var taken := {}
	var out: Array[Vector2i] = []
	for i in shapes.size():
		var by: Variant = _room_for(shapes[i], FIRST, FROM_EDGE, taken, luck, open, NEAR_WITHIN) if i < NEAR_BY * 2 else null
		if by == null:
			by = _room_for(shapes[i], FIRST, FROM_EDGE, taken, luck, open)
		if by != null:
			_take(shapes[i], by, out, taken)
	return out


# The hollows in the rest of the hill, in a stretch of one block: as many for its size as there are in FIRST.
static func _hollows_in(ground: Rect2i, number: int, block: Vector2i) -> Array[Vector2i]:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([number, block])
	var shapes := _shapes(luck)
	_shuffle(shapes, luck)
	var taken := {}
	var out: Array[Vector2i] = []
	for shape: Array in shapes.slice(0, roundi(shapes.size() * float(ground.get_area()) / FIRST.get_area())):
		var by: Variant = _room_for(shape, ground, FROM_BLOCK_EDGE, taken, luck)
		if by != null:
			_take(shape, by, out, taken)
	return out


static func _take(shape: Array, by: Vector2i, out: Array[Vector2i], taken: Dictionary) -> void:
	for one: Vector2i in shape:
		out.append(one + by)
		for near in Plot.cells(Rect2i(one + by - Vector2i.ONE * APART, Vector2i.ONE * (APART * 2 + 1))):
			taken[near] = true


# Somewhere a hollow of this shape fits in some ground, clear of its edge, or null: by luck, and if that doesn't find it any, the first there
# is. open is how far each tile is from the open tunnels, for no further than within from them, or {} for ground that's nowhere near any.
static func _room_for(shape: Array, ground: Rect2i, clear_by: int, taken: Dictionary, luck: RandomNumberGenerator, open := {}, within := Mine.FAR) -> Variant:
	var inside := ground.grow(-clear_by)
	for go in TRIES:
		var by := ground.position + Vector2i(luck.randi_range(0, ground.size.x - 1), luck.randi_range(0, ground.size.y - 1))
		if _fits(shape, by, inside, taken, open, within):
			return by
	var from := luck.randi_range(0, ground.get_area() - 1)
	for i in ground.get_area():
		var at := (from + i) % ground.get_area()
		var by := ground.position + Vector2i(at % ground.size.x, at / ground.size.x)
		if _fits(shape, by, inside, taken, open, within):
			return by
	return null


static func _fits(shape: Array, by: Vector2i, inside: Rect2i, taken: Dictionary, open: Dictionary, within: int) -> bool:
	var least := Mine.FAR
	for one: Vector2i in shape:
		var cell := one + by
		if not inside.has_point(cell) or taken.has(cell):
			return false
		least = mini(least, open.get(cell, Mine.FAR))
		if least <= FROM_OPEN:
			return false
	return least <= within


# {cell: how many tiles it is, across and down, from the nearest that's open at first} for all of FIRST.
static func _far_from_open() -> Dictionary:
	var out := {}
	var next: Array[Vector2i] = []
	for rect: Rect2i in Mine.DRIFTS + Mine.CHAMBERS:
		for cell in Plot.cells(rect):
			out[cell] = 0
			next.append(cell)
	var i := 0
	while i < next.size():
		var cell := next[i]
		i += 1
		for way: Vector2i in Plot.SIDES:
			var beside := cell + way
			if FIRST.has_point(beside) and not out.has(beside):
				out[beside] = out[cell] + 1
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


# As it's saved, squeezed small: which blocks there are, and all their rock in that order.
static func pack(hill: Dictionary) -> Dictionary:
	var rock := PackedByteArray()
	for block: Vector2i in hill:
		rock.append_array(hill[block])
	return {"blocks": hill.keys(), "rock": rock.compress(FileAccess.COMPRESSION_ZSTD)}


# A hill out of a save, or an empty one if there's anything wrong with it. The way in and the slabs' rock are always there. number is what
# the rest of it's made from.
static func unpack(saved: Variant, number: int) -> Dictionary:
	if saved is PackedByteArray:
		return _from_old(saved, number)
	if not saved is Dictionary or not saved.get("blocks") is Array or not saved.get("rock") is PackedByteArray:
		return {}
	var many := BLOCK * BLOCK
	var rock := _unsqueeze(saved.rock, saved.blocks.size() * many)
	if rock.is_empty():
		return {}
	var out := {}
	for i: int in saved.blocks.size():
		var block: Variant = saved.blocks[i]
		if not block is Vector2i or not has(block * BLOCK):
			return {}
		out[block] = rock.slice(i * many, (i + 1) * many)
	for block in FIRST_BLOCKS:
		if not out.has(block):
			out[block] = make(number, block)
		_open_first(block, out[block])
	return out


# This many tiles' rock, or nothing if it isn't that or any of it's no kind there is.
static func _unsqueeze(saved: PackedByteArray, many: int) -> PackedByteArray:
	if saved.is_empty() or many <= 0:
		return PackedByteArray()
	var out := saved.decompress(many, FileAccess.COMPRESSION_ZSTD)
	var good := 0
	for kind in HOLLOW + 1:
		good += out.count(kind)
	return out if out.size() == many and good == many else PackedByteArray()


# From before it went on for ever, when FIRST was all there was, with hard rock right round it: squeezed or not, by old_cell. What's been
# dug stays, and what was hard to the sides and the back is what it would have been without.
static func _from_old(saved: PackedByteArray, number: int) -> Dictionary:
	var rock := saved.duplicate() if saved.size() == FIRST.get_area() else _unsqueeze(saved, FIRST.get_area())
	if rock.is_empty() or Array(rock).max() > HOLLOW:
		return {}
	var out := start(number)
	for i in rock.size():
		var cell: Vector2i = old_cell(i)
		if rock[i] != HARD:
			out[block_of(cell)][_in_block(cell)] = rock[i]
	for block in FIRST_BLOCKS:
		_open_first(block, out[block])
	return out


# A number of its own for a tile, for luck that's the same for it every time: its place in FIRST, counted along each row from the back, and the
# same count carried on for every other.
static func count_of(cell: Vector2i) -> int:
	return cell.y * FIRST.size.x + cell.x


# The tile something in a save's about: a cell, or in an old one its place in FIRST, counted the same way. Null if it's neither.
static func old_cell(key: Variant) -> Variant:
	if key is int and key >= 0 and key < FIRST.get_area():
		return Vector2i(key % FIRST.size.x, key / FIRST.size.x)
	return key if key is Vector2i else null


# All of the hollow that a tile's part of, side to side.
static func hollow_at(hill: Dictionary, cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if kind_at(hill, cell) != HOLLOW:
		return out
	out.append(cell)
	var seen := {cell: true}
	var i := 0
	while i < out.size():
		for way: Vector2i in Plot.SIDES:
			var next := out[i] + way
			if not seen.has(next) and kind_at(hill, next) == HOLLOW:
				seen[next] = true
				out.append(next)
		i += 1
	return out


# The tiles that open up when one's dug: it, and all of each hollow it breaks into.
static func opens(hill: Dictionary, cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [cell]
	for hollow in breaks_into(hill, cell):
		out.append_array(hollow)
	return out


# The hollows a tile breaks into once it's dug, each as all of its tiles.
static func breaks_into(hill: Dictionary, cell: Vector2i) -> Array[Array]:
	var out: Array[Array] = []
	for way: Vector2i in Plot.SIDES:
		if not out.any(func(hollow: Array) -> bool: return cell + way in hollow):
			var hollow := hollow_at(hill, cell + way)
			if not hollow.is_empty():
				out.append(hollow)
	return out
