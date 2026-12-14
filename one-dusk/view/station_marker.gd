class_name StationMarker
extends MeshInstance3D

# Four bright corners on the ground around the station you can use, with a dark edge so they show on pale ground.

const COLOR := Color("fff3c4")
const EDGE := Color("2f2848")
const EDGE_WIDTH := 0.07
const ARM := 0.42
const THICK := 0.1
const OUT := 0.16

var _rects := []


func _init() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


# No rectangles hides them.
func surround(rects: Array) -> void:
	visible = not rects.is_empty()
	if rects == _rects or not visible:
		return
	_rects = rects.duplicate()
	var blocks := Blocks.new()
	for rect in rects:
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var at: Vector2 = rect.get_center() + corner * (rect.size / 2.0 + Vector2.ONE * OUT)
			_corner(blocks, Vector3(at.x, 0.03, at.y), corner, EDGE_WIDTH, EDGE)
			_corner(blocks, Vector3(at.x, 0.05, at.y), corner, 0.0, COLOR)
	mesh = blocks.mesh(Blocks.bright())


func _corner(blocks: Blocks, at: Vector3, corner: Vector2, edge: float, color: Color) -> void:
	var length := ARM + THICK + edge * 2.0
	var thick := THICK + edge * 2.0
	blocks.box(at - Vector3(corner.x * ARM / 2.0, 0.0, 0.0), Vector3(length, 0.06, thick), color)
	blocks.box(at - Vector3(0.0, 0.0, corner.y * ARM / 2.0), Vector3(thick, 0.06, length), color)
