class_name Sunbeams
extends MultiMeshInstance3D

# The sun coming in through the windows of the room I'm in. See sunbeams.gdshader.

const LOWEST := 0.1
const APART := 0.045
# All of the sheets together, seen from above, at its thickest, and how much of that moonlight gets.
const THICKNESS := 0.17
const BY_MOON := 0.3

# Round each beam is a halo, out of more sheets that are lit as if they were a little to one side. This is how many go with each of the
# others, how far aside they go, and how bright they are beside them.
const HALOS := 2
const HALO := 0.62
const HALO_SHARE := 0.45

var _paint := ShaderMaterial.new()
var _cells := {}


func _init() -> void:
	_paint.shader = preload("res://view/sunbeams.gdshader")
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _tile()


func fill(cells: Dictionary, room: Texture2D) -> void:
	_paint.set_shader_parameter("room", room)
	if _cells == cells:
		return
	_cells = cells
	multimesh.instance_count = cells.size()
	var i := 0
	for cell: Vector2i in cells:
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cell.x, 0.0, cell.y)))
		i += 1


# The sheets over one tile.
func _tile() -> ArrayMesh:
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var shares := PackedVector2Array()
	var asides := PackedVector2Array()
	var y := LOWEST
	var count := 0
	while y < PieceLook.HIGH:
		for i in HALOS + 1:
			# Spread evenly round it, and closer together near the middle.
			var aside := Vector2.ZERO if i == 0 else Vector2.from_angle(count * 2.39996) * HALO * fposmod(count * 0.618034, 1.0)
			count += int(i > 0)
			for corner in [Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.ZERO, Vector2.ONE, Vector2.DOWN]:
				spots.append(Vector3(corner.x, y, corner.y))
				normals.append(Vector3.UP)
				shares.append(Vector2(1.0 if i == 0 else HALO_SHARE, float(i > 0)))
				asides.append(aside)
		y += APART
	var out := ArrayMesh.new()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = shares
	arrays[Mesh.ARRAY_TEX_UV2] = asides
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, _paint)
	return out


# How far indoors I am, from 0 to 1, and which way the sun is.
func show_sun(shut: float, towards: Vector3, is_moon: bool) -> void:
	visible = shut > 0.0 and not _cells.is_empty()
	_paint.set_shader_parameter("dust", shut * THICKNESS * APART * (BY_MOON if is_moon else 1.0))
	_paint.set_shader_parameter("towards_sun", towards)
