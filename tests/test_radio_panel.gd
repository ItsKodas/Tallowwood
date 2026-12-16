extends RefCounted

# The radio's panel, and setting a radio down from the hotbar, in the whole scene as it's played.

const SAM := "Sam"
const JO := "Jo"
const SMALLEST := Vector2i(1090, 617)
# Beside where I stand, and a free tile a little further off.
const BESIDE := Vector2i(24, 4)
const FREE := Vector2i(25, 6)


func _start(tree: SceneTree) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	for id in land.state.builds.keys():
		land.change({"do": "build", "id": id, "build": null})
	land.state.wanted.clear()
	for cell in land.state.wild.keys():
		if Vector2(cell).distance_to(Plot.START) < 8.0:
			land.change({"do": "wild", "cell": cell, "what": ""})
	land.set_person(SAM, {"bar": Bag.empty(Things.BAR)})
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


# What the host has changed, told to everyone here.
func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _radio(land: Homestead, cell := BESIDE, more := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "wireless", "cell": cell, "turn": 0, "left": 0, "by": SAM}.merged(RadioDial.fields({})).merged(more, true)})
	_tell(land)
	return id


func _hold(land: Homestead, item: String) -> void:
	var bar := Bag.empty(Things.BAR)
	Bag.put(bar, item, 1)
	land.set_person(SAM, {"bar": bar})
	_tell(land)


# A click of the left button, with the mouse over this spot, through the hands as main passes it on.
func _click(main: Main, spot: Vector3) -> void:
	main._pointer = main.screen.on_screen(spot)
	main.hands.press(true)
	main.hands.step(0.016, main._pointer, true)
	main.hands.press(false)
	main.hands.step(0.016, main._pointer, true)


func _top_of(part: MeshInstance3D) -> Vector3:
	var box := part.global_transform * part.get_aabb()
	return Vector3(box.get_center().x, box.end.y, box.get_center().z)


# The radio's aerial reaches above the rest, so the top of it all is thin air.
func _middle_of(part: MeshInstance3D) -> Vector3:
	return (part.global_transform * part.get_aabb()).get_center()


func _tile(cell: Vector2i) -> Vector3:
	return Vector3(cell.x + 0.5, 0.0, cell.y + 0.5)


func _labels(under: Node) -> Array:
	var out := []
	for child in under.get_children():
		if child is PixelLabel:
			out.append(child)
		out += _labels(child)
	return out


func test_panel_tunes(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _radio(land)
	main.open_build(id)
	t.ok(main.panel is RadioPanel, "a radio opens its own panel")
	var panel: RadioPanel = main.panel
	t.eq(panel._station.text, "Triple J", "")
	panel._switch.pressed.emit()
	_tell(land)
	var radio: Dictionary = land.state.builds[id]
	t.eq([radio.is_on, radio.station, radio.volume, radio.tuned_by], [true, "triplej", RadioDial.VOLUME, SAM], "On turns it on")
	panel._next.pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].station, "doublej", "the next one along")
	t.eq(panel._station.text, "Double J", "")
	land.set_build(id, {"station": "triplej"})
	_tell(land)
	panel._back.pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].station, "game", "back from the first goes round to the last")
	t.eq(panel._station.text, "Game music", "")
	land.set_build(id, {"volume": 10})
	_tell(land)
	panel._louder.pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].volume, 10, "no louder than 10")
	panel._softer.pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].volume, 9, "")
	t.eq(panel._blocks.lit, 9, "")
	panel._switch.pressed.emit()
	_tell(land)
	t.eq([land.state.builds[id].is_on, land.state.builds[id].station, land.state.builds[id].volume], [false, "game", 9], "Off keeps the rest")
	t.ok(panel._tuned_by.modulate.a == 1.0 and panel._tuned_by.text == "Tuned by Sam", "who tuned it last: %s" % panel._tuned_by.text)
	t.eq(panel._no_signal.modulate.a, 0.0, "nothing says there's no signal yet")
	land.change({"do": "build", "id": id, "build": null})
	_tell(land)
	t.eq(main.panel, null, "it closes once the radio's gone")
	await _end(tree, main, started[2])


