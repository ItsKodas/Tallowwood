class_name SlabLook
extends Node3D

# The slabs on the mine's faces, as state.mine has them, in the mine's own cells. Only plain blocks for now.

const SIZE := Vector3(1.8, 1.7, 0.3)
const ROCK := Color("9b8f86")
const ORE := Color("5fae8c")

# {face: node}
var _drawn := {}


func _init() -> void:
	visible = false


# I've come to the mine: every slab, as it is now.
func arrive() -> void:
	visible = true
	for face in Mine.FACES.size():
		_show(face)


func leave() -> void:
	visible = false
	for face in _drawn:
		_drawn[face].queue_free()
	_drawn.clear()


# Something in state.mine changed (see Slabs.apply), while I'm here to see it.
func heard(change: Dictionary) -> void:
	if change.field != "slabs":
		return
	if change.has("key"):
		_show(change.key)
	else:
		arrive()


# Once a frame while I'm in the mine.
func step(_seconds: float) -> void:
	pass


func _show(face: int) -> void:
	if _drawn.has(face):
		_drawn[face].queue_free()
		_drawn.erase(face)
	if not Session.state.get("mine", Slabs.none()).slabs.has(face):
		return
	var one: Dictionary = Mine.FACES[face]
	var turn := Basis(Vector3.UP, atan2(one.out.x, one.out.y))
	var at := Vector3(one.at.x, 0.0, one.at.y)
	var blocks := Blocks.new()
	blocks.box(at + turn * Vector3(0.0, SIZE.y / 2.0, SIZE.z / 2.0), SIZE, ROCK, turn)
	for fleck in [Vector2(-0.5, 0.6), Vector2(0.1, 1.1), Vector2(0.55, 0.4)]:
		blocks.box(at + turn * Vector3(fleck.x, fleck.y, SIZE.z), Vector3(0.16, 0.12, 0.06), ORE, turn)
	_drawn[face] = blocks.node()
	add_child(_drawn[face])
