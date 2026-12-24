class_name HillMaker
extends RefCounted

# How the hill's rock is made, a block at a time (see Hill): the bands of crumbly rock, and what there is in it to find. That's caverns, old
# workings, pockets and deposits.
#
# A block has to come out the same whichever of them is made first, so it's only ever worked out from the hill's number and its own place.
# What lies across the edge between two blocks is worked out from the edge's place, so they both have the same there, and then each fits
# the rest of what's in it round that.
#
# None of this looks at anything but what it's given, or keeps anything, so the host can do it on another thread (see Digging).

const BLOCK := Hill.BLOCK
# The part of the hill everyone starts in: two blocks, worked out together as if they were one, so that some of what's there can be near the
# way in whichever side of the join that is.
const START := Rect2i(0, 0, BLOCK * 2, 50 - Hill.FRONT)

# Bands of crumbly rock: how wide they are, and how tight they wind. How wide drifts from the first of these times that to the second, over
# about this many tiles. By the mouth it's just that.
const BAND := 0.085
const WINDS := 0.045
const BAND_DRIFTS := Vector2(0.3, 1.8)
const DRIFTS_OVER := 260.0

# How many tiles of rock there are between any two things, at least.
const APART := 3
# How far inside its block what isn't across an edge stays, so whatever's in the next one is as far off as anything.
const OFF_EDGE := 2
# What's across an edge goes no further than this to either side of it, and stays this far from both ends of it, clear of the next edge's.
const EDGE_WIDE := 6
const EDGE_ENDS := EDGE_WIDE + APART + 1
const TRIES := 200

# What's near the way in is at least FROM_OPEN tiles from the tunnels it opens with. This many of each are no further from them than
# NEAR_WITHIN, so somebody's first tunnel has a fair chance of one.
const FROM_OPEN := 4
const NEAR_WITHIN := 10
const NEAR := {"cavern": 1, "working": 2, "pocket": 2, "copper": 3}
# How big the cavern near the way in is. A big one wouldn't fit.
const NEAR_CAVERN := Vector2i(18, 34)

# How many of each there are in a block, about, with what's across its edges. Each edge has this many of its own, and is half of it either
# block's. Eggs are a chance of one, so many times.
const CAVERNS := 5
const WORKINGS := 3
const POCKETS := 8
const COPPER := 14
const EGGS := 3
const QUARTZ := 2
const EDGE_POCKETS := 1
const EDGE_COPPER := 2
const EDGE_EGGS := 0.5
# And this many more in each block of The Rust, so there's something to bring home from there besides iron. They go in after everything else, where there's
# only plain rock, so all the rest is just where it was without them. The copper stays copper.
const RUST_EGGS := 2
const RUST_COPPER := 3

# How many tiles a cavern has, most of them nearer the least. For each PILLARS_EACH of them there's a pillar of rock left standing in it.
# And how likely one is to have copper showing in its wall.
const CAVERN_SIZE := Vector2i(15, 150)
# In The Rust they're this much bigger, and this much wider than they're deep, or the other way.
const HALLS_BIGGER := 1.4
const HALLS_FLAT := 0.72
const PILLARS_EACH := 45
const HAS_COPPER := 0.65

# How likely a deposit is to be large, and medium, by the mouth and from FAR_OFF tiles away from it on.
const LARGE := Vector2(0.1, 0.45)
const MEDIUM := Vector2(0.32, 0.35)
const FAR_OFF := 420.0

# The two that are always there, in the back walls of the old chambers, by their first tiles.
const FIRST_COPPER: Array[Vector2i] = [Vector2i(48, 28), Vector2i(59, 38)]


# One block.
static func make(number: int, block: Vector2i) -> PackedByteArray:
	var out := _bands(number, block)
	var here := Rect2i(block * BLOCK, Vector2i.ONE * BLOCK)
	for thing in _things_in(number, block):
		for cell: Vector2i in thing:
			if here.has_point(cell):
				out[Hill.in_block(cell)] = thing[cell]
	Layers.suit(number, block, out)
	_add_more(number, block, out)
	return out


