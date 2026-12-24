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
# The host makes each block once, from state.mine.number and the block's own place (see HillMaker), so it doesn't matter which is made first. Then it's
# sent to everyone and saved whole, so no later version of the game ever changes rock somebody's been near. Nobody else makes any.

const FLOOR := 0
const ROCK := 1
# Quicker to dig, in bands that wind through the rest.
const CRUMBLY := 2
# Nothing gets through it: along the front of the hill, round the mouth's timbers, and past FURTHEST.
const HARD := 3
# An old shaft or a pocket nobody's broken into. It's as good as rock till someone does, and then all of it's floor. Kept apart from
# FLOOR so nothing gives it away: not the walls round it being cut low, nor Brighter underground.
const HOLLOW := 4
# The same, but a cavern that was there before anybody dug.
const CAVERN := 5
const HOLLOWS := [HOLLOW, CAVERN]
# After these, a tile's part of a lump of ore: see Deposits. But for this one between them: a great rock that came down across the way
# in, one on each of the mouth's tiles (see Mine.mouth). They're only ever there, and once all of them are floor the mine's open.
const FALLEN := 7
# Coal, in long bands through The Rust (see Layers). It's soft, so any pickaxe digs it. It's far past the last of Deposits' own, which go up as there are more kinds.
const COAL := 200

const BLOCK := 64
# How far the hill goes to either side and back, which is hours of digging. Past here it's all hard.
const FURTHEST := 4096
# All of it. The yard's in front.
const ALL := Rect2i(-FURTHEST, -FURTHEST, FURTHEST * 2 + BLOCK, FURTHEST + 50)
# The part round the way in.
const FIRST := Rect2i(0, 0, 88, 50)
# The blocks that's in, which every hill has.
const FIRST_BLOCKS: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
# What a pickaxe gets through, if it's a good enough one: see Picks for how many swings each takes.
const DUG := [ROCK, CRUMBLY, FALLEN, COAL]

# How deep the hard rock is along the front.
const FRONT := 2
# Round the way in, this far to either side and this far back from the front.
const MOUTH_SIDE := 2
const MOUTH_BACK := 4
# An old shaft or a pocket: with this many tiles it's a shaft, and any smaller a pocket.
const SHAFT_FROM := 14


static func has(cell: Vector2i) -> bool:
	return ALL.has_point(cell)


static func block_of(cell: Vector2i) -> Vector2i:
	return Vector2i(floori(cell.x / float(BLOCK)), floori(cell.y / float(BLOCK)))


# Where a tile is in its block. BLOCK's a power of two, so this counts up from the block's own corner below 0 as well.
static func in_block(cell: Vector2i) -> int:
	return (cell.y & (BLOCK - 1)) * BLOCK + (cell.x & (BLOCK - 1))


static func _cell_in(block: Vector2i, i: int) -> Vector2i:
	return block * BLOCK + Vector2i(i % BLOCK, i / BLOCK)


# What a tile's made of. In a block nobody's been near it's rock, as far as anyone knows.
static func kind_at(hill: Dictionary, cell: Vector2i) -> int:
	var block := block_of(cell)
	if hill.has(block) and cell.y < ALL.end.y:
		return hill[block][in_block(cell)]
	return ROCK if has(cell) else HARD


# A tile's opened up.
static func open_up(hill: Dictionary, cell: Vector2i) -> void:
	make_it(hill, cell, FLOOR)


static func make_it(hill: Dictionary, cell: Vector2i, kind: int) -> void:
	if has(cell) and hill.has(block_of(cell)):
		hill[block_of(cell)][in_block(cell)] = kind


# Every tile of floor in a block.
static func floor_in(block: Vector2i, rock: PackedByteArray) -> Array[Vector2i]:
	return tiles_of(block, rock, FLOOR)


