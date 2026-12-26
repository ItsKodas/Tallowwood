class_name GoodsLook
extends RefCounted

# Goods you can count: a pile has exactly as many pieces in it as there are.

const FULL := Things.STACK
# What's grown.
const COLORS := {"radishes": Color("cf3a5a"), "lettuces": Color("7fae48"), "tomatoes": Color("d8402f"), "strawberries": Color("d9324a"), "pumpkins": Color("e58a2e"), "pineapples": Color("d9a637"), "potatoes": Color("b8925a"), "wheat": Color("d9b45a"),
	"beetroot": Color("a83a70"), "sweet_corn": Color("f2cc4a"), "sweet_potatoes": Color("cc8a70"), "watermelons": Color("4fa75a")}
# These are sold as little plants.
const ROOTED := ["strawberry_runners", "pineapple_tops", "sweet_potato_slips"]
# A watermelon's stripes.
const MELON := [Color("2f7a48"), Color("a9cf6a")]
# Each dish, one and the next. A third is what sits on top, for a dish that'd look like another without it.
const DISH_COLORS := {"garden_salad": [Color("7fae48"), Color("8fc058")], "salad_sandwich": [Color("e3b878"), Color("d9a868")],
	"pumpkin_wrap": [Color("f2d8a8"), Color("e8c890")], "fruit_cup": [Color("e8507a"), Color("f2c84a")],
	"hot_chips": [Color("f0c050"), Color("e0a83a")], "chicken_wings": [Color("c9772e"), Color("b5651f")],
	"beetroot_salad": [Color("c04a80"), Color("d05c90"), Color("8fc058")], "corn_salad": [Color("ffe470"), Color("ffdc5c"), Color("e8503c")],
	"beetroot_sandwich": [Color("e3b878"), Color("d9a868"), Color("c04a80")], "melon_cup": [Color("5cbc66"), Color("50aa5a"), Color("f0564a")],
	"sweet_chips": [Color("fa9848"), Color("f08434")]}
const GLASS := Color("a9d3d8")
const BREAD := Color("f0d9a8")
const SNAGS := [Color("8a4a2c"), Color("7a3f25")]
const SOIL := Color("a08560")
const GRAVEL := Color("b9a891")
const ROT := Color("6f7a4a")
const ROT_MOULD := Color("8a9a62")
const CHAR := Color("2b2623")
const CHAR_ASH := Color("4a423c")
# Pinker and brighter than bricks, so the two never look alike.
const COPPER := Color("dd7f4e")
const COPPER_SHADE := Color("a8542f")
const COPPER_SHINE := Color("ffb98a")
const COPPER_GREEN := Color("5fae8c")
# Yellow beside copper's orange, and the handles of what's made of it are darker, so the two are told apart in a hand and a bag.
const BRONZE := Color("d9ac38")
const BRONZE_SHINE := Color("fff0a2")
# As it comes out of the mould, dull and not sharp yet.
const ROUGH := Color("c2953c")
const ROUGH_SHADE := Color("86652a")
# Bluer than any stone, or it's taken for that by lamplight.
const IRON := Color("5d6c8c")
const IRON_SHADE := Color("39445f")
const IRON_SHINE := Color("b4c4e6")
const ROUGH_IRON := Color("505c78")
const ROUGH_IRON_SHADE := Color("323b52")
const IRON_RED := Color("c4542a")
const COALS := [Color("272b3a"), Color("363d52"), Color("1d2029")]
const TIN := Color("c4ced6")
const TIN_SHADE := Color("8493a3")
const TIN_SHINE := Color("f2f7fb")


