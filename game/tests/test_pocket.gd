extends RefCounted

# Tab shows me, my backpack and my phone together. P and every phone link open the same screen, and the column steps aside
# while the phone's sideways.

const SAM := "Sam"
const SMALLEST := Vector2i(1090, 617)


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
	# It's remembered while the game's open, so every test starts from the home screen.
	PhonePanel.last_app = PhonePanel.HOME
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.close_panel()
	main.queue_free()
	await tree.process_frame
	PhonePanel.last_app = PhonePanel.HOME
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _frames(tree: SceneTree, many := 2) -> void:
	for i in many:
		await tree.process_frame


# Through Main's own input, so the keys' actions fire.
func _press(main: Main, key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	main._unhandled_input(event)


# Long enough for the phone to finish turning, and for Main to place it after.
func _turned(tree: SceneTree) -> void:
	await tree.create_timer(PhonePanel.TURN_SECONDS + 0.1).timeout
	await _frames(tree)


func _lists(main: Main) -> Array:
	return main.drag.targets.map(func(one): return one.list)


func test_the_column_waits_for_the_turn(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	main.toggle_phone(PhonePanel.STORAGE)
	await _turned(tree)
	var pocket: PocketPanel = main.panel
	pocket.phone.go_home()
	t.ok(not pocket.pack_shows(), "not while it turns")
	await tree.process_frame
	t.eq([pocket.pack_shows(), pocket.column.visible], [false, false], "nor on the next frame")
	await _turned(tree)
	t.eq([pocket.pack_shows(), pocket.column.visible], [true, true], "once it's still")
	await _end(tree, main, started[2])


func test_tab_closes_it_sideways_too(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	_press(main, KEY_P)
	await _frames(tree)
	main.panel.phone.show_app(PhonePanel.STORAGE)
	await _frames(tree)
	t.ok(main.panel is PocketPanel and main.panel.is_sideways(), "sideways on Storage")
	_press(main, KEY_TAB)
	await _frames(tree)
	t.eq(main.panel, null, "Tab closes it")
	await _end(tree, main, started[2])


func test_tab_opens_both_upright(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	PhonePanel.last_app = PhonePanel.CONTACTS
	_press(main, KEY_TAB)
	await _frames(tree, 3)
	t.ok(main.panel is PocketPanel, "Tab shows the pocket")
	var pocket: PocketPanel = main.panel
	t.eq([pocket.column.visible, pocket.is_sideways(), pocket.phone.app], [true, false, PhonePanel.CONTACTS], "both, upright, on the last app")
	var column := pocket.column.get_global_rect()
	var phone := pocket.phone.get_global_rect()
	t.ok(column.end.x < phone.position.x, "the column's on the left: %s, %s" % [column, phone])
	t.ok(absf(column.position.y - phone.position.y) <= 1.0, "tops level: %s, %s" % [column.position.y, phone.position.y])
	_press(main, KEY_TAB)
	await _frames(tree)
	t.eq(main.panel, null, "Tab again closes it")
	await _end(tree, main, started[2])


func test_tab_after_storage_opens_home(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	_press(main, KEY_P)
	await _frames(tree)
	main.panel.phone.show_app(PhonePanel.STORAGE)
	await _frames(tree)
	_press(main, KEY_TAB)
	await _frames(tree)
	t.eq(main.panel, null, "closed")
	_press(main, KEY_TAB)
	await _frames(tree, 3)
	t.ok(main.panel is PocketPanel, "")
	t.eq([main.panel.phone.app, main.panel.column.visible], [PhonePanel.HOME, true], "home, with the backpack")
	await _end(tree, main, started[2])


func test_p_comes_back_where_i_left_it(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	_press(main, KEY_P)
	await _frames(tree)
	t.ok(main.panel is PocketPanel, "P opens the pocket")
	main.panel.phone.show_app(PhonePanel.STORAGE)
	await _frames(tree)
	_press(main, KEY_P)
	await _frames(tree)
	t.eq(main.panel, null, "P closes it")
	_press(main, KEY_P)
	await _frames(tree, 3)
	t.eq([main.panel.phone.app, main.panel.is_sideways(), main.panel.column.visible], [PhonePanel.STORAGE, true, false], "back on Storage, sideways, no column")
	main.hud.pages_pressed.emit()
	await _frames(tree)
	t.eq(main.panel, null, "the Phone button closes it")
	main.hud.pages_pressed.emit()
	await _frames(tree, 3)
	t.ok(main.panel is PocketPanel, "and opens it")
	t.eq([main.panel.phone.app, main.panel.is_sideways(), main.panel.column.visible], [PhonePanel.STORAGE, true, false], "where I left it")
	await _end(tree, main, started[2])


func test_going_home_brings_the_column_back(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	main.toggle_phone(PhonePanel.STORAGE)
	await _frames(tree, 3)
	var pocket: PocketPanel = main.panel
	t.eq(pocket.pack_shows(), false, "sideways, no backpack")
	t.ok(not "pack" in _lists(main) and not "back" in _lists(main), "nor drops into it: %s" % [_lists(main)])
	pocket.phone.go_home()
	await _turned(tree)
	t.eq(pocket.pack_shows(), true, "home, and it's back")
	t.ok("pack" in _lists(main) and "back" in _lists(main), "and takes drops: %s" % [_lists(main)])
	await _end(tree, main, started[2])


func test_shift_click_with_the_column_hidden(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.toggle_phone(PhonePanel.STORAGE)
	await _frames(tree, 3)
	main.hands.slot = 3
	var pack: Array = land.state.people[SAM].pack.duplicate(true)
	main.hud.bar.quick_clicked.emit(0)
	_tell(land)
	t.eq(land.state.people[SAM].pack, pack, "nothing's sent to a backpack I can't see")
	t.eq(main.hands.slot, 0, "the slot's picked, as a plain click would")
	await _end(tree, main, started[2])


func test_close_and_esc_close_everything(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	_press(main, KEY_TAB)
	await _frames(tree)
	main.panel.phone.close_button.pressed.emit()
	await _frames(tree)
	t.eq(main.panel, null, "Close shuts the lot")
	_press(main, KEY_TAB)
	await _frames(tree)
	t.ok(main.panel is PocketPanel, "")
	_press(main, KEY_ESCAPE)
	await _frames(tree)
	t.eq(main.panel, null, "so does Esc")
	await _end(tree, main, started[2])


func test_set_up_opens_storage_on_the_pocket(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(Plot.START) + Vector2i(1, 0), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	_tell(land)
	await _frames(tree)
	main._set_up(id)
	await _frames(tree)
	t.ok(main.panel is PocketPanel, "the pocket's open")
	t.eq(main.panel.phone.app, PhonePanel.STORAGE, "on Storage")
	t.eq(main.panel.phone.storage().picked_ids, [id], "with the crate picked")
	await _end(tree, main, started[2])


func test_fits_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var window := main.get_window()
	var was := window.size
	var steps_was := main.ui.steps
	land.set_person(SAM, {"back": "hiking_pack", "pack": range(16).map(func(_i): return {"item": "planks", "count": 20})})
	_tell(land)
	for size in [Vector2i(1280, 720), SMALLEST]:
		window.size = size
		# As small as words go, and as big as this window lets them.
		for steps in [0, 20]:
			main.ui.steps = steps
			main.ui._fit()
			await _frames(tree, 3)
			var at := "%dx%d at %d steps" % [size.x, size.y, steps]
			_press(main, KEY_TAB)
			await _frames(tree, 3)
			var room := Rect2(Vector2.ZERO, Vector2(main.get_viewport_rect().size.x, main.hud.top_of_bar()))
			t.ok(main.panel is PocketPanel and main.panel.column.visible, "both open, %s" % at)
			var shown: Rect2 = main.panel.shown_rect()
			t.ok(room.encloses(shown), "upright, above the hotbar: %s in %s, %s" % [shown, room, at])
			main.panel.phone.show_app(PhonePanel.STORAGE)
			await _turned(tree)
			shown = main.panel.shown_rect()
			t.ok(room.encloses(shown), "sideways, above the hotbar: %s in %s, %s" % [shown, room, at])
			t.ok(shown.position.y >= main.hud.corner().end.y - 0.5, "and under the clock: %s, %s" % [shown, at])
			main.close_panel()
	main.ui.steps = steps_was
	main.ui._fit()
	window.size = was
	await _end(tree, main, started[2])


func test_upright_never_covers_the_clock(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	var window := main.get_window()
	var was := window.size
	var steps_was := main.ui.steps
	for each in [[Vector2i(1280, 720), 0], [SMALLEST, 0], [SMALLEST, 20]]:
		window.size = each[0]
		main.ui.steps = each[1]
		main.ui._fit()
		await _frames(tree, 3)
		_press(main, KEY_TAB)
		await _frames(tree, 3)
		var at := "%dx%d at %d steps" % [each[0].x, each[0].y, each[1]]
		var shown: Rect2 = main.panel.shown_rect()
		var clock: Rect2 = main.hud.corner().grow(1.0)
		t.ok(main.panel is PocketPanel and main.panel.column.visible, "both open, %s" % at)
		t.ok(not shown.intersects(clock), "clear of the clock: %s, %s, %s" % [shown, clock, at])
		var room := Rect2(Vector2.ZERO, Vector2(main.get_viewport_rect().size.x, main.hud.top_of_bar()))
		t.ok(room.encloses(shown), "and above the hotbar: %s in %s, %s" % [shown, room, at])
		var tops: Array = [main.panel.column.get_global_rect().position.y, main.panel.phone.get_global_rect().position.y]
		t.ok(absf(tops[0] - tops[1]) <= 1.0, "tops level: %s, %s" % [tops, at])
		main.close_panel()
	main.ui.steps = steps_was
	main.ui._fit()
	window.size = was
	await _end(tree, main, started[2])


# Show me where is on Y's Staff tab now: it closes Y, not the pocket.
func test_picking_a_post_closes_it(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	main.open_business(BusinessPanel.STAFF)
	await _frames(tree)
	t.ok(main.panel is BusinessPanel and main.panel.tab == BusinessPanel.STAFF, "on Staff")
	main.panel.staff_tab.pick.emit("Ali")
	t.eq([main.panel, main._picking_post], [null, "Ali"], "closed, and picking Ali's post")
	await _end(tree, main, started[2])


# The phone's middle on screen. Its pivot is its middle, so its turn and its scale don't move it.
func _centre(pocket: PocketPanel) -> Vector2:
	return pocket.phone.get_global_transform() * (pocket.phone.size / 2.0)


# Every frame of a turn, until it's still: the phone's middle never jumps.
func _steps(tree: SceneTree, pocket: PocketPanel, from: Vector2) -> Array:
	var out := []
	var was := from
	for i in 60:
		await tree.process_frame
		var now := _centre(pocket)
		out.append(was.distance_to(now))
		was = now
		if pocket.phone._turned >= 1.0 and i > 1:
			break
	await tree.process_frame
	out.append(was.distance_to(_centre(pocket)))
	return out


func test_the_phone_turns_in_place(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	_press(main, KEY_TAB)
	await _frames(tree, 3)
	var pocket: PocketPanel = main.panel
	var start := _centre(pocket)
	pocket.phone.show_app(PhonePanel.STORAGE)
	var steps: Array = await _steps(tree, pocket, start)
	t.ok(steps[0] <= 40.0, "the first frame of the turn is where it was: %s" % [steps])
	t.ok(steps.all(func(step): return step <= 40.0), "and it glides to its place sideways: %s" % [steps])
	t.ok(pocket.is_sideways() and pocket.phone._turned >= 1.0, "sideways and still")
	start = _centre(pocket)
	pocket.phone.go_home()
	steps = await _steps(tree, pocket, start)
	t.ok(steps[0] <= 40.0, "going home, the first frame's where it was: %s" % [steps])
	t.ok(steps.all(func(step): return step <= 40.0), "and it glides back upright: %s" % [steps])
	await _end(tree, main, started[2])


# Turning sideways in the middle of a drag out of my backpack: the drag's dropped, nothing moves, and the hidden backpack
# takes no drops.
func test_turning_mid_drag_drops_the_drag(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	_press(main, KEY_TAB)
	await _frames(tree, 3)
	var pocket: PocketPanel = main.panel
	var pack: Array = land.state.people[SAM].pack.duplicate(true)
	t.ok(pocket.pack_shows() and pocket.column.pack_row.slots[0] != null, "upright, with gravel in the backpack's first slot")
	main.drag.start("pack", pocket.column.pack_row, 0)
	t.eq(main.drag.state, "dragging", "it's picked up")
	pocket.phone.show_app(PhonePanel.STORAGE)
	await tree.process_frame
	_tell(land)
	t.eq(main.drag.state, "", "the drag's settled")
	t.eq(land.state.people[SAM].pack, pack, "and my backpack's as it was")
	t.ok(not "pack" in _lists(main) and not "back" in _lists(main), "nothing drops into it while it's hidden: %s" % [_lists(main)])
	await _end(tree, main, started[2])
