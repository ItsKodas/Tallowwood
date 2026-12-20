extends "res://tests/helper.gd"

# F at storage: a tap opens what I'm facing, and holding it puts things in.


# A crate just ahead of me, with wood in, and 12 wood in my hand.
func _crate(land: Homestead, main: Main, what := "crate") -> int:
	var id: int = land.state.next_id
	var cell := Vector2i(Plot.START.floor()) + Vector2i(1, 0)
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0, "slots": Bag.empty(Things.BUILDS[what].slots)}
	build.slots[0] = {"item": "wood", "count": 2}
	land.change({"do": "build", "id": id, "build": build})
	_tell(land)
	main.folks.facing = 0.0
	return id


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _f(main: Main, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_F
	event.pressed = down
	if down:
		main._hear_key(event)
	else:
		main._input(event)


# Held for this long, in frames of a twentieth of a second.
func _hold(main: Main, seconds: float) -> void:
	for i in roundi(seconds / 0.05):
		main._keep_holding_f(0.05)


func _wood(land: Homestead, id: int) -> int:
	return Bag.count(land.state.builds[id].slots, "wood")


func test_a_tap_opens_what_im_facing(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, main)
	await tree.process_frame
	t.eq(main.hands.usable(), id, "facing it")
	t.eq(main._what_now().slice(0, 4), [{"key": "F"}, {"words": "Open"}, {"key": "Hold F"}, {"words": "Put in what matches"}], "the hint says so")
	_f(main, true)
	await tree.process_frame
	_f(main, false)
	_tell(land)
	t.ok(main.panel is StoragePanel and main.panel.id == id, "it opens")
	t.eq(_wood(land, id), 2, "and nothing went in")
	_f(main, true)
	_f(main, false)
	t.eq(main.panel, null, "a tap closes it")
	await _end(tree, main, started[2])


func test_holding_puts_in_what_matches(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, main)
	await tree.process_frame
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS * 0.5)
	t.eq([main.hold_ring.share, HoldRing.lit(main.hold_ring.share)], [0.5, 6], "the ring's half full")
	t.eq(_wood(land, id), 2, "nothing yet")
	_hold(main, Main.HOLD_F_SECONDS * 0.6)
	_tell(land)
	t.eq([_wood(land, id), main.hold_ring.share, main.panel], [14, -1.0, null], "it all goes in, and it stays shut")
	_f(main, false)
	t.eq(main.panel, null, "letting go after does nothing")
	await _end(tree, main, started[2])


func test_holding_with_it_open(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, main)
	main.open_build(id)
	await tree.process_frame
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS * 0.5)
	var button: Rect2 = main.panel._hold_button.get_global_rect()
	var ring := Rect2(main.hold_ring.at, Vector2.ZERO).grow(HoldRing.RADIUS + HoldRing.DOT)
	_ring_is_clear(t, main, "crate")
	_hold(main, Main.HOLD_F_SECONDS)
	_tell(land)
	t.eq([_wood(land, id), main.panel is StoragePanel], [14, true], "it goes in, and stays open")
	await _end(tree, main, started[2])


# Clear of everything on the panel, in line with the button that does the same, and on the screen.
func _ring_is_clear(t, main: Main, what: String) -> void:
	var button: Rect2 = main.panel._hold_button.get_global_rect()
	var ring := Rect2(main.hold_ring.at, Vector2.ZERO).grow(HoldRing.RADIUS + HoldRing.DOT)
	t.ok(main.get_viewport_rect().encloses(ring), "%s: on the screen" % what)
	t.ok(absf(main.hold_ring.at.y - button.get_center().y) < 1.0, "%s: in line with the button that does the same" % what)
	for other in main.panel.find_children("*", "ChunkyButton", true, false):
		t.ok(not other.get_global_rect().intersects(ring), "%s: clear of every button: %s" % [what, other.parts])
	for words in main.panel.find_children("*", "PixelLabel", true, false):
		t.ok(not words.is_visible_in_tree() or not words.get_global_rect().intersects(ring), "%s: clear of any words: %s" % [what, words.text])


func test_the_ring_fits_every_panel_in_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var root := main.get_window()
	var was := [root.size, root.content_scale_size]
	root.size = Vector2i(UiSize.LEAST_ROOM)
	root.content_scale_size = Vector2i(UiSize.LEAST_ROOM)
	main.ui._fit()
	for what in ["crate", "shelves", "wood_stockpile", "pallet"]:
		var id := _crate(land, main, what)
		main.open_build(id)
		await tree.process_frame
		await tree.process_frame
		main.f_hold = {"id": id, "held": 0.0, "in_panel": true}
		main._keep_holding_f(0.1)
		_ring_is_clear(t, main, what)
		main._call_off_f()
		main.close_panel()
		land.change({"do": "build", "id": id, "build": null})
		_tell(land)
	root.size = was[0]
	root.content_scale_size = was[1]
	main.ui._fit()
	await _end(tree, main, started[2])


