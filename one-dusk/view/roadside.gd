class_name Roadside
extends Node3D

# The radio on its post, and the Sign that tells the highway what we're known for.

const SIGN_MIDDLE := Vector3(23.0, 2.3, 13.9)
const SIGN_SIZE := Vector2(2.5, 1.25)
const FACE := Color("fbf3e2")
const FACE_OFF := Color("b39d8c")
const TRIM := Color("c4432b")
const BULB := Color("ffd35e")
const CALL := Color("fdd97a")
const RADIO_TOP := Vector3(21.5, 1.15, 1.5)

var _face: MeshInstance3D
var _face_lit: MeshInstance3D
var _bulbs: MeshInstance3D
var _light := OmniLight3D.new()
var _glow := Sparks.glow(Color("ffb454") * 0.45, 5.5)
var _calling := Node3D.new()
var _time := 0.0


func _init() -> void:
	var blocks := Blocks.new()
	_radio(blocks)
	_sign(blocks)
	add_child(blocks.node())
	_face = _sign_face(FACE_OFF)
	_face_lit = _sign_face(FACE)
	_bulbs = _sign_bulbs()
	_light.position = SIGN_MIDDLE + Vector3(0.0, 0.2, -1.2)
	_light.light_color = Color("ffc070")
	_light.light_energy = 1.1
	_light.omni_range = 5.5
	_glow.position = SIGN_MIDDLE + Vector3(0.0, 0.0, -0.4)
	for i in 3:
		_calling.add_child(_wave(i))
	_calling.position = RADIO_TOP
	for part in [_face, _face_lit, _bulbs, _light, _glow, _calling]:
		add_child(part)


func show_roadside(view: Dictionary) -> void:
	var is_lit: bool = view.yard.sign.lit
	_face.visible = not is_lit
	for part in [_face_lit, _bulbs, _light, _glow]:
		part.visible = is_lit
	_calling.visible = view.phase == "prep" and view.forecast.heard_by == ""


# Rings spread out of the radio until someone answers it.
func _process(delta: float) -> void:
	_time += delta
	for i in _calling.get_child_count():
		_calling.get_child(i).visible = int(_time * 4.0) % 4 > i


func _radio(blocks: Blocks) -> void:
	blocks.tube(Vector3(21.5, 0.0, 1.5), 0.6, 0.34, 0.3, Color("c4432b"), 10)
	blocks.tube(Vector3(21.5, 0.2, 1.5), 0.08, 0.36, 0.36, Land.POST, 10)
	blocks.box(Vector3(21.5, 0.86, 1.5), Vector3(0.86, 0.52, 0.4), Color("6a92bf"))
	blocks.box(Vector3(21.28, 0.86, 1.29), Vector3(0.34, 0.36, 0.04), Color("2f2848"))
	blocks.box(Vector3(21.68, 0.96, 1.29), Vector3(0.32, 0.12, 0.04), Blocks.lamp(Color("ffe08a")))
	blocks.box(Vector3(21.94, 0.9, 1.5), Vector3(0.03, 0.2, 0.2), Land.POST)
	blocks.box(Vector3(21.2, 1.75, 1.6), Vector3(0.05, 1.3, 0.05), Land.IRON)
	blocks.lump(Vector3(21.2, 2.42, 1.6), Vector3.ONE * 0.14, Color("c4432b"), 5)


func _wave(number: int) -> MeshInstance3D:
	var blocks := Blocks.new()
	var width := 0.34 + number * 0.26
	for side in [-1.0, 1.0]:
		for i in 3:
			var angle := (i - 1) * 0.45
			blocks.box(Vector3(side * cos(angle) * width, 0.75 + sin(angle) * width, 0.0), Vector3(0.09, 0.16, 0.09), CALL, Basis(Vector3.BACK, side * angle))
	var out := blocks.node(Blocks.bright())
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func _sign(blocks: Blocks) -> void:
	for x in [22.2, 23.8]:
		blocks.box(Vector3(x, 1.4, 14.05), Vector3(0.16, 2.8, 0.16), Land.TIMBER)
		blocks.lump(Vector3(x, 0.1, 14.0), Vector3(0.7, 0.4, 0.7), Color("a98f7c"), 6)
	for i in 10:
		blocks.box(SIGN_MIDDLE + Vector3(-1.2 + i * 0.267, 0.0, 0.1), Vector3(0.267, SIGN_SIZE.y, 0.06 if i % 2 == 0 else 0.1), Land.IRON if i % 2 == 0 else Land.IRON_SHADE)
	blocks.box(SIGN_MIDDLE + Vector3(0.0, 0.0, 0.04), Vector3(SIGN_SIZE.x + 0.24, SIGN_SIZE.y + 0.24, 0.08), TRIM)
	blocks.box(SIGN_MIDDLE + Vector3(0.0, -1.15, 0.04), Vector3(1.5, 0.36, 0.08), Color("48669f"))
	var arrow := SIGN_MIDDLE + Vector3(1.0, -1.15, 0.0)
	blocks.box(arrow, Vector3(0.34, 0.34, 0.08), Color("48669f"), Basis(Vector3.BACK, PI / 4.0))


func _sign_face(color: Color) -> MeshInstance3D:
	var blocks := Blocks.new()
	blocks.box(SIGN_MIDDLE - Vector3(0.0, 0.0, 0.02), Vector3(SIGN_SIZE.x, SIGN_SIZE.y, 0.06), color)
	return blocks.node() if color == FACE_OFF else blocks.node(Blocks.bright())


func _sign_bulbs() -> MeshInstance3D:
	var blocks := Blocks.new()
	for i in 11:
		for y in [-0.5, 0.5]:
			blocks.lump(SIGN_MIDDLE + Vector3(-1.3 + i * 0.26, y * (SIGN_SIZE.y + 0.16), -0.06), Vector3.ONE * 0.16, BULB, 5)
	for i in 4:
		for x in [-0.5, 0.5]:
			blocks.lump(SIGN_MIDDLE + Vector3(x * (SIGN_SIZE.x + 0.16), -0.42 + i * 0.28, -0.06), Vector3.ONE * 0.16, BULB, 5)
	return blocks.node(Blocks.bright())
