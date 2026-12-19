extends RefCounted

# Hanging strings of lights by clicking one hook and then the next, and in build mode picking them out to take down.

const SAM := "Sam"
# Where I stand, with the posts a few tiles round.
const HERE := Vector2(22.5, 4.5)


func _start(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, HERE)
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(HERE) < 12.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, "grass", 20)
	Bag.put(bar, "glass", 5)
	land.set_person(SAM, {"bar": bar})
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
	main._on_joined(HERE, 0.0)
	main.folks.spot = HERE
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.hands.stop()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _post(land: Homestead, at: Vector2) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": Plot.anywhere(Strings.POST, at, 0).merged({"left": 0, "by": SAM})})
	_tell(land)
	return id


func _point(main: Main, spot: Vector3) -> void:
	main._pointer = main.screen.on_screen(spot)
	main.hands.step(0.016, main._pointer, true)


func _top(at: Vector2) -> Vector3:
	return Vector3(at.x, Strings.HOOK_HIGH, at.y)


func _click(land: Homestead, main: Main, spot: Vector3, ctrl := false) -> void:
	main.hands.holds_start = func() -> bool: return ctrl
	_point(main, spot)
	main.hands.press(true)
	main.hands.step(0.016, main._pointer, true)
	main.hands.press(false)
	main.hands.step(0.016, main._pointer, true)
	_tell(land)


func _pairs(land: Homestead) -> Array:
	var out := []
	for string in land.state.strings.values():
		var pair := [string.from, string.to]
		pair.sort()
		out.append(pair)
	out.sort()
	return out


