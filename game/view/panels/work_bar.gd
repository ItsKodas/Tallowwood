class_name WorkBar
extends Control

# How far along something is.

const HIGH := 5.0

var share := 0.0:
	set(value):
		if share != value:
			share = value
			queue_redraw()


func _init() -> void:
	custom_minimum_size.y = HIGH
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	paint(self, Rect2(Vector2.ZERO, size), share)


static func paint(on: CanvasItem, rect: Rect2, so_far: float) -> void:
	on.draw_rect(rect, PlainLook.FAINT.darkened(0.5))
	on.draw_rect(Rect2(rect.position, Vector2(roundf(rect.size.x * so_far), rect.size.y)), PlainLook.HIGHLIGHT)
