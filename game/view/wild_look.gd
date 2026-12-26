class_name WildLook
extends RefCounted

# What grows, and the rocks: a few shapes of each, and which one stands in which cell.

const VARIANTS := WildBody.VARIANTS
const TRUNK := Color("ddcfba")
# Two browns, for what's still peeling off a gum.
const OLD_BARK := [Color("8e5634"), Color("a8734c")]
const TRUNK_SHADE := Color("b59c86")
const GUM_LEAVES := [Color("7d9c5a"), Color("94b269"), Color("6b8d52")]
# Bluer than a gum's.
const WATTLE_LEAVES := [Color("6b9a5a"), Color("86ad64"), Color("5d8f58")]
const GOLD := [Color("f4d03f"), Color("fdd97a")]
const JACARANDA_LEAVES := [Color("7fa65a"), Color("92b668"), Color("6f9650")]
const JACARANDA_BARK := Color("9a8272")
const BUSH_LEAVES := [Color("6a9250"), Color("86a85c"), Color("9db866")]
const GRASS_BLADES := [Color("8fae55"), Color("a9bd62"), Color("74974c"), Color("c0b572")]
# Greener, as there are three times as many in long grass, and darker down where each comes up.
const LONG_GRASS := [Color("7c9e4e"), Color("8fae55"), Color("668c49"), Color("a9bd62")]
const ROOT := Color("5f8748")
const SEEDS := [Color("98a860"), Color("a9b872")]
const WEED_LEAVES := [Color("6f9a55"), Color("5a8650")]
const THISTLE := Color("a65fb0")
# These are too thin to have a dark line or a shadow.
const FINE := ["grass", "weeds", "flowers"]
# What goes thin when it covers me, and where its leaves are. See thin.gdshaderinc.
const THINS := {"gum": {"low": 3.4, "high": 4.3, "wide": 1.9}, "wattle": {"low": 1.2, "high": 1.8, "wide": 1.3}, "jacaranda": {"low": 2.5, "high": 3.4, "wide": 2.1}}
const PETALS := Color("a680db")
# What drops leaves on the wind.
const SHEDS := ["gum", "wattle", "jacaranda"]
# How high the top of each that moves in the wind is. See wind.gdshaderinc.
const TALL := {"gum": 3.9, "wattle": 2.3, "jacaranda": 3.4, "bush": 1.1, "sapling": 1.1}
# Which of tree.gdshader's blooms each has. A gum has none, and is green all year.
const BLOOMS := {"wattle": 1, "jacaranda": 2}

# How loose each corner of Blocks.leaf()'s four halves is: not at all where it's held, and all the way at the tip.
const LEAF_LOOSE := [[Vector2.ZERO, Vector2(0.45, 0.0), Vector2(0.45, 0.0)], [Vector2(1.0, 0.0), Vector2(0.45, 0.0), Vector2(0.45, 0.0)],
	[Vector2.ZERO, Vector2(0.45, 0.0), Vector2(0.45, 0.0)], [Vector2(1.0, 0.0), Vector2(0.45, 0.0), Vector2(0.45, 0.0)]]


static func material(what: String) -> Material:
	return Blocks.blades() if what in FINE else Blocks.bush() if what == "bush" else Blocks.sapling() if what == "sapling" else Blocks.tree(what) if THINS.has(what) else Blocks.wild()


# On the slower PCs trees and bushes do without their loose leaves. See Breeze.
static var is_plain := false


# Takes the loose leaves off everything that has them, or puts them back. They're the same meshes with something else in them, so whatever
# draws them needn't know.
static func spare(now_plain: bool) -> void:
	if is_plain == now_plain:
		return
	is_plain = now_plain
	for what: String in TALL:
		for variant in WildBody.VARIANTS:
			var kept := mesh(what, variant) as ArrayMesh
			var arrays := _make(what, variant).surface_get_arrays(0)
			kept.clear_surfaces()
			kept.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			kept.surface_set_material(0, material(what))


static func mesh(what: String, variant: int) -> Mesh:
	return Blocks.keep("wild %s %d" % [what, variant], _make.bind(what, variant))


# {variant, transform} for whatever stands in this cell. The same on every PC.
static func standing(cell: Vector2i, what: String) -> Dictionary:
	var placed := WildBody.placed(cell, what)
	var foot := Vector3(placed.foot.x, 0.0, placed.foot.y)
	return {"variant": placed.variant, "transform": Transform3D(Basis(Vector3.UP, placed.turn).scaled(Vector3.ONE * placed.size), foot)}