func test_click_click_keeps_going(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var a := _post(land, Vector2(20.5, 6.5))
	var b := _post(land, Vector2(23.5, 6.5))
	var c := _post(land, Vector2(23.5, 9.5))
	main.hands.start_hanging("string_lights")
	t.eq(main.hands.mode, Hands.HANGING, "")
	_point(main, _top(Vector2(20.5, 6.5)))
	t.eq(main.hands.hook_at_pointer(), a, "points at a post by its top")
	for at in [Vector2(20.5, 6.5), Vector2(23.5, 6.5), Vector2(23.5, 9.5)]:
		_click(land, main, _top(at))
	t.eq(_pairs(land), [[a, b], [b, c]], "")
	t.eq(main.hands.mode, Hands.HANGING, "still hanging")
	await _end(tree, main, started[2])


func test_ctrl_keeps_the_start(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var a := _post(land, Vector2(20.5, 6.5))
	var b := _post(land, Vector2(23.5, 6.5))
	var c := _post(land, Vector2(23.5, 9.5))
	main.hands.start_hanging("christmas_lights")
	_click(land, main, _top(Vector2(20.5, 6.5)))
	_click(land, main, _top(Vector2(23.5, 6.5)), true)
	_click(land, main, _top(Vector2(23.5, 9.5)), true)
	t.eq(_pairs(land), [[a, b], [a, c]], "a fan from the first")
	t.ok(land.state.strings.values().all(func(string): return string.what == "christmas_lights"), "")
	await _end(tree, main, started[2])


func test_a_wall_is_a_hook(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var edge := Edges.between(Vector2i(24, 6), Vector2i(25, 6))
	land.change({"do": "piece", "at": edge, "piece": {"what": "timber_wall", "drew": SAM, "built": SAM}})
	_tell(land)
	var a := _post(land, Vector2(20.5, 6.5))
	main.hands.start_hanging("string_lights")
	_click(land, main, _top(Vector2(20.5, 6.5)))
	var middle := Edges.middle(edge)
	_click(land, main, Vector3(middle.x, Strings.HOOK_HIGH, middle.y))
	t.eq(_pairs(land), [[a, edge]] if typeof(a) < typeof(edge) else [[edge, a]], "")
	await _end(tree, main, started[2])


func test_right_click_stops(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	main.hands.start_hanging("string_lights")
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	right.pressed = true
	main._unhandled_input(right)
	t.eq(main.hands.mode, "", "")
	await _end(tree, main, started[2])


func test_too_long_shows_why(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_post(land, Vector2(18.5, 4.5))
	_post(land, Vector2(27.5, 4.5))
	main.hands.start_hanging("string_lights")
	_click(land, main, _top(Vector2(18.5, 4.5)))
	_click(land, main, _top(Vector2(27.5, 4.5)))
	t.eq(main.hands.note, Strings.TOO_LONG, "")
	t.eq(land.state.strings.size(), 0, "nothing hung")
	await _end(tree, main, started[2])


func test_take_down_picks_the_string_in_the_middle_and_the_post_at_the_end(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var a := _post(land, Vector2(20.5, 6.5))
	var b := _post(land, Vector2(24.5, 6.5))
	land.change({"do": "string", "id": land.state.next_id, "string": {"what": "string_lights", "from": a, "to": b, "by": SAM}})
	_tell(land)
	var string: int = land.state.strings.keys()[0]
	main.hands.in_build = true
	var bulbs := Strings.bulbs(land.state, land.state.strings[string])
	_point(main, bulbs[bulbs.size() / 2])
	t.eq(main.hands.string_at_pointer(), string, "the middle")
	_point(main, _top(Vector2(24.5, 6.5)) + Vector3.DOWN * 0.5)
	t.eq(main.hands.string_at_pointer(), 0, "the post, by the end")
	_click(land, main, bulbs[bulbs.size() / 2])
	t.eq(main.hands.selection().get("strings"), [string], "picked out")
	main.hands.delete_selection()
	_tell(land)
	t.eq(land.state.strings.size(), 0, "taken down")
	t.eq(land.state.builds.has(a) and land.state.builds.has(b), true, "posts left standing")
	await _end(tree, main, started[2])


# A click on anything but a hook, a lantern post say, says what to click.
func test_a_click_on_no_hook_says_what_to_click(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var said := []
	main.hands.said.connect(func(text): said.append(text))
	main.hands.start_hanging("string_lights")
	_click(land, main, Vector3(21.5, 0.0, 7.5))
	t.eq(said, [Hands.HOOK_HINT], "")
	await _end(tree, main, started[2])


# A post too far off is still picked, and says so, rather than nothing happening.
func test_a_hook_too_far_says_so(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var near := _post(land, Vector2(24.5, 6.5))
	var far := _post(land, Vector2(31.5, 6.5))
	main.hands.start_hanging("string_lights")
	_click(land, main, _top(Vector2(24.5, 6.5)))
	_point(main, _top(Vector2(31.5, 6.5)))
	t.eq(main.hands.hook_at_pointer(), far, "")
	t.eq(main.hands.note, Homestead.TOO_FAR, "")
	t.eq(land.state.strings.size(), 0, "")
	await _end(tree, main, started[2])


# The first hook has to be in reach too.
func test_a_first_hook_too_far_says_so(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var said := []
	main.hands.said.connect(func(text): said.append(text))
	_post(land, Vector2(31.5, 6.5))
	main.hands.start_hanging("string_lights")
	_point(main, _top(Vector2(31.5, 6.5)))
	t.eq(main.hands.note, Homestead.TOO_FAR, "pointing")
	_click(land, main, _top(Vector2(31.5, 6.5)))
	t.eq([said, main.hands.is_hanging_from()], [[Homestead.TOO_FAR], false], "clicked")
	await _end(tree, main, started[2])


# A table or anything else under a string is picked to take down, not the string in front of it.
func test_a_build_under_a_string_wins(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var a := _post(land, Vector2(20.5, 6.5))
	var b := _post(land, Vector2(24.5, 6.5))
	land.change({"do": "string", "id": land.state.next_id, "string": {"what": "string_lights", "from": a, "to": b, "by": SAM}})
	_tell(land)
	var string: Dictionary = land.state.strings.values()[0]
	var bulbs := Strings.bulbs(land.state, string)
	main.hands.in_build = true
	_point(main, bulbs[bulbs.size() / 2])
	var behind := Vector2i(main.screen.on_ground(main._pointer).floor())
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "crate", "cell": behind, "turn": 0, "left": 0, "by": SAM, "slots": Bag.empty(Things.BUILDS.crate.get("slots", 6))}})
	_tell(land)
	await tree.process_frame
	_point(main, bulbs[bulbs.size() / 2])
	t.eq(main.hands.string_at_pointer(), 0, "the crate behind it")
	await _end(tree, main, started[2])


# A path or deck under a string never stands in its way: strings over paths are the usual thing.
func test_a_string_over_a_path_can_be_taken_down(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var a := _post(land, Vector2(20.5, 6.5))
	var b := _post(land, Vector2(24.5, 6.5))
	land.change({"do": "string", "id": land.state.next_id, "string": {"what": "string_lights", "from": a, "to": b, "by": SAM}})
	var string: int = land.state.next_id - 1
	for x in range(18, 27):
		for y in range(4, 12):
			land.change({"do": "build", "id": land.state.next_id, "build": {"what": "gravel_path", "cell": Vector2i(x, y), "turn": 0, "left": 0, "by": SAM}})
	_tell(land)
	await tree.process_frame
	main.hands.in_build = true
	var bulbs := Strings.bulbs(land.state, land.state.strings[string])
	for i in [2, bulbs.size() / 2, bulbs.size() - 3]:
		_point(main, bulbs[i])
		t.eq(main.hands.string_at_pointer(), string, "bulb %d" % i)
	# A parking bay put down under it afterwards doesn't hide it either.
	for id in land.state.builds.keys():
		if land.state.builds[id].what == "gravel_path":
			land.change({"do": "build", "id": id, "build": null})
	_point(main, bulbs[bulbs.size() / 2])
	var behind := Vector2i(main.screen.on_ground(main._pointer).floor())
	land.change({"do": "build", "id": land.state.next_id, "build": {"what": "parking_bay", "cell": behind - Vector2i(3, 0), "turn": 1, "left": 0, "by": SAM}})
	_tell(land)
	await tree.process_frame
	_point(main, bulbs[bulbs.size() / 2])
	t.ok(main.hands._build_at_pointer(func(_build): return true) != 0, "the bay is under the pointer")
	t.eq(main.hands.string_at_pointer(), string, "over a bay")
	await _end(tree, main, started[2])


# Backspace takes back the strings I've just hung, newest first, and the start goes back to where that one began.
func test_undo_takes_back_my_last_string(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var said := []
	main.hands.said.connect(func(text): said.append(text))
	var a := _post(land, Vector2(20.5, 6.5))
	var b := _post(land, Vector2(23.5, 6.5))
	var c := _post(land, Vector2(23.5, 9.5))
	main.hands.start_hanging("string_lights")
	for at in [Vector2(20.5, 6.5), Vector2(23.5, 6.5), Vector2(23.5, 9.5)]:
		_click(land, main, _top(at))
	var grass := Bag.count(land.state.people[SAM].bar, "grass")
	t.ok(main._what_now().any(func(part): return part.get("words", "") == "Undo"), "the hint says how")
	_key(land, main, KEY_BACKSPACE)
	t.eq([_pairs(land), main.hands.mode, main.hands.is_hanging_from()], [[[a, b]], Hands.HANGING, true], "one back")
	t.eq(Bag.count(land.state.people[SAM].bar, "grass"), grass + 2, "paid back")
	_click(land, main, _top(Vector2(23.5, 9.5)))
	t.eq(_pairs(land), [[a, b], [b, c]], "hangs again from b")
	_key(land, main, KEY_Z, true)
	_key(land, main, KEY_BACKSPACE)
	t.eq([_pairs(land), main.panel == null, main._to_bed == null], [[], true, true], "Ctrl+Z too, and it doesn't go to bed")
	_click(land, main, _top(Vector2(23.5, 9.5)))
	t.eq(_pairs(land), [[a, c]], "the start went back to a")
	await _end(tree, main, started[2])


# Only what I hung since I picked up the lights, and never a friend's.
func test_undo_leaves_others_strings(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var said := []
	main.hands.said.connect(func(text): said.append(text))
	var a := _post(land, Vector2(20.5, 6.5))
	var b := _post(land, Vector2(23.5, 6.5))
	land.change({"do": "string", "id": land.state.next_id, "string": {"what": "string_lights", "from": a, "to": b, "by": "Jo"}})
	land.change({"do": "hung", "by": "Jo", "id": land.state.next_id - 1})
	_tell(land)
	main.hands.start_hanging("string_lights")
	t.ok(not main._what_now().any(func(part): return part.get("words", "") == "Undo"), "nothing to undo yet")
	_key(land, main, KEY_BACKSPACE)
	t.eq([land.state.strings.size(), said], [1, [Hands.NOTHING_TO_UNDO]], "")
	await _end(tree, main, started[2])


# Taking one back that can't be, too far off or with no room for what comes back, changes nothing.
func test_an_undo_refused_changes_nothing(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var said := []
	main.hands.said.connect(func(text): said.append(text))
	var a := _post(land, Vector2(20.5, 6.5))
	var b := _post(land, Vector2(23.5, 6.5))
	var c := _post(land, Vector2(23.5, 9.5))
	main.hands.start_hanging("string_lights")
	for at in [Vector2(20.5, 6.5), Vector2(23.5, 6.5), Vector2(23.5, 9.5)]:
		_click(land, main, _top(at))
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	var pack: Array = land.state.people[SAM].pack.duplicate(true)
	var full := [Bag.empty(bar.size()), Bag.empty(pack.size())]
	for one in full:
		Bag.put(one, "boulder", 9999)
	land.set_person(SAM, {"bar": full[0], "pack": full[1]})
	_tell(land)
	_key(land, main, KEY_BACKSPACE)
	t.eq(_pairs(land), [[a, b], [b, c]], "no room")
	land.set_person(SAM, {"bar": bar, "pack": pack})
	land.stand(SAM, Vector2(22.5, 22.5))
	main.folks.spot = Vector2(22.5, 22.5)
	_tell(land)
	_key(land, main, KEY_BACKSPACE)
	t.eq([_pairs(land), said.back()], [[[a, b], [b, c]], Homestead.TOO_FAR], "too far")
	land.stand(SAM, HERE)
	main.folks.spot = HERE
	_tell(land)
	_key(land, main, KEY_BACKSPACE)
	t.eq(_pairs(land), [[a, b]], "the newest still comes back first")
	_click(land, main, _top(Vector2(23.5, 9.5)))
	t.eq(_pairs(land), [[a, b], [b, c]], "and the start went back to b, not before")
	await _end(tree, main, started[2])


# Ctrl+Z is undo to people: it never puts me to bed, hanging or not.
func test_ctrl_z_never_goes_to_bed(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_key(land, main, KEY_Z, true)
	t.eq([main.panel == null, main._to_bed == null], [true, true], "")
	await _end(tree, main, started[2])


func _key(land: Homestead, main: Main, key: Key, ctrl := false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.ctrl_pressed = ctrl
	event.pressed = true
	main._unhandled_input(event)
	main.hands.step(0.016, main._pointer, true)
	_tell(land)
