class_name RadioNote
extends Control

# "The radio's calling" at the top of everyone's screen, until someone answers it.

const MARGIN := 10.0
const PAD := 7.0
const PARTS := [{"icon": "radio"}, {"words": "The radio's calling"}]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	resized.connect(queue_redraw)
	hide()


func show_view(view: Dictionary) -> void:
	visible = is_calling(view)


static func is_calling(view: Dictionary) -> bool:
	return Allowed.now("answer_radio", view) and view.forecast.heard_by == ""


func covers() -> Rect2:
	if not visible:
		return Rect2()
	var box := Brush.new(self).line_size(PARTS) + Vector2.ONE * PAD * 2.0
	return Rect2(Vector2((size.x - box.x) / 2.0, MARGIN).round(), box)


func _draw() -> void:
	var brush := Brush.new(self)
	brush.box(covers())
	brush.line(PARTS, covers().position + Vector2.ONE * PAD)
