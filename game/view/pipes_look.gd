class_name PipesLook
extends Node3D

# Water pipes, seen through the ground while Pipes is picked in build mode. The land and all that's on it go dark under a sheet, and the
# pipes are drawn over that whatever they run under: blue with water where they're joined to the tank, with dashes going the way it
# flows, and grey where they aren't. The tank, the roofs, the sprinklers and the taps stand out. While a sprinkler or a tap's being
# placed, the pipes show without the dark, so it can go by one.

const SHEET := Color(0.07, 0.08, 0.13, 0.62)
const WATER := Color("5f9fe0")
const WATER_SHADE := Color("2c4f96")
const WATER_SHINE := Color("a9d4ff")
const DRY := Color("8f8a98")
const DRY_SHADE := Color("4c4858")
const DRY_SHINE := Color("c3bfcb")
const NEEDS := Color("ffb347")
const NEW := Color("fff3c4")
const GOING := Color("ff8a75")
# How wide a pipe is, and its dark edge round it, in tiles.
const WIDE := 0.3
const EDGE := 0.09
# Everything lies flat, a hair apart so the order's plain.
const HIGH := 0.03

var _sheet := _part(20)
var _marks := _part(21)
var _pipes := _part(22)
var _dashes := _part(23)
var _new := _part(24)
# What each was drawn from.
var _drawn := []
var _new_drawn := []


func _init() -> void:
	visible = false
	var land := Rect2(Vector2.ZERO, Plot.SIZE).grow(120.0)
	var sheet := Flat.new()
	sheet.rect(land, SHEET)
	_sheet.mesh = sheet.mesh()
	var flow := ShaderMaterial.new()
	flow.shader = preload("res://view/pipe_flow.gdshader")
	flow.render_priority = 23
	flow.set_shader_parameter("tint", WATER_SHINE)
	_dashes.material_override = flow
	for part in [_sheet, _marks, _pipes, _dashes, _new]:
		add_child(part)


static func _part(order: int) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.no_depth_test = true
	paint.disable_fog = true
	paint.render_priority = order
	out.material_override = paint
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# It's never out of sight for lying flat.
	out.extra_cull_margin = 4.0
	return out


# Once a frame. is_tool is whether Pipes is picked, and is_placing whether something that takes water is about to go down.
func step(state: Dictionary, tool: PipeTool, is_tool: bool, is_placing: bool) -> void:
	visible = is_tool or is_placing
	if not visible:
		_drawn = []
		return
	_sheet.visible = is_tool
	_new.visible = is_tool
	var now := [Pipes.version, state.get("wanted", {}).size(), is_tool]
	if now != _drawn:
		_drawn = now
		_draw_pipes(state)
		_draw_marks(state)
	if is_tool:
		var coming := [tool.does, tool.shown]
		if coming != _new_drawn:
			_new_drawn = [tool.does, tool.shown.duplicate()]
			_draw_new(state, tool)


func _draw_pipes(state: Dictionary) -> void:
	var pipes: Dictionary = state.get("pipes", {})
	var joined: Dictionary = Pipes.net(state).cells
	var ends := _ends(state)
	var flat := Flat.new()
	# All the edges first, so none crosses a pipe beside it.
	for cell: Vector2i in pipes:
		_lay(flat, cell, pipes, ends, WIDE + EDGE * 2.0, WATER_SHADE if joined.has(cell) else DRY_SHADE)
	for cell: Vector2i in pipes:
		_lay(flat, cell, pipes, ends, WIDE, WATER if joined.has(cell) else DRY)
	for cell: Vector2i in pipes:
		if not joined.has(cell):
			_lay(flat, cell, pipes, ends, WIDE * 0.3, DRY_SHINE)
	_pipes.mesh = flat.mesh()
	var dashes := Flat.new()
	var runs := Pipes.runs(state)
	for run: Array in runs:
		var from := _middle(run[0])
		var to := _middle(run[0] + run[1])
		dashes.along(from if runs[run] else to, to if runs[run] else from, WIDE * 0.55)
	_dashes.mesh = dashes.mesh()


# {tile: [ways]}: where a pipe also reaches out to something beside it that has none under it.
static func _ends(state: Dictionary) -> Dictionary:
	var pipes: Dictionary = state.get("pipes", {})
	var out := {}
	var things := []
	for id: int in state.builds:
		if state.builds[id].what == Water.TANK or state.builds[id].what in Pipes.TAKERS:
			things.append(Plot.cells_of(state.builds[id]))
	for roof: Dictionary in Pipes.net(state).roofs:
		things.append(roof.cells)
	for cells: Array in things:
		if cells.any(func(cell: Vector2i) -> bool: return pipes.has(cell)):
			continue
		for cell: Vector2i in cells:
			for side: Vector2i in Plot.SIDES:
				if pipes.has(cell + side) and not cell + side in cells:
					out.get_or_add(cell + side, []).append(-side)
	return out


