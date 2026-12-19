extends RefCounted

# The storage panel's Throw out the rotten button: shown only with rotten food, greyed with no bin near, and on screen.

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



func _frames(tree: SceneTree, many := 2) -> void:
	for i in many:
		await tree.process_frame


func _crate(land: Homestead, what: String, cell: Vector2i, rotten: bool) -> int:
	var id: int = land.state.next_id
	var slots: Array = Bag.empty(Things.BUILDS[what].slots)
	if rotten:
		slots[0] = {"item": "rotten_food", "count": 5}
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "slots": slots}})
	return id


func test_the_button_shows_only_with_rotten_food(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var clean := _crate(land, "crate", Vector2i(Plot.START) + Vector2i(1, 0), false)
	var bad := _crate(land, "crate", Vector2i(Plot.START) + Vector2i(1, 2), true)
	_tell(land)
	main.open_build(clean)
	await _frames(tree)
	t.ok(main.panel is StoragePanel and not main.panel.throw_button.visible, "nothing rotten, no button")
	main.close_panel()
	main.open_build(bad)
	await _frames(tree)
	t.ok(main.panel.throw_button.visible, "rotten food, a button")
	t.ok(main.panel.throw_button.disabled, "with no bin near it's greyed")
	t.eq(main.panel.throw_button.tooltip_text, Homestead.NO_BIN, "and says why")
	var bin: int = land.state.next_id
	land.change({"do": "build", "id": bin, "build": {"what": "bin", "cell": Vector2i(Plot.START) + Vector2i(1, 4), "turn": 0, "left": 0}})
	_tell(land)
	main.panel.refresh()
	t.ok(not main.panel.throw_button.disabled, "a bin near, and it's on")
	await _end(tree, main, started[2])


func test_the_button_fits_the_smallest_window(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var window := main.get_window()
	var was := [window.content_scale_mode, window.content_scale_factor, window.size]
	var ids := {}
	for what in ["crate", "fridge"]:
		ids[what] = _crate(land, what, Vector2i(Plot.START) + Vector2i(1, 0 if what == "crate" else 3), true)
	_tell(land)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	window.size = Vector2i(UiSize.LEAST_ROOM)
	for steps in [-4, 8]:
		for what in ids:
			window.content_scale_factor = UiSize.pixels(UiSize.LEAST_ROOM, steps)
			await _frames(tree, 2)
			main.open_build(ids[what])
			await _frames(tree, 3)
			var room := Rect2(Vector2.ZERO, Vector2(main.size.x, main.hud.top_of_bar()))
			var panel: StoragePanel = main.panel
			t.ok(panel.throw_button.visible, "%s at %s" % [what, steps])
			t.ok(room.encloses(panel.get_global_rect()), "the %s panel fits at %s: %s in %s" % [what, steps, panel.get_global_rect(), room])
			t.ok(panel.get_global_rect().encloses(panel.throw_button.get_global_rect()), "the button is inside it at %s" % steps)
			main.close_panel()
	window.content_scale_mode = was[0]
	window.content_scale_factor = was[1]
	window.size = was[2]
	await _end(tree, main, started[2])


func test_the_button_shows_for_burnt_food_alone(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var id := _crate(land, "crate", Vector2i(Plot.START) + Vector2i(1, 0), false)
	var slots: Array = land.state.builds[id].slots.duplicate(true)
	slots[0] = {"item": "burnt_food", "count": 4}
	land.set_build(id, {"slots": slots})
	_tell(land)
	main.open_build(id)
	await _frames(tree)
	t.ok(main.panel is StoragePanel and main.panel.throw_button.visible, "burnt food alone, a button")
	await _end(tree, main, started[2])
