class_name Layers
extends RefCounted

# How the hill's rock changes the further it is from the way in, whichever way anyone digs: brown rock where the old mine was, and then The
# Rust, which takes a better pickaxe. What makes that pickaxe is always in the layer before it.
#
# state.mine.layers is {block: a byte a tile}, row by row as the rock is (see Hill), each one of the layers below. It's worked out once, as the host makes a
# block, and then it's sent and saved with it, so no later version of the game ever moves an edge in anybody's mine.

const OLD := 0
const RUST := 1
const NAMES: Array[String] = ["The Old Workings", "The Rust"]
# How far from the way in each starts, in tiles.
const FROM: Array[float] = [0.0, 220.0]

# The edge winds this far to either side of that over a long way, and what's right by it is in fingers and patches this far to either side,
# so nobody meets it as a line. How tight each of those is.
const WINDS := 9.0
const WINDS_OVER := 0.022
const FINGERS := 6.0
const FINGERS_OVER := 0.13

# From this far in nearly every lump of ore that would have been copper is iron, and this many in a hundred stay copper.
const IRON_FROM := 100.0
const STAYS_COPPER := 6
# How far in coal starts, and how many seams of it there are in a block that far in, with how many tiles long one is.
const COAL_FROM := 330.0
const SEAMS := 2
const SEAM_LONG := Vector2i(16, 26)


# How far a tile is from the way in, in tiles.
static func far(cell: Vector2i) -> float:
	return (Vector2(cell) + Vector2.ONE * 0.5).distance_to(Vector2((Mine.MOUTH_FROM + Mine.MOUTH_TO) / 2.0, Mine.MOUTH_Y))


static func at(layers: Dictionary, cell: Vector2i) -> int:
	var block := Hill.block_of(cell)
	return layers[block][Hill.in_block(cell)] if layers.has(block) else OLD


