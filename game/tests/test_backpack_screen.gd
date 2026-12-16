extends RefCounted

# E shows me and my backpack, C crafts, and stacks drag and fly between the hotbar and backpack, in the whole scene.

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


func _tell(land: Homestead) -> void:
	for change in land.take_changes():
		Session.changed.emit(change)


func _key(main: Main, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	main._hear_key(event)


func _frames(tree: SceneTree, many := 2) -> void:
	for i in many:
		await tree.process_frame


func test_e_c_and_i(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var main: Main = started[1]
	_key(main, KEY_E)
	await _frames(tree)
	t.ok(main.panel is CharacterPanel, "E shows me")
	var room := Vector2(main.size.x, main.hud.top_of_bar())
	t.ok(main.panel.get_rect().get_center().distance_to(room / 2.0) <= 2.0, "in the middle: %s in %s" % [main.panel.get_rect(), room])
	_key(main, KEY_C)
	await _frames(tree)
	t.ok(main.panel is CraftPanel, "C crafts")
	_key(main, KEY_E)
	await _frames(tree)
	t.eq(main.panel, null, "E closes it")
	_key(main, KEY_I)
	await _frames(tree)
	t.ok(main.panel is CharacterPanel, "and I shows me")
	await _end(tree, main, started[2])


func test_fits_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var window := main.get_window()
	var was := window.size
	land.set_person(SAM, {"back": "hiking_pack", "pack": range(16).map(func(_i): return {"item": "planks", "count": 20})})
	_tell(land)
	for size in [Vector2i(1280, 720), SMALLEST]:
		window.size = size
		for opens in [main.open_character, main.open_crafting]:
			opens.call()
			await _frames(tree, 3)
			var rect: Rect2 = main.panel.get_global_rect()
			var at := "%s on %dx%d" % [main.panel.get_class(), size.x, size.y]
			t.ok(Rect2(Vector2.ZERO, Vector2(main.get_viewport_rect().size.x, main.hud.top_of_bar())).encloses(rect), "above the hotbar: %s, %s" % [rect, at])
	window.size = was
	await _end(tree, main, started[2])


func test_ctrl_click_sends_across(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.open_character()
	await _frames(tree)
	var me: CharacterPanel = main.panel
	me.pack_row.ctrl_clicked.emit(0)
	_tell(land)
	t.eq(Bag.count(land.state.people[SAM].bar, "gravel"), 3, "from the backpack to the hotbar")
	main.hud.bar.ctrl_clicked.emit(0)
	_tell(land)
	t.eq(Bag.count(land.state.people[SAM].pack, "wood"), 12, "and back")
	await _end(tree, main, started[2])


func test_dragging_settles_where_it_is_dropped(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel
	main.drag.start("bar", main.hud.bar, 1)
	t.eq([main.drag.state, main.hud.bar.faded], ["dragging", 1], "picked up")
	main.drag.let_go(me.pack_row.global_rect_of(5).get_center())
	_tell(land)
	t.eq(land.state.people[SAM].pack[5], {"item": "stone", "count": 4}, "the host moved it")
	t.eq([main.drag.state, main.hud.bar.faded], ["", -1], "and the picture's gone, on the host")
	main.drag.start("pack", me.pack_row, 5)
	main.drag.let_go(Vector2(-50.0, -50.0))
	t.eq(main.drag.state, "gliding", "dropped nowhere, it goes home")
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	t.eq(main.drag.state, "", "")
	main.drag.start("pack", me.pack_row, 1)
	main.drag.let_go(me.back_slot.get_global_rect().get_center())
	_tell(land)
	t.eq([land.state.people[SAM].back, land.state.people[SAM].pack[1]], ["day_pack", {"item": "small_pack", "count": 1}], "onto the backpack slot, it's worn")
	await _end(tree, main, started[2])


func test_a_refused_drop_glides_home(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	main.open_character()
	await _frames(tree, 3)
	var me: CharacterPanel = main.panel
	main.drag.start("bar", main.hud.bar, 0)
	main.drag.let_go(me.back_slot.get_global_rect().get_center())
	t.eq(main.drag.state, "gliding", "wood can't be worn, so it goes home")
	land.set_person(SAM, {"pack": [{"item": "gravel", "count": 3}, {"item": "day_pack", "count": 1}] + range(6).map(func(_i): return {"item": "planks", "count": 1})})
	land.set_person(SAM, {"back": "day_pack", "pack": range(12).map(func(_i): return {"item": "planks", "count": 1})})
	var bar: Array = land.state.people[SAM].bar.duplicate(true)
	bar[3] = {"item": "small_pack", "count": 1}
	land.set_person(SAM, {"bar": bar})
	_tell(land)
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	main.drag.start("bar", main.hud.bar, 3)
	main.drag.let_go(me.back_slot.get_global_rect().get_center())
	await tree.create_timer(SlotDrag.GLIDE * 2.0).timeout
	t.eq([main.drag.state, land.state.people[SAM].back], ["", "day_pack"], "a smaller pack that won't fit glides home")
	await _end(tree, main, started[2])


func test_storage_takes_from_the_backpack(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": "crate", "cell": Vector2i(Plot.START) + Vector2i(1, 0), "turn": 0, "left": 0, "slots": Bag.empty(4)}})
	_tell(land)
	main.open_build(id)
	await _frames(tree)
	t.ok(main.panel is StoragePanel, "")
	main.panel.pack_row.clicked.emit(0, false)
	_tell(land)
	t.eq(Bag.count(land.state.builds[id].slots, "gravel"), 3, "clicked in from the backpack")
	await _end(tree, main, started[2])
