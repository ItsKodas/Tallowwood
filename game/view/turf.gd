class_name Turf
extends Node3D

# Short grass on open ground at the stop and in the bush around it, thicker in some places than others. It's only to look at: it isn't on
# the tile, it isn't in the save, and nobody has to cut it. It's drawn in pieces, and the ones something's changed on are looked over one a
# frame, so laying a floor never stops the game.

const PIECE := WildLand.PIECE
const VARIANTS := 4
# None where it'd be thinner than this, and how tall it is from there to the thickest.
const THINNEST := 0.42
const TALL := Vector2(0.55, 1.2)

# Whether there's nothing on a cell of my land, and whether anything can grow on one around it. Main sets both.
var is_clear := func(_cell: Vector2i) -> bool: return true
var is_clear_around := func(_cell: Vector2i) -> bool: return true

# {piece: [its node, the cells it's on]}
var _pieces := {}
# Pieces still to look over, the next one last.
var _to_check: Array[Vector2i] = []


func clear() -> void:
	for piece: Array in _pieces.values():
		piece[0].queue_free()
	_pieces.clear()
	_to_check.clear()


# All of it, behind the loading screen, or only what's changed if it's there already.
func show_all() -> void:
	if not _pieces.is_empty():
		changed(Plot.cells(Rect2i(Vector2i.ZERO, Plot.SIZE)))
		return
	var from := _piece_of(-Vector2i.ONE * WildLand.AROUND)
	for piece in Plot.cells(Rect2i(from, _piece_of(Plot.SIZE + Vector2i.ONE * (WildLand.AROUND - 1)) + Vector2i.ONE - from)):
		_check(piece)


# A piece of it round here, to get it ready behind the loading screen. See FirstLook.
func show_paint(at: Vector2i) -> void:
	visible = true
	_lay(_piece_of(at), [at])


# Something's been cut, built, dug or taken away on these cells.
func changed(cells: Array) -> void:
	for cell: Vector2i in cells:
		var piece := _piece_of(cell)
		if not piece in _to_check:
			_to_check.append(piece)


func step() -> void:
	visible = Breeze.choice == Breeze.FULL
	if visible and not _to_check.is_empty():
		_check(_to_check.pop_back())


static func _piece_of(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / PIECE).floor())


static func _thick_at(cell: Vector2i) -> float:
	return 0.62 + 0.5 * sin(cell.x * 0.41 + cell.y * 0.17) * sin(cell.y * 0.37 - 0.8) + 0.25 * sin(cell.x * 1.3 + cell.y * 2.1)


func _check(piece: Vector2i) -> void:
	var mine := Rect2i(Vector2i.ZERO, Plot.SIZE)
	var cells: Array[Vector2i] = []
	for cell in Plot.cells(Rect2i(piece * PIECE, Vector2i.ONE * PIECE)):
		if _thick_at(cell) >= THINNEST and (is_clear if mine.has_point(cell) else is_clear_around).call(cell):
			cells.append(cell)
	if not _pieces.has(piece) or _pieces[piece][1] != cells:
		_lay(piece, cells)


func _lay(piece: Vector2i, cells: Array[Vector2i]) -> void:
	if _pieces.has(piece):
		_pieces[piece][0].queue_free()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _mesh(absi(hash(piece)) % VARIANTS)
	many.instance_count = cells.size()
	for i in cells.size():
		var thick := clampf(_thick_at(cells[i]), TALL.x, TALL.y)
		var basis := Basis(Vector3.UP, absi(hash(cells[i])) % 628 / 100.0).scaled(Vector3(1.0, thick, 1.0))
		many.set_instance_transform(i, Transform3D(basis, Vector3(cells[i].x + 0.5, 0.0, cells[i].y + 0.5)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_pieces[piece] = [node, cells]


static func _mesh(variant: int) -> Mesh:
	return Blocks.keep("turf %d" % variant, func() -> Mesh:
		var luck := RandomNumberGenerator.new()
		luck.seed = 311 + variant * 7919
		var blades := Blades.new()
		for i in 11:
			blades.blade(WildLook._foot(luck, 0.47), luck.randf_range(0.12, 0.32), WildLook._lean(luck, 0.12), luck.randf_range(0.045, 0.07), Color.WHITE, Color.WHITE, 1)
		return blades.mesh(paint()))


static func paint() -> ShaderMaterial:
	return Blocks.keep("turf", func() -> ShaderMaterial:
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/turf.gdshader")
		out.set_shader_parameter("grain", Land._noise(Land.GRAIN_DOTS, 0.35))
		out.set_shader_parameter("patches", Land._noise(Land.GRAIN_DOTS, 0.02))
		return out)
