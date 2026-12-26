class_name Blades
extends RefCounted

# Makes one mesh out of blades of grass, which blades.gdshader turns to the camera and bends in the wind. Each corner knows where its
# blade's foot is (UV), and how far up the blade it is and how far out to the side (UV2). Its colour's alpha is 1 for every second blade,
# which are the ones left out on Less.

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _feet := PackedVector2Array()
var _ups := PackedVector2Array()
var _order := PackedInt32Array()
var _is_spare := true


# lean is how far the tip is from over the foot, root and tip its colours, and steps how many times it can bend on the way up.
func blade(foot: Vector2, high: float, lean: Vector2, wide: float, root: Color, tip: Color, steps := 3) -> Blades:
	_is_spare = not _is_spare
	var first := _points.size()
	for i in steps + 1:
		var up := float(i) / steps
		_put(foot, high, lean, up, wide * (1.0 - up * up * 0.75), root.lerp(tip, up))
	_join(first, steps)
	return self


# A flower or a seed head on the last blade: a flat patch from this far up it to that far, and this wide at its widest.
func head(foot: Vector2, from: float, to: float, high: float, lean: Vector2, wide: float, color: Color) -> Blades:
	var first := _points.size()
	for one: Array in [[from, 0.5], [lerpf(from, to, 0.5), 1.0], [to, 0.45]]:
		_put(foot, high, lean, one[0], wide * one[1], color)
	_join(first, 2)
	return self


# Both sides of a blade at one height.
func _put(foot: Vector2, high: float, lean: Vector2, up: float, wide: float, color: Color) -> void:
	for side: float in [-0.5, 0.5]:
		_points.append(Vector3(foot.x + lean.x * up * up, high * up, foot.y + lean.y * up * up))
		_normals.append(Vector3.UP)
		_colors.append(Color(color, 1.0 if _is_spare else 0.0))
		_feet.append(foot)
		_ups.append(Vector2(up, wide * side))


func _join(first: int, steps: int) -> void:
	for i in steps:
		var at := first + i * 2
		_order.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])


func mesh() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _feet
	arrays[Mesh.ARRAY_TEX_UV2] = _ups
	arrays[Mesh.ARRAY_INDEX] = _order
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	out.surface_set_material(0, Blocks.blades())
	return out