static func _middle(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2.ONE * 0.5


# One tile of pipe: a joint in the middle, and out to each side it meets.
static func _lay(flat: Flat, cell: Vector2i, pipes: Dictionary, ends: Dictionary, wide: float, colour: Color) -> void:
	var middle := _middle(cell)
	flat.rect(Rect2(middle - Vector2.ONE * wide / 2.0, Vector2.ONE * wide), colour)
	for side: Vector2i in Plot.SIDES:
		var reach := 0.5 if pipes.has(cell + side) else 0.8 if side in ends.get(cell, []) else 0.0
		if reach > 0.0:
			var out := Vector2(side)
			var across := Vector2(absf(out.y), absf(out.x)) * wide / 2.0
			var from := middle + out * wide / 2.0
			var to := middle + out * reach
			flat.rect(Rect2(from - across, Vector2.ZERO).expand(to + across).expand(from + across).expand(to - across), colour)


# Boxes round the tank and what takes water, and round each roof. What isn't joined is in orange.
func _draw_marks(state: Dictionary) -> void:
	var flat := Flat.new()
	var net := Pipes.net(state)
	for roof: Dictionary in net.roofs:
		_ring(flat, roof.cells, WATER if roof.is_joined else NEEDS, 0.16)
	if net.tank != 0:
		_ring(flat, Plot.cells_of(state.builds[net.tank]), WATER_SHINE, 0.15)
	for id: int in state.builds:
		if state.builds[id].what in Pipes.TAKERS:
			_ring(flat, Plot.cells_of(state.builds[id]), WATER if net.builds.has(id) else NEEDS, 0.4)
	for id: int in state.get("wanted", {}):
		if state.wanted[id].what in Pipes.TAKERS:
			_ring(flat, Plot.cells_of(state.wanted[id]), WATER if Pipes.has_water(state, state.wanted[id]) else NEEDS, 0.15)
	_marks.mesh = flat.mesh()


static func _ring(flat: Flat, cells: Array, colour: Color, fill: float) -> void:
	var is_in := {}
	for cell: Vector2i in cells:
		is_in[cell] = true
	for cell: Vector2i in cells:
		flat.rect(Rect2(cell, Vector2.ONE), Color(colour, fill))
	for cell: Vector2i in cells:
		for side: Vector2i in Plot.SIDES:
			if not is_in.has(cell + side):
				var along := Vector2(side.abs())
				flat.rect(Rect2(Vector2(cell) + along * (0.9 if side.x + side.y > 0 else 0.0), Vector2.ONE - along * 0.9), colour)


# What a drag would lay, or the pipe that'd be rubbed out.
func _draw_new(state: Dictionary, tool: PipeTool) -> void:
	var flat := Flat.new()
	if tool.does == PipeTool.RUB_OUT:
		for cell in tool.shown:
			_ring(flat, [cell], GOING, 0.35)
	else:
		var with := {}
		for cell in tool.shown:
			with[cell] = true
		with.merge(state.get("pipes", {}))
		for cell in tool.shown:
			_lay(flat, cell, with, {}, WIDE + EDGE * 2.0, Color(NEW, 0.45))
			_lay(flat, cell, with, {}, WIDE, NEW)
	_new.mesh = flat.mesh()


# Flat shapes on the ground, one over another in the order they're put.
class Flat:
	var spots := PackedVector3Array()
	var colours := PackedColorArray()
	var uvs := PackedVector2Array()

	func rect(area: Rect2, colour: Color) -> void:
		_four([area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)], colour)

	# From one middle to the next, with how far along it is in uv.x.
	func along(from: Vector2, to: Vector2, wide: float) -> void:
		var across := (to - from).normalized().orthogonal() * wide / 2.0
		_four([from - across, to - across, to + across, from + across], Color.WHITE)

	func _four(corners: Array, colour: Color) -> void:
		for i: int in [0, 1, 2, 0, 2, 3]:
			var at: Vector2 = corners[i]
			spots.append(Vector3(at.x, HIGH, at.y))
			colours.append(colour)
			uvs.append([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN][i])

	func mesh() -> ArrayMesh:
		if spots.is_empty():
			return null
		var parts := []
		parts.resize(Mesh.ARRAY_MAX)
		parts[Mesh.ARRAY_VERTEX] = spots
		parts[Mesh.ARRAY_COLOR] = colours
		parts[Mesh.ARRAY_TEX_UV] = uvs
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
		return out