# What's only in The Rust.
static func _add_more(number: int, block: Vector2i, rock: PackedByteArray) -> void:
	var rect := Rect2i(block * BLOCK, Vector2i.ONE * BLOCK).intersection(_hill()).grow(-OFF_EDGE)
	if Layers.far(rect.get_center()) < Layers.FROM[Layers.RUST]:
		return
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([number, block, "more"])
	var far := far_off(rect.get_center())
	for i in RUST_EGGS + RUST_COPPER:
		var one := _deposit(_some(Deposits.EGG if i < RUST_EGGS else Deposits.COPPER, luck, far))
		var size := _box(one).size
		for go in TRIES:
			var first := rect.position + Vector2i(luck.randi_range(0, rect.size.x - size.x), luck.randi_range(0, rect.size.y - size.y))
			if _is_plain(rock, Rect2i(first, size), block):
				for cell: Vector2i in one:
					rock[Hill.in_block(first + cell)] = one[cell]
				break


# Whether there's nothing but rock at some tiles and as far off them as things keep apart, all of it in The Rust, as much of that as is in this block.
static func _is_plain(rock: PackedByteArray, tiles: Rect2i, block: Vector2i) -> bool:
	return Plot.cells(tiles.grow(APART)).all(func(cell: Vector2i) -> bool:
		return Hill.block_of(cell) != block or rock[Hill.in_block(cell)] in [Hill.ROCK, Hill.CRUMBLY] and Layers.far(cell) >= Layers.FROM[Layers.RUST])


# Only the rock itself. The bands are one pattern all over the hill, so they run on from each block into the next.
static func _bands(number: int, block: Vector2i) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(BLOCK * BLOCK)
	out.fill(Hill.HARD)
	var bands := noise(number * 7919 + 17, WINDS)
	bands.fractal_octaves = 2
	var drifts := noise(number * 7919 + 71, 1.0 / DRIFTS_OVER)
	# All but the front, which stays hard.
	var ground := Rect2i(block * BLOCK, Vector2i.ONE * BLOCK).intersection(_hill())
	for y in range(ground.position.y, ground.end.y):
		var row := (y & (BLOCK - 1)) * BLOCK
		var wide := 0.0
		for x in range(ground.position.x, ground.end.x):
			if x & 7 == 0:
				var drift := lerpf(BAND_DRIFTS.x, BAND_DRIFTS.y, clampf(drifts.get_noise_2d(x, y) + 0.5, 0.0, 1.0))
				wide = BAND * lerpf(1.0, drift, clampf(far_off(Vector2i(x, y)) * FAR_OFF / DRIFTS_OVER, 0.0, 1.0))
			# Where the noise crosses nothing is a line that winds, so near it is a band.
			out[row + (x & (BLOCK - 1))] = Hill.CRUMBLY if absf(bands.get_noise_2d(x, y)) < wide else Hill.ROCK
	return out


static func noise(from: int, tight: float) -> FastNoiseLite:
	var luck := RandomNumberGenerator.new()
	luck.seed = from
	var out := FastNoiseLite.new()
	out.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	out.fractal_type = FastNoiseLite.FRACTAL_FBM
	out.fractal_octaves = 1
	out.frequency = tight
	out.seed = luck.randi() & 0x7fffffff
	return out


# Everywhere there's rock to put something in.
static func _hill() -> Rect2i:
	return Hill.ALL.grow_individual(0, 0, 0, -Hill.FRONT)


# How far a tile is from the way in, from 0 to 1 at FAR_OFF.
static func far_off(cell: Vector2i) -> float:
	return clampf(Vector2(cell).distance_to(Vector2(Mine.MOUTH_FROM, Mine.MOUTH_Y)) / FAR_OFF, 0.0, 1.0)


