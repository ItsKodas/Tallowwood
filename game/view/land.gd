class_name Land
extends Node3D

# What never changes: the ground, the highway and its guide posts.

# In pieces, because each thing drawn can only be lit by a few lamps at once.
const PIECE := 10.0
const AROUND := 50.0
const GRAIN_DOTS := 224
const POSTS_EVERY := 6.0
const PEGS_EVERY := 11


var _material := ShaderMaterial.new()
# One dot for each cell, lit where there's a path.
var _paths := Image.create_empty(Plot.SIZE.x, Plot.SIZE.y, false, Image.FORMAT_R8)
var _paths_picture := ImageTexture.create_from_image(_paths)
# The same for dug soil, in red. Green is how it looks today: full for wet earth, half for dry. Blue is how worn it is, in
# thirds of the way back to grass.
var _dug := Image.create_empty(Plot.SIZE.x, Plot.SIZE.y, false, Image.FORMAT_RGBA8)
var dug_picture := ImageTexture.create_from_image(_dug)
# Roads and car spaces.
var roads := CarParkLook.new(_material)
var fire_sign := FireSign.new()


func _init() -> void:
	var material := _material
	material.shader = preload("res://view/ground.gdshader")
	material.set_shader_parameter("grain", _noise(GRAIN_DOTS, 0.35))
	material.set_shader_parameter("patches", _noise(GRAIN_DOTS, 0.02))
	material.set_shader_parameter("paths", _paths_picture)
	material.set_shader_parameter("dug", dug_picture)
	material.set_shader_parameter("road_from", Plot.ROAD_FROM)
	material.set_shader_parameter("road_to", Plot.ROAD_TO)
	material.set_shader_parameter("road_middle", Plot.ROAD_MIDDLE)
	material.set_shader_parameter("road_lines", Plot.ROAD_LINES)
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * PIECE
	mesh.material = material
	var corner := -Vector2.ONE * AROUND
	var count := Vector2i(((Vector2(Plot.SIZE) + Vector2.ONE * AROUND * 2.0) / PIECE).ceil())
	for cell in Plot.cells(Rect2i(Vector2i.ZERO, count)):
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var middle := corner + (Vector2(cell) + Vector2.ONE * 0.5) * PIECE
		piece.position = Vector3(middle.x, 0.0, middle.y)
		add_child(piece)
	var posts := Blocks.new()
	_guide_posts(posts)
	_pegs(posts)
	add_child(posts.node())
	add_child(roads.signs)
	add_child(fire_sign)


# How soaked the ground is after rain, from 0 to 1.
func soak(amount: float) -> void:
	_material.set_shader_parameter("soaked", amount)


# paths is {cell: what}.
func show_paths(paths: Dictionary) -> void:
	_paths.fill(Color.BLACK)
	for cell in paths:
		_paths.set_pixelv(cell, Color.WHITE)
	_paths_picture.update(_paths)


# soil is {cell: what's in it}, and looks is {cell: Fields.WET or Fields.DRY}, as Fields has them.
func show_dug(soil: Dictionary, looks := {}) -> void:
	_dug.fill(Color.BLACK)
	for cell: Vector2i in soil:
		if Rect2i(Vector2i.ZERO, Plot.SIZE).has_point(cell):
			var look: int = looks.get(cell, 0)
			_dug.set_pixelv(cell, Color(1.0, 1.0 if look == Fields.WET else 0.5 if look == Fields.DRY else 0.0, soil[cell].get("worn", Garden.FRESH) / 3.0))
	dug_picture.update(_dug)


# What the ground has been told of one cell of soil.
func dug_at(cell: Vector2i) -> Color:
	var out := _dug.get_pixelv(cell)
	return Color(out.r, out.g, out.b)


static func _noise(dots: int, frequency: float) -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = frequency
	noise.seed = 11
	return ImageTexture.create_from_image(noise.get_seamless_image(dots, dots))


func _guide_posts(blocks: Blocks) -> void:
	var x := -AROUND
	while x < Plot.SIZE.x + AROUND:
		var foot := Vector3(x, 0.0, Plot.ROAD_FROM - 0.8)
		blocks.box(foot + Vector3.UP * 0.4, Vector3(0.08, 0.8, 0.13), Paint.POST)
		# Red for whoever's coming along this side, and white for the other way.
		blocks.box(foot + Vector3(0.05, 0.64, 0.0), Vector3(0.04, 0.15, 0.11), Blocks.lamp(Color("d94a3d")))
		blocks.box(foot + Vector3(-0.05, 0.64, 0.0), Vector3(0.04, 0.15, 0.11), Blocks.lamp(Color("f4ecd8")))
		x += POSTS_EVERY


# Surveyors' pegs with pink tape, so it's clear which land is mine.
func _pegs(blocks: Blocks) -> void:
	var size := Vector2(Plot.SIZE)
	for corner: Array in [[Vector2.ZERO, Vector2(0.0, size.y)], [Vector2(size.x, 0.0), size], [Vector2(0.0, size.y), size]]:
		var pegs := ceili(corner[0].distance_to(corner[1]) / PEGS_EVERY)
		for i in pegs + 1:
			var foot: Vector2 = corner[0].lerp(corner[1], float(i) / pegs)
			blocks.box(Vector3(foot.x, 0.35, foot.y), Vector3(0.12, 0.7, 0.12), Paint.SLATS)
			blocks.box(Vector3(foot.x, 0.62, foot.y), Vector3(0.15, 0.12, 0.15), Color("d9689a"))
