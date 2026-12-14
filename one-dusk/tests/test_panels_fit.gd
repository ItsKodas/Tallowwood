extends "res://tests/pages_kit.gd"

# The strip of icons at its longest, at every station, from everywhere someone can stand to use it, in the window sizes
# friends will have. 1920x1080 is laid out as 1280x720 and enlarged, because of the project's stretch setting.

const WINDOWS := {Vector2i(1280, 720): Vector2(1280, 720), Vector2i(1280, 800): Vector2(1280, 800), Vector2i(1920, 1080): Vector2(1280, 720)}
const CRATES := 12
# How far from its station a strip may end up, in the same units as the window.
const NEARBY := 260.0

var tree: SceneTree = Engine.get_main_loop()


func test_the_window_sizes_are_laid_out_like_this(t):
	t.eq(ProjectSettings.get_setting("display/window/stretch/mode"), "canvas_items", "mode")
	t.eq(ProjectSettings.get_setting("display/window/stretch/aspect"), "expand", "aspect")
	for window in WINDOWS:
		var base := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width"), ProjectSettings.get_setting("display/window/size/viewport_height"))
		var scale := minf(window.x / base.x, window.y / base.y)
		t.eq(Vector2(window) / scale, WINDOWS[window], str(window))

func test_chunky_pixels_are_a_whole_number_of_real_ones(t):
	t.near(Pixels.each(720.0, 720.0), 3.0, "3 in the smallest window")
	t.near(Pixels.each(800.0, 800.0), 3.0, "and one a bit taller")
	t.near(Pixels.each(720.0, 1080.0) * 1.5, 3.0, "and in 1080")
	t.near(Pixels.each(720.0, 1440.0) * 2.0, 6.0, "6 in one twice as big")

# Where a spot in the world is in the window while the camera follows someone.
func on_screen(spot: Vector3, me: Vector2, screen: Vector2, real_height: float) -> Vector2:
	var middle := me.clamp(Main.FOLLOWS_WITHIN.position, Main.FOLLOWS_WITHIN.end)
	var each := Iso.pixels_per_unit(int(real_height / PixelScreen.SHRINK)) * PixelScreen.SHRINK * screen.y / real_height
	var seen := Iso.camera_basis().inverse() * (spot - Vector3(middle.x, Main.EYE_HEIGHT, middle.y))
	return screen / 2.0 + Vector2(seen.x, -seen.y) * each

func standing_spots(view: Dictionary, rect: Rect2) -> Array:
	return Walking.open_ground(Walking.blocked_cells(view)).keys().map(func(cell): return Vector2(cell) + Vector2.ONE / 2.0).filter(func(spot): return rect.grow(1.0).has_point(spot))

# The shelves with a dozen crates of every sort, all as wordy as they get.
func longest() -> Dictionary:
	var view := full_view("dusk", 3)
	for id in view.crates.keys():
		if view.crates[id].where == "shelf":
			view.crates[id].where = "ground"
	for i in CRATES:
		add(view, 200 + i, ["tomato", "beef", "chicken", "bread"][i % 4], "shelf")
	return view

func strips() -> Dictionary:
	return {
		"shelves": CratesPage.shelves, "drop": CratesPage.deliveries, "wood": WoodPage.page,
		"sauce_pot": PotPage.page.bind("sauce"), "meat_pot": PotPage.page.bind("meat"),
		"sauce_fire": FirePage.fire.bind("sauce"), "meat_fire": FirePage.fire.bind("meat"), "rack": FirePage.rack,
	}

func test_every_strip_fits_wherever_i_stand(t):
	await tree.process_frame
	for window in WINDOWS:
		tree.root.size = window
		await tree.process_frame
		var screen := tree.root.get_visible_rect().size
		t.eq(screen, WINDOWS[window], "laid out as expected")
		var root := Control.new()
		tree.root.add_child(root)
		root.size = screen
		var hud := Hud.new()
		root.add_child(hud)
		var music := Rect2(screen.x - 60.0, 6.0, 54.0, 54.0)
		for view in [longest(), full_view("dusk", 3), full_view()]:
			view.money = 9999
			hud.show_view(view, "Sam")
			t.ok(not hud.covers().intersects(music), "the corners are apart")
			for station in strips():
				var strip := Strip.new(strips()[station])
				root.add_child(strip)
				strip.show_view(view, "Sam")
				if strip.title() == "":
					strip.free()
					continue
				for me in standing_spots(view, Layout.STATIONS[station]):
					var feet := on_screen(Vector3(me.x, 0.0, me.y), me, screen, window.y)
					var head := on_screen(Vector3(me.x, 1.75, me.y), me, screen, window.y)
					var body := Rect2(head.x - 20.0, head.y, 40.0, feet.y - head.y)
					var above := on_screen(StationTops.above(station, view, {}, me), me, screen, window.y)
					var clear := [hud.covers(), music, body]
					for i in strip.items().size():
						strip._chosen = i
						strip._resting = Strip.REST_SECONDS
						strip.sit(above, clear, screen)
						check(t, strip, screen, clear, above, "%s, %s, from %s" % [station, window, me])
				strip.free()
		root.free()
	tree.root.size = Vector2i(1280, 720)

func check(t, strip: Strip, screen: Vector2, clear: Array, above: Vector2, what: String) -> void:
	var rect := strip.covers()
	var both := [rect, strip.explains()] if strip.explains().has_area() else [rect]
	var is_good := true
	for part in both:
		is_good = is_good and Rect2(Vector2.ZERO, screen).encloses(part)
		for other in clear:
			is_good = is_good and not part.intersects(other)
	is_good = is_good and (both.size() == 1 or not both[0].intersects(both[1]))
	t.ok(is_good, "%s: the strip %s and its words %s fit and cover nothing" % [what, rect, strip.explains()])
	t.ok(rect.grow(NEARBY).has_point(above), "%s: it's by its station" % what)
	t.ok(rect.get_area() < screen.x * screen.y * 0.08, "%s: and small" % what)

func test_a_dozen_crates_take_two_rows_that_do_not_overlap(t):
	for each in [3.0, 2.0]:
		var box := Rect2(Vector2.ZERO, Strip.box_size(CRATES, each))
		for i in CRATES:
			t.ok(box.encloses(Strip.cell(i, each)), "%d is inside" % i)
			for j in i:
				t.ok(not Strip.cell(i, each).intersects(Strip.cell(j, each)), "%d and %d are apart" % [i, j])
