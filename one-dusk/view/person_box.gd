class_name PersonBox
extends Node3D

# Someone as a colored box with eyes, so you can see which way they face, and their name above.

const SIZE := Vector3(0.95, 1.15, 0.95)
const EYE := Vector3(0.14, 0.24, 0.06)

var _body := Node3D.new()
var _skin := StandardMaterial3D.new()


func _init(player: String) -> void:
	# Hidden until we know where they are.
	visible = false
	add_child(_body)
	_add_block(SIZE, Vector3(0.0, SIZE.y / 2.0, 0.0), _skin)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = PlainLook.FIELD
	for side in [-0.2, 0.2]:
		_add_block(EYE, Vector3(side, SIZE.y * 0.68, SIZE.z / 2.0), dark)
	add_child(_name_above(player))


func wear(color: String) -> void:
	_skin.albedo_color = PlainLook.PEOPLE[color]


# The map's y runs down the screen, which is z here.
func stand_at(spot: Vector2, facing: float) -> void:
	visible = true
	position = Vector3(spot.x, 0.0, spot.y)
	_body.rotation.y = PI / 2.0 - facing


func _add_block(size: Vector3, middle: Vector3, material: StandardMaterial3D) -> void:
	var block := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = material
	block.mesh = mesh
	block.position = middle
	_body.add_child(block)


func _name_above(player: String) -> Label3D:
	var out := Label3D.new()
	out.text = player
	out.font_size = 64
	out.pixel_size = 0.008
	out.outline_size = 18
	out.modulate = PlainLook.CREAM
	out.outline_modulate = PlainLook.FIELD
	out.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	out.no_depth_test = true
	out.position.y = SIZE.y + 0.7
	return out
