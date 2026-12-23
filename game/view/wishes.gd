class_name Wishes
extends Node3D

# Draws what's planned from the build menu, the same pale way as the plans for buildings.

var _wanted := {}
# {id: node}
var _drawn := {}
# A small mark in my colour on each plan that's on my jobs: {where on the ground: node}.
var _job_marks := {}
var _job_paint := StandardMaterial3D.new()
var _job_mesh: Mesh
# {id: true} for the plans on my jobs, drawn in the deeper blue.
var _on_jobs := {}


func _init() -> void:
	_job_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_job_paint.no_depth_test = true
	_job_paint.render_priority = 9
	var diamond := Blocks.new()
	diamond.box(Vector3(0.0, 0.0, 0.0), Vector3(0.2, 0.03, 0.2), Color.WHITE, Basis(Vector3.UP, PI / 4.0))
	_job_mesh = diamond.mesh()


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
	node.material_override = Houses.plan_paint(_on_jobs.has(id))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = BuildLook.standing_at(want).translated(Vector3.UP * 0.03)
	# What a stockpile's to be for, lying in it.
	if Things.is_stockpile(want.what) and Things.piled_in(want.what) != "":
		var inside := MeshInstance3D.new()
		inside.mesh = BuildLook.heap(Things.piled_in(want.what), 0)
		inside.material_override = node.material_override
		inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(inside)
	add_child(node)
	_drawn[id] = node


func paint_of(id: int) -> Material:
	return _drawn[id].material_override


# Marks the plans on my jobs, by where they are on the ground, in my colour.
func mark_jobs(places: Array, colour: Color) -> void:
	_job_paint.albedo_color = colour
	# Looked up by spot, as a big layout has thousands of both.
	var is_spot := {}
	for spot in places:
		is_spot[spot] = true
	var mine := {}
	for id in _wanted:
		if is_spot.has(Plot.middle_of(_wanted[id])):
			mine[id] = true
	if mine != _on_jobs:
		_on_jobs = mine
		for id in _drawn:
			_drawn[id].material_override = Houses.plan_paint(_on_jobs.has(id))
			for inside in _drawn[id].get_children():
				inside.material_override = _drawn[id].material_override
	for at in _job_marks.keys():
		if not is_spot.has(at):
			_job_marks[at].queue_free()
			_job_marks.erase(at)
	for at in places:
		if not _job_marks.has(at):
			var mark := MeshInstance3D.new()
			mark.mesh = _job_mesh
			mark.material_override = _job_paint
			mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mark.position = Vector3(at.x, 0.12, at.y)
			add_child(mark)
			_job_marks[at] = mark


func job_marks() -> Array:
	return _job_marks.keys()
