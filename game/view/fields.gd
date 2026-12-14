class_name Fields
extends Node3D

# The soil that's been dug, and what's growing in it. In square pieces, so planting one tile only remakes the piece it's in.

const PIECE := 10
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


func change(cell: Vector2i) -> void:
	_changed[_piece_of(cell)] = true


# Everything grows overnight.
func step(day: int) -> void:
	if day != _day:
		_day = day
		for cell in _soil:
			_changed[_piece_of(cell)] = true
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
			_pieces[piece] = _make(alike, Plot.cells(Rect2i(piece * PIECE, Vector2i.ONE * PIECE)).filter(func(cell): return _soil.has(cell)))
			add_child(_pieces[piece])
	_changed.clear()


static func _piece_of(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / PIECE).floor())


# Every tile of soil is the same, with the plants on top.
static func _make(alike: Dictionary, all: Array) -> Node3D:
	var out := Node3D.new()
	out.add_child(_many(ground(), all))
	for key in alike:
		if key[0] != "":
			out.add_child(_many(mesh(key[0], key[1]), alike[key]))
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


# A tile of soil. The rows run along the road, so tiles side by side make one long one.
static func ground() -> Mesh:
	return Blocks.keep("soil", func():
		var blocks := Blocks.new()
		blocks.box(Vector3(0.0, 0.015, 0.0), Vector3(1.0, 0.03, 1.0), SOIL.darkened(0.18))
		for z in [-0.25, 0.25]:
			blocks.box(Vector3(0.0, 0.04, z), Vector3(1.0, 0.05, 0.3), SOIL)
			blocks.box(Vector3(0.0, 0.07, z), Vector3(1.0, 0.02, 0.16), SOIL.lightened(0.08))
		return blocks.mesh())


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