# A player who joined sees their press come back a little later. Two quick presses both count, and the first answer
# doesn't put the station back while the second is on its way.
func test_panel_keeps_quick_presses(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _radio(land)
	main.open_build(id)
	var panel: RadioPanel = main.panel
	var before: Dictionary = land.state.builds[id].duplicate(true)
	panel._next.pressed.emit()
	var first := land.take_changes()
	# Not here yet, as far as that player can see.
	land.state.builds[id] = before.duplicate(true)
	panel._next.pressed.emit()
	var second := land.take_changes()
	t.eq(land.state.builds[id].station, "unearthed", "the second press goes on from the first")
	land.state.builds[id] = before.duplicate(true)
	for change in first:
		Homestead.apply(land.state, change)
		Session.changed.emit(change)
	t.eq(panel._station.text, "Triple J Unearthed", "the first answer doesn't undo the second press")
	for change in second:
		Homestead.apply(land.state, change)
		Session.changed.emit(change)
	t.eq([land.state.builds[id].station, panel._station.text], ["unearthed", "Triple J Unearthed"], "")
	# Someone else tuning it shows straight away.
	land.set_build(id, {"station": "jazz", "tuned_by": JO})
	_tell(land)
	t.eq(panel._station.text, "ABC Jazz", "")
	t.eq(panel._tuned_by.text, "Tuned by Jo", "")
	# A press the host turns down doesn't leave the panel waiting for ever.
	land.stand(SAM, Vector2(2.5, 2.5))
	panel._next.pressed.emit()
	_tell(land)
	t.eq(land.state.builds[id].station, "jazz", "too far away to tune it")
	t.eq(panel._station.text, "ABC Jazz", "and the panel shows what it's really on")
	await _end(tree, main, started[2])


# The longest names fit on one line in the smallest window, and in one that's resized after it opens.
func test_panel_fits(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var window := main.get_window()
	var was := window.size
	var id := _radio(land)
	var status := [""]
	main._open(RadioPanel.new(id, func(_id: int) -> String: return status[0]))
	var panel: RadioPanel = main.panel
	await tree.process_frame
	await tree.process_frame
	var untuned := panel.size
	# Neither who tuned it nor the signal going makes it grow, so nothing jumps under the mouse.
	land.set_build(id, {"tuned_by": "Wilhelmina-Rose"})
	_tell(land)
	status[0] = "no_signal"
	await tree.process_frame
	await tree.process_frame
	t.eq(panel._no_signal.modulate.a, 1.0, "No signal shows")
	t.eq(panel.size, untuned, "the same size with who tuned it and No signal")
	for size in [Vector2i(1280, 720), SMALLEST]:
		window.size = size
		var widths := []
		for key in ["sunshine", "unearthed", "game"]:
			land.set_build(id, {"station": key})
			_tell(land)
			await tree.process_frame
			await tree.process_frame
			var room: Rect2 = panel.get_global_rect()
			var at := "%s on %dx%d" % [key, size.x, size.y]
			t.ok(Rect2(Vector2.ZERO, main.get_viewport_rect().size).encloses(room), "inside the window: %s in %s, %s" % [room, main.get_viewport_rect().size, at])
			for label: PixelLabel in _labels(panel):
				if not label.is_visible_in_tree():
					continue
				t.ok(room.encloses(label.get_global_rect()), "%s is inside, %s" % [label.text, at])
				if not label.can_trim:
					t.ok(Brush.words_size(label.text, -1.0, label.font_size).x <= label.size.x + 0.5, "%s on one line, %s" % [label.text, at])
			widths.append(room.size.x)
		t.eq(widths[1], widths[0], "the panel stays as wide whatever the station")
		t.eq(widths[2], widths[0], "")
		var with_it := panel.size
		status[0] = ""
		await tree.process_frame
		await tree.process_frame
		t.eq(panel._no_signal.modulate.a, 0.0, "")
		t.eq(panel.size, with_it, "the same size without No signal on %dx%d" % [size.x, size.y])
		status[0] = "no_signal"
	window.size = was
	await _end(tree, main, started[2])


func test_setting_down_from_hands(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	_click(main, _tile(FREE))
	_tell(land)
	var made: Array = land.state.builds.values().filter(func(build: Dictionary) -> bool: return build.what == "wireless")
	t.eq(made.size(), 1, "a radio")
	if made.size() == 1:
		t.eq([made[0].cell, made[0].left, made[0].station], [FREE, 0, RadioDial.FIRST], "finished, where I clicked")
	t.eq(Session.my_bar()[0], null, "out of my hands")
	main.hands.step(0.016, main._pointer, true)
	t.ok(not main.hands._ghost.visible, "nothing left to set down")
	# Over a crate, a click opens the crate instead.
	_hold(land, "wireless")
	var crate: int = land.state.next_id
	land.change({"do": "build", "id": crate, "build": {"what": "crate", "cell": Vector2i(23, 5), "turn": 0, "left": 0, "by": SAM, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	_tell(land)
	await tree.process_frame
	main.hands.step(0.016, main.screen.on_screen(_top_of(main._builds._drawn[crate].shape)), true)
	t.ok(not main.hands._ghost.visible, "no outline over the crate")
	_click(main, _top_of(main._builds._drawn[crate].shape))
	t.ok(main.panel is StoragePanel, "the crate opened")
	t.eq(Session.my_bar()[0], {"item": "wireless", "count": 1}, "still in my hands")
	main.close_panel()
	# Another slot puts it away.
	main.hands.step(0.016, main.screen.on_screen(_tile(FREE + Vector2i(0, 1))), true)
	t.ok(main.hands._ghost.visible, "the outline again")
	main.hands.pick_slot(1)
	main.hands.step(0.016, main.screen.on_screen(_tile(FREE + Vector2i(0, 1))), true)
	t.ok(not main.hands._ghost.visible, "gone with another slot")
	await _end(tree, main, started[2])


func test_using_a_radio_opens_the_panel(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _radio(land)
	var building := _radio(land, Vector2i(21, 6), {"left": 2})
	t.ok(Hands.can_use(land.state.builds[id]), "a finished radio")
	t.ok(not Hands.can_use(land.state.builds[building]), "not one still going up")
	await tree.process_frame
	_click(main, _middle_of(main._builds._drawn[id].shape))
	t.ok(main.panel is RadioPanel and main.panel.id == id, "a click opens its panel")
	t.eq(main._what_now(), [], "nothing to say with the panel open")
	main.close_panel()
	main.hands.step(0.016, main._pointer, true)
	t.eq(main._what_now(), [{"key": "F"}, {"words": "Tune the radio"}], "F tunes it from beside it")
	await _end(tree, main, started[2])


# It's made already, so setting it down takes no planks or glass, and is never only a plan.
func test_setting_down_needs_no_planks(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	t.ok(not Homestead.can_afford(land.state, SAM, Plot.START, "wireless"), "nothing to build one with")
	await tree.process_frame
	main._pointer = main.screen.on_screen(_tile(FREE))
	main.hands.step(0.016, main._pointer, true)
	t.ok(main.hands._ghost.visible, "the outline follows the pointer")
	t.eq(main.hands.why_not_set_down(), "", "")
	t.eq(main.hands._ghost_paint.get_shader_parameter("tint"), Color.WHITE, "and it's not red")
	t.ok(main.hands._ghost.material_override == main.hands._ghost_paint, "not drawn as a plan")
	t.eq(main._what_now()[0], {"words": "Click to set it down"}, "")
	_click(main, _tile(FREE))
	_tell(land)
	t.eq(land.state.wanted.size(), 0, "no plan")
	t.eq(land.state.builds.values().filter(func(build: Dictionary) -> bool: return build.what == "wireless").size(), 1, "set down")
	await _end(tree, main, started[2])


func _asked(into: Array) -> Callable:
	return func(action: String, _why: String) -> void: into.append(action)


func _unbuilt(land: Homestead, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": cell, "turn": 0, "left": 3, "by": SAM, "slots": Bag.empty(Things.BUILDS.crate.slots)}})
	_tell(land)
	return id


# The click that sets it down does nothing else, even with the button held a little: no swing at something nearby that's
# still going up.
func test_a_set_down_click_does_nothing_else(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var crate := _unbuilt(land, Vector2i(23, 5))
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	var asked := []
	var hear := _asked(asked)
	Session.answered.connect(hear)
	main._pointer = main.screen.on_screen(_tile(FREE))
	main.hands.press(true)
	for i in 4:
		main.hands.step(0.016, main._pointer, true)
		_tell(land)
	main.hands.press(false)
	for i in 60:
		main.hands.step(0.05, main._pointer, true)
		_tell(land)
	Session.answered.disconnect(hear)
	t.eq(asked, ["set_down"], "only set down")
	t.eq(land.state.builds[crate].left, 3, "the crate wasn't hammered")
	await _end(tree, main, started[2])


# With a radio in hand, what's still going up is built as it is with anything else in my hand.
func test_holding_a_radio_still_builds(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var crate := _unbuilt(land, BESIDE)
	_hold(land, "wireless")
	main.hands.pick_slot(0)
	await tree.process_frame
	var asked := []
	var hear := _asked(asked)
	Session.answered.connect(hear)
	main._pointer = main.screen.on_screen(_middle_of(main._builds._drawn[crate].shape))
	main.hands.step(0.016, main._pointer, true)
	t.ok(not main.hands._ghost.visible, "no outline over it")
	main.hands.press(true)
	for i in 40:
		main.hands.step(0.05, main._pointer, true)
		_tell(land)
	main.hands.press(false)
	main.hands.step(0.05, main._pointer, true)
	Session.answered.disconnect(hear)
	t.ok("hammer" in asked and not "set_down" in asked, "hammered it: %s" % [asked])
	t.ok(not land.state.builds.has(crate) or land.state.builds[crate].left < 3, "it went up")
	t.eq(Session.my_bar()[0], {"item": "wireless", "count": 1}, "still in my hands")
	await _end(tree, main, started[2])
