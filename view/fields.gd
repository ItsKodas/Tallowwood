class_name Fields
extends Node3D

# The soil that's been dug, and what's growing in it. In square pieces, so planting one tile only remakes the piece it's in.
# The ground paints the dug earth itself, between the rows and in a ragged rim around them. See ground.gdshader.

# All the soil, whenever any of it changes, for the ground to paint.
signal dug(soil: Dictionary)

const PIECE := 10
# A few ways each tile can be dug, so a big bed isn't the same tile over and over.
const LOOKS := 4
# Which bit of a tile's look says there's more soil on each side.
const SIDES := {Vector2i.LEFT: 1, Vector2i.RIGHT: 2, Vector2i.UP: 4, Vector2i.DOWN: 8}
# The rows, and how wide and high each is: half as wide at the bottom and at the top.
const ROWS := [-0.25, 0.25]
const ROW_FOOT := 0.17
const ROW_TOP := 0.06
const ROW_HIGH := 0.075
const SOIL := GoodsLook.SOIL
const LEAF := Color("5f9a45")
const PALE := Color("8fbf5a")
# Where each plant stands in its tile.
const PLACES := {
	"radishes": [Vector2(-0.27, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.27, 0.25)],
	"lettuces": [Vector2(-0.24, -0.25), Vector2(0.24, -0.25), Vector2(-0.24, 0.25), Vector2(0.24, 0.25)],
	"tomatoes": [Vector2(-0.25, 0.0), Vector2(0.25, 0.0)],
	"strawberries": [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)],
	"pumpkins": [Vector2.ZERO],
	"pineapples": [Vector2(-0.24, 0.0), Vector2(0.24, 0.0)],
}

var _soil := {}
var _day := 0
var _pieces := {}
var _changed := {}


func show_all(soil: Dictionary, day: int) -> void:
	for piece in _pieces.values():
		piece.queue_free()
	_pieces.clear()
	_changed.clear()
	_soil = soil
	_day = day
	for cell in soil:
		_changed[_piece_of(cell)] = true
	dug.emit(soil)


# Its neighbours too, as their rows run into it or stop short of it.
func change(cell: Vector2i) -> void:
	_changed[_piece_of(cell)] = true
	for side in SIDES:
		_changed[_piece_of(cell + side)] = true


# Everything grows overnight.
func step(day: int) -> void:
	if day != _day:
		_day = day
		for cell in _soil:
			_changed[_piece_of(cell)] = true
	if not _changed.is_empty():
		dug.emit(_soil)
	for piece in _changed:
		if _pieces.has(piece):
			_pieces[piece].queue_free()
			_pieces.erase(piece)
		var alike := {}
		for cell in Plot.cells(Rect2i(piece * PIECE, Vector2i.ONE * PIECE)):
			if _soil.has(cell):
				var one: Dictionary = _soil[cell]
				alike.get_or_add([one.what, Garden.stage(one, day) if Garden.is_planted(one) else 0], []).append(cell)
		if not alike.is_empty():
			_pieces[piece] = _make(alike, Plot.cells(Rect2i(piece * PIECE, Vector2i.ONE * PIECE)).filter(func(cell): return _soil.has(cell)), _soil)
			add_child(_pieces[piece])
	_changed.clear()


static func _piece_of(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / PIECE).floor())


# The soil, with the plants on top.
static func _make(alike: Dictionary, all: Array, soil: Dictionary) -> Node3D:
	var out := Node3D.new()
	var looks := {}
	for cell in all:
		looks.get_or_add(look_of(cell, soil), []).append(cell)
	out.add_child(_baked(looks))
	for key in alike:
		if key[0] != "":
			out.add_child(_many(mesh(key[0], key[1]), alike[key]))
	return out


# All the soil in a piece as one mesh, so it's one thing to draw however many ways it's dug. looks is {look: cells}.
static func _baked(looks: Dictionary) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array()
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array()
	arrays[Mesh.ARRAY_COLOR] = PackedColorArray()
	for look in looks:
		var one := (ground(look) as ArrayMesh).surface_get_arrays(0)
		for cell in looks[look]:
			arrays[Mesh.ARRAY_VERTEX].append_array(Transform3D(Basis.IDENTITY, Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)) * one[Mesh.ARRAY_VERTEX])
			arrays[Mesh.ARRAY_NORMAL].append_array(one[Mesh.ARRAY_NORMAL])
			arrays[Mesh.ARRAY_COLOR].append_array(one[Mesh.ARRAY_COLOR])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, Blocks.matte())
	var out := MeshInstance3D.new()
	out.mesh = mesh
	return out


static func _many(one: Mesh, cells: Array) -> MultiMeshInstance3D:
	var out := MultiMeshInstance3D.new()
	out.multimesh = MultiMesh.new()
	out.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	out.multimesh.mesh = one
	out.multimesh.instance_count = cells.size()
	for i in cells.size():
		out.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cells[i].x + 0.5, 0.0, cells[i].y + 0.5)))
	return out


