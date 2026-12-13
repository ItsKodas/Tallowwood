class_name StationMarker
extends MeshInstance3D

# Four bright corners on the ground around the station you can use.

const COLOR := Color("fff3c4")
const ARM := 0.42
const THICK := 0.1
const OUT := 0.16

var _rect := Rect2()


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


# An empty rectangle hides them.
func surround(rect: Rect2) -> void:
	visible = rect.has_area()
	if rect == _rect or not visible:
		return
	_rect = rect
	position = Vector3(rect.get_center().x, 0.0, rect.get_center().y)
	var half := rect.size / 2.0 + Vector2.ONE * OUT
	var blocks := Blocks.new()
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var at := Vector3(corner.x * half.x, 0.05, corner.y * half.y)
		blocks.box(at - Vector3(corner.x * ARM / 2.0, 0.0, 0.0), Vector3(ARM + THICK, 0.06, THICK), COLOR)
		blocks.box(at - Vector3(0.0, 0.0, corner.y * ARM / 2.0), Vector3(THICK, 0.06, ARM + THICK), COLOR)
	mesh = blocks.mesh(Blocks.bright())