# The same, as it's drawn: grass and weeds are longer in some places than others. grown is how far a new one has come up, as Growing has it.
# Tall as well as big would be bigger all over, so it's only as wide as it was. See blades.gdshader.
static func drawn(cell: Vector2i, what: String, grown := 1.0) -> Dictionary:
	var out := standing(cell, what)
	if what in Growing.GROWS:
		out.transform.basis.y *= length_at(cell) * grown
	return out


# How long full-grown grass is here, from 0 to 1.
static func length_at(cell: Vector2i) -> float:
	return clampf(0.66 + 0.27 * sin(cell.x * 0.53 + cell.y * 0.31) + 0.22 * sin(cell.y * 0.71 - cell.x * 0.23 + 1.3), 0.35, 1.0)


static func _make(what: String, variant: int) -> Mesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(what) + variant * 7919
	var blocks := Blocks.new()
	# How loose each corner is, for what moves in the wind: see tree.gdshader.
	var loose := PackedVector2Array()
	match what:
		"gum":
			_gum(blocks, loose, luck)
		"wattle":
			_wattle(blocks, loose, luck)
		"jacaranda":
			_jacaranda(blocks, loose, luck)
		"gum_stump":
			_stump(blocks, luck, 0.23, 0.32, TRUNK)
		"wattle_stump":
			_stump(blocks, luck, 0.14, 0.24, TRUNK_SHADE.darkened(0.2))
		"sapling":
			blocks.tube(Vector3.ZERO, 0.75, 0.045, 0.02, TRUNK_SHADE, 5)
			for i in 3:
				blocks.lump(Vector3(luck.randf_range(-0.12, 0.12), 0.5 + i * 0.17, luck.randf_range(-0.12, 0.12)), Vector3(0.34, 0.2, 0.34), GUM_LEAVES[i].lightened(0.1), 5)
				_hang(blocks, loose, luck, Vector3(0.0, 0.5 + i * 0.17, 0.0), Vector3(0.4, 0.2, 0.4), GUM_LEAVES[i].lightened(0.14), 5, 0.08, 0.12)
		"log":
			_log(blocks, luck)
		"bush":
			for i in 4:
				var spot := Vector3(luck.randf_range(-0.2, 0.2), 0.24 + i * 0.09, luck.randf_range(-0.2, 0.2))
				var size := Vector3(0.66, 0.48, 0.62) * luck.randf_range(0.8, 1.05)
				blocks.lump(spot, size, BUSH_LEAVES[i % 3])
				_hang(blocks, loose, luck, spot, size, BUSH_LEAVES[i % 3], 5, 0.1, 0.12)
		"grass", "weeds", "flowers":
			return _blades(what, variant, luck)
		"rock":
			for i in 4:
				var wide := luck.randf_range(0.26, 0.44)
				blocks.lump(Vector3(luck.randf_range(-0.25, 0.25), wide * 0.28, luck.randf_range(-0.25, 0.25)), Vector3(wide, wide * 0.75, wide), Paint.STONES[i % 3], 6)
		"boulder":
			blocks.lump(Vector3(0.0, 0.36, 0.0), Vector3(1.06, 0.96, 0.96), Paint.STONES[0], 7)
			blocks.lump(Vector3(0.14, 0.6, 0.08), Vector3(0.66, 0.6, 0.66), Paint.STONES[1], 6)
			blocks.lump(Vector3(-0.36, 0.16, -0.26), Vector3(0.46, 0.4, 0.42), Paint.STONES[2], 6)
			blocks.lump(Vector3(0.1, 0.83, 0.02), Vector3(0.4, 0.14, 0.34), BUSH_LEAVES[2], 6)
	if not loose.is_empty():
		_hold(blocks, loose, 0.0)
	return blocks.mesh(material(what), Vector3.ONE, loose)


