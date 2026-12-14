class_name Pixels
extends RefCounted

# How big a chunky pixel is on the screen, in the units panels and words are laid out in. The same as the world's, or
# twice that in a window about twice as big.

# A maximized window is a little short of its screen, and the next size up still fits in it.
const NEARLY := 0.25


static func of(item: CanvasItem) -> float:
	return each(item.get_viewport_rect().size.y, item.get_window().size.y)


static func each(units_high: float, window_high: float) -> float:
	var scale := window_high / units_high
	return PixelScreen.SHRINK * maxf(floorf(scale + NEARLY), 1.0) / scale