# Everything there is to find in a block, and some of what's just past its edges. Each is {tile: its kind}, in the hill's own cells.
static func _things_in(number: int, block: Vector2i) -> Array[Dictionary]:
	var is_start := block in Hill.FIRST_BLOCKS
	var rect := START if is_start else Rect2i(block * BLOCK, Vector2i.ONE * BLOCK).intersection(_hill())
	if not rect.has_area():
		return []
	var room := Room.new(rect.grow_individual(-OFF_EDGE, -OFF_EDGE, -OFF_EDGE, -OFF_EDGE))
	# [the block it's on the right of, or over, and which of those]
	var edges := [[Vector2i(-1, 0), 0], [Vector2i(1, 0), 0], [Vector2i(0, -1), 1], [Vector2i(1, -1), 1]] if is_start \
		else [[block + Vector2i.LEFT, 0], [block, 0], [block + Vector2i.UP, 1], [block, 1]]
	var on_edges := 0
	for edge: Array in edges:
		var here := _things_across(number, edge[0], edge[1])
		on_edges += 0 if here.is_empty() else 1
		for thing in here:
			room.put(thing, Vector2i.ZERO)
	if is_start:
		for first in FIRST_COPPER:
			room.put(_deposit(Deposits.byte_of(Deposits.COPPER, Deposits.SMALL, 0)), first)
		for open: Rect2i in Mine.DRIFTS + Mine.CHAMBERS:
			room.keep_off(open.grow(FROM_OPEN))
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([number, block if not is_start else Vector2i.ZERO])
	var share := float(rect.get_area()) / (BLOCK * BLOCK)
	var far := far_off(rect.get_center())
	var near := NEAR if is_start else {"cavern": 0, "working": 0, "pocket": 0, "copper": 0}
	var copper := roundi(COPPER * share) - on_edges * EDGE_COPPER / 2 - (FIRST_COPPER.size() if is_start else 0)
	# What's near the way in goes in before anything else can take its place, and then the biggest first.
	for i: int in near.cavern:
		var one := _cavern(luck, luck.randi_range(NEAR_CAVERN.x, NEAR_CAVERN.y))
		copper -= 1
		_add_copper(one, luck, far)
		room.fit(one, luck, true)
	var workings: Array = [_long_shaft, _bent_shaft, _crossed_shaft, _old_room]
	_shuffle(workings, luck)
	for i in roundi(WORKINGS * share):
		if i < near.working:
			room.fit(workings[i % workings.size()].call(luck), luck, true)
	for i: int in near.copper:
		copper -= 1
		room.fit(_deposit(_some(Deposits.COPPER, luck, far)), luck, true)
	for i: int in near.pocket:
		room.fit(_pocket(luck), luck, true)
	var sizes := range(roundi(CAVERNS * share) - near.cavern).map(func(_i: int) -> int: return roundi(CAVERN_SIZE.x * pow(float(CAVERN_SIZE.y) / CAVERN_SIZE.x, pow(luck.randf(), 0.8))))
	# The Rust's are wide halls.
	var halls := Layers.far(rect.get_center()) >= Layers.FROM[Layers.RUST]
	if halls:
		sizes = sizes.map(func(many: int) -> int: return mini(roundi(many * HALLS_BIGGER), CAVERN_SIZE.y))
	sizes.sort()
	sizes.reverse()
	for many: int in sizes:
		var has_copper := luck.randf() < HAS_COPPER
		# With no room for one that big, a smaller one might go in.
		while many >= CAVERN_SIZE.x:
			var one := _cavern(luck, many, halls)
			var has := has_copper and _add_copper(one, luck, far)
			if room.fit(one, luck):
				copper -= int(has)
				break
			many /= 2
	for i in roundi(WORKINGS * share):
		if i >= near.working:
			room.fit(workings[i % workings.size()].call(luck), luck)
	for i in copper:
		room.fit(_deposit(_some(Deposits.COPPER, luck, far)), luck)
	for i in roundi(QUARTZ * share):
		room.fit(_deposit(Deposits.byte_of(Deposits.QUARTZ, Deposits.MEDIUM if luck.randf() < MEDIUM.x else Deposits.SMALL, luck.randi() % 2)), luck)
	for i in maxi(roundi(EGGS * share - on_edges * EDGE_EGGS / 2.0), 0):
		room.fit(_deposit(_some(Deposits.EGG, luck, far)), luck)
	for i in roundi(POCKETS * share) - on_edges * EDGE_POCKETS / 2 - near.pocket:
		room.fit(_pocket(luck), luck)
	return room.things


