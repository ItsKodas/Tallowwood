class_name Deposits
extends RefCounted

# The lumps of ore in the hill, two or three tiles across. One's in the rock's own bytes (see Hill): its first tile, the one furthest left
# and back, says what kind it is, how big and which way round, and each of the rest only that it's part of one. They keep apart from each
# other, so two never run together. Nobody can tell one from the rock round it till there's floor beside it, and from then on all of it
# shows (see Mine.is_open).

const COPPER := 0
# A thunder egg.
const EGG := 1
const QUARTZ := 2
# Rust red, and only from a good way in: see Layers.
const IRON := 3
const KINDS := 4
# What there is in the ones that are ore.
const ORES := {COPPER: "copper_ore", IRON: "iron_ore"}
const METALS := {COPPER: "copper", IRON: "iron"}

const SMALL := 0
const MEDIUM := 1
const LARGE := 2
# How many tiles each is, along its crack and then across it.
const SIZES: Array[Vector2i] = [Vector2i(2, 2), Vector2i(3, 2), Vector2i(3, 3)]

# How far the foot of each kind keeps off the edge of its tiles.
const OFF_EDGE: Array[float] = [0.1, 0.3, 0.1, 0.1]

# A tile that's only part of one, after the last of Hill's own kinds. And the first tile of each, from here on.
const PART := 6
const FIRST := 8
const TURNS := 2

# Its crack's found a third at a time.
const THIRDS := 3


# What the first tile of one is in the rock. turn is 1 for a crack that runs back and forth, not left and right.
static func byte_of(kind: int, size: int, turn: int) -> int:
	return FIRST + (kind * SIZES.size() + size) * TURNS + turn


static func is_first(byte: int) -> bool:
	return byte >= FIRST and byte < byte_of(KINDS, 0, 0)


static func kind_of(byte: int) -> int:
	return (byte - FIRST) / TURNS / SIZES.size()


static func size_of(byte: int) -> int:
	return (byte - FIRST) / TURNS % SIZES.size()


static func turn_of(byte: int) -> int:
	return (byte - FIRST) % TURNS


# All of one's tiles, from its first.
static func tiles(first: Vector2i, byte: int) -> Rect2i:
	var size := SIZES[size_of(byte)]
	return Rect2i(first, size if turn_of(byte) == 0 else Vector2i(size.y, size.x))


# The first tile of the one a tile's part of, or Mine.NOWHERE.
static func first_of(hill: Dictionary, cell: Vector2i) -> Vector2i:
	var byte := Hill.kind_at(hill, cell)
	if is_first(byte):
		return cell
	if byte == PART:
		for y in 3:
			for x in 3:
				var first := cell - Vector2i(x, y)
				var other := Hill.kind_at(hill, first)
				if is_first(other) and tiles(first, other).has_point(cell):
					return first
	return Mine.NOWHERE


# Puts one in the rock.
static func put(hill: Dictionary, first: Vector2i, byte: int) -> void:
	for cell in Plot.cells(tiles(first, byte)):
		Hill.make_it(hill, cell, byte if cell == first else PART)


# Any tile that's part of one with no first tile is only rock. The first may be in a block nobody's been near yet, so it's only so once
# everywhere it could be is there.
static func mend(hill: Dictionary) -> void:
	for block: Vector2i in hill:
		for cell in Hill.tiles_of(block, hill[block], PART):
			if hill.has(Hill.block_of(cell - Vector2i(2, 0))) and hill.has(Hill.block_of(cell - Vector2i(0, 2))) and hill.has(Hill.block_of(cell - Vector2i(2, 2))) \
					and first_of(hill, cell) == Mine.NOWHERE:
				Hill.make_it(hill, cell, Hill.ROCK)


# Which thirds of its crack somebody's light has found, {third: true}. What's been done to one is in state.mine.deposits, by its first tile.
static func seen(state: Dictionary, first: Vector2i) -> Dictionary:
	return state.get("mine", {}).get("deposits", {}).get(first, {}).get("seen", {})
