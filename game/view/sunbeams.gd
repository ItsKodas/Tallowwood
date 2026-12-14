class_name Sunbeams
extends MeshInstance3D

# The sun coming in through the windows of the room I'm in. See sunbeams.gdshader.

const LOWEST := 0.1
const APART := 0.045
# All of the sheets together, seen from above, at its thickest, and how much of that moonlight gets.
const THICKNESS := 0.34
const BY_MOON := 0.3

var _paint := ShaderMaterial.new()
var _cells := {}


func _init() -> void:
	_paint.shader = preload("res://view/sunbeams.gdshader")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


func fill(cells: Dictionary) -> void:
	if _cells == cells:
		return
	_cells = cells
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var y := LOWEST
	while y < PieceLook.HIGH:
		for cell in cells:
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				spots.append(Vector3(cell.x + corner.x, y, cell.y + corner.y))
				normals.append(Vector3.UP)
		y += APART
	var out := ArrayMesh.new()
	if not spots.is_empty():
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = spots
		arrays[Mesh.ARRAY_NORMAL] = normals
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(0, _paint)
	mesh = out


# How far indoors I am, from 0 to 1, and which way the sun is.
func show_sun(shut: float, towards: Vector3, is_moon: bool) -> void:
	visible = shut > 0.0 and not _cells.is_empty()
	_paint.set_shader_parameter("dust", shut * THICKNESS * APART * (BY_MOON if is_moon else 1.0))
	_paint.set_shader_parameter("towards_sun", towards)
