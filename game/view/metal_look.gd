class_name MetalLook
extends RefCounted

# What's lying on a scrap bay, by kind, and what shows of the work going on in a furnace. Facing -z, with the middle of the
# build's tiles at 0, 0, as BuildLook has it.

# The writing on the board over the back of a bay, for Builds to paint. See Builds._plate_paint. The green is one that comes out
# plain and not dotted, so it's easier to read.
const SIGN := {"color": Color("2e4a3f"), "edge": Color("f4ecd8"), "rows": [
	"..ww...ww..ww....w...ww...",
	".w....w....w.w..w.w..w.w..",
	"..w...w....ww...www..ww...",
	"...w..w....w.w..w.w..w....",
	".ww....ww..w.w..w.w..w....",
	"..........................",
	"w...w..w..w..w.www.www.ww.",
	"w...w.w.w.ww.w..w..w...w.w",
	"w.w.w.www.w.ww..w..ww..w.w",
	"w.w.w.w.w.w..w..w..w...w.w",
	".w.w..w.w.w..w..w..www.ww.",
]}
# Big, and up on posts with a gap under it, so it shows from the road and doesn't hide the scrap from behind.
const SIGN_SIZE := Vector2(1.92, 0.96)
const SIGN_AT := Vector3(0.0, 1.9, 0.855)
# Where the six pieces that show lie, on the boards.
const SPOTS := [Vector2(-0.56, -0.5), Vector2(0.04, 0.22), Vector2(0.58, -0.52), Vector2(-0.54, 0.24), Vector2(0.02, -0.52), Vector2(0.6, 0.2)]
const FLOOR := 0.095


# A piece keeps to the same spot while the ones before it go.
static func scrap(pieces: Array) -> Mesh:
	if pieces.is_empty():
		return null
	var blocks := Blocks.new()
	var taken := {}
	for piece: Dictionary in pieces.slice(0, Scrap.SHOWS):
		var spot: int = piece.n % SPOTS.size()
		while taken.has(spot):
			spot = (spot + 1) % SPOTS.size()
		taken[spot] = true
		var at: Vector2 = SPOTS[spot]
		_piece(blocks, piece.kind, Vector3(at.x, FLOOR, at.y), Basis(Vector3.UP, [0.25, -0.35, 0.5, -0.15][piece.n % 4]))
	return blocks.mesh(Blocks.vivid())


static func _piece(blocks: Blocks, kind: String, at: Vector3, turn: Basis) -> void:
	var put := func(middle: Vector3, size: Vector3, color: Color) -> void:
		blocks.box(at + turn * middle, size, color, turn)
	match kind:
		"radiator":
			# On its back: a dark frame with the copper showing between the bars.
			put.call(Vector3(0.0, 0.07, 0.0), Vector3(0.54, 0.14, 0.46), Paint.IRON.darkened(0.35))
			for i in 3:
				put.call(Vector3(0.0, 0.15, -0.13 + i * 0.13), Vector3(0.42, 0.05, 0.08), GoodsLook.COPPER_SHINE if i == 1 else GoodsLook.COPPER)
			for x in [-0.25, 0.25]:
				put.call(Vector3(x, 0.15, 0.0), Vector3(0.06, 0.08, 0.46), Paint.STEEL)
		"pipe":
			# A length of pipe with a bend in it, and a short one across.
			var lying := turn * Basis(Vector3.BACK, PI / 2.0)
			blocks.tube(at + turn * Vector3(0.28, 0.07, -0.08), 0.56, 0.065, 0.065, GoodsLook.COPPER, 6, lying)
			blocks.tube(at + turn * Vector3(-0.22, 0.07, -0.08), 0.3, 0.065, 0.065, GoodsLook.COPPER, 6, turn * Basis(Vector3.RIGHT, PI / 2.0))
			blocks.tube(at + turn * Vector3(0.2, 0.16, 0.1), 0.34, 0.05, 0.05, GoodsLook.COPPER_SHINE, 6, turn * Basis(Vector3.UP, 0.7) * Basis(Vector3.BACK, PI / 2.0))
		"wiring":
			# A coil of old cable, its copper ends sticking out.
			for i in 8:
				var way := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0)
				var along := turn * Basis(Vector3.UP, i * TAU / 8.0)
				blocks.box(at + turn * (way * 0.17 + Vector3.UP * 0.07), Vector3(0.09, 0.14, 0.17), Paint.BLANKET if i % 2 == 0 else Paint.BLANKET.darkened(0.25), along)
			put.call(Vector3(0.24, 0.05, 0.16), Vector3(0.2, 0.05, 0.05), GoodsLook.COPPER_SHINE)
			put.call(Vector3(0.2, 0.05, 0.24), Vector3(0.05, 0.05, 0.16), GoodsLook.COPPER)


