class_name Wishes
extends Node3D

# Draws what's planned from the build menu, the same pale way as the plans for buildings.

var _wanted := {}
# {id: node}
var _drawn := {}


func show_all(wanted: Dictionary) -> void:
	for node in _drawn.values():
		node.queue_free()
	_drawn.clear()
	_wanted = wanted
	for id in wanted:
		change(id)


func change(id: int) -> void:
	if _drawn.has(id):
		_drawn[id].queue_free()
		_drawn.erase(id)
	if not _wanted.has(id):
		return
	var want: Dictionary = _wanted[id]
	var node := MeshInstance3D.new()
	node.mesh = BuildLook.mesh(want.what)
	node.material_override = Houses.plan_paint()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = BuildLook.standing(want.what, want.cell, want.turn).translated(Vector3.UP * 0.03)
	add_child(node)
	_drawn[id] = node
