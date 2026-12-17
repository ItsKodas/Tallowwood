extends "res://tests/helper.gd"

# A whole game screen with Sam on the land, for build mode tests. Everything goes through main's own input.

var main: Main
var _was := []


func open_main() -> void:
	var tree: SceneTree = Engine.get_main_loop()
	land = Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.take_changes()
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	for frame in 2:
		await tree.process_frame


func close_main() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down"]:
		Input.action_release(action)
	main.free()
	DirAccess.remove_absolute("user://test_view.cfg")
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


func press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	main._unhandled_input(event)


func put_build(what: String, cell: Vector2i) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}})
	return id


func frames(many := 2) -> void:
	for frame in many:
		await (Engine.get_main_loop() as SceneTree).process_frame
