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


# Every category has a tab, in one row across the top of the build menu. The row is wider than BuildMenu.WIDTH, so it sets how
# wide the menu is, and the clock moves over beside it: both have to fit in the smallest window, where chunky pixels are
# biggest. Only how many screen pixels a unit gets matters, so the test's own little window stands in for it.
func test_build_menu_tabs_fit(t):
	var tree: SceneTree = Engine.get_main_loop()
	var window := tree.root
	var was := [window.content_scale_mode, window.content_scale_factor]
	var scale := UiSize.pixels(UiSize.LEAST_ROOM)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.content_scale_factor = scale
	var holder := Node.new()
	tree.root.add_child(holder)
	var menu := BuildMenu.new(holder, func(_item: String) -> int: return 0)
	var clock := ChunkyButton.new([{"icon": "moon"}, {"words": "Day 999, %s" % Day.words(22.5)}, {"icon": "coin"}, {"words": "$999999"}])
	tree.root.add_child(menu)
	tree.root.add_child(clock)
	await tree.process_frame
	await tree.process_frame
	t.near(Pixels.of(menu), Pixels.each(UiSize.LEAST_ROOM.y / scale, UiSize.LEAST_ROOM.y), "as big as in the smallest window")
	for name: String in BuildMenu._names():
		t.ok(IconPictures.PICTURES.has(BuildMenu.TAB_ICONS[name]), "%s has a picture" % name)
	t.eq(BuildMenu.TAB_ICONS["Garden"], Things.WATERING_CAN, "the garden's tab is the can")
	var tabs: Control = menu._tabs
	t.eq(tabs.get_child_count(), BuildMenu._names().size(), "a tab each")
	t.ok(tabs.get_combined_minimum_size().x <= menu.size.x - BuildMenu.ROOM * 2.0, "the tabs are inside the menu")
	var across := Hud.MARGIN + menu.size.x + Hud.GAP + clock.get_combined_minimum_size().x + Hud.MARGIN
	t.ok(across <= UiSize.LEAST_ROOM.x / scale, "the menu and the clock beside it fit across the smallest window: %s of %s" % [across, UiSize.LEAST_ROOM.x / scale])
	menu.free()
	clock.free()
	holder.free()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	await tree.process_frame
