class_name Crosses
extends Node3D

# Take-down marks: an orange cross, sprayed on and dotted like the plans, across the top of a thing, over a floor or a plan
# for one, and standing across the face of a wall. Everyone sees them.

const ORANGE := Color(1.0, 0.36, 0.0)
# The orange as the paint takes it from each corner, which it darkens as it does a plan's own colours.
const STROKE := Color(1.0, 0.63, 0.0)
const THICK := 0.17
# Round each stroke, so it shows on dirt and timber as well as grass.
const EDGE := Color(0.16, 0.05, 0.02)
const EDGE_WIDTH := 0.08
const OVER := 0.04

# {key: where what it's on was when its cross was drawn}, and the crosses by key.
var _drawn := {}
var _nodes := {}
# Whether anything a cross could be on has changed since they were last looked at, and the land they were drawn for.
var _is_stale := true
var _land_seen: Variant = null


# When something's built, taken down, planned or marked.
func changed() -> void:
	_is_stale = true


# Once a frame. Only after a change does it look, and only the crosses whose mark is new or whose thing has moved or
# changed what it is are drawn again: a half-built thing being worked on keeps its cross.
func show_all(state: Dictionary) -> void:
	if not _is_stale and is_same(state, _land_seen):
		return
	_is_stale = false
	_land_seen = state
	var now := {}
	for key in state.get("marks", {}):
		now[key] = _where(state, key)
	for key in _drawn.keys():
		if now.get(key) != _drawn[key]:
			if _nodes.has(key):
				_nodes[key].queue_free()
				_nodes.erase(key)
			_drawn.erase(key)
	for key in now:
		if _drawn.has(key):
			continue
		_drawn[key] = now[key]
		var node := _cross_for(state, key)
		if node != null:
			add_child(node)
			_nodes[key] = node


# The marks drawn, for tests.
func shown() -> Array:
	return _drawn.keys()


static func _where(state: Dictionary, key: Variant) -> Array:
	var thing: Dictionary = _thing(state, key)
	return ["what", "cell", "turn", "at", "angle", "on", "ledge"].map(func(field): return thing.get(field))


static func paint() -> ShaderMaterial:
	return Blocks.keep("mark", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/plan.gdshader")
		out.set_shader_parameter("tint", ORANGE)
		out.set_shader_parameter("amount", 0.0)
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
				var turn := Basis(Vector3.BACK, slope * atan2(PieceLook.HIGH * 0.7, 0.9))
				blocks.box(Vector3(0.0, PieceLook.HIGH / 2.0, side * 0.09), Vector3(1.25 + EDGE_WIDTH, THICK + EDGE_WIDTH, 0.02), EDGE, turn)
				blocks.box(Vector3(0.0, PieceLook.HIGH / 2.0, side * 0.1), Vector3(1.25, THICK, 0.02), STROKE, turn)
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
		var turn := Basis(Vector3.UP, slope * atan2(size.y, size.x))
		blocks.box(Vector3(0.0, high - 0.01, 0.0), Vector3(long + EDGE_WIDTH, 0.02, THICK + EDGE_WIDTH), EDGE, turn)
		blocks.box(Vector3(0.0, high + 0.01, 0.0), Vector3(long, 0.02, THICK), STROKE, turn)
