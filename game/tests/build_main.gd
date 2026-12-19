extends "res://tests/helper.gd"

# A whole game screen with Sam on the land, for build mode tests. Everything goes through main's own input.

var main: Main
const TEST_FOLDER := "user://build_main_tests/"
var _was := []
var _folder_was := "user://"


# Swap with walking is on by default, but most tests are written for the Pan keys panning, so it starts off here. Pass
# null to keep it as Keys has it.
func open_main(swap: Variant = false) -> void:
	var tree: SceneTree = Engine.get_main_loop()
	land = Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.take_changes()
	_was = [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land
	_folder_was = Session.folder
	Session.folder = TEST_FOLDER
	DirAccess.make_dir_recursive_absolute(TEST_FOLDER)
	main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.uses_discord = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	if swap != null:
		Keys.build_swap = swap
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	for frame in 2:
		await tree.process_frame


func close_main() -> void:
	for action in ["move_left", "move_right", "move_up", "move_down", "pan_left", "pan_right", "pan_up", "pan_down"]:
		Input.action_release(action)
	main.free()
	Keys.build_swap = false
	DirAccess.remove_absolute("user://test_view.cfg")
	remove_folder(TEST_FOLDER)
	Session.folder = _folder_was
	Session.state = _was[0]
	Session.me = _was[1]
	Session.world = _was[2]


# A folder and everything in it, so a test leaves nothing in the user folder.
func remove_folder(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	for sub in DirAccess.get_directories_at(path):
		remove_folder(path.path_join(sub))
	DirAccess.remove_absolute(path)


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


# A real click, through the viewport's own input, at a point in a control's own space.
func click_on(tile: Control, at: Vector2) -> void:
	var viewport := tile.get_viewport()
	var where := tile.get_global_transform() * at
	for is_down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = is_down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if is_down else 0
		event.position = where
		event.global_position = where
		viewport.push_input(event)
