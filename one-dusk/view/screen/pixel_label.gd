class_name PixelLabel
extends Control

# One line of words in pixel letters, with every dot on whole pixels of the screen. Brush works out where.

var text := "":
	set(value):
		text = value
		fit()
var color := Brush.LIGHT:
	set(value):
		color = value
		queue_redraw()


func _init(words := "", ink := Brush.LIGHT) -> void:
	color = ink
	text = words
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)


func fit() -> void:
	custom_minimum_size = Brush.words_size(text)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()


func _draw() -> void:
	Brush.write(self, text, Vector2(0.0, (size.y + Brush.capital()) / 2.0), color)
