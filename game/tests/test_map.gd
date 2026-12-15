extends RefCounted

const SPOTS: Array[Vector2] = [Vector2(0, 0), Vector2(43, 33), Vector2(10, -8), Vector2(21.5, 16.25)]
const SMALLEST := Vector2i(1090, 617)


func _map(window := SMALLEST) -> MapView:
	var map := MapView.new()
	map.fit_to(window, Plot.START)
	return map


func test_map_and_ground_agree(t):
	var map := _map()
	for step in 3:
		t.eq(map.tile, MapView.fit_tile(SMALLEST) * (step + 1), "zoom step %d" % step)
		for spot in SPOTS:
			var back := map.to_ground(map.to_window(spot))
			t.ok(back.is_equal_approx(spot), "%s comes back at zoom %d, got %s" % [spot, step, back])
			var here := map.to_window(spot)
			t.ok(map.to_window(spot + Vector2(1, 0)).x < here.x, "x grows to the left at zoom %d" % step)
			t.ok(map.to_window(spot + Vector2(0, 1)).y < here.y, "y grows upwards at zoom %d" % step)
			t.ok(is_equal_approx(map.to_window(spot + Vector2(1, 0)).distance_to(here), map.tile), "a tile is tile pixels across")
		map.zoom(1)
	map.zoom(1)
	t.eq(map.tile, MapView.fit_tile(SMALLEST) * 3, "no closer than three steps")
	map.zoom(-5)
	t.eq(map.tile, MapView.fit_tile(SMALLEST), "no further out than the whole plot")
	map.free()


func test_whole_plot_fits_the_smallest_window(t):
	var tile := MapView.fit_tile(SMALLEST)
	t.ok(tile >= 8, "at least 8 pixels a tile, got %d" % tile)
	var room := MapView.layout(SMALLEST)
	t.eq(room.tile, tile, "the same tile size")
	var window := Rect2(Vector2.ZERO, SMALLEST)
	# As the window has it, and with words as big as they go there.
	for scale in [-1.0, 1.0]:
		var at := MapView.layout(SMALLEST, scale)
		t.ok(at.tile >= 8, "at least 8 at scale %s" % scale)
		t.ok(window.encloses(at.area), "inside the window: %s" % at.area)
		t.ok(window.encloses(at.key), "the key is inside the window: %s" % at.key)
		t.ok(not at.area.intersects(at.key), "clear of the key's corner at scale %s" % scale)
		t.ok(at.area.size.is_equal_approx(MapView.AREA.size * at.tile), "the whole plot, road and strip")
	# Opened at the start, the whole of it is on screen whichever way I'm standing.
	for spot in [Plot.START, Vector2(0, -8), Vector2(43, 33)]:
		var map := _map()
		map.fit_to(SMALLEST, spot)
		var corners := Rect2(map.to_window(MapView.AREA.end), MapView.AREA.size * map.tile)
		t.ok(corners.is_equal_approx(room.area), "fitted from %s" % spot)
		map.free()
	t.ok(MapView.fit_tile(Vector2i(300, 200)) >= 8, "never less than 8")


func test_the_map_never_turns(t):
	var map := _map()
	map.zoom(1)
	var seen := {}
	for turn in [0, 2]:
		Iso.turn = turn
		seen[turn] = SPOTS.map(map.to_window)
	Iso.turn = 0
	t.eq(seen[2], seen[0], "the same at turn 0 and turn 2")
	map.free()


# Tiles are whole pixels at every zoom, and panning keeps them so.
func test_tiles_stay_whole(t):
	var map := _map(Vector2i(1600, 900))
	for step in 3:
		map.pan(Vector2(7.4, -3.6))
		var corner := map.to_window(Vector2(5, 5))
		t.ok(corner.is_equal_approx(corner.round()), "whole pixels at zoom %d: %s" % [step, corner])
		map.zoom(1, Vector2(611.3, 402.7))
	map.free()


# A friend under a roof, or out of my sight while I'm indoors, isn't drawn in 3D but is still on the map.
func test_hidden_people_are_on_the_map(t):
	var land := Homestead.start(7)
	land.arrive("Jo", Looks.clean({"name": "Jo"}))
	var was_state := Session.state
	var was_me := Session.me
	Session.state = land.state
	Session.me = "Sam"
	var folks := Folks.new()
	folks.sees = func(_at: Vector2) -> bool: return false
	folks.change("Jo")
	t.eq(folks.all_places(), {}, "nowhere until Jo's been heard")
	folks.hear("Jo", {"position": Vector2(20.5, 7.5), "facing": 0.0, "held": "", "work": ""})
	folks.step(0.1)
	t.ok(not folks.places().has("Jo"), "not seen in 3D")
	t.eq(folks.all_places(), {"Jo": Vector2(20.5, 7.5)}, "but on the map")
	folks.free()
	Session.state = was_state
	Session.me = was_me
