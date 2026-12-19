extends RefCounted

const SPOTS: Array[Vector2] = [Vector2(0, 0), Vector2(87, 67), Vector2(10, -8), Vector2(43.5, 32.25)]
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
	t.ok(tile >= 5, "big enough to tell things apart, got %d" % tile)
	var room := MapView.layout(SMALLEST)
	t.eq(room.tile, tile, "the same tile size")
	var window := Rect2(Vector2.ZERO, SMALLEST)
	# As the window has it, and with words as big as they go there.
	for scale in [-1.0, 1.0]:
		var at := MapView.layout(SMALLEST, scale)
		t.ok(at.tile >= 5, "at least 5 at scale %s, got %d" % [scale, at.tile])
		t.ok(window.encloses(at.area), "inside the window: %s" % at.area)
		t.ok(window.encloses(at.key), "the key is inside the window: %s" % at.key)
		t.ok(not at.area.intersects(at.key), "clear of the key's corner at scale %s" % scale)
		t.ok(at.area.size.is_equal_approx(MapView.AREA.size * at.tile), "the whole plot, road and strip")
	# Opened anywhere, the whole of it is on screen whichever way I'm standing.
	for spot in [Plot.START, Vector2(0, -8), Vector2(Plot.SIZE) - Vector2.ONE]:
		var map := _map()
		map.fit_to(SMALLEST, spot)
		var corners := Rect2(map.to_window(MapView.AREA.end), MapView.AREA.size * map.tile)
		# Centring can round half a pixel either way.
		t.ok(corners.size.is_equal_approx(room.area.size) and corners.position.distance_to(room.area.position) <= 1.0, "fitted from %s" % spot)
		map.free()
	t.ok(MapView.fit_tile(Vector2i(300, 200)) >= MapView.SMALLEST_TILE, "never less than the smallest")


func test_whole_plot_fits_a_full_hd_window(t):
	var size := Vector2i(1920, 1080)
	var window := Rect2(Vector2.ZERO, size)
	for scale in [-1.0, 1.0]:
		var at := MapView.layout(size, scale)
		t.ok(window.encloses(at.area), "inside the window: %s" % at.area)
		t.ok(not at.area.intersects(at.key), "clear of the key's corner at scale %s" % scale)
	for spot in [Plot.START, Vector2(0, -8), Vector2(Plot.SIZE) - Vector2.ONE]:
		var map := _map(size)
		map.fit_to(size, spot)
		var corners := Rect2(map.to_window(MapView.AREA.end), MapView.AREA.size * map.tile)
		var whole: Rect2 = MapView.layout(size).area
		# Centring can round half a pixel either way.
		t.ok(corners.size.is_equal_approx(whole.size) and corners.position.distance_to(whole.position) <= 1.0, "the whole of it, from %s: %s, not %s" % [spot, corners, whole])
		map.free()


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
	# Jo's shapes are made, so Jo's seen as soon as Jo's here.
	PersonLook.body(land.state.people.Jo.look)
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