# Which layer each tile of a block is in. As HillMaker's, it only looks at what it's given, so it can be done on another thread.
static func make(number: int, block: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(Hill.BLOCK * Hill.BLOCK)
	var rect := Rect2(block * Hill.BLOCK, Vector2.ONE * Hill.BLOCK)
	var way_in := Vector2((Mine.MOUTH_FROM + Mine.MOUTH_TO) / 2.0, Mine.MOUTH_Y)
	var nearest := way_in.distance_to(way_in.clamp(rect.position, rect.end))
	var furthest := maxf(maxf(way_in.distance_to(rect.position), way_in.distance_to(rect.end)),
		maxf(way_in.distance_to(Vector2(rect.end.x, rect.position.y)), way_in.distance_to(Vector2(rect.position.x, rect.end.y))))
	# Most blocks are all in one, and well clear of any edge.
	for layer in FROM.size():
		if nearest >= FROM[layer] + WINDS + FINGERS and (layer + 1 >= FROM.size() or furthest < FROM[layer + 1] - WINDS - FINGERS) \
				or layer == 0 and furthest < FROM[1] - WINDS - FINGERS:
			out.fill(layer)
			return out
	var winds := HillMaker.noise(number * 7919 + 131, WINDS_OVER)
	var fingers := HillMaker.noise(number * 7919 + 173, FINGERS_OVER)
	for i in out.size():
		var cell := block * Hill.BLOCK + Vector2i(i % Hill.BLOCK, i / Hill.BLOCK)
		var there := far(cell)
		var off := clampf(winds.get_noise_2dv(cell) * 1.6, -1.0, 1.0) * WINDS + clampf(fingers.get_noise_2dv(cell) * 1.6, -1.0, 1.0) * FINGERS
		for layer in range(FROM.size() - 1, 0, -1):
			if there + off >= FROM[layer]:
				out[i] = layer
				break
	return out


# The same for every block of a hill.
static func for_hill(number: int, hill: Dictionary) -> Dictionary:
	var out := {}
	for block: Vector2i in hill:
		out[block] = make(number, block)
	return out


# Whether a lump of ore that would have been copper is iron instead, by its first tile. It's the same whichever block asks.
static func is_iron(number: int, first: Vector2i) -> bool:
	return far(first) >= IRON_FROM and posmod(hash([number, first, "ore"]), 100) >= STAYS_COPPER


# What the first tile of a lump is as far in as it is: only which kind it is ever changes, never where it is or how big.
static func ore_for(number: int, first: Vector2i, byte: int) -> int:
	if Deposits.is_first(byte) and Deposits.kind_of(byte) == Deposits.COPPER and is_iron(number, first):
		return Deposits.byte_of(Deposits.IRON, Deposits.size_of(byte), Deposits.turn_of(byte))
	return byte


# A block's rock with whatever comes further in put in it: iron for copper, and coal through plain rock. keeps is {tile: true} for the first tiles of lumps
# that stay as they are, for a hill people have dug. Rock that's been opened up is never anything but floor.
static func suit(number: int, block: Vector2i, rock: PackedByteArray, keeps := {}) -> void:
	for first in Hill.deposits_in(block, rock):
		if not keeps.has(first):
			var i := Hill.in_block(first)
			rock[i] = ore_for(number, first, rock[i])
	for cell in coal_in(number, block):
		var i := Hill.in_block(cell)
		if rock[i] in [Hill.ROCK, Hill.CRUMBLY]:
			rock[i] = Hill.COAL


# The tiles there'd be coal on in a block, if there's nothing but rock there: long bands two tiles thick, that bend as they go. Each stays in
# its own block.
static func coal_in(number: int, block: Vector2i) -> Dictionary:
	var out := {}
	var from := block * Hill.BLOCK
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([number, block, "coal"])
	for seam in SEAMS:
		var at_spot := Vector2(from) + Vector2(luck.randf_range(6.0, Hill.BLOCK - 6.0), luck.randf_range(6.0, Hill.BLOCK - 6.0))
		var way := luck.randf() * TAU
		var bends := luck.randf_range(-0.05, 0.05)
		var long := luck.randi_range(SEAM_LONG.x, SEAM_LONG.y)
		for i in long * 2:
			var is_across := absf(cos(way)) > absf(sin(way))
			var cell := Vector2i(at_spot.floor())
			for one: Vector2i in [cell, cell + (Vector2i.DOWN if is_across else Vector2i.RIGHT)]:
				if Hill.block_of(one) == block and Hill.has(one) and one.y < Hill.ALL.end.y - Hill.FRONT and far(one) >= COAL_FROM:
					out[one] = true
			at_spot += Vector2.from_angle(way) * 0.5
			way += bends * 0.5
	return out


# On opening a save: any block of the hill that has no layers yet is from before there were any, so it gets them, and what's in the rock nobody's
# uncovered changes to suit how far in it is. All that's been dug stays dug, and a lump that shows or that anyone's started on stays what it was. mine is state.mine.
static func bring_over(mine: Dictionary) -> void:
	for block: Vector2i in mine.layers.keys():
		var layers: PackedByteArray = mine.layers[block]
		if not mine.hill.has(block) or range(FROM.size()).reduce(func(sum: int, layer: int) -> int: return sum + layers.count(layer), 0) != layers.size():
			mine.layers.erase(block)
	var news: Array = mine.hill.keys().filter(func(block: Vector2i) -> bool: return not mine.layers.has(block))
	var keeps := {}
	for block: Vector2i in news:
		for first in Hill.deposits_in(block, mine.hill[block]):
			if mine.deposits.has(first) or _is_uncovered(mine.hill, first):
				keeps[first] = true
	for block: Vector2i in news:
		mine.layers[block] = make(mine.number, block)
		suit(mine.number, block, mine.hill[block], keeps)


# Whether there's floor beside any of a lump.
static func _is_uncovered(hill: Dictionary, first: Vector2i) -> bool:
	return Plot.cells(Deposits.tiles(first, Hill.kind_at(hill, first))).any(func(cell: Vector2i) -> bool:
		return Plot.SIDES.any(func(way: Vector2i) -> bool: return Hill.kind_at(hill, cell + way) == Hill.FLOOR))
