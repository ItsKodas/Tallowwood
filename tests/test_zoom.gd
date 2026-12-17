extends RefCounted

# The game camera's zoom steps. The closest came in 0.4.2, past what used to be the closest, 9 units.

const HEIGHTS := [360, 617, 720, 1080, 1440, 2160]


# Each step closer is really bigger, from a small window up to 4K, so none of them is wasted. (pixels_per_unit always gives
# a whole number of small pixels across a tile's diagonal, which is what keeps the pixel art crisp.)
func test_every_step_is_crisp_and_bigger(t):
	for height: int in HEIGHTS:
		var last := 0.0
		for i in range(PixelScreen.ZOOMS.size() - 1, -1, -1):
			var each := Iso.pixels_per_unit(height / PixelScreen.SHRINK, PixelScreen.ZOOMS[i])
			var across := each * sqrt(0.5)
			t.ok(absf(across - roundf(across)) < 0.001, "whole pixels at %.1f units, %d high" % [PixelScreen.ZOOMS[i], height])
			t.ok(each > last, "%.1f units is closer than the one before, %d high" % [PixelScreen.ZOOMS[i], height])
			last = each


func test_one_step_past_the_old_closest(t):
	t.eq(PixelScreen.ZOOMS.size(), 6, "six steps")
	t.eq(PixelScreen.ZOOMS[0], 7.0, "the new closest")
	t.eq(PixelScreen.ZOOMS[1], 9.0, "the old closest is next")
	t.eq(PixelScreen.ZOOMS[-1], 27.0, "the furthest is the same")


func test_zooming_in_stops_at_the_new_step(t):
	# The smallest real window, so each step really grows. Headless, the window is too small to tell them apart.
	var tree: SceneTree = Engine.get_main_loop()
	# Run first, the window isn't ready until a frame has gone by.
	await tree.process_frame
	var root: Window = tree.root
	var was := [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	var screen := PixelScreen.new()
	root.add_child(screen)
	t.eq(screen.view_height(), 15.0, "a game starts where it always did")
	var before := screen.unit()
	for step: float in [11.5, 9.0, 7.0]:
		screen.zoom(1)
		t.eq(screen.view_height(), step, "in to %.1f" % step)
		t.ok(screen.unit() > before, "bigger at %.1f" % step)
		before = screen.unit()
	screen.zoom(1)
	t.eq(screen.view_height(), 7.0, "no closer than 7")
	for i in 10:
		screen.zoom(-1)
	t.eq(screen.view_height(), 27.0, "out as far as before")
	screen.free()
	root.size = was[0]
	root.content_scale_size = was[1]