# Falling asleep, a chat or the morning card all need me, so the map gets out of the way.
func test_map_closes_when_i_am_needed(t):
	var tree: SceneTree = Engine.get_main_loop()
	var land := Homestead.start(7)
	land.arrive("Sam", Looks.clean({"name": "Sam"}))
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = "Sam"
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	# The tree only gets going after the first frame.
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	for frame in 2:
		await tree.process_frame
	var needs := {
		"falling asleep": func(): land.state.people.Sam.asleep = true,
		"a chat": func(): main.start_talk(Chats.BY_MOOD.values()[0]),
		"the morning card": func():
			land.end_day()
			for change in land.take_changes():
				Session.changed.emit(change),
	}
	var undo := {
		"falling asleep": func(): land.state.people.Sam.asleep = false,
		"a chat": main.end_talk,
		# The morning waits until someone starts the day.
		"the morning card": func():
			land.stand("Sam", Plot.START)
			land.change({"do": "called", "name": "Test Stop"})
			land.request("Sam", "start_day", {})
			for change in land.take_changes():
				Session.changed.emit(change),
	}
	for need in needs:
		main.toggle_map()
		await tree.process_frame
		t.ok(main.map.visible, "open before %s" % need)
		needs[need].call()
		for frame in 2:
			await tree.process_frame
		t.ok(not main.map.visible, "closed by %s" % need)
		undo[need].call()
		await tree.process_frame
	# Turning glides round, partway between for a while, and a second press while it's going turns on again after.
	var camera: Camera3D = main.screen._camera
	main.turn_camera(1)
	main.turn_camera(1)
	var was_between := false
	var seen_turns := []
	for frame in 600:
		await tree.process_frame
		was_between = was_between or not (camera.basis.is_equal_approx(Iso.camera_basis_at(0)) or camera.basis.is_equal_approx(Iso.camera_basis_at(1)))
		if seen_turns.is_empty() or seen_turns[-1] != Iso.turn:
			seen_turns.append(Iso.turn)
		if not main._is_turning:
			break
	t.ok(was_between, "partway round on the way")
	t.eq(seen_turns, [0, 1, 2], "an eighth of a turn at a time")
	t.ok(camera.basis.is_equal_approx(Iso.camera_basis(2)), "and the whole way there")
	t.eq(ViewSettings.load_turn(main.settings_path), 2, "kept for next time")
	main.turn_camera(-1)
	main.turn_camera(-1)
	main.turn_camera(-1)
	for frame in 900:
		await tree.process_frame
		if not main._is_turning:
			break
	t.eq(Iso.turn, 7, "the other way, round past 0")
	# Pressed quickly five times, it goes round five eighths, half a turn and one more.
	for press in 5:
		main.turn_camera(1)
	for frame in 1500:
		await tree.process_frame
		if not main._is_turning:
			break
	t.eq(Iso.turn, 4, "five presses go five eighths round")
	main.free()
	DirAccess.remove_absolute("user://test_view.cfg")
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


# A right click on the map clears the plan it's on: a planned build first, then a wall whose line it's on, then a floor.
func test_finding_a_plan_on_the_map(t):
	var cell := Vector2i(10, 10)
	var wall := Edges.between(cell, cell + Vector2i.RIGHT)
	var state := {"wanted": {5: {"what": "bench", "cell": Vector2i(20, 20), "turn": 0, "by": "Sam"}},
		"plans": {Edges.of_cell(cell): {"what": "timber_floor", "by": "Jo"}, wall: {"what": "timber_wall", "by": "Jo"}},
		"wild": {}, "floors": {}, "soil": {}, "walls": {}, "builds": {}}
	t.eq(MapView.plan_at(state, Vector2(21.5, 20.5)), {"want": 5}, "the bench's second tile")
	t.eq(MapView.plan_at(state, Vector2(10.95, 10.5)), {"piece": wall}, "on the wall's line")
	t.eq(MapView.plan_at(state, Vector2(10.4, 10.5)), {"piece": Edges.of_cell(cell)}, "the floor, away from the wall")
	t.eq(MapView.plan_at(state, Vector2(30.5, 30.5)), {}, "nothing")
	t.eq(MapView.plan_at(state, Vector2(21.5, 20.5), "Jo"), {}, "Sam's bench isn't Jo's")
	t.eq(MapView.plan_at(state, Vector2(10.95, 10.5), "Sam"), {}, "Jo's wall isn't Sam's")
	t.eq(MapView.plan_at(state, Vector2(10.95, 10.5), "Jo"), {"piece": wall}, "Jo's own wall")
	state.wanted[6] = {"what": "bench", "cell": Vector2i(10, 10), "turn": 0, "by": "Sam"}
	t.eq(MapView.plan_at(state, Vector2(10.4, 10.5), "Jo"), {"piece": Edges.of_cell(cell)}, "Jo's floor under Sam's bench")
	state.wanted.erase(6)
	t.ok(MapView.is_on_something(state, Vector2(10.4, 10.5)), "a plan is something")
	t.ok(not MapView.is_on_something(state, Vector2(30.5, 30.5)), "grass isn't")