# A furnace.

# Its mouth and chimney top, and the glow in the mouth. The glow's only a look: it isn't one of the lamps (see Builds.lights).
const MOUTH := Vector3(-0.4, 0.46, -0.45)
const CHIMNEY := Vector3(-0.7, 1.8, 0.2)
const GLOW := Color("ff7a2a") * 0.5
const GLOW_SIZE := 1.7
const HOT := Color("ff9a33")
# How many steps a bar's colour goes from orange to copper in, so its mesh is only made again now and then.
const COOLS_IN := 6
const MOULDS := [Vector3(0.37, 0.5, -0.2), Vector3(0.73, 0.5, -0.2), Vector3(0.37, 0.5, 0.2), Vector3(0.73, 0.5, 0.2)]


# The empty moulds, for BuildLook's furnace.
static func empty_moulds(blocks: Blocks) -> void:
	for at: Vector3 in MOULDS:
		blocks.box(at + Vector3.UP * 0.04, Vector3(0.3, 0.08, 0.34), Paint.IRON.darkened(0.3))
		blocks.box(at + Vector3.UP * 0.081, Vector3(0.22, 0.01, 0.26), Color("2a1d18"))


# The coals and the pot in the mouth, shining by themselves. Hotter colours sit lower.
static func fire() -> Mesh:
	return Blocks.keep("furnace fire", func():
		var blocks := Blocks.new()
		blocks.box(MOUTH, Vector3(0.44, 0.32, 0.02), Color("d8501f"))
		blocks.box(MOUTH + Vector3(0.0, -0.1, -0.01), Vector3(0.44, 0.12, 0.02), Color("ffb13d"))
		blocks.box(MOUTH + Vector3(0.04, -0.12, -0.02), Vector3(0.2, 0.06, 0.02), Color("fff0b8"))
		blocks.box(MOUTH + Vector3(0.0, 0.07, -0.012), Vector3(0.24, 0.16, 0.02), Color("5a2430"))
		return blocks.mesh(Blocks.bright()))


# How far each bar has cooled, in steps, to tell when their mesh needs making again.
static func cooling(build: Dictionary, now: float) -> Array:
	return Smelting.moulds(build).map(func(at): return int(Smelting.cooled(at, now) * COOLS_IN))


# The bars in the moulds. Hot ones shine by themselves, less and less.
static func bars(steps: Array) -> Mesh:
	if steps.is_empty():
		return null
	var hot := Blocks.new()
	var cool := Blocks.new()
	for i in mini(steps.size(), MOULDS.size()):
		var share := float(steps[i]) / COOLS_IN
		var into := cool if share >= 1.0 else hot
		var at: Vector3 = MOULDS[i] + Vector3.UP * 0.1
		into.box(at, Vector3(0.22, 0.05, 0.26), HOT.lerp(GoodsLook.COPPER_SHADE, share))
		into.box(at + Vector3.UP * 0.03, Vector3(0.17, 0.02, 0.2), Color("ffe08a").lerp(GoodsLook.COPPER_SHINE, share))
	var out := hot.mesh(Blocks.bright())
	return cool.mesh(Blocks.vivid()) if hot.size() == 0 else _with(out, cool)


static func _with(out: ArrayMesh, more: Blocks) -> ArrayMesh:
	if more.size() > 0:
		var other := more.mesh(Blocks.vivid())
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, other.surface_get_arrays(0))
		out.surface_set_material(1, Blocks.vivid())
	return out