# What lies across the edge on the right of a block, or under it (which 0 and 1). It's the same for the blocks on both sides of it.
static func _things_across(number: int, block: Vector2i, which: int) -> Array[Dictionary]:
	var line := (block + Vector2i.ONE) * BLOCK
	var rect := Rect2i(line.x - EDGE_WIDE, block.y * BLOCK + EDGE_ENDS, EDGE_WIDE * 2, BLOCK - EDGE_ENDS * 2) if which == 0 \
		else Rect2i(block.x * BLOCK + EDGE_ENDS, line.y - EDGE_WIDE, BLOCK - EDGE_ENDS * 2, EDGE_WIDE * 2)
	var room := Room.new(rect.intersection(_hill().grow(-OFF_EDGE)))
	if room.rect.size.x < EDGE_WIDE * 2 or room.rect.size.y < EDGE_WIDE * 2:
		return []
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([number, block, which])
	var far := far_off(rect.get_center())
	var things := [_pocket(luck)]
	for i in EDGE_COPPER:
		things.append(_deposit(_some(Deposits.COPPER, luck, far)))
	if luck.randf() < EDGE_EGGS:
		things.append(_deposit(_some(Deposits.EGG, luck, far)))
	for thing: Dictionary in things:
		room.fit_across(thing, luck, which, line[which])
	return room.things


# Rock with things put in it, and the tiles too near one of those for anything else.
class Room:
	var rect: Rect2i
	var things: Array[Dictionary] = []
	var _taken := PackedByteArray()

	func _init(of: Rect2i) -> void:
		rect = of
		_taken.resize(maxi(rect.get_area(), 0))

	func keep_off(tiles: Rect2i) -> void:
		for cell in Plot.cells(tiles.intersection(rect)):
			_take(cell)

	func _take(cell: Vector2i) -> void:
		_taken[(cell.y - rect.position.y) * rect.size.x + cell.x - rect.position.x] = 1

	# Puts one in, moved this far, whether or not there's room.
	func put(thing: Dictionary, by: Vector2i) -> void:
		var out := {}
		for cell: Vector2i in thing:
			out[cell + by] = thing[cell]
		things.append(out)
		# Each tile and those near it, across and then down, which is far fewer to go over than a square round each.
		var wide := {}
		for cell: Vector2i in out:
			for x in range(cell.x - APART, cell.x + APART + 1):
				wide[Vector2i(x, cell.y)] = true
		for cell: Vector2i in wide:
			if cell.x >= rect.position.x and cell.x < rect.end.x:
				for y in range(maxi(cell.y - APART, rect.position.y), mini(cell.y + APART + 1, rect.end.y)):
					_take(Vector2i(cell.x, y))

	func _fits(thing: Dictionary, by: Vector2i) -> bool:
		for cell: Vector2i in thing:
			var at := cell + by - rect.position
			if at.x < 0 or at.y < 0 or at.x >= rect.size.x or at.y >= rect.size.y or _taken[at.y * rect.size.x + at.x] != 0:
				return false
		return true

	# Puts one in wherever there's room, by luck, and near the way in if it has to be. Whether there was any.
	func fit(thing: Dictionary, luck: RandomNumberGenerator, is_near := false) -> bool:
		var box := HillMaker._box(thing)
		var open: Array[Rect2i] = Mine.DRIFTS + Mine.CHAMBERS
		for go in TRIES:
			var among := rect
			if is_near:
				# From just past what's kept off, on any side of it.
				among = open[luck.randi() % open.size()].grow(NEAR_WITHIN).grow_individual(box.size.x - 1, box.size.y - 1, 0, 0)
				among.size += box.size - Vector2i.ONE
			var spare := among.size - box.size
			if spare.x < 0 or spare.y < 0:
				return false
			var by := among.position - box.position + Vector2i(luck.randi_range(0, spare.x), luck.randi_range(0, spare.y))
			if _fits(thing, by):
				put(thing, by)
				return true
		return false

	# The same for one that has to lie across a line, which axis 0 or 1 is this far along.
	func fit_across(thing: Dictionary, luck: RandomNumberGenerator, axis: int, line: int) -> void:
		var box := HillMaker._box(thing)
		var along := 1 - axis
		for go in TRIES:
			var at := Vector2i.ZERO
			at[axis] = line - luck.randi_range(1, box.size[axis] - 1) if box.size[axis] > 1 else line
			at[along] = luck.randi_range(rect.position[along], rect.end[along] - box.size[along])
			if _fits(thing, at - box.position):
				put(thing, at - box.position)
				return


