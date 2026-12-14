class_name VehicleLook
extends Node3D

# A semi, a ute, a caravan or an ordinary car, facing along the road. The middle of it is the middle of its squares.

const TYRE := Color("2f2530")
const GLASS := Color("6a92bf")
const CHROME := Color("cbe0dc")
const HEADLIGHT := Color("fff3c4")
const CABS := [Color("c4432b"), Color("48669f"), Color("f2d0a2"), Color("b45f28"), Color("6d7c50"), Color("83929a")]
# What people call them, in the same order.
const CAB_NAMES := ["red", "blue", "cream", "orange", "green", "grey"]
const COLS_CAB := Color("2c6b4d")
const COLS_STRIPE := Color("f4c94f")
const CURTAIN := [Color("ded0bb"), Color("96bcd0"), Color("c06c43")]
const BEAM_LENGTH := 4.5

var kind: String

var _beam: MeshInstance3D
var _light := SpotLight3D.new()
var _board: MeshInstance3D
var _time := 0.0


func _init(vehicle: Dictionary) -> void:
	kind = vehicle.kind
	var length: float = vehicle.squares
	var cab: Color = COLS_CAB if vehicle.col else CABS[vehicle.id % CABS.size()]
	var blocks := Blocks.new()
	match kind:
		"semi":
			_semi(blocks, cab, CURTAIN[vehicle.id % CURTAIN.size()], vehicle.col)
		"ute":
			_ute(blocks, 0.0, cab, vehicle.id % 2 == 0)
		"caravan":
			_caravan(blocks, cab)
		"car":
			_car(blocks, cab)
	add_child(blocks.node())
	_board = _loose_board().node()
	_board.position = Vector3(-length / 2.0 + 0.35, 0.62 if kind != "semi" else 0.55, -0.5)
	add_child(_board)
	_beam = _headlight_beam()
	_beam.position.x = length / 2.0
	add_child(_beam)
	_light.position = Vector3(length / 2.0, 0.6, 0.0)
	_light.rotation = Vector3(-0.12, -PI / 2.0, 0.0)
	_light.spot_range = 7.0
	_light.spot_angle = 32.0
	_light.light_color = HEADLIGHT
	add_child(_light)


func show_loose(is_loose: bool) -> void:
	_board.visible = is_loose


# How bright the headlights are, from 0 to 1. Every beam shares a material, so any that are on are equally bright.
func shine(brightness: float) -> void:
	var is_on := brightness > 0.02
	_light.visible = is_on
	_beam.visible = is_on
	if is_on:
		_light.light_energy = brightness * 5.0
		(_beam.material_override as StandardMaterial3D).albedo_color = Color.WHITE * brightness


func _process(delta: float) -> void:
	if _board.visible:
		_time += delta
		_board.rotation.x = -0.35 + sin(_time * 3.0) * 0.12


func _semi(blocks: Blocks, cab: Color, curtain: Color, is_col: bool) -> void:
	_wheels(blocks, [-1.2, -0.85, 0.2, 1.15], 0.2)
	blocks.box(Vector3(-0.42, 0.42, 0.0), Vector3(2.12, 0.14, 0.84), TYRE.lightened(0.15))
	blocks.box(Vector3(-0.46, 1.08, 0.0), Vector3(2.0, 1.18, 0.86), curtain)
	for i in 6:
		blocks.box(Vector3(-1.3 + i * 0.335, 1.08, 0.0), Vector3(0.04, 1.14, 0.9), curtain.darkened(0.18))
	blocks.box(Vector3(-0.46, 1.69, 0.0), Vector3(2.04, 0.06, 0.9), Paint.POST)
	for i in 4:
		blocks.box(Vector3(-1.3 + i * 0.56, 0.5, -0.46), Vector3(0.1, 0.07, 0.04), Blocks.lamp(Color("f58f34")))
	blocks.box(Vector3(0.83, 0.92, 0.0), Vector3(0.52, 1.04, 0.84), cab)
	blocks.box(Vector3(1.28, 0.66, 0.0), Vector3(0.42, 0.52, 0.7), cab)
	blocks.box(Vector3(1.1, 1.16, 0.0), Vector3(0.04, 0.34, 0.7), GLASS)
	blocks.box(Vector3(0.9, 1.16, -0.43), Vector3(0.28, 0.32, 0.03), GLASS)
	blocks.box(Vector3(0.83, 1.5, 0.0), Vector3(0.46, 0.14, 0.78), cab.lightened(0.15))
	for z in [-0.38, 0.38]:
		blocks.box(Vector3(0.6, 1.3, z), Vector3(0.09, 1.1, 0.09), CHROME)
	_front(blocks, 1.5, 0.6, 0.72)
	if is_col:
		blocks.box(Vector3(0.84, 0.82, -0.43), Vector3(0.5, 0.1, 0.03), COLS_STRIPE)
		blocks.box(Vector3(1.28, 0.82, -0.36), Vector3(0.42, 0.1, 0.03), COLS_STRIPE)
		blocks.box(Vector3(0.83, 1.64, 0.0), Vector3(0.1, 0.14, 0.7), COLS_STRIPE)
		blocks.tube(Vector3(0.75, 1.5, -0.3), 1.0, 0.025, 0.02, Paint.POST, 4)