# Tall and pale, with the leaves in clumps at the top and bark hanging at the foot.
static func _gum(blocks: Blocks, loose: PackedVector2Array, luck: RandomNumberGenerator) -> void:
	var lean := Basis(Vector3(luck.randf() - 0.5, 0.0, luck.randf() - 0.5).normalized(), 0.08)
	var high := luck.randf_range(2.5, 3.1)
	blocks.tube(Vector3.ZERO, 0.45, 0.25, 0.175, TRUNK, 7, lean)
	blocks.tube(Vector3.ZERO, high, 0.18, 0.11, TRUNK, 7, lean)
	_old_bark(blocks, luck, lean, high)
	var fork := lean * Vector3.UP * (high - 0.1)
	for i in 3:
		var turn := Basis(Vector3.UP, i * TAU / 3.0 + luck.randf()) * Basis(Vector3.RIGHT, 0.5 + luck.randf() * 0.25)
		blocks.tube(fork, 1.1, 0.08, 0.04, TRUNK_SHADE if i == 1 else TRUNK, 5, turn)
		var tip := fork + turn * Vector3.UP * 1.1
		var clumps := [[tip, Vector3(1.3, 0.62, 1.2), GUM_LEAVES[i]],
			[tip + Vector3(luck.randf() - 0.5, 0.38, luck.randf() - 0.5), Vector3(0.95, 0.52, 0.95), GUM_LEAVES[(i + 1) % 3].lightened(0.07)],
			[tip + turn * Vector3(luck.randf_range(-0.6, 0.6), -0.2, -0.5), Vector3(0.7, 0.42, 0.7), GUM_LEAVES[i].darkened(0.08)]]
		for clump: Array in clumps:
			blocks.lump(clump[0], clump[1], clump[2])
			# They hang straight down off the ends.
			_hang(blocks, loose, luck, clump[0], clump[1], clump[2], 8, 0.13, 0.26)


# What hasn't peeled off yet: a few streaks up the trunk, each as long as it likes, thin at the top. Some trees hardly have any.
static func _old_bark(blocks: Blocks, luck: RandomNumberGenerator, lean: Basis, high: float) -> void:
	var around := luck.randf() * TAU
	for i in luck.randi_range(1, 4):
		around += luck.randf_range(0.9, 1.9)
		var out := Vector3.FORWARD.rotated(Vector3.UP, around)
		var long := luck.randf_range(0.35, 1.5)
		# Tipped in as much as the trunk narrows.
		var tip := Basis(out.cross(Vector3.UP), -0.07 / high - 0.02)
		var wide := luck.randf_range(0.05, 0.085)
		blocks.tube(lean * (out * 0.145), long, wide, 0.015, OLD_BARK[i % 2], 5, lean * tip)
		blocks.tube(lean * (out * 0.19), 0.3, wide * 0.9, 0.02, OLD_BARK[i % 2], 5, lean * Basis(out.cross(Vector3.UP), 0.22))


# A few thin stems and a loose, round top. It's made in full bloom, all soft gold heads with the green showing through, and the season has
# them go to leaf when it's not out.
static func _wattle(blocks: Blocks, loose: PackedVector2Array, luck: RandomNumberGenerator) -> void:
	for i in 3:
		var turn := Basis(Vector3.UP, i * TAU / 3.0 + luck.randf() * 0.7) * Basis(Vector3.RIGHT, 0.24 + luck.randf() * 0.14)
		blocks.tube(Vector3.ZERO, 1.35, 0.075, 0.035, TRUNK_SHADE.darkened(0.28), 5, turn)
	for i in 9:
		var out := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 6.0 + luck.randf() * 0.5) * (0.58 if i < 6 else 0.27)
		var middle := out + Vector3.UP * (1.12 + (i % 2) * 0.2 if i < 6 else 1.66 + (i % 3) * 0.08)
		var size := Vector3(0.74, 0.5, 0.72) * luck.randf_range(0.88, 1.1)
		blocks.lump(middle, size, WATTLE_LEAVES[i % 3])
		_hang(blocks, loose, luck, middle, size, WATTLE_LEAVES[i % 3], 5, 0.1, 0.2)
		var gold := _own(luck)
		for j in 3 if is_plain else 4:
			var round_it := Vector3.FORWARD.rotated(Vector3.UP, (j + gold.randf() * 0.6) * TAU / (3.0 if is_plain else 4.0))
			blocks.lump(middle + round_it * size * 0.3 + Vector3.UP * size.y * gold.randf_range(0.16, 0.4), Vector3(0.42, 0.28, 0.42) * gold.randf_range(0.8, 1.15), GOLD[0 if j % 3 else 1], 4)
		_hold(blocks, loose, 0.0)
		if is_plain:
			continue
		for j in 7:
			var round_it := Vector3.FORWARD.rotated(Vector3.UP, (j + gold.randf()) * TAU / 7.0)
			_puff(blocks, middle + round_it * size * gold.randf_range(0.42, 0.62) + Vector3.UP * size.y * gold.randf_range(-0.25, 0.45), 0.12, GOLD[0 if j % 3 else 1])
		_hold(blocks, loose, 0.6)