# Every tile of one kind in a block.
static func tiles_of(block: Vector2i, rock: PackedByteArray, kind: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var i := rock.find(kind)
	while i >= 0:
		out.append(_cell_in(block, i))
		i = rock.find(kind, i + 1)
	return out


# The first tile of every deposit in a block.
static func deposits_in(block: Vector2i, rock: PackedByteArray) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for byte in range(Deposits.FIRST, Deposits.byte_of(Deposits.KINDS, 0, 0)):
		var i := rock.find(byte)
		while i >= 0:
			out.append(_cell_in(block, i))
			i = rock.find(byte, i + 1)
	return out


# The same for all the blocks a stretch is in.
static func deposits_within(hill: Dictionary, rect: Rect2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var from := block_of(rect.position)
	for block in Plot.cells(Rect2i(from, block_of(rect.end - Vector2i.ONE) - from + Vector2i.ONE)):
		if hill.has(block):
			out.append_array(deposits_in(block, hill[block]))
	return out


# What each tile in a stretch is made of, as a picture with a dot a tile, for the shaders: its kind out of 255, in red.
static func picture(hill: Dictionary, rect: Rect2i) -> Image:
	var out := Image.create_empty(rect.size.x, rect.size.y, false, Image.FORMAT_R8)
	out.fill(kind_dot(HARD))
	out.fill_rect(Rect2i(ALL.position - rect.position, ALL.size), kind_dot(ROCK))
	return blocks_picture(hill, rect, out)


# What there's a byte a tile of in each block, put on a picture of a stretch wherever there is any.
static func blocks_picture(hill: Dictionary, rect: Rect2i, out: Image) -> Image:
	var from := block_of(rect.position)
	var to := block_of(rect.end - Vector2i.ONE)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var block := Vector2i(x, y)
			if hill.has(block):
				var whole := Image.create_from_data(BLOCK, BLOCK, false, Image.FORMAT_R8, hill[block])
				out.blit_rect(whole, Rect2i(Vector2i.ZERO, Vector2i.ONE * BLOCK), block * BLOCK - rect.position)
	return out


static func kind_dot(kind: int) -> Color:
	return Color(kind / 255.0, 0.0, 0.0)


# A block within this many tiles of a spot that isn't made yet, or null.
static func unmade_near(hill: Dictionary, spot: Vector2, within: float) -> Variant:
	var from := block_of(Vector2i((spot - Vector2.ONE * within).floor()).max(ALL.position))
	var to := block_of(Vector2i((spot + Vector2.ONE * within).floor()).min(ALL.end - Vector2i.ONE))
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			if not hill.has(Vector2i(x, y)):
				return Vector2i(x, y)
	return null


# Only the two old chambers and the tunnels to them, behind the rocks, for before there's a game.
static func blank() -> Dictionary:
	var out := {}
	for block in FIRST_BLOCKS:
		out[block] = PackedByteArray()
		out[block].resize(BLOCK * BLOCK)
		out[block].fill(ROCK)
		_open_first(block, out[block])
		_block_mouth(block, out[block])
	return out


# A new hill: only the blocks round the way in, till somebody digs. The same number always makes the same one, in this version of the game.
static func start(number: int) -> Dictionary:
	var out := {}
	for block in FIRST_BLOCKS:
		out[block] = make(number, block)
	return out


# One block, made.
static func make(number: int, block: Vector2i) -> PackedByteArray:
	var out := HillMaker.make(number, block)
	if block in FIRST_BLOCKS:
		var mouth := Rect2i(int(Mine.MOUTH_FROM) - MOUTH_SIDE, ALL.end.y - MOUTH_BACK, int(Mine.MOUTH_TO - Mine.MOUTH_FROM) + MOUTH_SIDE * 2, MOUTH_BACK)
		for cell in Plot.cells(mouth):
			if block_of(cell) == block:
				out[in_block(cell)] = HARD
		_open_first(block, out)
		_block_mouth(block, out)
	return out


# What's always there, however the rest's made: the tunnels it opens with. Whether anyone can get to them is the mouth's own.
static func _open_first(block: Vector2i, rock: PackedByteArray) -> void:
	for rect: Rect2i in Mine.DRIFTS + Mine.CHAMBERS:
		for cell in Plot.cells(rect):
			if block_of(cell) == block and not Mine.is_mouth(cell):
				rock[in_block(cell)] = FLOOR


# The rocks across the way in, for a hill nobody's got into.
static func _block_mouth(block: Vector2i, rock: PackedByteArray) -> void:
	for cell in Mine.mouth():
		if block_of(cell) == block:
			rock[in_block(cell)] = FALLEN


# The rocks put back in a hill, or taken out of it.
static func shut_mouth(hill: Dictionary, is_shut: bool) -> void:
	for cell in Mine.mouth():
		make_it(hill, cell, FALLEN if is_shut else FLOOR)


# Whether all the rocks are out of the way in.
static func is_mouth_open(hill: Dictionary) -> bool:
	return Mine.mouth().all(func(cell: Vector2i) -> bool: return kind_at(hill, cell) == FLOOR)


# As it's saved, squeezed small: which blocks there are, and all their rock in that order.
static func pack(hill: Dictionary) -> Dictionary:
	var rock := PackedByteArray()
	for block: Vector2i in hill:
		rock.append_array(hill[block])
	return {"blocks": hill.keys(), "rock": rock.compress(FileAccess.COMPRESSION_ZSTD)}


# A hill out of a save, or an empty one if there's anything wrong with it. The tunnels it opens with are always there. number is what
# any of it that's missing is made from. In saves from before the hill went on for ever it was something else altogether, and that's not kept.
static func unpack(saved: Variant, number: int) -> Dictionary:
	var out := unpack_blocks(saved)
	if out.is_empty():
		return {}
	for block in FIRST_BLOCKS:
		if not out.has(block):
			out[block] = make(number, block)
		_open_first(block, out[block])
	# There's nothing else those three can be.
	for cell in Mine.mouth():
		if kind_at(out, cell) != FLOOR:
			make_it(out, cell, FALLEN)
	return out


# Just the blocks that pack was given, or {} if there's anything wrong with them.
static func unpack_blocks(saved: Variant) -> Dictionary:
	if not saved is Dictionary or not saved.get("blocks") is Array or not saved.get("rock") is PackedByteArray:
		return {}
	var many := BLOCK * BLOCK
	if saved.blocks.is_empty() or saved.rock.is_empty():
		return {}
	var rock: PackedByteArray = saved.rock.decompress(saved.blocks.size() * many, FileAccess.COMPRESSION_ZSTD)
	# Every kind a tile can be.
	var kinds := range(Deposits.PART + 1) + [FALLEN, COAL] + range(Deposits.FIRST, Deposits.byte_of(Deposits.KINDS, 0, 0))
	if kinds.reduce(func(sum: int, kind: int) -> int: return sum + rock.count(kind), 0) != saved.blocks.size() * many:
		return {}
	var out := {}
	for i: int in saved.blocks.size():
		var block: Variant = saved.blocks[i]
		if not block is Vector2i or not has(block * BLOCK):
			return {}
		out[block] = rock.slice(i * many, (i + 1) * many)
	return out


# A number of its own for a tile, for luck that's the same for it every time: its place in FIRST, counted along each row from the back, and the
# same count carried on for every other.
static func count_of(cell: Vector2i) -> int:
	return cell.y * FIRST.size.x + cell.x


# All of the hollow that a tile's part of, side to side.
static func hollow_at(hill: Dictionary, cell: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var kind := kind_at(hill, cell)
	if not kind in HOLLOWS:
		return out
	out.append(cell)
	var seen := {cell: true}
	var i := 0
	while i < out.size():
		for way: Vector2i in Plot.SIDES:
			var next := out[i] + way
			if not seen.has(next) and kind_at(hill, next) == kind:
				seen[next] = true
				out.append(next)
		i += 1
	return out


# The tiles that open up when one's dug: it, and all of each hollow it breaks into.
static func opens(hill: Dictionary, cell: Vector2i) -> Array[Vector2i]:
	return opens_with(hill, [cell])


# The same for several at once.
static func opens_with(hill: Dictionary, cells: Array[Vector2i]) -> Array[Vector2i]:
	var out := cells.duplicate()
	for hollow in breaks_into(hill, cells):
		out.append_array(hollow)
	return out


# The hollows that some tiles break into once they're dug, each as all of its tiles.
static func breaks_into(hill: Dictionary, cells: Array[Vector2i]) -> Array[Array]:
	var out: Array[Array] = []
	for cell in cells:
		for way: Vector2i in Plot.SIDES:
			if not kind_at(hill, cell + way) in HOLLOWS or out.any(func(hollow: Array) -> bool: return cell + way in hollow):
				continue
			out.append(hollow_at(hill, cell + way))
	return out


# Which of HOLLOWS there is among some tiles that are about to be opened, a cavern before anything else, or FLOOR for none.
static func kind_of_hollow(hill: Dictionary, cells: Array[Vector2i]) -> int:
	return cells.reduce(func(most: int, cell: Vector2i) -> int: return maxi(most, kind_at(hill, cell)) if kind_at(hill, cell) in HOLLOWS else most, FLOOR)
