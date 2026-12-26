class_name ChristmasLook
extends RefCounted

# Christmas as it's drawn: the tree, small enough for a stop and big enough for the main street, what's wrapped under it, and what goes
# on walls and doors. All made of Blocks, front to -z, standing on their feet.

const GREENS: Array[Color] = [Color("4f9a5c"), Color("5fae66"), Color("7cc074")]
const RED := Color("d94a3d")
const GOLD := Color("f4d03f")
const CREAM := Color("fff3d6")
const TIN := Color("b43a34")
const GUMNUT := Color("8a5a3a")
const PAPERS: Array[Color] = [Color("d94a3d"), Color("3f7fd1"), Color("4fa75a"), Color("f4d03f"), Color("8f74d1"), Color("fff3d6")]
const RIBBONS: Array[Color] = [Color("fff3d6"), Color("f4d03f"), Color("d94a3d"), Color("d94a3d"), Color("fff3d6"), Color("4fa75a")]
# How many of what's under a tree are drawn: past that there's no more room for any to show.
const MOST_UNDER := 9
# The bulbs' colours with no light in them.
const UNLIT := 0.28
# What a tree throws round it at night.
const TREE_LIGHT := Color(1.5, 1.15, 0.7)


# A tree this high from the ground to the tip of its star, in a tin. lit has its bulbs and star on their own.
static func tree(blocks: Blocks, lit: Blocks, high: float, wide: float) -> void:
	var foot := high * 0.1
	blocks.tube(Vector3.ZERO, foot * 1.5, wide * 0.15, wide * 0.19, TIN, 9)
	blocks.tube(Vector3(0.0, foot * 1.1, 0.0), foot * 0.45, wide * 0.197, wide * 0.197, CREAM, 9)
	blocks.tube(Vector3(0.0, foot * 1.5, 0.0), foot * 0.9, wide * 0.045, wide * 0.045, Paint.TIMBER_SHADE, 6)
	# Four skirts of needles, each tucked up into the one over it.
	var top := high * 0.93
	var low := foot * 1.95
	var skirts := 4
	for i in skirts:
		var from := lerpf(low, top, i / float(skirts) * 0.92)
		var to := minf(from + (top - low) * 0.4, top)
		var radius := wide * 0.5 * (1.0 - i * 0.21)
		blocks.tube(Vector3(0.0, from, 0.0), to - from, radius, radius * 0.16, GREENS[i % 3], 10, Basis(Vector3.UP, i * 0.31))
		# Baubles and bulbs by turns round the hem of each.
		var many := 10 - i * 2
		for n in many:
			var around := TAU * (n + i * 0.5) / many
			var out := Vector3(cos(around), 0.0, sin(around))
			var up := 0.16 if n % 2 == 0 else 0.42
			var at := Vector3(0.0, lerpf(from, to, up), 0.0) + out * (radius * lerpf(1.0, 0.16, up) + 0.012)
			var size := wide * 0.062
			if n % 2 == 0:
				blocks.lump(at, Vector3.ONE * size * 1.35, PAPERS[(n / 2 + i) % 4], 6)
			else:
				var color: Color = StringsLook.XMAS[(n / 2 + i) % StringsLook.XMAS.size()]
				blocks.lump(at, Vector3.ONE * size, color.darkened(UNLIT), 5)
				lit.lump(at, Vector3.ONE * size * 1.12, color, 5)
	_star(blocks, Vector3(0.0, top + high * 0.012, 0.0), high * 0.085, GOLD.darkened(0.12))
	_star(lit, Vector3(0.0, top + high * 0.012, 0.0), high * 0.09, GOLD)


# Five short points, the same from the front and the side so it's a star whichever way the land's turned.
static func _star(blocks: Blocks, middle: Vector3, radius: float, color: Color) -> void:
	for turn in [Basis.IDENTITY, Basis(Vector3.UP, PI / 2.0)]:
		for i in 5:
			var way: Basis = turn * Basis(Vector3.BACK, TAU * i / 5.0)
			blocks.box(middle + way * Vector3(0.0, radius * 0.5, 0.0), Vector3(radius * 0.42, radius, radius * 0.24), color, way)


# So many presents round a tree's foot, on a two by two spot. The same number's always the same heap.
static func under(blocks: Blocks, many: int) -> void:
	for i in mini(many, MOST_UNDER):
		# The front and the sides first, where they're seen.
		var around := -PI / 2.0 + (ceili(i / 2.0) * (1.0 if i % 2 == 0 else -1.0)) * TAU / MOST_UNDER
		var at := Vector3(cos(around), 0.0, sin(around)) * (0.72 + 0.08 * (i % 2))
		var size := Vector3(0.26 + 0.06 * (i % 3), 0.18 + 0.07 * ((i * 2) % 3), 0.24 + 0.05 * ((i + 1) % 3))
		present(blocks, at, size, i, Basis(Vector3.UP, 0.5 * i))


