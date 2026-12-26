class_name WildLook
extends RefCounted

# What grows, and the rocks: a few shapes of each, and which one stands in which cell.

const VARIANTS := WildBody.VARIANTS
const TRUNK := Color("ddcfba")
# Two browns, for what's still peeling off a gum.
const OLD_BARK := [Color("8e5634"), Color("a8734c")]
const TRUNK_SHADE := Color("b59c86")
const GUM_LEAVES := [Color("7d9c5a"), Color("94b269"), Color("6b8d52")]
const WATTLE_LEAVES := [Color("6f9d57"), Color("86b065")]
const JACARANDA_LEAVES := [Color("7fa65a"), Color("92b668"), Color("6f9650")]
const JACARANDA_BARK := Color("9a8272")
const BUSH_LEAVES := [Color("6a9250"), Color("86a85c"), Color("9db866")]
const GRASS_BLADES := [Color("8fae55"), Color("a9bd62"), Color("74974c"), Color("c0b572")]
const WEED_LEAVES := [Color("6f9a55"), Color("5a8650")]
const THISTLE := Color("a65fb0")
# These are too thin to have a dark line or a shadow.
const FINE := ["grass", "weeds", "flowers"]
# What goes thin when it covers me, and where its leaves are. See thin.gdshaderinc.
const THINS := {"gum": {"low": 3.4, "high": 4.3, "wide": 1.9}, "wattle": {"low": 1.2, "high": 1.8, "wide": 1.3}, "jacaranda": {"low": 2.5, "high": 3.4, "wide": 2.1}}
# Which of tree.gdshader's blooms each has. A gum has none, and is green all year.
const BLOOMS := {"wattle": 1, "jacaranda": 2}


static func material(what: String) -> Material:
	return Blocks.wild_fine() if what in FINE else Blocks.bush() if what == "bush" else Blocks.tree(what) if THINS.has(what) else Blocks.wild()


static func mesh(what: String, variant: int) -> Mesh:
	return Blocks.keep("wild %s %d" % [what, variant], _make.bind(what, variant))


# {variant, transform} for whatever stands in this cell. The same on every PC.
static func standing(cell: Vector2i, what: String) -> Dictionary:
	var placed := WildBody.placed(cell, what)
	var foot := Vector3(placed.foot.x, 0.0, placed.foot.y)
	return {"variant": placed.variant, "transform": Transform3D(Basis(Vector3.UP, placed.turn).scaled(Vector3.ONE * placed.size), foot)}


static func _make(what: String, variant: int) -> Mesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(what) + variant * 7919
	var blocks := Blocks.new()
	match what:
		"gum":
			_gum(blocks, luck)
		"wattle":
			_wattle(blocks, luck)
		"jacaranda":
			_jacaranda(blocks, luck)
		"gum_stump":
			_stump(blocks, luck, 0.23, 0.32, TRUNK)
		"wattle_stump":
			_stump(blocks, luck, 0.14, 0.24, TRUNK_SHADE.darkened(0.2))
		"sapling":
			blocks.tube(Vector3.ZERO, 0.75, 0.045, 0.02, TRUNK_SHADE, 5)
			for i in 3:
				blocks.lump(Vector3(luck.randf_range(-0.12, 0.12), 0.5 + i * 0.17, luck.randf_range(-0.12, 0.12)), Vector3(0.34, 0.2, 0.34), GUM_LEAVES[i].lightened(0.1), 5)
		"log":
			_log(blocks, luck)
		"bush":
			for i in 4:
				var spot := Vector3(luck.randf_range(-0.2, 0.2), 0.24 + i * 0.09, luck.randf_range(-0.2, 0.2))
				blocks.lump(spot, Vector3(0.66, 0.48, 0.62) * luck.randf_range(0.8, 1.05), BUSH_LEAVES[i % 3])
		"grass":
			for i in 11:
				_blade(blocks, luck, 0.36, luck.randf_range(0.28, 0.62), GRASS_BLADES[luck.randi() % GRASS_BLADES.size()])
		"weeds":
			for i in 7:
				_blade(blocks, luck, 0.24, luck.randf_range(0.16, 0.34), WEED_LEAVES[i % 2], 0.09)
			for i in 2:
				var foot := Vector3(luck.randf_range(-0.2, 0.2), 0.0, luck.randf_range(-0.2, 0.2))
				blocks.tube(foot, 0.5, 0.025, 0.02, WEED_LEAVES[0], 3)
				blocks.lump(foot + Vector3.UP * 0.53, Vector3(0.13, 0.15, 0.13), THISTLE, 5)
		"flowers":
			for i in 4:
				_blade(blocks, luck, 0.3, luck.randf_range(0.15, 0.3), GRASS_BLADES[2])
			var color: Color = Paint.FLOWERS[variant % Paint.FLOWERS.size()]
			for i in 6:
				var foot := Vector3(luck.randf_range(-0.34, 0.34), 0.0, luck.randf_range(-0.34, 0.34))
				var high := luck.randf_range(0.24, 0.42)
				blocks.tube(foot, high, 0.02, 0.02, Paint.STALK, 3)
				blocks.box(foot + Vector3.UP * high, Vector3(0.14, 0.06, 0.14), color)
				blocks.box(foot + Vector3.UP * (high + 0.04), Vector3(0.06, 0.04, 0.06), Color("ef8a2c"))
		"rock":
			for i in 4:
				var wide := luck.randf_range(0.26, 0.44)
				blocks.lump(Vector3(luck.randf_range(-0.25, 0.25), wide * 0.28, luck.randf_range(-0.25, 0.25)), Vector3(wide, wide * 0.75, wide), Paint.STONES[i % 3], 6)
		"boulder":
			blocks.lump(Vector3(0.0, 0.36, 0.0), Vector3(1.06, 0.96, 0.96), Paint.STONES[0], 7)
			blocks.lump(Vector3(0.14, 0.6, 0.08), Vector3(0.66, 0.6, 0.66), Paint.STONES[1], 6)
			blocks.lump(Vector3(-0.36, 0.16, -0.26), Vector3(0.46, 0.4, 0.42), Paint.STONES[2], 6)
			blocks.lump(Vector3(0.1, 0.83, 0.02), Vector3(0.4, 0.14, 0.34), BUSH_LEAVES[2], 6)
	return blocks.mesh(material(what))