# Which sides of this tile have more soil, from SIDES, plus 16 times which of the LOOKS it has.
static func look_of(cell: Vector2i, soil: Dictionary) -> int:
	var out := posmod(cell.x * 3 + cell.y * 7 + (cell.x * cell.y) % 3, LOOKS) * 16
	for side in SIDES:
		if soil.has(cell + side):
			out += SIDES[side]
	return out


# The rows on a tile of soil. They run along the road, so tiles side by side make one long one. Where the soil stops, the
# rows stop short, raggedly, with clods pushed out past them.
static func ground(look := 0) -> Mesh:
	return Blocks.keep("soil %d" % look, _dig.bind(look))


static func _dig(look: int) -> Mesh:
	var joins := look % 16
	var dice := RandomNumberGenerator.new()
	dice.seed = look * 7919 + 101
	var blocks := Blocks.new()
	# Each length of row: [from, to, middle, high].
	var lengths := []
	for z in ROWS:
		var from: float = -0.5 if joins & 1 else -0.5 + dice.randf_range(0.04, 0.16)
		var to: float = 0.5 if joins & 2 else 0.5 - dice.randf_range(0.04, 0.16)
		var cuts := [from, lerpf(from, to, dice.randf_range(0.28, 0.4)), lerpf(from, to, dice.randf_range(0.6, 0.72)), to]
		var middle: float = z + dice.randf_range(-0.02, 0.02)
		for i in 3:
			var high := ROW_HIGH * dice.randf_range(0.8, 1.15)
			# Lower where it runs out.
			if i == 0 and not joins & 1 or i == 2 and not joins & 2:
				high *= 0.7
			var shade := dice.randf_range(-0.07, 0.07)
			lengths.append([cuts[i], cuts[i + 1], middle, high])
			_row(blocks, cuts[i], cuts[i + 1], middle, high, SOIL.lightened(shade) if shade > 0.0 else SOIL.darkened(-shade))
		for end in [[1, from, -1.0], [2, to, 1.0]]:
			if not joins & end[0]:
				var size := Vector3(dice.randf_range(0.12, 0.18), 0.06, dice.randf_range(0.18, 0.26))
				# Inside the tile, where there might be a path or a floor next door.
				var x := clampf(end[1] + end[2] * 0.03, -0.5 + size.x * 0.5, 0.5 - size.x * 0.5)
				blocks.lump(Vector3(x, 0.025, middle + dice.randf_range(-0.03, 0.03)), size, SOIL.darkened(0.08), 5)
	# Clods, some dry and catching the light, some still damp.
	for i in dice.randi_range(4, 6):
		var at := Vector2(dice.randf_range(-0.44, 0.44), dice.randf_range(-0.44, 0.44))
		var size := dice.randf_range(0.05, 0.09)
		var color := SOIL.lightened(dice.randf_range(0.12, 0.26)) if dice.randf() < 0.6 else SOIL.darkened(0.14)
		# On top of the row it's on, if any. Not on the slopes, or it would hang over them.
		var under := 0.0
		for one in lengths:
			if at.x >= one[0] + size * 0.5 and at.x <= one[1] - size * 0.5 and absf(at.y - one[2]) < ROW_TOP:
				under = one[3]
		blocks.lump(Vector3(at.x, under + size * 0.25, at.y), Vector3(size, size * 0.7, size), color, 5)
	# Crumbs at the edge where the soil stops, but not past it, where there might be a path or a floor.
	for side in SIDES:
		if joins & SIDES[side]:
			continue
		for i in dice.randi_range(2, 3):
			var along := dice.randf_range(-0.42, 0.42)
			var out := dice.randf_range(0.4, 0.47)
			var at := Vector2(side) * out + Vector2(side.y, side.x) * along
			var size := dice.randf_range(0.04, 0.065)
			blocks.lump(Vector3(at.x, size * 0.25, at.y), Vector3(size, size * 0.7, size), SOIL.darkened(dice.randf_range(0.0, 0.16)), 5)
	return blocks.mesh()


# One length of row from from to to along x, sloping up from the furrows on each side to a flat top that catches the light.
static func _row(blocks: Blocks, from: float, to: float, z: float, high: float, color: Color) -> void:
	var foot := [z - ROW_FOOT, z + ROW_FOOT]
	var top := [z - ROW_TOP, z + ROW_TOP]
	blocks.face([Vector3(from, high, top[0]), Vector3(to, high, top[0]), Vector3(to, high, top[1]), Vector3(from, high, top[1])], Vector3.UP, color.lightened(0.04))
	for side in 2:
		var out := -1.0 if side == 0 else 1.0
		var normal := Vector3(0.0, ROW_FOOT - ROW_TOP, out * high).normalized()
		blocks.face([Vector3(from, 0.0, foot[side]), Vector3(to, 0.0, foot[side]), Vector3(to, high, top[side]), Vector3(from, high, top[side])], normal, color)
	for end in [[from, Vector3.LEFT], [to, Vector3.RIGHT]]:
		blocks.face([Vector3(end[0], 0.0, foot[0]), Vector3(end[0], 0.0, foot[1]), Vector3(end[0], high, top[1]), Vector3(end[0], high, top[0])], end[1], color)