# Piles this many into a space, from the bottom up, with room left for a full stack. The front is towards z 0.
static func pile(blocks: Blocks, item: String, count: int, space: AABB) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(item)
	var across := space.size
	match item:
		"wood", "sticks":
			# Lying front to back, so the ends show.
			var wide := ceili(sqrt(FULL * across.x / across.y))
			var each := minf(across.x / wide, across.y / ceilf(float(FULL) / wide))
			for i in count:
				var at := space.position + Vector3((i % wide + 0.5) * across.x / wide, (i / wide + 0.5) * each, luck.randf() * 0.04)
				_log(blocks, item, at, across.z - 0.05, each)
		"planks":
			# Flat, two across, with a little air between.
			var thick := across.y / (FULL / 2.0)
			for i in count:
				var at := space.position + Vector3((i % 2 + 0.5) * across.x / 2.0, (i / 2 + 0.5) * thick, across.z / 2.0)
				blocks.box(at, Vector3(across.x / 2.0 - 0.02, minf(thick, 0.1) * 0.8, across.z - luck.randf() * 0.05), [Paint.SLATS, Paint.CUT_WOOD, Paint.SLATS_SHADE][(i + i / 2) % 3])
		"bricks":
			# Five courses of four, each turned from the one below.
			var high := minf(across.y / 5.0, 0.13)
			for i in count:
				var is_long := i / 4 % 2 == 0
				var off := Vector3((i % 2 + 0.5) / 2.0, 0.0, (i % 4 / 2 + 0.5) / 2.0)
				var size := Vector3(across.x / 2.0, high, across.z / 2.0) - Vector3(0.025 if is_long else 0.05, 0.015, 0.05 if is_long else 0.025)
				blocks.box(space.position + off * Vector3(across.x, 0.0, across.z) + Vector3.UP * (i / 4 + 0.5) * high, size, Paint.BRICKS[(i + i / 4) % 3])
		"copper_sheets":
			# Flat, one on another, each a little off the one below.
			var thick := minf(across.y / FULL, 0.05)
			for i in count:
				var at := space.position + Vector3(across.x / 2.0 + luck.randf_range(-0.015, 0.015), (i + 0.5) * thick, across.z / 2.0 + luck.randf_range(-0.015, 0.015))
				blocks.box(at, Vector3(across.x - 0.06, thick * 0.75, across.z - 0.06), [COPPER, COPPER_SHINE, COPPER_SHADE][i % 3])
		"asphalt":
			# One drum, however much is left in it.
			var by := minf(minf(across.x / DRUM.x, across.y / DRUM.y), across.z / DRUM.z)
			drum(blocks, space.position + Vector3(across.x * 0.5, 0.0, across.z * 0.5), minf(by * 0.94, 1.0))
		"glass":
			# Standing on edge with paper between, as glass travels.
			var each := across.x / FULL
			for i in count:
				var at := space.position + Vector3((i + 0.5) * each, across.y * 0.46, across.z / 2.0)
				blocks.box(at, Vector3(each * 0.6, across.y * 0.88, across.z * 0.9), GLASS if i % 2 == 0 else GLASS.darkened(0.18))
			for z in [0.06, 0.94]:
				blocks.box(space.position + Vector3(across.x * 0.5, across.y * 0.12, across.z * z), Vector3(across.x, across.y * 0.24, 0.05), Paint.SLATS)
		"flowers":
			var wide := clampi(roundi(sqrt(FULL * across.x / across.z)), 1, FULL)
			var deep := ceili(float(FULL) / wide)
			for i in count:
				var at := space.position + Vector3((i % wide + 0.5) * across.x / wide, 0.0, (i / wide + 0.5) * across.z / deep)
				_flower(blocks, at, minf(across.y, 0.4) * luck.randf_range(0.75, 1.0), i)
		"wireless":
			# One to a slot, aerial down, as big as fits but no bigger than itself.
			var fits := minf(minf(across.x / RADIO_FOLDED.x, across.y / RADIO_FOLDED.y), across.z / RADIO_FOLDED.z)
			radio(blocks, space.position + Vector3(across.x * 0.5, 0.0, across.z * 0.5), minf(fits * 0.92, 1.0), true)
		"valve_radio":
			# The same for Ray's valve radio. Its dial stands proud of its middle, so it's a little smaller still.
			var most := TownThingsLook.VALVE_SIZE
			var fits := minf(minf(across.x / most.x, across.y / most.y), across.z / most.z)
			TownThingsLook.valve_radio(blocks, space.position + Vector3(across.x * 0.5, 0.0, across.z * 0.5), minf(fits * 0.9, 1.0))
		"bell":
			# One to a slot, as big as fits but no bigger than itself.
			var fits := minf(minf(across.x / BELL.x, across.y / BELL.y), across.z / BELL.z)
			bell(blocks, space.position + Vector3(across.x * 0.5, 0.0, across.z * 0.5), minf(fits * 0.92, 1.0))
		Things.BOTTLE:
			# One to a slot, as big as fits but no bigger than itself.
			var by := minf(minf(minf(across.x / BOTTLE.x, across.y / BOTTLE.y), across.z / BOTTLE.z) * 0.92, 1.0)
			water_bottle(blocks, space.position + Vector3(across.x * 0.5, 0.0, across.z * 0.5), by)
		"crockery", "tea_towels":
			# One to a slot, as big as fits but no bigger than itself.
			var most := CROCKERY if item == "crockery" else TEA_TOWELS
			var by := minf(minf(minf(across.x / most.x, across.y / most.y), across.z / most.z) * 0.92, 1.0)
			# On a shelf a rail of towels goes at the front, or the board above it hides all but its feet.
			var back := most.z * by * 0.5 if item == "tea_towels" and by < 0.9 else across.z * 0.5
			kitchen_piece(blocks, item, space.position + Vector3(across.x * 0.5, 0.0, back), by)
		_ when item in Things.MOULDS or item in Things.ROUGH:
			# One to a slot, lying flat, as big as fits but no bigger than itself.
			var most := MOULD if item in Things.MOULDS else ROUGH_SIZE
			var by := minf(minf(minf(across.x / most.x, across.y / most.y), across.z / most.z) * 0.92, 1.0)
			var foot := space.position + Vector3(across.x * 0.5, 0.0, across.z * 0.5)
			if item in Things.MOULDS:
				mould(blocks, item, foot, by)
			else:
				rough_tool(blocks, item, foot, by)
		Things.AXE, Things.PICKAXE, Things.SCYTHE:
			# Handle up, with its head at the top along z.
			var foot := space.position + Vector3(across.x * 0.5, 0.0, across.z * 0.5)
			var long := minf(across.y, 0.9)
			var head := minf(across.z * 0.8, 0.4)
			blocks.box(foot + Vector3.UP * long / 2.0, Vector3(0.06, long, 0.06), Paint.SLATS)
			if item == Things.AXE:
				blocks.box(foot + Vector3(0.0, long - 0.1, -head * 0.3), Vector3(0.07, 0.18, head * 0.6), COPPER)
			else:
				blocks.box(foot + Vector3(0.0, long - 0.04, 0.0 if item == Things.PICKAXE else -head * 0.4), Vector3(0.07, 0.07, head), COPPER)
		Things.HOE:
			var foot := space.position + Vector3(across.x * 0.5, 0.0, across.z * 0.5)
			var long := minf(across.y, 0.9)
			blocks.box(foot + Vector3.UP * long / 2.0, Vector3(0.06, long, 0.06), Paint.SLATS)
			blocks.box(foot + Vector3(0.0, long - 0.04, -0.1), Vector3(0.24, 0.07, 0.2), Paint.STEEL)
		Things.WATERING_CAN, Things.COPPER_CAN:
			# One, with its spout out along x so it looks like a can from up there. As big as fits but no bigger than itself.
			var fits := minf(minf(across.x / CAN_SIZE.z, across.y / CAN_SIZE.y), across.z / CAN_SIZE.x)
			var by := minf(fits * 0.92, 1.0)
			watering_can(blocks, space.position + Vector3(across.x * 0.5 - CAN_MIDDLE * by, 0.0, across.z * 0.5), by, Basis(Vector3.UP, PI / 2.0), COPPER if item == Things.COPPER_CAN else Paint.STEEL)
		_ when not ThunderEggs.about(item).is_empty():
			# In rows of four, as big as fits but no bigger than itself. A whole pile of them hides all but the first few.
			var most := EggLook.size_of(item)
			var by := minf(minf(across.x / most.x / 2.0, across.z / most.z / 2.0) * 0.94, 1.0)
			var rows := ceili(minf(count, FULL) / 4.0)
			var high := minf(most.y * by, (across.y - most.y * by * 0.5) / maxf(rows, 1.0))
			for i in count:
				var at := Vector3((i % 2 + 0.5) / 2.0, 0.0, (i / 2 % 2 + 0.5) / 2.0) * across
				EggLook.put(blocks, item, space.position + at + Vector3.UP * (i / 4) * high, by)
		_:
			var each := pow(across.x * across.y * across.z / FULL, 1.0 / 3.0)
			var wide := maxi(roundi(across.x / each), 1)
			var deep := maxi(roundi(across.z / each), 1)
			var high := ceili(float(FULL) / (wide * deep))
			var size := Vector3(across.x / wide, minf(across.y / high, each), across.z / deep)
			for i in count:
				var cell := Vector3(i % wide, i / (wide * deep), (i / wide) % deep)
				_lump(blocks, item, space.position + (cell + Vector3(0.5, 0.5, 0.5)) * size, size, luck, i)


# A wireless: a walnut case, a cream speaker grille on the right as you face it, a round dial on the left and a short aerial.
# Its feet are at foot, it's by times as big, and its front faces -z before it's turned. Folded, the aerial lies along the top.
# DIAL is the middle of the dial's window at full size, where the light goes. RADIO_FOLDED is how big it is folded, at full size.
const DIAL := Vector3(0.15, 0.255, -0.173)
const RADIO_FOLDED := Vector3(0.62, 0.47, 0.36)
const RADIO_DARK := Color("3a3533")
# Dark walnut, like the old sets.
const RADIO_WOOD := Color("7a5744")


