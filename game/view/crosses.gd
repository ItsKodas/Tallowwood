class_name Crosses
extends Node3D

# Take-down marks: an orange cross, sprayed on and dotted like the plans, across the top of a thing, over a floor or a plan
# for one, and standing across the face of a wall. Everyone sees them.

const ORANGE := Color(1.0, 0.36, 0.0)
const THICK := 0.17
const OVER := 0.04

# {key: what it was drawn on, as var_to_str}, to tell when to draw them again.
var _drawn := {}
var _nodes: Array[MeshInstance3D] = []


# Once a frame: only draws again when a mark, or what it's on, has changed.
func show_all(state: Dictionary) -> void:
	var now := {}
	for key in state.get("marks", {}):
		now[key] = var_to_str(_thing(state, key))
	if now == _drawn:
		return
	_drawn = now
	for node in _nodes:
		node.queue_free()
	_nodes.clear()
	for key in now:
		var node := _cross_for(state, key)
		if node != null:
			add_child(node)
			_nodes.append(node)


# The marks drawn, for tests.
func shown() -> Array:
	return _drawn.keys()


static func paint() -> ShaderMaterial:
	return Blocks.keep("mark", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/plan.gdshader")
		out.set_shader_parameter("tint", ORANGE)
		out.set_shader_parameter("amount", 1.0)
		return out)


static func _thing(state: Dictionary, key: Variant) -> Variant:
	if key is int:
		return state.builds.get(key, state.wanted.get(key, {}))
	return Carpentry.piece_at(state, key).merged(state.plans.get(key, {}))


static func _cross_for(state: Dictionary, key: Variant) -> MeshInstance3D:
	var blocks := Blocks.new()
	var where := Transform3D.IDENTITY
	if key is int:
		var build: Dictionary = _thing(state, key)
		if build.is_empty():
			return null
		var area := Plot.area(build)
		var top := BuildLook.mesh(build.what).get_aabb().end.y if not build.has("at") else 0.6
		_lying(blocks, Vector2(area.size), top + OVER)
		var middle := Vector2(area.position) + Vector2(area.size) / 2.0
		where = Transform3D(Basis.IDENTITY, Vector3(middle.x, 0.0, middle.y))
	elif Edges.is_cell(key):
		_lying(blocks, Vector2.ONE * 0.9, 0.1 + OVER)
		var middle := Edges.middle(key)
		where = Transform3D(Basis.IDENTITY, Vector3(middle.x, 0.0, middle.y))
	else:
		# Across a wall's face, both sides, as it stands along x before it's turned.
		for side in [-1.0, 1.0]:
			for slope in [-1.0, 1.0]:
				blocks.box(Vector3(0.0, PieceLook.HIGH / 2.0, side * 0.09), Vector3(1.25, THICK, 0.03), ORANGE, Basis(Vector3.BACK, slope * atan2(PieceLook.HIGH * 0.7, 0.9)))
		where = PieceLook.standing(key)
	var node := MeshInstance3D.new()
	node.mesh = blocks.mesh()
	node.material_override = paint()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = where
	return node


# Two strokes, corner to corner, lying flat at this height over a rectangle this size about its middle.
static func _lying(blocks: Blocks, size: Vector2, high: float) -> void:
	var long := size.length() * 0.9
	for slope in [-1.0, 1.0]:
		blocks.box(Vector3(0.0, high, 0.0), Vector3(long, 0.02, THICK), ORANGE, Basis(Vector3.UP, slope * atan2(size.y, size.x)))