# What's growing in one tile.
static func mesh(what: String, stage: int) -> Mesh:
	return Blocks.keep("field %s %d" % [what, stage], _grow.bind(what, stage))


static func _grow(what: String, stage: int) -> Mesh:
	var blocks := Blocks.new()
	for i in PLACES[what].size():
		var at: Vector2 = PLACES[what][i]
		_plant(blocks, what, stage, Vector3(at.x, 0.07, at.y), i)
	return blocks.mesh(Blocks.vivid())


static func _plant(blocks: Blocks, what: String, stage: int, foot: Vector3, number: int) -> void:
	if stage == 0:
		blocks.lump(foot + Vector3.UP * 0.03, Vector3(0.18, 0.08, 0.16), SOIL.lightened(0.28), 5)
		blocks.box(foot + Vector3.UP * 0.09, Vector3(0.05, 0.08, 0.05), PALE)
		return
	if stage == 1:
		for side in [-1.0, 1.0]:
			blocks.box(foot + Vector3(side * 0.06, 0.1, 0.0), Vector3(0.13, 0.04, 0.09), PALE, Basis(Vector3.BACK, side * 0.6))
		blocks.box(foot + Vector3.UP * 0.05, Vector3(0.04, 0.1, 0.04), LEAF)
		return
	var is_ripe := stage == Garden.STAGES - 1
	var color: Color = GoodsLook.COLORS[what]
	match what:
		"radishes":
			for i in 3:
				var turn := Basis(Vector3.UP, i * TAU / 3.0 + number) * Basis(Vector3.RIGHT, 0.45)
				blocks.box(foot + turn * Vector3(0.0, 0.17, 0.0), Vector3(0.1, 0.24, 0.04), LEAF if i > 0 else PALE, turn)
			if is_ripe:
				blocks.lump(foot + Vector3.UP * 0.05, Vector3(0.24, 0.18, 0.24), color, 6)
		"lettuces":
			var wide := 0.42 if is_ripe else 0.28
			blocks.lump(foot + Vector3.UP * wide * 0.3, Vector3(wide, wide * 0.7, wide), color.darkened(0.12), 7)
			blocks.lump(foot + Vector3.UP * wide * 0.5, Vector3(wide, wide, wide) * 0.6, PALE.lightened(0.15 if is_ripe else 0.0), 6)
		"tomatoes":
			blocks.box(foot + Vector3.UP * 0.42, Vector3(0.05, 0.84, 0.05), Paint.SLATS)
			for y in 3:
				blocks.lump(foot + Vector3(0.04 * (y % 2), 0.18 + y * 0.22, 0.0), Vector3(0.36 - y * 0.05, 0.26, 0.36 - y * 0.05), LEAF.darkened(0.06 * (y % 2)), 6)
			if is_ripe:
				for i in 4:
					var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 4.0 + 0.5) * 0.17
					blocks.lump(foot + around + Vector3.UP * (0.2 + (i % 3) * 0.17), Vector3.ONE * 0.15, color, 6)
		"strawberries":
			blocks.lump(foot + Vector3.UP * 0.08, Vector3(0.36, 0.17, 0.34), LEAF, 6)
			blocks.lump(foot + Vector3(0.04, 0.15, -0.02), Vector3(0.2, 0.1, 0.2), PALE, 5)
			for i in 3:
				var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 3.0 + number * 0.7) * 0.17
				blocks.lump(foot + around + Vector3.UP * 0.09, Vector3.ONE * (0.13 if is_ripe else 0.07), color if is_ripe else Paint.CHINA, 5)
		"pumpkins":
			for i in 5:
				var around := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 5.0) * 0.33
				blocks.lump(foot + around + Vector3.UP * 0.07, Vector3(0.28, 0.1, 0.26), LEAF if i % 2 == 0 else LEAF.darkened(0.12), 6)
			var big := 0.58 if is_ripe else 0.24
			blocks.lump(foot + Vector3.UP * big * 0.36, Vector3(big, big * 0.78, big), color if is_ripe else PALE, 8)
			blocks.box(foot + Vector3.UP * big * 0.8, Vector3(0.07, 0.1, 0.07), Paint.STALK)
		"pineapples":
			for i in 6:
				var turn := Basis(Vector3.UP, i * TAU / 6.0 + number * 0.5) * Basis(Vector3.RIGHT, 0.75)
				blocks.box(foot + turn * Vector3(0.0, 0.17, 0.0), Vector3(0.07, 0.32, 0.03), LEAF.darkened(0.08 * (i % 2)), turn)
			if is_ripe:
				blocks.lump(foot + Vector3.UP * 0.32, Vector3(0.22, 0.34, 0.22), color, 6)
				blocks.tube(foot + Vector3.UP * 0.47, 0.16, 0.05, 0.13, Paint.STALK, 5)