# Only in town. It's darker than a gum and forks lower, and its leaves are one wide, flat-bottomed top, which is all purple in spring.
static func _jacaranda(blocks: Blocks, loose: PackedVector2Array, luck: RandomNumberGenerator) -> void:
	var high := luck.randf_range(1.5, 1.7)
	blocks.tube(Vector3.ZERO, 0.4, 0.24, 0.17, JACARANDA_BARK, 7)
	blocks.tube(Vector3.ZERO, high, 0.18, 0.13, JACARANDA_BARK, 7)
	for i in 5:
		var turn := Basis(Vector3.UP, i * TAU / 5.0 + luck.randf() * 0.5) * Basis(Vector3.RIGHT, 0.75 + luck.randf() * 0.2)
		blocks.tube(Vector3.UP * (high - 0.1), 1.35, 0.09, 0.04, JACARANDA_BARK.darkened(0.1 * (i % 2)), 5, turn)
		var tip := Vector3.UP * (high - 0.1) + turn * Vector3.UP * 1.3
		blocks.lump(tip, Vector3(1.5, 0.85, 1.4), JACARANDA_LEAVES[i % 3])
		_hang(blocks, loose, luck, tip, Vector3(1.5, 0.85, 1.4), JACARANDA_LEAVES[i % 3], 8, 0.12, 0.16)
		blocks.lump(tip * Vector3(0.55, 1.0, 0.55) + Vector3.UP * 0.55, Vector3(1.2, 0.8, 1.2), JACARANDA_LEAVES[(i + 1) % 3])
	blocks.lump(Vector3.UP * (high + 1.55), Vector3(1.3, 0.7, 1.3), JACARANDA_LEAVES[1])


# Loose leaves round the edge of a clump, which flutter. They're this many, this wide, and hang down up to far.
static func _hang(blocks: Blocks, loose: PackedVector2Array, luck: RandomNumberGenerator, middle: Vector3, size: Vector3, color: Color, many: int, wide: float, far: float) -> void:
	_hold(blocks, loose, 0.0)
	luck = _own(luck)
	if is_plain:
		return
	for i in many:
		var out := Vector3.FORWARD.rotated(Vector3.UP, (i + luck.randf()) * TAU / many)
		var root := middle + out * size * luck.randf_range(0.4, 0.5) + Vector3.UP * size.y * luck.randf_range(-0.35, 0.15)
		var tip := root + (out + out.cross(Vector3.UP) * luck.randf_range(-0.8, 0.8)) * luck.randf_range(0.1, 0.2) + Vector3.DOWN * luck.randf_range(0.06, far)
		blocks.leaf(root, tip, wide, color.lightened(luck.randf_range(0.0, 0.14)))
		for corner in 4:
			loose.append_array(LEAF_LOOSE[corner])


# For what's left off when is_plain, so the rest comes out the same shape without it.
static func _own(luck: RandomNumberGenerator) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = luck.randi()
	return out


# Everything added since the last of loose is this loose.
static func _hold(blocks: Blocks, loose: PackedVector2Array, how: float) -> void:
	var from := loose.size()
	loose.resize(blocks.size())
	for i in range(from, loose.size()):
		loose[i] = Vector2(how, 0.0)


# A little ball of blossom.
static func _puff(blocks: Blocks, at: Vector3, wide: float, color: Color) -> void:
	for x: float in [-0.5, 0.5]:
		for y: float in [-0.5, 0.5]:
			for z: float in [-0.5, 0.5]:
				blocks.face([at + Vector3(x, 0.0, 0.0) * wide, at + Vector3(0.0, y, 0.0) * wide, at + Vector3(0.0, 0.0, z) * wide], Vector3(x, y, z).normalized(), color)


