class_name Pixels
extends RefCounted

# How big a chunky pixel is on the screen, in the units panels and words are laid out in. Never smaller than the world's,
# and always a whole number of screen pixels.

const UNITS := 2.0


static func of(item: CanvasItem) -> float:
	return each(item.get_viewport_rect().size.y, item.get_window().size.y)


static func each(units_high: float, window_high: float) -> float:
	var scale := window_high / units_high
	return maxf(roundf(UNITS * scale + 0.01), PixelScreen.SHRINK) / scale
