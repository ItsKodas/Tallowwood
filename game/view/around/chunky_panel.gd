class_name ChunkyPanel
extends PanelContainer

# A small dark box with nicked corners, as big as what's in it.

var fill := Brush.DARK
# Nothing behind shows through.
var solid := false
var line := Brush.LIGHT:
	set(value):
		line = value
		queue_redraw()


func _init(children: Array, room := 14.0, gap := 10) -> void:
	var edge := StyleBoxEmpty.new()
	edge.set_content_margin_all(room)
	add_theme_stylebox_override("panel", edge)
	add_child(children[0] if children.size() == 1 else Chunky.stack(children, gap))
	resized.connect(queue_redraw)
	set_notify_transform(true)


func _draw() -> void:
	Brush.new(self).box(Rect2(Vector2.ZERO, size), fill, line, solid)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)
