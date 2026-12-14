class_name ChunkyLine
extends Control

# Pictures, keys and words side by side, in parts as for Brush, with no box around them.

var parts: Array:
	set(value):
		parts = value
		_fit()


func _init(with: Array) -> void:
	parts = with
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	if is_inside_tree():
		custom_minimum_size = Brush.new(self).line_size(parts).ceil()
		queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	brush.line(parts, Vector2(0.0, (size.y - brush.line_size(parts).y) / 2.0).round())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()
