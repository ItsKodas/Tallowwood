class_name XrayLook
extends Node3D

# What's hidden in the rock round me, while the console's xray is on (see MineXray): each tile of it flat on the ground in its kind's colour, with a
# bright edge round the whole of it. It shows through all the rock and the hill, and the dark does nothing to it.

# How far off it's drawn, in tiles, and how far I walk before it's drawn round me again.
const SEES := 44
const STRAYS := 8
const FILL := 0.75
const EDGE := 0.14
# Just over the floor.
const HIGH := 0.02

var _shown := MeshInstance3D.new()
# Which hill it was drawn from, and round where.
var _drawn := []


func _init() -> void:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.no_depth_test = true
	_shown.material_override = paint
	_shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shown)


func step(me: Vector2) -> void:
	visible = MineXray.is_on
	if not visible:
		_drawn = []
		_shown.mesh = null
		return
	var now := [Mine.changes, Vector2i((me / STRAYS).floor())]
	if now != _drawn:
		_drawn = now
		_draw_round(Vector2i(me.floor()))


func _draw_round(me: Vector2i) -> void:
	var spots := PackedVector3Array()
	var colours := PackedColorArray()
	var near := Rect2i(me, Vector2i.ONE).grow(SEES)
	var found := MineXray.found()
	for kind in MineXray.KINDS:
		var edge: Color = MineXray.COLOURS[kind]
		var fill := Color(edge, FILL)
		for cell: Vector2i in found[kind]:
			if not near.has_point(cell):
				continue
			_box(spots, colours, Rect2(cell, Vector2.ONE), fill)
			for way: Vector2i in Plot.SIDES:
				if not found[kind].has(cell + way):
					var along := Vector2(way.abs())
					var side := Rect2(Vector2(cell) + along * (1.0 - EDGE if way.x + way.y > 0 else 0.0), Vector2.ONE - along * (1.0 - EDGE))
					_box(spots, colours, side, edge)
	_shown.mesh = null
	if spots.is_empty():
		return
	var parts := []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = spots
	parts[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	_shown.mesh = mesh


static func _box(spots: PackedVector3Array, colours: PackedColorArray, rect: Rect2, colour: Color) -> void:
	var a := Vector3(rect.position.x, HIGH, rect.position.y)
	var b := Vector3(rect.end.x, HIGH, rect.position.y)
	var c := Vector3(rect.end.x, HIGH, rect.end.y)
	var d := Vector3(rect.position.x, HIGH, rect.end.y)
	for spot in [a, b, c, a, c, d]:
		spots.append(spot)
		colours.append(colour)