func test_leaving_the_window_calls_it_off(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, main)
	await tree.process_frame
	_f(main, true)
	main._keep_holding_f(0.1)
	main._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_hold(main, Main.HOLD_F_SECONDS)
	_tell(land)
	t.eq([_wood(land, id), main.f_hold, main.hold_ring.share], [2, {}, -1.0], "nothing goes in")
	_f(main, false)
	t.eq(main.panel, null, "and coming back doesn't open it")
	await _end(tree, main, started[2])


func test_a_slow_frame_keeps_a_tap_a_tap(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, main)
	await tree.process_frame
	_f(main, true)
	main._keep_holding_f(2.0) # One slow frame.
	_f(main, false)
	_tell(land)
	t.eq([_wood(land, id), main.panel is StoragePanel], [2, true], "it opens, and nothing went in")
	await _end(tree, main, started[2])


func test_a_fridge_says_what_f_does(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, main, "fridge")
	land.state.builds[id].slots[0] = null
	await tree.process_frame
	t.eq(main.hands.usable(), id, "facing it")
	t.ok({"words": "Open"} in main._what_now() and not {"words": "Click to take a plate"} in main._what_now(), "an empty fridge reads like a crate: %s" % [main._what_now()])
	land.state.builds[id].slots[0] = {"item": "garden_salad", "count": 1}
	t.eq(main._what_now().slice(0, 1), [{"words": "Click to take a plate"}], "with a dish in, it's for plates")
	await _end(tree, main, started[2])


func test_walking_away_calls_it_off(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, main)
	await tree.process_frame
	_f(main, true)
	main._keep_holding_f(0.1)
	land.stand(SAM, Plot.START - Vector2(3.0, 0.0))
	main.folks.spot = Plot.START - Vector2(3.0, 0.0)
	t.eq(main.hands.usable(), 0, "out of reach")
	_hold(main, Main.HOLD_F_SECONDS)
	_tell(land)
	t.eq([_wood(land, id), main.f_hold, main.hold_ring.share], [2, {}, -1.0], "")
	_f(main, false)
	t.eq(main.panel, null, "and letting go doesn't open it")
	await _end(tree, main, started[2])


func test_holding_unpacks_a_pallet(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, main, "pallet")
	await tree.process_frame
	t.eq(main.hands.usable(), id, "facing it")
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq([main.panel, land.state.builds.has(id)], [null, false], "everything's taken, so it's gone")
	await _end(tree, main, started[2])


