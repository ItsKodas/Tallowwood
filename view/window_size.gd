class_name WindowSize
extends RefCounted

# Makes the window bigger on a very sharp screen. It's measured in pixels, so it would come out tiny.

const NORMAL_DPI := 96.0
const MOST := 3.0
# How much of the screen it may fill.
const SHARE := 0.9


static func fit(window: Window) -> void:
	var room := DisplayServer.screen_get_usable_rect(window.current_screen).size
	var bigger := bigger_by(DisplayServer.screen_get_dpi(window.current_screen), window.size, room)
	if bigger > 1.0:
		window.size = Vector2i(window.size * bigger)
		window.move_to_center()


static func bigger_by(dpi: int, size: Vector2i, room: Vector2i) -> float:
	var largest := minf(room.x / float(size.x), room.y / float(size.y)) * SHARE
	return maxf(minf(clampf(dpi / NORMAL_DPI, 1.0, MOST), largest), 1.0)