# Cut straight across, with a splinter where the last of it tore, and its roots.
static func _stump(blocks: Blocks, luck: RandomNumberGenerator, wide: float, high: float, bark: Color) -> void:
	blocks.tube(Vector3.ZERO, high, wide * 1.25, wide, bark, 8)
	blocks.tube(Vector3.UP * high, 0.015, wide * 0.84, wide * 0.84, Paint.CUT_WOOD, 8)
	blocks.tube(Vector3.UP * (high + 0.015), 0.008, wide * 0.45, wide * 0.45, Paint.CUT_WOOD.darkened(0.2), 8)
	var turned := luck.randf() * TAU
	blocks.tube(Vector3.FORWARD.rotated(Vector3.UP, turned) * wide * 0.8 + Vector3.UP * (high - 0.02), 0.1, 0.05, 0.01, Paint.CUT_WOOD, 4)
	for i in 4:
		var out := Vector3.FORWARD.rotated(Vector3.UP, turned + i * TAU / 4.0 + luck.randf_range(-0.4, 0.4))
		blocks.tube(out * wide * 0.8 + Vector3.UP * 0.09, wide * 0.95, 0.06, 0.02, bark.darkened(0.12), 5, Basis(Quaternion(Vector3.UP, (out - Vector3.UP * 0.3).normalized())))


static func _log(blocks: Blocks, luck: RandomNumberGenerator) -> void:
	var lying := Basis(Vector3.RIGHT, PI / 2.0)
	blocks.tube(Vector3(0.0, 0.2, -0.62), 1.24, 0.2, 0.17, TRUNK_SHADE, 8, lying)
	blocks.tube(Vector3(0.0, 0.2, -0.64), 1.28, 0.13, 0.1, Paint.CUT_WOOD, 8, lying)
	blocks.tube(Vector3(0.05, 0.3, luck.randf_range(-0.2, 0.3)), 0.34, 0.06, 0.04, TRUNK_SHADE, 5, Basis(Vector3.BACK, -0.7))
	blocks.lump(Vector3(-0.08, 0.38, 0.1), Vector3(0.2, 0.08, 0.5), BUSH_LEAVES[2], 5)


static func _blades(what: String, variant: int, luck: RandomNumberGenerator) -> Mesh:
	var blades := Blades.new()
	match what:
		"grass":
			for i in 34:
				blades.blade(_foot(luck, 0.52), luck.randf_range(0.36, 0.78), _lean(luck, 0.26), luck.randf_range(0.05, 0.085), ROOT, LONG_GRASS[luck.randi() % 4])
			for i in 2:
				var foot := _foot(luck, 0.5)
				var high := luck.randf_range(0.72, 0.92)
				var lean := _lean(luck, 0.2)
				blades.blade(foot, high, lean, 0.03, ROOT, SEEDS[0]).head(foot, 0.78, 1.04, high, lean, 0.07, SEEDS[1])
		"weeds":
			for i in 14:
				blades.blade(_foot(luck, 0.42), luck.randf_range(0.18, 0.42), _lean(luck, 0.24), 0.11, ROOT, WEED_LEAVES[i % 2], 2)
			for i in 3:
				var foot := _foot(luck, 0.3)
				var lean := _lean(luck, 0.1)
				blades.blade(foot, 0.6, lean, 0.04, ROOT, WEED_LEAVES[0]).head(foot, 0.88, 1.12, 0.6, lean, 0.17, THISTLE)
		"flowers":
			for i in 12:
				blades.blade(_foot(luck, 0.45), luck.randf_range(0.16, 0.36), _lean(luck, 0.16), 0.055, ROOT, GRASS_BLADES[i % 3], 2)
			var color: Color = Paint.FLOWERS[variant % Paint.FLOWERS.size()]
			for i in 7:
				var foot := _foot(luck, 0.4)
				var high := luck.randf_range(0.28, 0.5)
				var lean := _lean(luck, 0.1)
				blades.blade(foot, high, lean, 0.035, ROOT, Paint.STALK, 2)
				blades.head(foot, 0.84, 1.16, high, lean, 0.17, color).head(foot, 0.97, 1.06, high, lean, 0.06, Color("ef8a2c"))
	return blades.mesh()


static func _foot(luck: RandomNumberGenerator, spread: float) -> Vector2:
	return Vector2(luck.randf_range(-spread, spread), luck.randf_range(-spread, spread))


static func _lean(luck: RandomNumberGenerator, far: float) -> Vector2:
	return Vector2.from_angle(luck.randf() * TAU) * luck.randf_range(0.2, 1.0) * far