static func _box(thing: Dictionary) -> Rect2i:
	var cells := thing.keys()
	var out := Rect2i(cells[0], Vector2i.ONE)
	for cell: Vector2i in cells:
		out = out.merge(Rect2i(cell, Vector2i.ONE))
	return out


# What there is to find. Each is {tile: its kind}, from about its own corner.

static func _of(cells: Array, kind: int) -> Dictionary:
	var out := {}
	for cell: Vector2i in cells:
		out[cell] = kind
	return out


# A deposit with this first tile.
static func _deposit(byte: int) -> Dictionary:
	var out := _of(Plot.cells(Deposits.tiles(Vector2i.ZERO, byte)), Deposits.PART)
	out[Vector2i.ZERO] = byte
	return out


# One of a kind, as it comes this far off: its first tile.
static func _some(kind: int, luck: RandomNumberGenerator, far: float) -> int:
	var lot := luck.randf()
	var turn := luck.randi() % 2
	if kind == Deposits.EGG:
		return Deposits.byte_of(kind, Deposits.SMALL, turn)
	var large := lerpf(LARGE.x, LARGE.y, far)
	return Deposits.byte_of(kind, Deposits.LARGE if lot < large else Deposits.MEDIUM if lot < large + lerpf(MEDIUM.x, MEDIUM.y, far) else Deposits.SMALL, turn)


# Hollowed out by water, not by anyone: a few rounded rooms run together, about this many tiles in all, none of them quite round.
# A hall is all stretched the one way, and goes on that way too.
static func _cavern(luck: RandomNumberGenerator, many: int, is_hall := false) -> Dictionary:
	var cells := {}
	var big := sqrt(many / PI)
	var lies := luck.randi() % 2 if is_hall else 0
	var middle := Vector2.ZERO
	for go in 14:
		var wide := maxf(big * luck.randf_range(0.45, 0.8), 1.6)
		var squash := luck.randf_range(0.72, 1.35)
		if is_hall:
			squash = HALLS_FLAT if lies == 0 else 1.0 / HALLS_FLAT
		var lumps := luck.randi_range(2, 4)
		var turn := luck.randf() * TAU
		var room := {}
		var from := Vector2i((middle - Vector2.ONE * wide * 1.7).floor())
		for cell in Plot.cells(Rect2i(from, Vector2i.ONE * (ceili(wide * 3.4) + 1))):
			var off := (Vector2(cell) + Vector2.ONE * 0.5 - middle) * Vector2(squash, 1.0 / squash)
			if off.length() < wide * (1.0 + 0.2 * sin(off.angle() * lumps + turn)):
				room[cell] = true
		if cells.is_empty() or cells.size() + room.size() < many * 1.5:
			cells.merge(room)
		if cells.size() >= many:
			break
		middle += (Vector2.from_angle(luck.randf() * TAU) * (Vector2.ONE if not is_hall else Vector2(1.5, 0.35) if lies == 0 else Vector2(0.35, 1.5))) * wide * luck.randf_range(0.9, 1.3)
	# No dead ends a tile wide, or crumbs off on their own.
	for go in 2:
		for cell: Vector2i in cells.keys():
			if Plot.SIDES.filter(func(way: Vector2i) -> bool: return cells.has(cell + way)).size() < 2:
				cells.erase(cell)
	var out := _of(_biggest(cells), Hill.CAVERN)
	var inside := out.keys().filter(func(cell: Vector2i) -> bool: return Plot.cells(Rect2i(cell, Vector2i.ONE).grow(1)).all(func(near: Vector2i) -> bool: return out.has(near)))
	var pillars: Array[Vector2i] = []
	for go in 12:
		if inside.is_empty() or pillars.size() >= out.size() / PILLARS_EACH:
			break
		var cell: Vector2i = inside[luck.randi() % inside.size()]
		if pillars.all(func(other: Vector2i) -> bool: return (other - cell).length_squared() > 9):
			pillars.append(cell)
	for cell in pillars:
		out.erase(cell)
	return out