# Tall and pale, with the leaves in clumps at the top and bark hanging at the foot.
static func _gum(blocks: Blocks, luck: RandomNumberGenerator) -> void:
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
		blocks.lump(tip, Vector3(1.5, 0.8, 1.4), GUM_LEAVES[i])
		blocks.lump(tip + Vector3(luck.randf() - 0.5, 0.42, luck.randf() - 0.5), Vector3(1.0, 0.62, 1.0), GUM_LEAVES[(i + 1) % 3].lightened(0.07))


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


static func _wattle(blocks: Blocks, luck: RandomNumberGenerator) -> void:
	blocks.tube(Vector3.ZERO, 1.1, 0.11, 0.07, TRUNK_SHADE.darkened(0.2), 6)
	for i in 5:
		var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 5.0 + luck.randf() * 0.6) * (0.36 if i < 4 else 0.0)
		blocks.lump(around + Vector3.UP * (1.2 + (i % 3) * 0.28), Vector3(0.85, 0.62, 0.8), WATTLE_LEAVES[i % 2])
	for i in 12:
		var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 12.0 + luck.randf() * 0.4) * luck.randf_range(0.5, 0.74)
		blocks.lump(around + Vector3.UP * luck.randf_range(1.1, 1.95), Vector3.ONE * 0.2, Color("f4d03f") if i % 3 > 0 else Color("fdd97a"), 5)


# Only in town. It's darker than a gum and forks lower, and its leaves are one wide, flat-bottomed top, which is all purple in spring.
static func _jacaranda(blocks: Blocks, luck: RandomNumberGenerator) -> void:
	var high := luck.randf_range(1.5, 1.7)
	blocks.tube(Vector3.ZERO, 0.4, 0.24, 0.17, JACARANDA_BARK, 7)
	blocks.tube(Vector3.ZERO, high, 0.18, 0.13, JACARANDA_BARK, 7)
	for i in 5:
		var turn := Basis(Vector3.UP, i * TAU / 5.0 + luck.randf() * 0.5) * Basis(Vector3.RIGHT, 0.75 + luck.randf() * 0.2)
		blocks.tube(Vector3.UP * (high - 0.1), 1.35, 0.09, 0.04, JACARANDA_BARK.darkened(0.1 * (i % 2)), 5, turn)
		var tip := Vector3.UP * (high - 0.1) + turn * Vector3.UP * 1.3
		blocks.lump(tip, Vector3(1.5, 0.85, 1.4), JACARANDA_LEAVES[i % 3])
		blocks.lump(tip * Vector3(0.55, 1.0, 0.55) + Vector3.UP * 0.55, Vector3(1.2, 0.8, 1.2), JACARANDA_LEAVES[(i + 1) % 3])
	blocks.lump(Vector3.UP * (high + 1.55), Vector3(1.3, 0.7, 1.3), JACARANDA_LEAVES[1])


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


static func _blade(blocks: Blocks, luck: RandomNumberGenerator, spread: float, high: float, color: Color, wide := 0.055) -> void:
	var lean := Basis(Vector3(luck.randf() - 0.5, 0.0, luck.randf() - 0.5).normalized(), luck.randf_range(0.05, 0.5))
	blocks.tube(Vector3(luck.randf_range(-spread, spread), 0.0, luck.randf_range(-spread, spread)), high, wide, 0.01, color, 3, lean)