static func radio(blocks: Blocks, foot: Vector3, by := 1.0, is_folded := false, turn := Basis.IDENTITY) -> void:
	var put := func(middle: Vector3, size: Vector3, color: Color) -> void:
		blocks.box(foot + turn * (middle * by), size * by, color, turn)
	# Facing out of the front.
	var out := turn * Basis(Vector3.RIGHT, -PI / 2.0)
	var disc := func(middle: Vector3, thick: float, radius: float, color: Color, sides: int) -> void:
		blocks.tube(foot + turn * (middle * by), thick * by, radius * by, radius * by, color, sides, out)
	put.call(Vector3(0.0, 0.02, 0.0), Vector3(0.54, 0.04, 0.26), RADIO_DARK)
	put.call(Vector3(0.0, 0.22, 0.0), Vector3(0.6, 0.36, 0.3), RADIO_WOOD)
	put.call(Vector3(0.0, 0.415, 0.0), Vector3(0.62, 0.03, 0.32), Paint.SLATS)
	# The grille, with slats across.
	put.call(Vector3(-0.13, 0.22, -0.155), Vector3(0.26, 0.26, 0.02), Paint.CHINA)
	for i in 4:
		put.call(Vector3(-0.13, 0.13 + i * 0.06, -0.166), Vector3(0.24, 0.02, 0.01), Paint.SLATS_SHADE)
	# The dial: a dark rim, a cream face, a dark window across it for the light and a red needle.
	disc.call(Vector3(DIAL.x, DIAL.y, -0.15), 0.015, 0.1, RADIO_DARK, 10)
	disc.call(Vector3(DIAL.x, DIAL.y, -0.15), 0.02, 0.082, Paint.CUT_WOOD.lightened(0.3), 10)
	put.call(DIAL, Vector3(0.14, 0.045, 0.006), RADIO_DARK)
	put.call(Vector3(DIAL.x + 0.01, DIAL.y, -0.181), Vector3(0.014, 0.1, 0.004), Paint.BLANKET)
	# Two knobs under it.
	for x in [0.09, 0.21]:
		disc.call(Vector3(x, 0.095, -0.15), 0.03, 0.026, RADIO_DARK, 8)
	if is_folded:
		blocks.tube(foot + turn * (Vector3(-0.2, 0.445, 0.1) * by), 0.4 * by, 0.018 * by, 0.018 * by, Paint.STEEL, 5, turn * Basis(Vector3.BACK, -PI / 2.0))
	else:
		var lean := turn * Basis(Vector3.BACK, -0.35)
		blocks.tube(foot + turn * (Vector3(0.2, 0.43, 0.08) * by), 0.22 * by, 0.02 * by, 0.014 * by, Paint.STEEL, 5, lean)
		blocks.box(foot + turn * (Vector3(0.2, 0.43, 0.08) * by) + lean * (Vector3.UP * 0.225 * by), Vector3.ONE * 0.035 * by, Paint.STEEL, lean)


# A watering can, galvanised unless metal says: a round body with rolled bands, a handle over the top and a long spout out the front, towards z,
# with a rose on the end. Its feet are at foot and it's by times as big. CAN_SIZE is how big it is at full size, CAN_MIDDLE how
# far forward its middle is from its feet, and CAN_GRIP where a hand holds it.
const CAN_SIZE := Vector3(0.26, 0.38, 0.52)
const CAN_MIDDLE := 0.13
const CAN_GRIP := Vector3(0.0, 0.36, -0.035)
const WATER := Color("5f9fe0")


static func watering_can(blocks: Blocks, foot: Vector3, by := 1.0, turn := Basis.IDENTITY, metal := Paint.STEEL) -> void:
	var put := func(middle: Vector3, size: Vector3, color: Color) -> void:
		blocks.box(foot + turn * (middle * by), size * by, color, turn)
	var round_it := func(bottom: Vector3, high: float, radius: float, top: float, color: Color, lean := Basis.IDENTITY) -> void:
		blocks.tube(foot + turn * (bottom * by), high * by, radius * by, top * by, color, 8, turn * lean)
	var dark := metal.darkened(0.22)
	round_it.call(Vector3.ZERO, 0.26, 0.12, 0.11, metal)
	# Bands round the bottom and the top, and the water showing through the hole in the top.
	round_it.call(Vector3.ZERO, 0.03, 0.125, 0.125, dark)
	round_it.call(Vector3(0.0, 0.235, 0.0), 0.03, 0.116, 0.116, dark)
	round_it.call(Vector3(0.0, 0.26, 0.0), 0.02, 0.11, 0.07, metal.lightened(0.12))
	round_it.call(Vector3(0.0, 0.275, 0.0), 0.007, 0.05, 0.05, WATER.darkened(0.3))
	# The handle, from the back up and over to the top.
	put.call(Vector3(0.0, 0.31, -0.105), Vector3(0.03, 0.12, 0.03), dark)
	put.call(Vector3(0.0, 0.36, -0.035), Vector3(0.03, 0.03, 0.17), dark)
	put.call(Vector3(0.0, 0.31, 0.04), Vector3(0.03, 0.09, 0.03), dark)
	# The spout, from low on the front, and the rose on the end of it.
	var lean := Basis(Vector3.RIGHT, 0.9)
	var spout := Vector3(0.0, 0.05, 0.1)
	round_it.call(spout, 0.3, 0.024, 0.016, metal, lean)
	round_it.call(spout + lean * Vector3(0.0, 0.29, 0.0), 0.05, 0.018, 0.045, dark, lean)


# A glass water bottle with a cork in it and a band of twine to hold it by. Its feet are at foot and it's by times as big. BOTTLE is how
# big it is at full size.
const BOTTLE := Vector3(0.2, 0.46, 0.2)


static func water_bottle(blocks: Blocks, foot: Vector3, by := 1.0, turn := Basis.IDENTITY) -> void:
	var round_it := func(up: float, high: float, radius: float, top: float, color: Color) -> void:
		blocks.tube(foot + turn * (Vector3.UP * up * by), high * by, radius * by, top * by, color, 8, turn)
	round_it.call(0.0, 0.26, 0.1, 0.1, WATER)
	round_it.call(0.26, 0.04, 0.1, 0.085, GLASS)
	round_it.call(0.3, 0.06, 0.085, 0.045, GLASS)
	round_it.call(0.36, 0.05, 0.045, 0.045, GLASS.darkened(0.12))
	round_it.call(0.41, 0.05, 0.036, 0.04, Paint.BARK.lightened(0.15))
	round_it.call(0.12, 0.08, 0.106, 0.106, Paint.CUT_WOOD)


# A service bell: a brass dome with a button on top, on a dark wooden base. Bigger than life so it reads, but still small.
# Its feet are at foot and it's by times as big. BELL is how big it is at full size.
const BELL := Vector3(0.3, 0.25, 0.3)
const BRASS := Color("d8aa48")
const BRASS_SHADE := Color("b0842f")
const BRASS_SHINE := Color("f2d27a")


static func bell(blocks: Blocks, foot: Vector3, by := 1.0) -> void:
	blocks.box(foot + Vector3(0.0, 0.025, 0.0) * by, Vector3(0.3, 0.05, 0.3) * by, RADIO_DARK)
	blocks.box(foot + Vector3(0.0, 0.055, 0.0) * by, Vector3(0.26, 0.01, 0.26) * by, RADIO_WOOD)
	# The dome, darker round its rim and catching the light on top.
	var rings := [[0.06, 0.12, 0.112, BRASS_SHADE], [0.095, 0.112, 0.09, BRASS], [0.13, 0.09, 0.055, BRASS], [0.16, 0.055, 0.0, BRASS_SHINE]]
	for i in rings.size():
		var next: float = rings[i + 1][0] if i + 1 < rings.size() else 0.18
		blocks.tube(foot + Vector3.UP * rings[i][0] * by, (next - rings[i][0]) * by, rings[i][1] * by, rings[i][2] * by, rings[i][3], 10)
	# The button.
	blocks.tube(foot + Vector3.UP * 0.17 * by, 0.04 * by, 0.012 * by, 0.012 * by, Paint.STEEL, 5)
	blocks.lump(foot + Vector3.UP * 0.225 * by, Vector3(0.05, 0.035, 0.05) * by, BRASS_SHINE, 6)