static func heap(many: int) -> Mesh:
	return Blocks.keep("presents %d" % many, func() -> Mesh:
		var blocks := Blocks.new()
		under(blocks, many)
		return blocks.mesh())


static func present(blocks: Blocks, foot: Vector3, size: Vector3, number: int, turn := Basis.IDENTITY) -> void:
	var ribbon := RIBBONS[number % RIBBONS.size()]
	var middle := foot + Vector3.UP * size.y / 2.0
	blocks.box(middle, size, PAPERS[number % PAPERS.size()], turn)
	blocks.box(middle, Vector3(size.x * 0.2, size.y + 0.012, size.z + 0.012), ribbon, turn)
	blocks.box(middle, Vector3(size.x + 0.012, size.y + 0.01, size.z * 0.2), ribbon, turn)
	for side in [-1.0, 1.0]:
		blocks.box(foot + Vector3.UP * (size.y + 0.03) + turn * Vector3(side * 0.045, 0.0, 0.0), Vector3(0.08, 0.045, 0.04), ribbon, turn * Basis(Vector3.BACK, side * 0.45))


# A ring of gum leaves and gumnuts with a red bow, flat to a wall behind it at +z, its middle at middle.
static func wreath(blocks: Blocks, middle: Vector3, across: float) -> void:
	var ring := across * 0.37
	var many := 12
	for i in many:
		var around := TAU * i / many
		var way := Vector3(cos(around), sin(around), 0.0)
		blocks.box(middle + way * ring, Vector3(across * 0.24, across * 0.17, across * 0.13), GREENS[i % 3], Basis(Vector3.BACK, around + PI / 2.0 + (0.5 if i % 2 == 0 else -0.35)))
		if i % 3 == 1:
			blocks.lump(middle + way * ring + Vector3.FORWARD * across * 0.09, Vector3.ONE * across * 0.1, GUMNUT, 5)
	var bow := middle + Vector3(0.0, -ring, -across * 0.1)
	for side in [-1.0, 1.0]:
		blocks.box(bow + Vector3(side * across * 0.11, across * 0.02, 0.0), Vector3(across * 0.2, across * 0.13, across * 0.07), RED, Basis(Vector3.BACK, side * 0.35))
		blocks.box(bow + Vector3(side * across * 0.06, -across * 0.13, 0.0), Vector3(across * 0.07, across * 0.2, across * 0.05), RED.darkened(0.12), Basis(Vector3.BACK, side * 0.25))
	blocks.box(bow, Vector3.ONE * across * 0.1, RED.lightened(0.1))


# A length of tinsel looped along a wall behind it at +z, from middle, this long: silver and gold by turns, and shaggy.
static func tinsel(blocks: Blocks, middle: Vector3, long: float) -> void:
	var loops := 2
	var bits := 18
	for i in bits:
		var along := (i + 0.5) / bits
		var down := absf(sin(along * PI * loops)) * long * 0.2
		var color := [Color("dfe7ee"), GOLD, Color("c3ccd6"), GOLD.lightened(0.25)][i % 4] as Color
		blocks.box(middle + Vector3((along - 0.5) * long, long * 0.1 - down, 0.0), Vector3(long / bits * 1.5, 0.075, 0.075), color, Basis(Vector3.BACK, i * 0.9) * Basis(Vector3.RIGHT, i * 0.7))
	for i in loops + 1:
		blocks.box(middle + Vector3((i / float(loops) - 0.5) * long * 0.97, long * 0.11, -0.01), Vector3(0.07, 0.09, 0.07), RED)


# A kookaburra cut out of one bit of camphor laurel, sat on its own stump and a bit rough.
static func kookaburra(blocks: Blocks) -> void:
	var pale := Color("ecd6ae")
	var brown := Color("7a5136")
	blocks.tube(Vector3.ZERO, 0.07, 0.105, 0.095, Paint.TIMBER, 8)
	blocks.lump(Vector3(0.0, 0.17, 0.0), Vector3(0.14, 0.2, 0.15), pale, 7)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * 0.068, 0.17, 0.02), Vector3(0.022, 0.13, 0.11), brown, Basis(Vector3.RIGHT, 0.3))
	blocks.box(Vector3(0.0, 0.1, 0.09), Vector3(0.05, 0.1, 0.03), brown, Basis(Vector3.RIGHT, -0.5))
	blocks.lump(Vector3(0.0, 0.3, -0.01), Vector3(0.14, 0.12, 0.14), pale.lightened(0.15), 7)
	blocks.box(Vector3(0.0, 0.345, 0.005), Vector3(0.09, 0.03, 0.1), brown)
	for side in [-1.0, 1.0]:
		blocks.box(Vector3(side * 0.064, 0.305, -0.015), Vector3(0.016, 0.026, 0.06), brown)
	blocks.box(Vector3(0.0, 0.29, -0.1), Vector3(0.04, 0.035, 0.1), Color("3a2b2a"))
