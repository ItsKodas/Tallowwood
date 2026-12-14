extends "res://tests/pages_kit.gd"

# The whole game scene with a real host behind it, and real key and mouse events. Not a test file itself.

const BESIDE := {
	"hill": Vector2(2.0, 3.5), "shelves": Vector2(16.0, 2.5), "chopping_board": Vector2(6.0, 4.5), "wood": Vector2(3.5, 10.0),
	"drop": Vector2(2.5, 12.5), "rack": Vector2(8.5, 2.5), "sauce_pot": Vector2(10.0, 6.4), "radio": Vector2(21.5, 2.5),
}
const FRAME_SECONDS := 1.0 / 60.0

static var _next_port := 27900 + OS.get_process_id() / 4 % 300 * 20

var tree: SceneTree = Engine.get_main_loop()
var main: Main

var _folder := "user://test_hands_%d/" % OS.get_process_id()
var _old_folder := ""


# Sam hosts alone, in the prep of day 1.
func play(phase := "prep") -> void:
	await tree.process_frame
	tree.root.size = Vector2i(1280, 720)
	_old_folder = Session.folder
	Session.folder = _folder
	DirAccess.make_dir_recursive_absolute(_folder)
	main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	tree.root.add_child(main)
	_next_port += 1
	Session.host({"name": "Sam"}, _next_port)
	Session.start_evening(1, {"Sam": "grower+cook+fire+builder+yard_boss"})
	if phase != "pause":
		Session.world.request("Sam", "ready", {"phase": "pause"})
	await frames(4)

func finish() -> void:
	for action in ["use", "move_left", "move_right", "move_up", "move_down"]:
		key(_key_for(action), false)
	Session.leave()
	main.free()
	Blocks.kept.clear()
	for file in DirAccess.get_files_at(_folder):
		DirAccess.remove_absolute(_folder + file)
	DirAccess.remove_absolute(_folder)
	Session.folder = _old_folder
	await tree.process_frame

func frames(count: int) -> void:
	for i in count:
		await tree.process_frame

# Until the host has answered everything.
func settle() -> void:
	await frames(3)
	for i in 60:
		if main.hands.requests._waiting.is_empty():
			break
		await tree.process_frame
	await frames(2)

func go_to(station: String) -> void:
	main.crew.spot = BESIDE[station]
	main.crew.facing = (Vector2(Layout.STATIONS[station].get_center()) - BESIDE[station]).angle()
	main.crew._looking_around = 0.0
	await frames(2)

func state() -> Dictionary:
	return Session.world.state

func holding() -> Variant:
	return state().players.Sam.holding

static func _key_for(action: String) -> int:
	return InputMap.action_get_events(action)[0].physical_keycode

func key(code: int, is_down: bool, letter := 0) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = letter
	event.pressed = is_down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func press(code: int, letter := 0) -> void:
	key(code, true, letter)
	key(code, false)
	await settle()

func press_e() -> void:
	await press(KEY_E, "e".unicode_at(0))

func click(at: Vector2, button := MOUSE_BUTTON_LEFT) -> void:
	for is_down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = button
		event.position = at
		event.global_position = at
		event.pressed = is_down
		tree.root.push_input(event, true)
	await settle()

func point(at: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = at
	event.global_position = at
	tree.root.push_input(event, true)
	await frames(1)

# The middle of an icon on the strip.
func icon_at(index: int) -> Vector2:
	return strip().global_position + Strip.cell(index, Pixels.of(strip())).get_center()

func find_icon(name: String) -> int:
	return -1 if strip() == null else strip().items().find_custom(func(one): return one.name == name)

# Clicks the icon with this name, with the right button for its second action.
func choose(name: String, button := MOUSE_BUTTON_LEFT) -> bool:
	if find_icon(name) < 0:
		return false
	await click(icon_at(find_icon(name)), button)
	return true

# Long enough after opening it for E to count.
func wait_for_e() -> void:
	strip()._settling = 0.0
	await frames(1)

func strip() -> Strip:
	return main.hands.panel

func title() -> String:
	return "" if strip() == null else strip().title()