# The heads of tools, lying flat as they come out of a mould and seen from above, each a box: across, deep, how wide and how deep it
# is, which way it's turned, and whether it's the edge that's sharpened.
const HEADS := {
	"pickaxe": [[0.0, 0.02, 0.13, 0.13, 0.0, false], [-0.14, 0.03, 0.18, 0.09, 0.25, false], [0.14, 0.03, 0.18, 0.09, -0.25, false],
		[-0.25, 0.09, 0.1, 0.07, 0.6, true], [0.25, 0.09, 0.1, 0.07, -0.6, true]],
	"axe": [[-0.13, 0.0, 0.12, 0.13, 0.0, false], [0.0, 0.0, 0.18, 0.18, 0.0, false], [0.13, 0.0, 0.1, 0.27, 0.0, true]],
	# Straight along the back, then one long hook at the end, so it never looks like the pickaxe's two points.
	"scythe": [[-0.2, -0.13, 0.16, 0.07, 0.0, false], [-0.02, -0.12, 0.24, 0.1, 0.0, true], [0.16, -0.07, 0.2, 0.09, -0.6, true], [0.24, 0.07, 0.2, 0.06, -1.3, true]],
}
# How big a mould is, and how much room a rough tool takes up, at full size.
const MOULD := Vector3(0.64, 0.13, 0.44)
const ROUGH_SIZE := Vector3(0.62, 0.1, 0.34)
const CLAY := Color("e2b8a0")
const CLAY_SHADE := Color("a8785f")
const CLAY_HOLLOW := Color("4a2a20")


# A tool's head lying flat with its middle at at, by times as big and thick up. The edge is painted in its own colour.
static func head(blocks: Blocks, kind: String, at: Vector3, thick: float, color: Color, edge: Color, by := 1.0, turn := Basis.IDENTITY) -> void:
	for one: Array in HEADS[kind]:
		# The edge stands a hair lower, so where they cross neither flickers.
		var high := thick * (0.9 if one[5] else 1.0)
		blocks.box(at + turn * Vector3(one[0] * by, high / 2.0, one[1] * by), Vector3(one[2] * by, high, one[3] * by), edge if one[5] else color, turn * Basis(Vector3.UP, one[4]))


# One of Bert's clay moulds at foot, with the shape of its tool hollowed out of the top.
static func mould(blocks: Blocks, item: String, foot: Vector3, by := 1.0, turn := Basis.IDENTITY) -> void:
	blocks.box(foot + turn * (Vector3(0.0, MOULD.y * 0.42, 0.0) * by), Vector3(MOULD.x, MOULD.y * 0.84, MOULD.z) * by, CLAY_SHADE, turn)
	blocks.box(foot + turn * (Vector3(0.0, MOULD.y * 0.6, 0.0) * by), Vector3(MOULD.x - 0.03, MOULD.y * 0.7, MOULD.z - 0.03) * by, CLAY, turn)
	head(blocks, Bronze.kind_of(item), foot + turn * (Vector3(0.0, MOULD.y * 0.96, 0.0) * by), 0.012 * by, CLAY_HOLLOW, CLAY_HOLLOW, by, turn)


# A tool as it comes out of one: a dull head with a lump still on it where the bronze went in.
static func rough_tool(blocks: Blocks, item: String, foot: Vector3, by := 1.0, turn := Basis.IDENTITY) -> void:
	var paint := rough_paint(item)
	head(blocks, Bronze.kind_of(item), foot, ROUGH_SIZE.y * 0.7 * by, paint[0], paint[1], by, turn)
	blocks.box(foot + turn * (Vector3(0.02, ROUGH_SIZE.y * 0.8, 0.02) * by), Vector3(0.07, 0.03, 0.06) * by, paint[1], turn)


# What a rough tool's painted with: its body and its shade.
static func rough_paint(item: String) -> Array:
	return [ROUGH_IRON, ROUGH_IRON_SHADE] if Bronze.metal_of(item) == "iron" else [ROUGH, ROUGH_SHADE]


# What a kind of bar's painted with: its body, its shade and its shine.
static func bar_paint(item: String) -> Array:
	return [IRON, IRON_SHADE, IRON_SHINE] if item == Metals.BARS else [COPPER, COPPER_SHADE, COPPER_SHINE]


# Hillcrest's crockery or tea towels, at foot and by times as big, the front to -z before it's turned.
static func kitchen_piece(blocks: Blocks, item: String, foot: Vector3, by := 1.0, turn := Basis.IDENTITY) -> void:
	if item == "crockery":
		_crockery(blocks, foot, by, turn)
	else:
		_tea_towels(blocks, foot, by, turn)


# White plates with blue rims, stacked, and two cups beside them. CROCKERY is how big it
# all is at full size, and bigger than life so it reads on a table.
const CROCKERY := Vector3(0.46, 0.18, 0.28)
const PLATE := Color("fff3d6")
const PLATE_RIM := Color("4f7fc0")


static func _crockery(blocks: Blocks, foot: Vector3, by: float, turn: Basis) -> void:
	var disc := func(middle: Vector3, high: float, low: float, top: float, color: Color) -> void:
		blocks.tube(foot + turn * (middle * by), high * by, low * by, top * by, color, 10, turn)
	for i in 5:
		disc.call(Vector3(-0.1, i * 0.034, 0.0), 0.022, 0.075, 0.125, PLATE if i % 2 == 0 else PLATE.darkened(0.12))
	# The top one's blue rim, round a white middle.
	disc.call(Vector3(-0.1, 0.158, 0.0), 0.006, 0.125, 0.125, PLATE_RIM)
	disc.call(Vector3(-0.1, 0.164, 0.0), 0.006, 0.088, 0.088, PLATE)
	# Two cups, one blue and one white, each with its handle out to the side.
	for cup: Array in [[Vector3(0.12, 0.0, -0.065), PLATE_RIM], [Vector3(0.12, 0.0, 0.075), PLATE]]:
		var at: Vector3 = cup[0]
		disc.call(at, 0.13, 0.05, 0.064, cup[1])
		disc.call(at + Vector3.UP * 0.13, 0.006, 0.046, 0.046, cup[1].darkened(0.35))
		blocks.box(foot + turn * ((at + Vector3(0.08, 0.07, 0.0)) * by), Vector3(0.04, 0.07, 0.025) * by, cup[1], turn)


# Three tea towels over a timber rail: red checks, a blue stripe and yellow, with their folds down the front.
const TEA_TOWELS := Vector3(0.6, 0.42, 0.2)
const TOWELS := [[Color("fff3d6"), Color("d94a3d")], [Color("dbe8f2"), Color("4f7fc0")], [Color("ffd45c"), Color("fff3d6")]]


static func _tea_towels(blocks: Blocks, foot: Vector3, by: float, turn: Basis) -> void:
	var put := func(middle: Vector3, size: Vector3, color: Color) -> void:
		blocks.box(foot + turn * (middle * by), size * by, color, turn)
	for x in [-0.28, 0.28]:
		put.call(Vector3(x, 0.015, 0.0), Vector3(0.04, 0.03, 0.2), Paint.TIMBER_SHADE)
		put.call(Vector3(x, 0.2, 0.0), Vector3(0.035, 0.4, 0.035), Paint.TIMBER)
	put.call(Vector3(0.0, 0.39, 0.0), Vector3(0.6, 0.03, 0.03), Paint.SLATS)
	for i in 3:
		var x := (i - 1) * 0.17
		var long := 0.27 + 0.03 * (i % 2)
		var cloth: Color = TOWELS[i][0]
		var stripe: Color = TOWELS[i][1]
		for side in [-1.0, 1.0]:
			put.call(Vector3(x, 0.41 - long / 2.0, side * 0.026), Vector3(0.15, long, 0.014), cloth if side < 0.0 else cloth.darkened(0.08))
			# Stripes across near the bottom, on both sides, standing just proud of the cloth.
			for y in [0.05, 0.1]:
				put.call(Vector3(x, 0.41 - long + y, side * 0.034), Vector3(0.152, 0.024, 0.006), stripe)
		put.call(Vector3(x, 0.412, 0.0), Vector3(0.15, 0.014, 0.066), cloth)
	# The first is checked, so it has stripes down it too.
	for x in [-0.21, -0.13]:
		put.call(Vector3(x, 0.275, -0.035), Vector3(0.022, 0.27, 0.006), TOWELS[0][1])


