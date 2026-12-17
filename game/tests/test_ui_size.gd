extends RefCounted

# How big words and panels are on each size of window.

const WINDOWS := [Vector2(740, 620), Vector2(1280, 720), Vector2(1600, 900), Vector2(1920, 1017), Vector2(1920, 1080), Vector2(2560, 1377), Vector2(2560, 1440), Vector2(3440, 1440), Vector2(3840, 2160)]


func test_what_each_screen_gets(t):
	t.eq([Vector2(1280, 720), Vector2(1600, 900), Vector2(1920, 1080), Vector2(2560, 1440), Vector2(2560, 1377), Vector2(3840, 2160)].map(func(window): return UiSize.pixels(window)),
		[1.0, 1.25, 1.5, 1.5, 1.5, 2.5], "a 1440p screen gets the same pixels as a 1080p one")


func test_picking_a_size(t):
	for window in WINDOWS:
		var sizes := range(-4, 9).map(func(steps): return UiSize.pixels(window, steps))
		var sorted := sizes.duplicate()
		sorted.sort()
		t.eq(sizes, sorted, "bigger is never smaller")
		for pixels in sizes:
			t.ok(pixels >= minf(1.0, sizes[4]) and (pixels == sizes[4] or window.y / pixels >= UiSize.LEAST_ROOM.y - 0.01), "%s fits at %s" % [window, pixels])
	t.ok(UiSize.pixels(Vector2(1920, 1080), 1) == 1.75 and UiSize.pixels(Vector2(2560, 1440), 2) == 2.0, "")