# The most of some tiles that are all joined up.
static func _biggest(cells: Dictionary) -> Array[Vector2i]:
	var left := cells.duplicate()
	var best: Array[Vector2i] = []
	while not left.is_empty():
		var run: Array[Vector2i] = [left.keys()[0]]
		left.erase(run[0])
		var i := 0
		while i < run.size():
			for way: Vector2i in Plot.SIDES:
				if left.erase(run[i] + way):
					run.append(run[i] + way)
			i += 1
		if run.size() > best.size():
			best = run
	return best


# Copper in a cavern's wall, so it shows as soon as somebody breaks in. Whether there was anywhere for it.
static func _add_copper(cavern: Dictionary, luck: RandomNumberGenerator, far: float) -> bool:
	var cells := cavern.keys()
	var box := _box(cavern)
	var byte := _some(Deposits.COPPER, luck, far)
	var size := Deposits.tiles(Vector2i.ZERO, byte).size
	for go in 40:
		var way: Vector2i = Plot.SIDES[luck.randi() % 4]
		var by: Vector2i = cells[luck.randi() % cells.size()] + way
		# It goes on from there, away from the cavern, and to either side by luck.
		var first := by - Vector2i(size.x - 1 if way.x < 0 else 0, size.y - 1 if way.y < 0 else 0)
		if way.x == 0:
			first.x -= luck.randi_range(0, size.x - 1)
		else:
			first.y -= luck.randi_range(0, size.y - 1)
		var tiles := Plot.cells(Rect2i(first, size))
		# Never in place of a pillar, where it'd be out on its own.
		if tiles.any(func(cell: Vector2i) -> bool: return cavern.has(cell)) or Rect2i(first, size).grow(2).intersection(box) == Rect2i(first, size).grow(2):
			continue
		var one := _deposit(byte)
		for cell: Vector2i in one:
			cavern[cell + first] = one[cell]
		return true
	return false


# Two wide and straight, running off into the dark.
static func _long_shaft(luck: RandomNumberGenerator) -> Dictionary:
	var long := luck.randi_range(12, 16)
	return _turned(Plot.cells(Rect2i(0, 0, long, 2)), luck)


# One wide, round two corners. The shortest is still long enough for a shaft: see Hill.SHAFT_FROM.
static func _bent_shaft(luck: RandomNumberGenerator) -> Dictionary:
	var first := luck.randi_range(6, 8)
	var down := luck.randi_range(4, 6)
	var out := {}
	for rect: Rect2i in [Rect2i(0, 0, first, 1), Rect2i(first - 1, 0, 1, down), Rect2i(first - 1, down - 1, luck.randi_range(6, 8), 1)]:
		for cell in Plot.cells(rect):
			out[cell] = true
	return _turned(out.keys(), luck)


# One wide, with short ways off it to either side that never found anything.
static func _crossed_shaft(luck: RandomNumberGenerator) -> Dictionary:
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
static func _old_room(luck: RandomNumberGenerator) -> Dictionary:
	var size := Vector2i(luck.randi_range(6, 7), luck.randi_range(5, 6))
	var out := []
	for cell in Plot.cells(Rect2i(Vector2i.ZERO, size)):
		var is_corner := cell.x in [0, size.x - 1] and cell.y in [0, size.y - 1]
		if not is_corner and cell != Vector2i(size.x / 2, size.y / 2):
			out.append(cell)
	return _turned(out, luck)


# A gap in the rock no bigger than a cupboard, that grows a tile at a time.
static func _pocket(luck: RandomNumberGenerator) -> Dictionary:
	var out := [Vector2i.ZERO]
	var many := luck.randi_range(5, 9)
	while out.size() < many:
		var next: Vector2i = out[luck.randi() % out.size()] + Plot.SIDES[luck.randi() % 4]
		if not next in out:
			out.append(next)
	return _of(out, Hill.HOLLOW)


static func _turned(cells: Array, luck: RandomNumberGenerator) -> Dictionary:
	return _of(cells.map(func(cell: Vector2i) -> Vector2i: return Vector2i(-cell.y, cell.x)) if luck.randf() < 0.5 else cells, Hill.HOLLOW)


static func _shuffle(list: Array, luck: RandomNumberGenerator) -> void:
	for i in range(list.size() - 1, 0, -1):
		var other := luck.randi_range(0, i)
		var was: Variant = list[i]
		list[i] = list[other]
		list[other] = was
