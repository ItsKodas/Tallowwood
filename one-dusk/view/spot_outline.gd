class_name SpotOutline
extends MeshInstance3D

# Where something would go, drawn on the ground: green if it can, red with a cross if it can't.

const CAN := Color("7bd06a")
const CANT := Color("e0483a")
const EDGE := Color("2f2848")
const THICK := 0.1
const EDGE_WIDTH := 0.06

var _shown := []


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


# An empty rectangle hides it.
func show_at(rect: Rect2, can: bool) -> void:
	visible = rect.has_area()
	if not visible or _shown == [rect, can]:
		return
	_shown = [rect, can]
	var blocks := Blocks.new()
	_draw(blocks, rect, can, 0.06, EDGE_WIDTH, EDGE)
	_draw(blocks, rect, can, 0.1, 0.0, CAN if can else CANT)
	mesh = blocks.mesh(Blocks.bright())
	# It shows through whatever is parked there.
	material_overlay = Blocks.covered(CAN if can else CANT)


func _draw(blocks: Blocks, rect: Rect2, can: bool, height: float, edge: float, color: Color) -> void:
	var middle := Vector3(rect.get_center().x, height, rect.get_center().y)
	var thick := THICK + edge * 2.0
	for side in [-1.0, 1.0]:
		blocks.box(middle + Vector3(0.0, 0.0, side * rect.size.y / 2.0), Vector3(rect.size.x + thick, 0.06, thick), color)
		blocks.box(middle + Vector3(side * rect.size.x / 2.0, 0.0, 0.0), Vector3(thick, 0.06, rect.size.y + thick), color)
	if not can:
		var across := Vector2(rect.size.x, rect.size.y) * 0.8
		for side in [-1.0, 1.0]:
			blocks.box(middle, Vector3(across.length(), 0.06, thick), color, Basis(Vector3.UP, side * across.angle()))
