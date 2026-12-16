class_name HoldRing
extends Control

# The ring that fills while F is held at storage, as chunky dots going round. When it's full, things go in.

const DOTS := 12
const RADIUS := 12.0
const DOT := 4.0

# How full it is, from 0 to 1, or below 0 when there's none. at is its middle.
var share := -1.0
var at := Vector2.ZERO


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_at(middle: Vector2, full: float) -> void:
	at = middle
	share = full
	queue_redraw()


func stop() -> void:
	if share >= 0.0:
		share = -1.0
		queue_redraw()


# How many dots are lit.
static func lit(full: float) -> int:
	return clampi(floori(full * DOTS + 0.0001), 0, DOTS)


func _draw() -> void:
	if share < 0.0:
		return
	var on := lit(share)
	for i in DOTS:
		var middle := (at - global_position + Vector2.from_angle(-PI / 2.0 + TAU * i / DOTS) * RADIUS).round()
		draw_rect(Rect2(middle - Vector2.ONE * (DOT / 2.0 + 1.0), Vector2.ONE * (DOT + 2.0)), Brush.DARK)
		draw_rect(Rect2(middle - Vector2.ONE * DOT / 2.0, Vector2.ONE * DOT), PlainLook.HIGHLIGHT if i < on else Color(Brush.LIGHT, 0.35))