# A stockpile, where each piece stands for a few of them. It fills up from the ground.
const HEAP := 60
# With anything in it at all there's this many, so it's always more than the few pieces lying about in an empty one.
const LEAST_HEAP := 5
const HEAP_WIDE := 2.76
# Where each stick in a bundle lies, across and up from the bundle's middle.
const STICKS_IN_BUNDLE := [Vector2(-0.06, -0.045), Vector2(0.0, -0.05), Vector2(0.06, -0.045), Vector2(-0.032, 0.04), Vector2(0.032, 0.04)]


static func heap(blocks: Blocks, item: String, pieces: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(item)
	match item:
		"wood":
			var each := HEAP_WIDE / 10.0
			for i in pieces:
				_log(blocks, item, Vector3((i % 10 - 4.5) * each, 0.1 + (i / 10 + 0.5) * each * 0.94, -0.86 + luck.randf() * 0.08), 1.64, each)
		"sticks":
			# Bundles of five, tied twice, lying front to back: twelve along and five high when it's full. Each is ten sticks.
			var wide := HEAP_WIDE / 12.0
			for i in pieces:
				var at := Vector3((i % 12 - 5.5) * wide, 0.19 + i / 12 * 0.2, 0.0)
				for j in STICKS_IN_BUNDLE.size():
					var long := luck.randf_range(1.48, 1.66)
					var end := Vector3(STICKS_IN_BUNDLE[j].x, STICKS_IN_BUNDLE[j].y, -long / 2.0 + luck.randf_range(-0.04, 0.04))
					var color: Color = [Paint.TIMBER, Paint.BARK, Paint.TIMBER_SHADE][(i + j) % 3]
					blocks.tube(at + end, long, 0.034, 0.03, color, 5, Basis(Vector3.RIGHT, PI / 2.0))
					# Pale broken ends, so a bundle stands out from the frame it's in.
					for tip in [end.z - 0.01, end.z + long + 0.01]:
						blocks.box(at + Vector3(end.x, end.y, tip), Vector3(0.05, 0.05, 0.02), Paint.CUT_WOOD.darkened(0.12 * ((i + j) % 2)))
				for tie in [-0.42, 0.42]:
					blocks.box(at + Vector3(0.0, 0.0, tie), Vector3(0.2, 0.18, 0.05), Paint.ROPE)
		"planks":
			var wide := HEAP_WIDE / 4.0
			for i in pieces:
				var at := Vector3((i % 4 - 1.5) * wide, 0.15 + i / 4 * 0.1, luck.randf_range(-0.03, 0.03))
				blocks.box(at, Vector3(wide - 0.05, 0.075, 1.66), [Paint.SLATS, Paint.CUT_WOOD, Paint.SLATS_SHADE][(i + i / 4) % 3])
		"bricks":
			var size := Vector3(HEAP_WIDE / 5.0, 0.4, 0.42)
			for i in pieces:
				var at := Vector3((i % 5 - 2) * size.x, 0.1 + i / 20 * size.y, (i / 5 % 4 - 1.5) * size.z)
				for course in 2:
					blocks.box(at + Vector3.UP * (course + 0.5) * size.y / 2.0, Vector3(size.x - 0.03 - course * 0.02, size.y / 2.0 - 0.015, size.z - 0.03), Paint.BRICKS[(i + i / 5 + course) % 3])
		"grass":
			# Square bales, long side front to back: five along and two deep, three high when it's full. Each has two ties
			# round it. Two pieces make a bale.
			var bale := Vector3(HEAP_WIDE / 5.0, 0.4, 0.8)
			for i in ceili(pieces / 2.0):
				var at := Vector3((i % 5 - 2) * bale.x, 0.1 + (i / 10 + 0.5) * bale.y, (i / 5 % 2 - 0.5) * bale.z)
				at.x += luck.randf_range(-0.02, 0.02)
				blocks.box(at, bale - Vector3(0.04, 0.02, 0.04), Paint.HAY.darkened(0.06 * ((i + i / 5 + i / 10) % 3)))
				for tie in [-0.22, 0.22]:
					blocks.box(at + Vector3(0.0, 0.0, tie * bale.z), Vector3(bale.x - 0.03, bale.y - 0.01, 0.04), Paint.HAY.darkened(0.35))
		_:
			# A mound, with each layer smaller than the one below.
			var done := 0
			for layer: Vector2i in [Vector2i(7, 4), Vector2i(6, 3), Vector2i(5, 2), Vector2i(4, 1)]:
				var high := 0.16 + 0.3 * (4 - layer.y)
				for i in mini(pieces - done, layer.x * layer.y):
					var at := Vector3((i % layer.x - (layer.x - 1) / 2.0) * 0.39, high, (i / layer.x - (layer.y - 1) / 2.0) * 0.42)
					if item == "gravel":
						blocks.lump(at + Vector3.DOWN * 0.06, Vector3(0.62, 0.36, 0.66), GRAVEL.darkened(0.07 * (i % 2)), 7)
						for j in 3:
							blocks.box(at + Vector3(luck.randf_range(-0.16, 0.16), 0.11, luck.randf_range(-0.16, 0.16)), Vector3.ONE * 0.07, Paint.STONES[j].lightened(0.1))
					else:
						_lump(blocks, item, at, Vector3(0.44, 0.38, 0.46), luck, done + i)
				done += mini(pieces - done, layer.x * layer.y)


# A steel drum of asphalt with its lid off, and how big it is.
const DRUM := Vector3(0.58, 0.86, 0.58)


static func drum(blocks: Blocks, foot: Vector3, by := 1.0) -> void:
	var round := DRUM.x / 2.0 * by
	var high := DRUM.y * by
	var steel: Color = Paint.STEEL.darkened(0.35)
	blocks.tube(foot, high, round * 0.93, round * 0.93, steel, 10)
	for at in [0.02, 0.33, 0.64, 0.95]:
		blocks.tube(foot + Vector3.UP * high * at, high * 0.05, round, round, Paint.STEEL, 10)
	blocks.tube(foot + Vector3.UP * high * 0.985, high * 0.02, round * 0.82, round * 0.82, Color("2a2438"), 10)


# What's lying about in a stockpile with nothing in it: a few pieces, flung down any old how, so it never looks like a stack.
static func strays(blocks: Blocks, item: String) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(item)
	match item:
		"wood":
			for one: Array in [[-0.72, 0.1, 0.5], [0.25, -0.25, -0.95], [0.8, 0.35, 0.2]]:
				var lying := Basis(Vector3.UP, one[2]) * Basis(Vector3.RIGHT, PI / 2.0)
				_log(blocks, item, Vector3(one[0], 0.23, one[1]) - lying * Vector3.UP * 0.45, 0.9, 0.27, lying)
		"sticks":
			for i in 4:
				var lying := Basis(Vector3.UP, luck.randf_range(-1.3, 1.3)) * Basis(Vector3.RIGHT, PI / 2.0)
				var at := Vector3((i - 1.5) * 0.55, 0.15 + 0.03 * (i % 2), luck.randf_range(-0.35, 0.35))
				blocks.tube(at - lying * Vector3.UP * 0.42, 0.84, 0.05, 0.035, [Paint.TIMBER, Paint.BARK, Paint.CUT_WOOD][i % 3], 5, lying)
		"planks":
			for one: Array in [[-0.55, 0.05, 0.35, 0], [0.45, 0.0, -0.5, 1], [0.6, 0.15, 0.75, 2]]:
				blocks.box(Vector3(one[0], 0.14 + 0.04 * one[3], one[1]), Vector3(0.32, 0.07, 1.4), [Paint.SLATS, Paint.CUT_WOOD, Paint.SLATS_SHADE][one[3]], Basis(Vector3.UP, one[2]))
		"bricks":
			for one: Array in [[-0.7, 0.2, 0.4], [0.05, -0.3, -0.7], [0.75, 0.2, 1.2]]:
				blocks.box(Vector3(one[0], 0.22, one[1]), Vector3(0.52, 0.24, 0.28), Paint.BRICKS[int(one[2] * 10.0 + 7.0) % 3].lightened(0.1), Basis(Vector3.UP, one[2]))
		"grass":
			# Loose hay, with a few stalks poking out.
			for one: Array in [[-0.65, 0.2, 0.7], [0.15, -0.25, 0.55], [0.75, 0.25, 0.6]]:
				var at := Vector3(one[0], 0.14, one[1])
				blocks.lump(at, Vector3(one[2], 0.2, one[2] * 0.8), Paint.HAY.darkened(luck.randf_range(0.0, 0.15)), 7)
				for i in 4:
					blocks.box(at + Vector3.UP * 0.06, Vector3(one[2] * 1.25, 0.03, 0.04), Paint.HAY.darkened(0.25 * (i % 2)), Basis(Vector3.UP, i * 0.8 + one[0]))
		"gravel":
			for one: Array in [[-0.6, 0.15, 0.75], [0.4, -0.15, 0.9]]:
				blocks.lump(Vector3(one[0], 0.05, one[1]), Vector3(one[2], 0.16, one[2] * 0.7), GRAVEL, 8)
			for i in 12:
				blocks.box(Vector3(luck.randf_range(-1.2, 1.2), 0.05, luck.randf_range(-0.7, 0.7)), Vector3.ONE * 0.09, Paint.STONES[i % 3].lightened(0.1))
		_:
			for one: Array in [[-0.7, 0.25, 1.2], [0.1, -0.3, 0.95], [0.75, 0.2, 1.1]]:
				_lump(blocks, item, Vector3(one[0], 0.16 * one[2], one[1]), Vector3(0.44, 0.38, 0.46) * one[2], luck, int(one[2] * 100.0))


# One of something from the garden, about this big.
static func _grown(blocks: Blocks, item: String, at: Vector3, size: Vector3, number: int) -> void:
	var color: Color = COLORS[item].lightened(0.1 * (number % 2))
	var top := at + Vector3.UP * size.y * 0.42
	match item:
		"lettuces":
			blocks.lump(at, size, color, 7)
			blocks.lump(at + Vector3.UP * size.y * 0.25, size * Vector3(0.6, 0.6, 0.6), color.lightened(0.25), 5)
		"pumpkins":
			blocks.lump(at, size * Vector3(1.0, 0.85, 1.0), color, 8)
			blocks.box(top, size * Vector3(0.14, 0.2, 0.14), Paint.STALK)
		"pineapples":
			blocks.lump(at + Vector3.DOWN * size.y * 0.1, size * Vector3(0.7, 0.85, 0.7), color, 6)
			blocks.tube(at + Vector3.UP * size.y * 0.25, size.y * 0.35, size.x * 0.12, size.x * 0.32, Paint.STALK, 5)
		"potatoes":
			# Dirty brown tubers with no stalk, a little knobbly.
			blocks.lump(at, size * Vector3(1.0, 0.8, 0.85), color.darkened(0.08 * (number % 3)), 6)
			blocks.lump(at + Vector3(size.x * 0.18, size.y * 0.12, 0.0), size * Vector3(0.45, 0.4, 0.4), color.lightened(0.1), 5)
		"wheat":
			# A sheaf, tied in the middle, with the ears up top.
			blocks.box(at, size * Vector3(0.5, 0.95, 0.5), color.darkened(0.12))
			blocks.lump(top, size * Vector3(0.7, 0.3, 0.7), color.lightened(0.1), 6)
			blocks.box(at, size * Vector3(0.56, 0.12, 0.56), Paint.STALK)
		"beetroot":
			# Dark and round, its tops cut to short red stubs.
			blocks.lump(at + Vector3.DOWN * size.y * 0.06, size * Vector3(0.85, 0.8, 0.85), color, 7)
			blocks.box(top, size * Vector3(0.3, 0.24, 0.3), COLORS.beetroot.lightened(0.25))
			blocks.box(top + Vector3.UP * size.y * 0.12, size * Vector3(0.36, 0.1, 0.36), Paint.STALK)
		"sweet_corn", "sweet_potatoes", "watermelons":
			# Long ones lie front to back, each turned a little its own way, so a row of them never runs together into one.
			var lies := Basis(Vector3.UP, PI / 2.0 + 0.22 * (number % 3 - 1))
			var long := Vector3(size.z, size.y, size.x)
			match item:
				"sweet_corn":
					# Half out of its husk, the bare end to the front.
					_lying(blocks, at, long * Vector3(1.0, 0.7, 0.66), [[-0.5, 0.5], [-0.2, 0.9], [0.2, 0.9], [0.5, 0.45]], [color], lies)
					_lying(blocks, at, long * Vector3(1.04, 0.84, 0.8), [[-0.5, 0.2], [-0.3, 0.9], [0.02, 1.0]], [Paint.STALK.lightened(0.12 * (number % 2))], lies)
				"sweet_potatoes":
					tuber(blocks, at, long * Vector3(1.0, 0.74, 0.8), color.darkened(0.08 * (number % 3)), lies)
				"watermelons":
					melon(blocks, at, long * Vector3(1.0, 0.88, 0.9), lies)
		"radishes":
			blocks.lump(at, size * Vector3(0.75, 0.75, 0.75), color, 6)
			blocks.box(top, size * Vector3(0.3, 0.3, 0.15), Paint.STALK)
		_:
			blocks.lump(at, size * 0.9, color, 6)
			blocks.box(top, size * Vector3(0.45, 0.08, 0.45), Paint.STALK)


# A sweet potato lying along x before it's turned, fat in the middle and drawn out to a point at each end.
static func tuber(blocks: Blocks, middle: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	_lying(blocks, middle, size, [[-0.5, 0.1], [-0.2, 0.9], [0.12, 1.0], [0.5, 0.12]], [color], turn)


# A watermelon lying along x before it's turned, striped from end to end.
static func melon(blocks: Blocks, middle: Vector3, size: Vector3, turn := Basis.IDENTITY) -> void:
	_lying(blocks, middle, size, [[-0.5, 0.4], [-0.28, 0.88], [0.28, 0.88], [0.5, 0.4]], MELON, turn)


# Something rounded lying along x before it's turned: rings are [how far along, how fat], as shares of size, and colors go round it in turn.
static func _lying(blocks: Blocks, middle: Vector3, size: Vector3, rings: Array, colors: Array, turn: Basis) -> void:
	var sides := 6 if colors.size() == 1 else 10
	var put := func(ring: Array, i: int) -> Vector3:
		var around: Vector2 = Vector2.from_angle(i * TAU / sides) * ring[1] * 0.5
		return Vector3(ring[0], around.y, around.x) * size
	for ring in rings.size() - 1:
		for i in sides:
			var corners := [put.call(rings[ring], i), put.call(rings[ring], i + 1), put.call(rings[ring + 1], i + 1), put.call(rings[ring + 1], i)]
			var out: Vector3 = (corners[0] + corners[2]) / 2.0 / (size * size)
			blocks.face(corners.map(func(corner: Vector3) -> Vector3: return middle + turn * corner), turn * out.normalized(), colors[i % colors.size()])
	for end: int in [0, -1]:
		var cap := range(sides).map(func(i: int) -> Vector3: return middle + turn * put.call(rings[end], i))
		blocks.face(cap, turn * (Vector3.LEFT if end == 0 else Vector3.RIGHT), colors[0])


# From at, towards z unless it's lying some other way.
static func _log(blocks: Blocks, item: String, at: Vector3, long: float, thick: float, lying := Basis(Vector3.RIGHT, PI / 2.0)) -> void:
	var radius := thick * (0.5 if item == "wood" else 0.28)
	blocks.tube(at, long, radius, radius, Paint.BARK if item == "wood" else Paint.TIMBER, 6, lying)
	if item == "wood":
		blocks.tube(at - lying * Vector3.UP * 0.015, long + 0.03, radius * 0.7, radius * 0.7, Paint.CUT_WOOD, 6, lying)


static func _flower(blocks: Blocks, foot: Vector3, high: float, number: int) -> void:
	blocks.tube(foot, high, 0.018, 0.018, Paint.STALK, 3)
	blocks.box(foot + Vector3.UP * high, Vector3(0.12, 0.07, 0.12), Paint.FLOWERS[number % Paint.FLOWERS.size()])


# Straight on a hotbox's tray, with no plate: chips standing in paper bags striped red and white (or green), as on their picture, gold
# at the top, and wings heaped in open brown boxes.
const CHIP_BAG := Color("d8402f")
# Sweet potato chips come in green, so the two are told apart from across the kitchen.
const SWEET_BAG := Color("3f9450")
const CHIP_PAPER := Color("f2e6c8")
const WING_BOX := Color("b08a5a")


# In a bag. Any other hot dish is in a box.
static func is_chips(item: String) -> bool:
	return item in ["hot_chips", "sweet_chips"]


# A paper bag of chips, bag big, centred on middle: cream paper with stripes down it, standing just proud of the paper so no
# two faces lie in one plane. The same on a tray and in someone's hands.
static func chip_bag(blocks: Blocks, item: String, middle: Vector3, bag: Vector3) -> void:
	var stripe := SWEET_BAG if item == "sweet_chips" else CHIP_BAG
	blocks.box(middle, bag, CHIP_PAPER)
	for across in [-0.3, 0.3]:
		blocks.box(middle + Vector3.RIGHT * across * bag.x, Vector3(bag.x * 0.22, bag.y * 0.98, bag.z + 0.006), stripe)
	blocks.box(middle, Vector3(bag.x + 0.006, bag.y * 0.98, bag.z * 0.3), stripe)


static func _hot_snack(blocks: Blocks, item: String, at: Vector3, size: Vector3, number: int) -> void:
	var colors: Array = DISH_COLORS[item]
	if is_chips(item):
		chip_bag(blocks, item, at + Vector3.DOWN * size.y * 0.12, size * Vector3(0.7, 0.66, 0.55))
		blocks.lump(at + Vector3.UP * size.y * 0.27, size * Vector3(0.62, 0.3, 0.46), colors[number % 2], 6)
		return
	blocks.box(at + Vector3.DOWN * size.y * 0.32, size * Vector3(0.88, 0.26, 0.82), WING_BOX)
	blocks.lump(at + Vector3.DOWN * size.y * 0.12, size * Vector3(0.74, 0.34, 0.66), colors[number % 2], 6)


static func _lump(blocks: Blocks, item: String, at: Vector3, size: Vector3, luck: RandomNumberGenerator, number: int) -> void:
	var off := Vector3(luck.randf_range(-0.1, 0.1), 0.0, luck.randf_range(-0.1, 0.1)) * size
	if COLORS.has(item):
		_grown(blocks, item, at, size, number)
		return
	if item in Things.SEEDS:
		var crop := Garden.crop_of(item)
		if item in ROOTED:
			blocks.lump(at, size * Vector3(0.7, 0.9, 0.7), Paint.STALK.lightened(0.1 * (number % 2)), 5)
			blocks.box(at + Vector3.DOWN * size.y * 0.35, size * Vector3(0.4, 0.3, 0.4), SOIL)
		else:
			# A packet, with what it'll be on the front.
			blocks.box(at, size * Vector3(0.82, 0.92, 0.5), Paint.CHINA if number % 2 == 0 else Paint.CUT_WOOD)
			blocks.box(at + Vector3.FORWARD * size.z * 0.26, size * Vector3(0.5, 0.45, 0.05), COLORS[crop])
			blocks.box(at + Vector3.UP * size.y * 0.47, size * Vector3(0.5, 0.04, 0.3), COLORS[crop])
		return
	if item == Traffic.GRILLED:
		# Off the barbecue: two snags and a slice of bread on a white plate.
		blocks.box(at + Vector3.DOWN * size.y * 0.35, size * Vector3(0.95, 0.12, 0.95), Paint.CHINA)
		blocks.box(at + Vector3(-size.x * 0.14, -size.y * 0.16, 0.0), size * Vector3(0.4, 0.3, 0.6), BREAD)
		for i in 2:
			blocks.box(at + Vector3(size.x * (0.1 + i * 0.18), -size.y * 0.08, 0.0), size * Vector3(0.14, 0.26, 0.7), SNAGS[i])
		return
	if Dishes.is_hot(item):
		_hot_snack(blocks, item, at, size, number)
		return
	if Dishes.is_dish(item):
		# On a white plate.
		blocks.box(at + Vector3.DOWN * size.y * 0.35, size * Vector3(0.95, 0.12, 0.95), Paint.CHINA)
		blocks.lump(at + Vector3.DOWN * size.y * 0.1, size * Vector3(0.7, 0.36, 0.7), DISH_COLORS[item][number % 2], 6)
		if DISH_COLORS[item].size() > 2:
			blocks.lump(at + Vector3.UP * size.y * 0.06, size * Vector3(0.44, 0.24, 0.44), DISH_COLORS[item][2], 6)
		return
	match item:
		"loaves":
			blocks.lump(at, size * Vector3(0.9, 0.6, 0.6), Color("c98a4a"), 6)
			blocks.box(at + Vector3.UP * size.y * 0.2, size * Vector3(0.6, 0.12, 0.4), Color("e0b070"))
			return
		"flour":
			# A paper sack, folded over at the top.
			blocks.box(at + Vector3.DOWN * size.y * 0.05, size * Vector3(0.7, 0.85, 0.5), Paint.CHINA.darkened(0.04 * (number % 2)))
			blocks.box(at + Vector3.UP * size.y * 0.4, size * Vector3(0.72, 0.08, 0.3), Paint.CUT_WOOD)
			return
		"copper_bits", "iron_bits":
			# Offcuts lying every way, with a short end of pipe among them, and some rust on the iron.
			var color: Color = [COPPER, COPPER_SHADE, COPPER_SHINE][number % 3] if item == "copper_bits" else [IRON, IRON_SHADE, IRON_RED][number % 3]
			if number % 3 == 0:
				blocks.tube(at + off - Vector3.UP * size.y * 0.3, size.y * 0.6, size.x * 0.24, size.x * 0.24, color, 6)
			else:
				blocks.box(at + off + Vector3.DOWN * size.y * 0.1, size * Vector3(0.75, 0.35, 0.5), color, Basis(Vector3.UP, number * 0.9))
			return
		"tin_bits":
			# Bent offcuts of pewter, thin and pale, with a curl of a rim among them.
			var color: Color = [TIN, TIN_SHADE, TIN_SHINE][number % 3]
			blocks.box(at + off + Vector3.DOWN * size.y * 0.15, size * Vector3(0.8, 0.22, 0.5), color, Basis(Vector3.UP, number * 1.1) * Basis(Vector3.BACK, 0.25 * (number % 2)))
			if number % 3 == 0:
				blocks.tube(at + off - Vector3.UP * size.y * 0.2, size.y * 0.42, size.x * 0.26, size.x * 0.3, color, 7)
			return
		"copper_ore":
			# Broken rock, with copper showing in it, some still bright and most gone green, so a heap's never taken for stone.
			blocks.lump(at + off, size * Vector3(0.95, 0.9, 0.95), Paint.STONES[number % 3].lerp(COPPER_GREEN, 0.3 + 0.25 * (number % 2)), 6)
			for fleck in [Vector3(0.24, 0.3, 0.3), Vector3(-0.28, 0.12, 0.34), Vector3(0.38, 0.02, -0.1), Vector3(-0.05, 0.4, -0.1)]:
				blocks.box(at + off + fleck * size, size * Vector3(0.24, 0.2, 0.22), COPPER_GREEN if fleck.x > 0.3 or (number + int(fleck.x < 0.0)) % 2 == 0 else COPPER_SHINE)
			return
		_ when not ThunderEggs.about(item).is_empty():
			var most := EggLook.size_of(item)
			EggLook.put(blocks, item, at + Vector3.DOWN * size.y / 2.0, minf(minf(size.x / most.x, size.y / most.y), size.z / most.z))
			return
		"iron_ore":
			# The same rock gone rusty, with red iron in it and a pale glint here and there.
			blocks.lump(at + off, size * Vector3(0.95, 0.9, 0.95), Paint.STONES[number % 3].lerp(Color("6b2718"), 0.45 + 0.2 * (number % 2)), 6)
			for fleck in [Vector3(0.24, 0.3, 0.3), Vector3(-0.28, 0.12, 0.34), Vector3(0.38, 0.02, -0.1), Vector3(-0.05, 0.4, -0.1)]:
				blocks.box(at + off + fleck * size, size * Vector3(0.24, 0.2, 0.22), IRON_RED if (number + int(fleck.x < 0.0)) % 2 == 0 else IRON_SHINE)
			return
		"coal", "charcoal":
			# Coal's square and shiny, and charcoal's burnt ends of wood, ashy at the tips.
			if item == "coal":
				blocks.lump(at + off, size * Vector3(0.95, 0.9, 0.95), COALS[number % 3], 5)
				blocks.box(at + off + Vector3(0.1, 0.32, 0.2) * size, size * Vector3(0.3, 0.1, 0.24), IRON)
				return
			var lies := Basis(Vector3.UP, number * 1.3)
			blocks.box(at + off, size * Vector3(0.95, 0.5, 0.42), COALS[number % 3], lies)
			blocks.box(at + off + lies * Vector3(size.x * 0.46, 0.0, 0.0), size * Vector3(0.06, 0.42, 0.34), Paint.STONES[0], lies)
			return
		"copper_bars", "iron_bars":
			# Wider at the bottom, as they come out of a mould.
			var paint := bar_paint(item)
			blocks.box(at + Vector3.DOWN * size.y * 0.2, size * Vector3(0.92, 0.55, 0.92), paint[0].darkened(0.08 * (number % 2)))
			blocks.box(at + Vector3.UP * size.y * 0.2, size * Vector3(0.76, 0.28, 0.76), paint[2].darkened(0.08 * (number % 2)))
			return
		"asphalt":
			drum(blocks, at + Vector3.DOWN * size.y / 2.0, minf(minf(size.x / DRUM.x, size.y / DRUM.y), size.z / DRUM.z))
			return
		"copper_sheets":
			blocks.box(at, size * Vector3(0.96, 0.7, 0.96), [COPPER, COPPER_SHINE, COPPER_SHADE][number % 3])
			return
		Lanterns.ITEM:
			LanternLook.whole(blocks, at + Vector3.DOWN * size.y / 2.0, minf(size.y / LanternLook.SIZE.y, size.x / LanternLook.SIZE.x))
			return
		Things.COPPER_CAN:
			watering_can(blocks, at + Vector3.DOWN * size.y / 2.0, minf(size.y / CAN_SIZE.y, size.x / CAN_SIZE.x), Basis.IDENTITY, COPPER)
			return
		Pastries.FRUIT:
			# A jar, dark with fruit, under a checked cloth lid.
			blocks.tube(at + Vector3.DOWN * size.y * 0.45, size.y * 0.7, size.x * 0.36, size.x * 0.38, Color("5a2f2a").lightened(0.06 * (number % 2)), 8)
			blocks.tube(at + Vector3.UP * size.y * 0.25, size.y * 0.2, size.x * 0.42, size.x * 0.34, ChristmasLook.RED if number % 2 == 0 else Paint.CHINA, 8)
			return
		Pastries.MINCE, Pastries.RAW_MINCE:
			# A little round pie with a star on it, pale till it's baked.
			var crust := Color("d9a45b") if item == Pastries.MINCE else Color("f2dfb4")
			blocks.tube(at + Vector3.DOWN * size.y * 0.35, size.y * 0.45, size.x * 0.3, size.x * 0.44, crust, 9)
			blocks.tube(at + Vector3.UP * size.y * 0.08, size.y * 0.05, size.x * 0.38, size.x * 0.38, Color("5a2f2a"), 9)
			for turn in 3:
				blocks.box(at + Vector3.UP * size.y * 0.15, size * Vector3(0.62, 0.08, 0.16), crust.lightened(0.12), Basis(Vector3.UP, PI * turn / 3.0))
			return
		"wraps":
			blocks.box(at, size * Vector3(0.9, 0.3, 0.9), Paint.CHINA)
			blocks.box(at + Vector3.UP * size.y * 0.16, size * Vector3(0.6, 0.04, 0.6), Color("f2d8a8"))
			return
		"cut_chips", "cut_sweet_chips":
			# A tray of raw chips, piled up.
			blocks.box(at + Vector3.DOWN * size.y * 0.38, size * Vector3(0.95, 0.12, 0.95), Paint.STONES[0].lightened(0.2))
			blocks.lump(at + Vector3.DOWN * size.y * 0.1, size * Vector3(0.8, 0.4, 0.8), (Color("f0d58a") if item == "cut_chips" else Color("ffb890")).darkened(0.06 * (number % 2)), 6)
		"grass":
			# A sheaf, tied in the middle.
			blocks.lump(at, size * Vector3(1.0, 0.95, 1.0), Paint.HAY.darkened(0.12 * (number % 2)), 6)
			blocks.box(at, size * Vector3(0.3, 0.98, 1.0), Paint.STALK)
		"rotten_food":
			blocks.lump(at + off * 0.5, size * Vector3(0.9, 0.7, 0.9), ROT.darkened(0.12 * (number % 2)), 6)
			blocks.box(at + Vector3.UP * size.y * 0.3, size * Vector3(0.4, 0.1, 0.4), ROT_MOULD)
		"burnt_food":
			# A black heap with grey ash on top.
			blocks.lump(at + off * 0.5, size * Vector3(0.9, 0.65, 0.9), CHAR.lightened(0.05 * (number % 2)), 6)
			blocks.box(at + Vector3.UP * size.y * 0.28, size * Vector3(0.4, 0.1, 0.4), CHAR_ASH)
		"gravel":
			blocks.lump(at + off, size * Vector3(0.95, 0.8, 0.95), Paint.STONES[number % 3], 5)
		_:
			blocks.lump(at + off * 0.5, size * Vector3(1.05, 1.05, 1.05), Paint.STONES[number % 3].lightened(0.06), 6)
