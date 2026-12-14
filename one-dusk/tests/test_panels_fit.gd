extends "res://tests/pages_kit.gd"

# The strip of icons at its longest, at every station, from everywhere someone can stand to use it, in the window sizes
# friends will have. 1920x1080 is laid out as 1280x720 and enlarged, because of the project's stretch setting.

# 2560x1361 is what's left of a 1440 screen with the window maximized.
const WINDOWS := {Vector2i(1280, 720): Vector2(1280, 720), Vector2i(1280, 800): Vector2(1280, 800), Vector2i(1920, 1080): Vector2(1280, 720),
	Vector2i(2560, 1361): Vector2(2560.0 * 720.0 / 1361.0, 720.0), Vector2i(2560, 1440): Vector2(1280, 720)}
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
		t.ok((Vector2(window) / scale).is_equal_approx(WINDOWS[window]), str(window))

func test_chunky_pixels_are_a_whole_number_of_real_ones(t):
	t.near(Pixels.each(720.0, 720.0), 3.0, "3 in the smallest window")
	t.near(Pixels.each(800.0, 800.0), 3.0, "and one a bit taller")
	t.near(Pixels.each(720.0, 1080.0) * 1.5, 3.0, "and in 1080")
	t.near(Pixels.each(720.0, 1440.0) * 2.0, 6.0, "6 in one twice as big")
	t.near(Pixels.each(720.0, 1361.0) * 1361.0 / 720.0, 6.0, "and 6 in one nearly that big")
	t.near(Pixels.each(720.0, 1001.0) * 1001.0 / 720.0, 3.0, "3 in a maximized 1080")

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

# [station, page], with a vehicle's people sitting at their bench.
func strips() -> Array:
	var out := [
		["shelves", CratesPage.shelves], ["drop", CratesPage.deliveries], ["wood", WoodPage.page], ["rack", FirePage.rack],
		["sign", SignPage.page], ["pass", BoardPage.page], [Stations.BUILD_AREA, BuildPage.page], ["vehicle:2", ServePage.page.bind(2)],
	]
	for pot in ["sauce", "meat"]:
		out.append_array([[pot + "_pot", PotPage.page.bind(pot)], [pot + "_fire", FirePage.fire.bind(pot)]])
	for ticket in [0, 23]:
		out.append_array([["pass", PassPage.page.bind(ticket)], ["pass", PlatePage.make.bind("parmy")]])
	out.append_array(Evenings.DAYS.values().map(func(day): return ["radio", RadioPage.page.bind(day.radio)]))
	return out

func place_of(station: String, view: Dictionary) -> Rect2:
	return Rect2(Layout.BENCH_AREA) if station == Stations.BUILD_AREA else Stations.places(view)[station]

func test_every_strip_fits_wherever_i_stand(t):
	await tree.process_frame
	for window in WINDOWS:
		tree.root.size = window
		await tree.process_frame
		var screen := tree.root.get_visible_rect().size
		t.ok((screen - WINDOWS[window]).abs() < Vector2.ONE, "%s is laid out as expected" % screen)
		var root := Control.new()
		tree.root.add_child(root)
		root.size = screen
		var hud := Hud.new()
		var ticket := TicketNote.new(hud)
		var radio := RadioNote.new()
		var ready := ReadyNote.new(func(_deed): pass)
		for note in [hud, ticket, radio, ready]:
			root.add_child(note)
			note.size = screen
		var music := Rect2(screen.x - 60.0, 6.0, 54.0, 54.0)
		var serving := full_view("dusk", 3)
		give_plate(serving, 89)
		for view in [longest(), full_view("dusk", 3), serving, full_view(), view_in("pause")]:
			view.money = 9999
			for i in 5:
				view.players["Somebody %d" % i] = {"badge": "cook", "holding": null, "ready": i < 2, "connected": true}
			hud.show_view(view, "Sam")
			ticket.show_ticket(view, 23)
			radio.show_view(view)
			ready.show_view(view, "Sam")
			var edges := [hud, ticket, radio, ready].map(func(note): return note.covers()).filter(func(rect): return rect.has_area()) + [music]
			for i in edges.size():
				t.ok(Rect2(Vector2.ZERO, screen).encloses(edges[i]), "%s is on the screen" % edges[i])
				for j in i:
					t.ok(not edges[i].intersects(edges[j]), "%s and %s are apart" % [edges[i], edges[j]])
			for one in strips():
				var station: String = one[0]
				var strip := Strip.new(one[1])
				strip.tickets = {21: [{"name": "Somebody 1", "color": Color.RED}, {"name": "Somebody 2", "color": Color.BLUE}]}
				root.add_child(strip)
				strip.show_view(view, "Sam")
				if strip.title() == "":
					strip.free()
					continue
				for me in standing_spots(view, place_of(station, view)):
					var feet := on_screen(Vector3(me.x, 0.0, me.y), me, screen, window.y)
					var head := on_screen(Vector3(me.x, 1.75, me.y), me, screen, window.y)
					var body := Rect2(head.x - 20.0, head.y, 40.0, feet.y - head.y)
					var above := on_screen(StationTops.above(station, view, {}, me), me, screen, window.y)
					var clear := edges + [body]
					for i in maxi(strip.items().size(), 1):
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
		check_rooms(t, Strip.lay_out(range(CRATES).map(func(_i): return {"group": ""}), {}, each), 2, each)

# Plates, dishes and the bell on one line, and tickets on their own.
func test_groups_sit_apart_and_say_when_there_are_more(t):
	var groups := ["plates", "plates", "dishes", "dishes", "bell", "tickets", "tickets"].map(func(group): return {"group": group})
	for each in [3.0, 2.0]:
		var laid_out := Strip.lay_out(groups, {"plates": 2, "tickets": 5}, each)
		check_rooms(t, laid_out, 2, each)
		var rooms: Array[Rect2] = laid_out.cells
		t.ok(rooms[3].position.x - rooms[2].end.x < rooms[4].position.x - rooms[3].end.x, "a gap between kinds")
		t.ok(rooms[5].position.y > rooms[4].end.y and rooms[5].position.x == rooms[0].position.x, "tickets start a line")
		t.eq(laid_out.more.map(func(one): return one.words), ["+2", "+5"], "how many didn't fit")
		for sign in laid_out.more:
			t.ok(Rect2(Vector2.ZERO, laid_out.size).encloses(Rect2(sign.at, Vector2.ZERO).grow(6.0)), "%s is inside" % sign)
			t.ok(rooms.all(func(room): return not room.has_point(sign.at)), "and not on an icon")

func check_rooms(t, laid_out: Dictionary, lines: int, each: float) -> void:
	var rooms: Array[Rect2] = laid_out.cells
	t.near(laid_out.size.y, (lines * Strip.CELL + 3.0) * each, "%d lines high" % lines)
	for i in rooms.size():
		t.ok(Rect2(Vector2.ZERO, laid_out.size).encloses(rooms[i]), "%d is inside" % i)
		for j in i:
			t.ok(not rooms[i].intersects(rooms[j]), "%d and %d are apart" % [i, j])
