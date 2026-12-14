class_name Land
extends Node3D

# Everything that never changes and nobody can touch: the ground, the highway, gum trees, the creek, the shed,
# the rainwater tank and the windmill. Tall things stand at the back, where they can't hide anyone.

const PIECE := Vector2(6.0, 6.0)
const TRUNK := Color("d8c8b4")
const TRUNK_SHADE := Color("b59c86")
const LEAVES := [Color("6f8050"), Color("5f7248"), Color("82905a")]
const TUFTS := [Color("cdb872"), Color("b59f5c"), Color("9a9450")]
const IRON := Color("a9b4b4")
const IRON_SHADE := Color("8a979b")
const RUST := Color("a15a3a")
const TIMBER := Color("8a6448")
const WATER := Color("5f93ab")
const WINDOW := Color("ffcf70")
const POST := Color("f0e6d2")
const TREES := [
	Vector3(-4.6, 4.6, 1.0), Vector3(-5.5, 1.0, 1.25), Vector3(-9.0, 7.0, 1.3), Vector3(-8.0, 13.6, 1.1), Vector3(-12.0, 11.0, 1.4),
	Vector3(3.5, 20.4, 1.0), Vector3(12.8, 20.6, 1.25), Vector3(19.5, 20.2, 0.95), Vector3(27.5, 20.5, 1.2), Vector3(-4.0, 20.6, 1.3), Vector3(34.0, 20.3, 1.1),
	Vector3(-6.0, -5.0, 1.2), Vector3(-11.0, -2.0, 1.3),
]

var _painted := ShaderMaterial.new()
var _blades := Node3D.new()
# Its own, so the land always looks the same and nobody else's random numbers change.
var _luck := RandomNumberGenerator.new()


func _init() -> void:
	_luck.seed = 25851619
	_painted.shader = preload("res://view/ground.gdshader")
	_painted.set_shader_parameter("painting", ImageTexture.create_from_image(GroundPainting.paint()))
	_painted.set_shader_parameter("corner", GroundPainting.CORNER)
	_painted.set_shader_parameter("size", GroundPainting.SIZE)
	_add_ground()
	var trees := Blocks.new()
	for tree in TREES:
		_tree(trees, Vector3(tree.x, 0.0, tree.y), tree.z)
	add_child(trees.node())
	var grass := Blocks.new()
	_tufts(grass)
	var rest := Blocks.new()
	_creek(rest, grass)
	_tank(rest, Vector3(-1.9, 0.0, 0.2))
	_shed(rest, Vector3(-5.2, 0.0, 10.4))
	_guide_posts(rest)
	_fence(rest, grass)
	add_child(rest.node())
	add_child(_without_shadow(grass))
	_add_windmill(Vector3(-5.0, 0.0, 7.4))


func set_wet(is_wet: bool) -> void:
	_painted.set_shader_parameter("wet", 1.0 if is_wet else 0.0)


func _process(delta: float) -> void:
	_blades.rotate_object_local(Vector3.BACK, delta * 0.9)


# In pieces, because each thing drawn can only be lit by a few lamps at once.
func _add_ground() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = PIECE
	mesh.material = _painted
	var count := Vector2i((GroundPainting.SIZE / PIECE).floor())
	for x in count.x:
		for y in count.y:
			var piece := MeshInstance3D.new()
			piece.mesh = mesh
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var middle := GroundPainting.CORNER + (Vector2(x, y) + Vector2.ONE * 0.5) * PIECE
			piece.position = Vector3(middle.x, 0.0, middle.y)
			add_child(piece)


func _without_shadow(blocks: Blocks) -> MeshInstance3D:
	var out := blocks.node(Blocks.fine())
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func _tree(blocks: Blocks, foot: Vector3, size: float) -> void:
	var lean := Basis(Vector3(_luck.randf() - 0.5, 0.0, _luck.randf() - 0.5).normalized(), 0.12)
	blocks.tube(foot, 2.0 * size, 0.2 * size, 0.13 * size, TRUNK, 6, lean)
	var fork := foot + lean * Vector3.UP * 1.9 * size
	for i in 3:
		var turn := Basis(Vector3.UP, i * TAU / 3.0 + _luck.randf()) * Basis(Vector3.RIGHT, 0.55 + _luck.randf() * 0.25)
		blocks.tube(fork, 1.5 * size, 0.1 * size, 0.05 * size, TRUNK_SHADE if i == 1 else TRUNK, 5, turn)
		var tip := fork + turn * Vector3.UP * 1.5 * size
		blocks.lump(tip, Vector3(1.9, 0.85, 1.7) * size, LEAVES[i])
		blocks.lump(tip + Vector3(_luck.randf() - 0.5, 0.45, _luck.randf() - 0.5) * size, Vector3(1.2, 0.7, 1.2) * size, LEAVES[(i + 1) % 3].lightened(0.06))


# Clumps of dry grass, thick along the far edge so the land doesn't end in a straight line.
func _tufts(blocks: Blocks) -> void:
	for i in 150:
		var spot := Vector2(_luck.randf_range(-14.0, 42.0), _luck.randf_range(-12.0, 21.5))
		var is_in_the_yard := Rect2(-0.4, -0.4, 24.8, 19.4).has_point(spot)
		var is_shed := Rect2(-8.0, 9.0, 6.0, 6.0).has_point(spot)
		if not is_in_the_yard and not is_shed and not (spot.y > 15.0 and spot.y < 19.0):
			_tuft(blocks, spot)
	for i in 170:
		_tuft(blocks, Vector2(-15.5 + i * 0.35, 21.4 + _luck.randf_range(-0.5, 0.45)))