func test_a_pile_is_still_picked_up(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var main: Main = started[1]
	t.eq([Main._can_hold_f_at({"what": "crate", "slots": []}), Main._can_hold_f_at({"what": "pallet", "slots": []})], [true, true], "storage and pallets hold")
	for what in Things.BUILDS:
		if Things.is_pile(what):
			t.ok(not Main._can_hold_f_at({"what": what, "slots": []}), what)
	await _end(tree, main, started[2])


# Storage a few tiles off, with one of something in.
func _storage_at(land: Homestead, cell: Vector2i, item: String, what := "crate") -> int:
	var id: int = land.state.next_id
	var build := {"what": what, "cell": cell, "turn": 0, "left": 0, "slots": Bag.empty(Things.BUILDS[what].slots)}
	if item != "":
		build.slots[0] = {"item": item, "count": 1}
	land.change({"do": "build", "id": id, "build": build})
	_tell(land)
	return id


func _carrying(land: Homestead, item: String) -> int:
	var person: Dictionary = land.state.people[SAM]
	return Bag.count(person.bar, item) + Bag.count(person.pack, item)


func test_keeping_hold_carries_on_to_the_next_storage(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var first := _crate(land, main)
	var start := Vector2i(Plot.START.floor())
	var stone := _storage_at(land, start + Vector2i(0, 4), "stone")
	var gravel := _storage_at(land, start + Vector2i(-6, 0), "gravel")
	var nothing := _storage_at(land, start + Vector2i(0, -3), "flowers")
	var too_far := _storage_at(land, start + Vector2i(13, 0), "stone")
	await tree.process_frame
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq([_wood(land, first), _carrying(land, "wood")], [14, 0], "the one I'm at first")
	t.eq(main.f_hold.get("id"), stone, "then the closest with a match")
	t.ok(main.hold_ring.share < 0.5, "with the ring starting again: %s" % main.hold_ring.share)
	_hold(main, Main.HOLD_F_SECONDS * 0.5)
	t.ok(main.hold_ring.share > 0.4, "over it")
	_hold(main, Main.HOLD_F_SECONDS * 0.6)
	_tell(land)
	t.eq([Bag.count(land.state.builds[stone].slots, "stone"), _carrying(land, "stone")], [5, 0], "")
	t.eq(main.f_hold.get("id"), gravel, "then the next, from the backpack too")
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq([Bag.count(land.state.builds[gravel].slots, "gravel"), _carrying(land, "gravel")], [4, 0], "")
	t.eq([main.f_hold, main.hold_ring.share], [{}, -1.0], "and that's all that matches nearby")
	t.eq(Bag.count(land.state.builds[too_far].slots, "stone"), 1, "not the far one")
	t.eq(Bag.count(land.state.builds[nothing].slots, "flowers"), 1, "")
	_f(main, false)
	t.eq(main.panel, null, "letting go after does nothing")
	await _end(tree, main, started[2])


func test_nothing_matching_where_i_am_goes_straight_on(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var first := _crate(land, main)
	land.set_build(first, {"slots": Bag.empty(4)})
	_tell(land)
	var stone := _storage_at(land, Vector2i(Plot.START.floor()) + Vector2i(0, 4), "stone")
	await tree.process_frame
	var before: Array = main.around.news.showing()
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq(Bag.count(land.state.builds[first].slots, "wood"), 0, "nothing went in")
	t.eq(main.f_hold.get("id"), stone, "on to one that matches")
	t.eq(main.around.news.showing(), before, "without a warning")
	await _end(tree, main, started[2])


func test_letting_go_partway_stops_it(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_crate(land, main)
	var stone := _storage_at(land, Vector2i(Plot.START.floor()) + Vector2i(0, 4), "stone")
	await tree.process_frame
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	_hold(main, Main.HOLD_F_SECONDS * 0.5)
	_f(main, false)
	_tell(land)
	t.eq([main.f_hold, main.hold_ring.share, main.panel], [{}, -1.0, null], "it stops, and nothing opens")
	t.eq(Bag.count(land.state.builds[stone].slots, "stone"), 1, "nothing went in there")
	await _end(tree, main, started[2])


func test_storage_open_carries_on_too(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var first := _crate(land, main)
	var stone := _storage_at(land, Vector2i(Plot.START.floor()) + Vector2i(0, 4), "stone")
	await tree.process_frame
	main.open_build(first, Things.STACK)
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq(main.f_hold.get("id"), stone, "on to the next")
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq(Bag.count(land.state.builds[stone].slots, "stone"), 5, "")
	t.ok(main.panel is StoragePanel and main.panel.id == first, "the first one stays open")
	await _end(tree, main, started[2])


func test_walking_off_stops_carrying_on(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_crate(land, main)
	var stone := _storage_at(land, Vector2i(Plot.START.floor()) + Vector2i(0, 4), "stone")
	await tree.process_frame
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq(main.f_hold.get("id"), stone, "")
	main.folks.spot += Vector2(0.0, 1.0)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq([main.f_hold, Bag.count(land.state.builds[stone].slots, "stone")], [{}, 1], "it stops, with nothing put in")
	await _end(tree, main, started[2])


func test_storage_taken_down_on_the_way_is_passed_over(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_crate(land, main)
	var start := Vector2i(Plot.START.floor())
	var stone := _storage_at(land, start + Vector2i(0, 4), "stone")
	var more_stone := _storage_at(land, start + Vector2i(0, -5), "stone")
	await tree.process_frame
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq(main.f_hold.get("id"), stone, "")
	land.change({"do": "build", "id": stone, "build": null})
	_tell(land)
	_hold(main, 0.05)
	t.eq(main.f_hold.get("id"), more_stone, "on to the next one")
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq(Bag.count(land.state.builds[more_stone].slots, "stone"), 5, "")
	await _end(tree, main, started[2])


func test_a_stockpile_takes_all_of_its_kind(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var first := _crate(land, main)
	land.set_build(first, {"slots": [{"item": "flowers", "count": 1}, null, null, null]})
	_tell(land)
	var pile := _storage_at(land, Vector2i(Plot.START.floor()) + Vector2i(0, 4), "", "wood_stockpile")
	await tree.process_frame
	_f(main, true)
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq(main.f_hold.get("id"), pile, "an empty wood stockpile still counts")
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq([Bag.count(land.state.builds[pile].slots, "wood"), _carrying(land, "wood")], [12, 0], "")
	await _end(tree, main, started[2])


func test_a_late_answer_still_picks_the_right_next_one(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _begin(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var first := _crate(land, main)
	var start := Vector2i(Plot.START.floor())
	var wood := _storage_at(land, start + Vector2i(0, 4), "wood")
	var stone := _storage_at(land, start + Vector2i(0, -5), "stone")
	await tree.process_frame
	var before: Array = main.around.news.showing()
	_f(main, true)
	# The host's answers don't get here until the end.
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	t.eq(main.f_hold.get("id"), stone, "past the wood one, as the wood's already gone in")
	_hold(main, Main.HOLD_F_SECONDS + 0.1)
	_tell(land)
	t.eq([_wood(land, first), _wood(land, wood), Bag.count(land.state.builds[stone].slots, "stone")], [14, 1, 5], "")
	t.eq(main.around.news.showing(), before, "and nothing to say")
	await _end(tree, main, started[2])


func _begin(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": [{"item": "wood", "count": 12}, {"item": "stone", "count": 4}] + Bag.empty(Things.BAR - 2), "pack": [{"item": "gravel", "count": 3}, {"item": "day_pack", "count": 1}] + Bag.empty(6)})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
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
	main.get_window().size = Vector2i(1280, 720)
	await tree.process_frame
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]
