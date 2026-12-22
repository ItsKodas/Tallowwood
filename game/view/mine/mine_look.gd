class_name MineLook
extends Node3D

# The mine, drawn from Mine's shape in its own cells: the yard, the mouth, the tunnels and the rock round them. Only a floor and blocks
# for now. It's made the first time it's shown, and the rock again each time the camera turns: what would hide the floor is cut low.

const HIGH := 2.0
const LOW := 0.3
# How many tiles of rock on the camera's side of a floor are cut low.
const CUT := 3
const AROUND := 30.0
const YARD := Color("b89a72")
const FLOOR := Color("6f6459")
const ROCK := [Color("7d7067"), Color("74685f"), Color("857870")]
const HILL := Color("8a9468")
const TIMBER := Color("8a6240")
const RAIL := Color("8c5a3c")
const POST := Color("a87c54")
const BOARD := Color("e8dcc0")
const LAMP := Color(2.6, 1.7, 0.8)
const LAMP_REACH := 4.5
const LAMP_HIGH := 1.7

var _still: MeshInstance3D
var _rock: MeshInstance3D
var _drawn_at := -1


func _init() -> void:
	visible = false


# I've come to the mine.
func arrive() -> void:
	visible = true
	if _still == null:
		_still = _make_still()
		add_child(_still)
	_show_rock()


func leave() -> void:
	visible = false


# Once a frame while I'm in the mine. me is where I am in it.
func step(_seconds: float, _me: Vector2) -> void:
	_show_rock()


# The lights that are always lit in it, as LampList wants them: the mouth's.
func lights() -> Array:
	if not visible:
		return []
	return [{"at": Vector3(Mine.MOUTH_LAMP.x, LAMP_HIGH, Mine.MOUTH_LAMP.y), "reach": LAMP_REACH, "color": LAMP}]


# [mesh, transform] for each thing that could cover someone standing there, as Hiding wants them. The rock's cut low instead.
func before(_spot: Vector2) -> Array:
	return []


func _make_still() -> MeshInstance3D:
	var blocks := Blocks.new()
	var size := Vector2(Mine.SIZE)
	blocks.box(Vector3(size.x / 2.0, -0.15, size.y / 2.0), Vector3(size.x + AROUND * 2.0, 0.1, size.y + AROUND * 2.0), HILL)
	for x in Mine.SIZE.x:
		for y in Mine.SIZE.y:
			var cell := Vector2i(x, y)
			if Mine.is_floor(cell):
				var middle := Vector2(cell) + Vector2.ONE * 0.5
				blocks.box(Vector3(middle.x, -0.05, middle.y), Vector3(1.0, 0.1, 1.0), FLOOR if Mine.is_underground(middle) else YARD)
	for i in Mine.RAILS.size():
		var cell: Vector2i = Mine.RAILS[i]
		var is_along := Mine.RAILS.has(cell + Vector2i.RIGHT) or Mine.RAILS.has(cell + Vector2i.LEFT)
		for side in [-0.25, 0.25]:
			var off := Vector2(0.0, side) if is_along else Vector2(side, 0.0)
			blocks.box(Vector3(cell.x + 0.5 + off.x, 0.03, cell.y + 0.5 + off.y), Vector3(1.0, 0.05, 0.07) if is_along else Vector3(0.07, 0.05, 1.0), RAIL)
	for x in [Mine.MOUTH_FROM, Mine.MOUTH_TO]:
		blocks.box(Vector3(x, HIGH / 2.0, Mine.MOUTH_Y + 0.1), Vector3(0.25, HIGH, 0.25), TIMBER)
	blocks.box(Vector3((Mine.MOUTH_FROM + Mine.MOUTH_TO) / 2.0, HIGH + 0.1, Mine.MOUTH_Y + 0.1), Vector3(Mine.MOUTH_TO - Mine.MOUTH_FROM + 0.6, 0.25, 0.3), TIMBER)
	blocks.box(Vector3(Mine.MOUTH_LAMP.x, LAMP_HIGH, Mine.MOUTH_LAMP.y + 0.05), Vector3(0.16, 0.22, 0.16), Blocks.lamp(Color("ffd36b")))
	blocks.box(Vector3(Mine.SIGNPOST.x, 0.7, Mine.SIGNPOST.y), Vector3(Mine.POST.x, 1.4, Mine.POST.y), POST)
	blocks.box(Vector3(Mine.SIGNPOST.x, 1.2, Mine.SIGNPOST.y + 0.1), Vector3(0.9, 0.32, 0.06), BOARD)
	return blocks.node()


func _show_rock() -> void:
	if _drawn_at == Iso.turn:
		return
	_drawn_at = Iso.turn
	if _rock != null:
		_rock.queue_free()
	var blocks := Blocks.new()
	for x in Mine.SIZE.x:
		for y in Mine.SIZE.y:
			var cell := Vector2i(x, y)
			if Mine.is_rock(cell):
				var high := LOW if _hides_floor(cell) else HIGH
				blocks.box(Vector3(x + 0.5, high / 2.0, y + 0.5), Vector3(1.0, high, 1.0), ROCK[(x * 7 + y * 3) % 3])
	_rock = blocks.node()
	add_child(_rock)


# Whether there's floor just up the screen from a cell, which full rock there would cover.
func _hides_floor(cell: Vector2i) -> bool:
	for far in range(1, CUT + 1):
		if Mine.is_floor(Vector2i((Vector2(cell) + Vector2.ONE * 0.5 + Iso.up() * far).floor())):
			return true
	return false