func _tuft(blocks: Blocks, spot: Vector2) -> void:
	var color: Color = TUFTS[_luck.randi() % TUFTS.size()]
	for i in 3:
		var lean := Basis(Vector3(_luck.randf() - 0.5, 0.0, _luck.randf() - 0.5).normalized(), 0.45)
		blocks.tube(Vector3(spot.x + _luck.randf() * 0.2, 0.0, spot.y + _luck.randf() * 0.2), _luck.randf_range(0.2, 0.5), 0.09, 0.01, color, 3, lean)


func _creek(blocks: Blocks, reeds: Blocks) -> void:
	for i in 42:
		var y := -13.5 + i * 0.7
		if y > GroundPainting.ROAD_FROM - 0.4:
			break
		blocks.box(Vector3(GroundPainting.creek_middle(y), 0.015, y), Vector3(1.5, 0.02, 0.72), WATER)
		if i % 2 == 0:
			_tuft(reeds, Vector2(GroundPainting.creek_middle(y) + (0.95 if i % 4 == 0 else -1.0), y))


func _tank(blocks: Blocks, foot: Vector3) -> void:
	blocks.box(foot + Vector3(0.0, 0.2, 0.0), Vector3(1.7, 0.4, 1.7), TIMBER)
	for i in 6:
		blocks.tube(foot + Vector3(0.0, 0.4 + i * 0.28, 0.0), 0.28, 0.82 if i % 2 == 0 else 0.77, 0.82 if i % 2 == 0 else 0.77, IRON if i % 2 == 0 else IRON_SHADE, 12)
	blocks.tube(foot + Vector3(0.0, 2.08, 0.0), 0.3, 0.88, 0.1, RUST, 12)


# A fibro and iron shed with its light left on.
func _shed(blocks: Blocks, middle: Vector3) -> void:
	blocks.box(middle + Vector3(0.0, 1.0, 1.0), Vector3(4.0, 2.0, 3.0), Color("b9bba0"))
	for i in 17:
		blocks.box(middle + Vector3(2.02, 1.0, -0.4 + i * 0.175), Vector3(0.04, 2.0, 0.06), Color("9fa28a"))
	blocks.box(middle + Vector3(2.03, 0.75, 0.3), Vector3(0.08, 1.5, 0.8), Color("7a4a3c"))
	blocks.box(middle + Vector3(2.03, 1.15, 1.7), Vector3(0.08, 0.7, 0.9), Blocks.lamp(WINDOW))
	blocks.box(middle + Vector3(-0.6, 1.15, -0.52), Vector3(0.9, 0.7, 0.08), Blocks.lamp(WINDOW))
	var pitch := Basis(Vector3.BACK, -0.16)
	for i in 14:
		blocks.box(middle + Vector3(0.35, 2.3, -0.85 + i * 0.28), Vector3(5.4, 0.07, 0.28), IRON if i % 2 == 0 else (RUST if i in [5, 11] else IRON_SHADE), pitch)
	for z in [-0.6, 2.5]:
		blocks.box(middle + Vector3(2.8, 0.95, z), Vector3(0.1, 1.9, 0.1), TIMBER)


func _guide_posts(blocks: Blocks) -> void:
	for i in 13:
		var foot := Vector3(-14.0 + i * 4.5, 0.0, GroundPainting.ROAD_TO + 0.5)
		blocks.box(foot + Vector3.UP * 0.35, Vector3(0.12, 0.7, 0.12), POST)
		blocks.box(foot + Vector3(0.0, 0.56, -0.07), Vector3(0.1, 0.12, 0.04), Blocks.lamp(Color("d94a3d")))


# Two wires, so the near side of the map has an edge you can see.
func _fence(blocks: Blocks, wires: Blocks) -> void:
	var line := PackedVector2Array([Vector2(-0.6, -0.55), Vector2(24.6, -0.55), Vector2(24.6, 12.6)])
	for side in 2:
		var from := line[side]
		var along := line[side + 1] - from
		var posts := roundi(along.length() / 2.1)
		for i in posts + 1:
			var foot := from + along * i / posts
			blocks.box(Vector3(foot.x, 0.3, foot.y), Vector3(0.12, 0.6, 0.12), TIMBER)
		var middle := from + along / 2.0
		for height in [0.28, 0.5]:
			wires.box(Vector3(middle.x, height, middle.y), Vector3(maxf(absf(along.x), 0.03), 0.03, maxf(absf(along.y), 0.03)), Color("cdb79a"))


func _add_windmill(foot: Vector3) -> void:
	var tower := Blocks.new()
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var inwards := Basis(Vector3(-corner.y, 0.0, corner.x).normalized(), 0.11)
		tower.tube(foot + Vector3(corner.x * 0.55, 0.0, corner.y * 0.55), 4.8, 0.05, 0.04, IRON_SHADE, 4, inwards)
	for i in 3:
		tower.box(foot + Vector3(0.0, 1.2 + i * 1.2, 0.0), Vector3(0.95 - i * 0.25, 0.05, 0.95 - i * 0.25), IRON_SHADE)
	tower.box(foot + Vector3(-0.75, 4.95, 0.6), Vector3(0.75, 0.5, 0.05), RUST, Basis(Vector3.UP, 0.7))
	add_child(tower.node())
	var wheel := Blocks.new()
	for i in 12:
		var turn := Basis(Vector3.BACK, i * TAU / 12.0)
		wheel.box(turn * Vector3(0.0, 0.68, 0.0), Vector3(0.24, 0.72, 0.04), IRON if i % 2 == 0 else POST, turn)
	_blades.add_child(wheel.node())
	_blades.position = foot + Vector3(0.35, 4.95, -0.35)
	_blades.rotation.y = 2.35
	add_child(_blades)