func _ute(blocks: Blocks, x: float, color: Color, has_swag: bool) -> void:
	_wheels(blocks, [x - 0.3, x + 0.3], 0.17)
	blocks.box(Vector3(x, 0.36, 0.0), Vector3(0.96, 0.24, 0.78), color)
	blocks.box(Vector3(x + 0.1, 0.63, 0.0), Vector3(0.36, 0.34, 0.7), color.lightened(0.12))
	blocks.box(Vector3(x + 0.12, 0.64, 0.0), Vector3(0.4, 0.22, 0.6), GLASS)
	blocks.box(Vector3(x + 0.11, 0.64, 0.0), Vector3(0.24, 0.22, 0.73), GLASS)
	for z in [-0.37, 0.37]:
		blocks.box(Vector3(x - 0.3, 0.55, z), Vector3(0.38, 0.16, 0.05), CHROME)
	blocks.box(Vector3(x - 0.47, 0.55, 0.0), Vector3(0.05, 0.16, 0.74), CHROME)
	if has_swag:
		blocks.tube(Vector3(x - 0.28, 0.58, -0.28), 0.56, 0.12, 0.12, Color("6d7c50"), 7, Basis(Vector3.RIGHT, PI / 2.0))
	_front(blocks, x + 0.48, 0.38, 0.6)


# A station wagon with roof racks. Only ever passes by, on the title screen.
func _car(blocks: Blocks, color: Color) -> void:
	_wheels(blocks, [-0.32, 0.32], 0.16)
	blocks.box(Vector3(0.0, 0.34, 0.0), Vector3(1.06, 0.24, 0.76), color)
	blocks.box(Vector3(-0.12, 0.57, 0.0), Vector3(0.66, 0.24, 0.66), GLASS)
	for x in [-0.44, -0.12, 0.2]:
		blocks.box(Vector3(x, 0.57, 0.0), Vector3(0.05, 0.25, 0.69), color)
	blocks.box(Vector3(-0.12, 0.71, 0.0), Vector3(0.7, 0.06, 0.69), color.lightened(0.15))
	for x in [-0.32, 0.06]:
		blocks.box(Vector3(x, 0.77, 0.0), Vector3(0.04, 0.05, 0.72), CHROME)
	blocks.box(Vector3(-0.53, 0.42, 0.0), Vector3(0.04, 0.08, 0.7), Blocks.lamp(Color("d94a3d")))
	_front(blocks, 0.52, 0.36, 0.6)


func _caravan(blocks: Blocks, color: Color) -> void:
	_ute(blocks, 0.52, color, false)
	_wheels(blocks, [-0.45], 0.17)
	blocks.box(Vector3(-0.03, 0.26, 0.0), Vector3(0.2, 0.06, 0.08), TYRE)
	blocks.box(Vector3(-0.52, 0.76, 0.0), Vector3(0.92, 0.94, 0.84), Paint.POST)
	blocks.box(Vector3(-0.52, 1.26, 0.0), Vector3(0.78, 0.1, 0.76), Paint.POST.darkened(0.08))
	blocks.box(Vector3(-0.52, 0.52, 0.0), Vector3(0.94, 0.16, 0.86), color)
	blocks.box(Vector3(-0.7, 0.92, -0.43), Vector3(0.34, 0.28, 0.03), Blocks.lamp(Color("ffd98a")))
	blocks.box(Vector3(-0.25, 0.72, -0.43), Vector3(0.22, 0.68, 0.03), Color("86705f"))
	blocks.box(Vector3(-0.05, 0.95, 0.0), Vector3(0.03, 0.26, 0.5), GLASS)


func _wheels(blocks: Blocks, along: Array, radius: float) -> void:
	for x in along:
		for z in [-0.43, 0.29]:
			blocks.tube(Vector3(x, radius, z), 0.14, radius, radius, TYRE, 8, Basis(Vector3.RIGHT, PI / 2.0))
		blocks.tube(Vector3(x, radius, -0.44), 0.02, radius * 0.5, radius * 0.5, CHROME, 6, Basis(Vector3.RIGHT, PI / 2.0))


# Grille, bull bar and headlights.
func _front(blocks: Blocks, x: float, height: float, width: float) -> void:
	blocks.box(Vector3(x - 0.01, height, 0.0), Vector3(0.04, 0.24, width * 0.5), TYRE)
	blocks.box(Vector3(x + 0.02, height - 0.18, 0.0), Vector3(0.06, 0.08, width + 0.08), CHROME)
	for z in [-0.5, 0.5]:
		blocks.box(Vector3(x, height + 0.02, z * width * 0.8), Vector3(0.05, 0.14, 0.15), Blocks.lamp(HEADLIGHT))


# A plank hanging off the tray on the kitchen side.
func _loose_board() -> Blocks:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, -0.18, -0.06), Vector3(0.62, 0.46, 0.06), Color("e5ae7c"))
	blocks.box(Vector3(0.0, -0.18, -0.1), Vector3(0.5, 0.06, 0.03), Color("c4432b"), Basis(Vector3.BACK, 0.6))
	blocks.box(Vector3(0.0, -0.18, -0.1), Vector3(0.5, 0.06, 0.03), Color("c4432b"), Basis(Vector3.BACK, -0.6))
	return blocks


# A fan of light on the road, fading out.
func _headlight_beam() -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-0.28, 0.28]:
		var corners := [Vector3(0.0, 0.08, z - 0.08), Vector3(BEAM_LENGTH, 0.08, z * 2.2 - 0.8), Vector3(BEAM_LENGTH, 0.08, z * 2.2 + 0.8), Vector3(0.0, 0.08, z + 0.08)]
		for i in [0, 1, 2, 0, 2, 3]:
			mesh.surface_set_color(HEADLIGHT * 0.5 if i in [0, 3] else Color.BLACK)
			mesh.surface_add_vertex(corners[i])
	mesh.surface_end()
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.material_override = Blocks.keep("beam", _beam_material)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


static func _beam_material() -> StandardMaterial3D:
	var out := StandardMaterial3D.new()
	out.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	out.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.vertex_color_use_as_albedo = true
	out.vertex_color_is_srgb = true
	return out