# From the map, whatever's placed is only ever a plan: in reach or not, and with what it takes or without.
func test_the_map_never_asks_anything(t):
	var tree: SceneTree = Engine.get_main_loop()
	var land := Homestead.start(7)
	land.arrive("Sam", Looks.clean({"name": "Sam"}))
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = "Sam"
	Session.world = land
	land.change({"do": "plans", "what": "timber_floor", "by": "Sam", "list": [Edges.of_cell(Vector2i(Plot.START) + Vector2i(3, 0))]})
	land.take_changes()
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	await tree.process_frame
	var asked := []
	var hear := func(action, _why): asked.append(action)
	Session.answered.connect(hear)
	main.toggle_map()
	await tree.process_frame
	t.ok(main.map.visible, "open")
	t.ok("B for build mode" in MapView.key(), "and says where building is")
	# On the plan and on bare ground: nothing's asked, nothing's picked up, and nothing's cleared.
	for spot in [Vector2(Plot.START) + Vector2(3.5, 0.5), Vector2(Plot.START) + Vector2(-1.5, 1.5)]:
		main._pointer = _screen_spot(main.map, spot)
		t.ok(main.map.on_ground(main._pointer).distance_to(spot) < 0.5, "pointing at %s" % spot)
		for button in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			for is_down in [true, false]:
				var event := InputEventMouseButton.new()
				event.button_index = button
				event.pressed = is_down
				event.position = main._pointer
				main.map._gui_input(event)
				main._unhandled_input(event)
				await tree.process_frame
	t.eq(asked, [], "nothing asked")
	t.eq(main.hands.mode, "", "nothing picked")
	t.eq(land.state.plans.size(), 1, "the plan's still there")
	Session.answered.disconnect(hear)
	main.free()
	DirAccess.remove_absolute("user://test_view.cfg")
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


# Where on the screen the map shows this spot, near enough.
func _screen_spot(map: MapView, spot: Vector2) -> Vector2:
	var best := Vector2.ZERO
	var size := map.get_viewport().get_visible_rect().size
	for x in range(0, int(size.x), 3):
		for y in range(0, int(size.y), 3):
			if map.on_ground(Vector2(x, y)).distance_to(spot) < map.on_ground(best).distance_to(spot):
				best = Vector2(x, y)
	return best


# A car park on the land and across the roadside, drawn with nothing going wrong.
func test_the_map_draws_a_car_park(t):
	var tree: SceneTree = Engine.get_main_loop()
	var land := Homestead.start(7)
	for y in range(-2, 16):
		for x in range(20, 26):
			land.change({"do": "build", "id": land.state.next_id, "build": {"what": "driveway", "cell": Vector2i(x, y), "turn": 0, "left": 0}})
	for y in range(10, 16):
		for x in range(10, 20):
			land.change({"do": "build", "id": land.state.next_id, "build": {"what": "driveway", "cell": Vector2i(x, y), "turn": 0, "left": 0}})
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "car_space", "cell": Vector2i(12, 12), "turn": 0, "left": 0}})
	land.change({"do": "wanted", "id": land.state.next_id, "want": {"what": "driveway", "cell": Vector2i(30, 30), "turn": 0, "by": "Sam"}})
	var was := [Session.state, Session.me]
	Session.state = land.state
	Session.me = "Sam"
	var map := _map()
	tree.root.add_child(map)
	map.open(Plot.START)
	await tree.process_frame
	await tree.process_frame
	t.ok(not map._under_drawn.is_empty(), "the ground was drawn")
	map.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
