extends "res://tests/pages_kit.gd"

# The whole game scene with its opening up, real mouse and key events, and friends who join over the network from the
# same program. Not a test file itself.

const SESSION := preload("res://net/session.gd")
const CREW := ["Sam", "Alex", "Jo", "Kit", "Robin", "Lee"]
const LONGEST := ["Maximilian-James", "Bartholomew-Wwww", "Wilhelmina-Mmmm", "Alexandria-Wmwm", "Christopher-Mmm", "Montgomery-Wwww"]

const NO_NIGHT := {"takings": 0, "plates": [], "drove_on": [], "left_hungry": [], "patches": []}

static var _next_port := 21000 + OS.get_process_id() / 4 % 300 * 9

var tree: SceneTree = Engine.get_main_loop()
var main: Main
var around: Around
var friends: Array[Node] = []
var opened := []

var _folder := "user://test_around_%d/" % OS.get_process_id()
var _old_folder := ""


# Past the title screen, unless it's the title that's wanted.
func start(window := Vector2i(1280, 720), is_title := false) -> void:
	await tree.process_frame
	tree.root.size = window
	_old_folder = Session.folder
	Session.folder = _folder
	DirAccess.make_dir_recursive_absolute(_folder)
	main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	tree.root.add_child(main)
	around = main.around
	_next_port += 1
	around.port = _next_port
	around.open_file = func(path): opened.append(["file", path])
	around.show_in_folder = func(path): opened.append(["folder", path])
	if is_title:
		around.open()
	else:
		around.open_way(Opening.COOP)
	await frames(3)

func finish() -> void:
	for friend in friends:
		friend.leave()
		friend.free()
	friends.clear()
	Session.leave()
	main.free()
	Blocks.kept.clear()
	_clear(_folder)
	for player in CREW + LONGEST:
		_clear(_folder + player + "/")
	DirAccess.remove_absolute(_folder)
	Session.folder = _old_folder
	tree.root.size = Vector2i(1280, 720)
	await tree.process_frame

func _clear(folder: String) -> void:
	if DirAccess.dir_exists_absolute(folder):
		for file in DirAccess.get_files_at(folder):
			DirAccess.remove_absolute(folder + file)
		DirAccess.remove_absolute(folder)

func frames(count: int) -> void:
	for i in count:
		await tree.process_frame

func until(is_done: Callable, seconds := 5.0) -> bool:
	var last := Time.get_ticks_msec() + seconds * 1000.0
	while not is_done.call():
		if Time.get_ticks_msec() > last:
			return false
		await tree.process_frame
	return true

# A friend's PC, without a screen.
func join(player: String, color := "blue") -> Node:
	var out := SESSION.new()
	out.folder = _folder + player + "/"
	DirAccess.make_dir_recursive_absolute(out.folder)
	tree.root.add_child(out)
	friends.append(out)
	out.join("127.0.0.1", {"name": player, "color": color}, around.port)
	await until(func(): return out.me != "")
	await frames(3)
	return out

# In the lobby, with this many people. I'm the host.
func lobby(size := 1, names := CREW) -> void:
	type_name(names[0])
	await press("Host")
	for player in names.slice(1, size):
		await join(player)

# The end of a day's dusk, without playing it.
func skip_to_the_end_of(day: int, world: World) -> void:
	world.state.merge({"day": day, "phase": "dusk", "clock": Tuning.DUSK_SECONDS - 0.1, "last_night": NO_NIGHT}, true)

# There are no more days, unless we vote for one.
func after_the_last_day() -> void:
	Session.share_out_jobs()
	Session.start_evening(1, Session.jobs)
	skip_to_the_end_of(Tuning.LAST_DAY, Session.world)
	await until(func(): return around.showing == "pause" and Session.now_asked != "")

func type_name(text: String) -> void:
	around.screen._name.text = text

# Everything that can be pressed now, by the words on it.
func buttons(inside: Node = around) -> Dictionary:
	var out := {}
	for button in inside.find_children("*", "BaseButton", true, false):
		if button is ChunkyButton and button.is_visible_in_tree() and not button.is_queued_for_deletion():
			var words: Array = button.parts.filter(func(part): return part.has("words")).map(func(part): return part.words)
			out[button.badge if button is JobCard else button.tooltip_text if words.is_empty() else words[0]] = button
		elif button is PickButton and button.is_visible_in_tree() and not button.is_queued_for_deletion():
			out[button.tooltip_text if button.words == "" else button.words] = button
	return out

# One of the three road signs on the title screen.
func road_sign(words: String) -> SignButton:
	for button in around.find_children("*", "BaseButton", true, false):
		if button is SignButton and button.words == words and not button.is_queued_for_deletion():
			return button
	return null

# A real click on the button with these words.
func press(words: String) -> void:
	await frames(2)
	var button: BaseButton = buttons().get(words, road_sign(words))
	if button == null:
		push_error("No button says %s, only %s" % [words, buttons().keys()])
		return
	var at := button.get_global_rect().get_center()
	for is_down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = at
		event.global_position = at
		event.pressed = is_down
		tree.root.push_input(event, true)
	await frames(3)

func key(code: int) -> void:
	for is_down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = is_down
		tree.root.push_input(event, true)
	await frames(2)

# All the words on the screens, not counting the game's.
func shown() -> String:
	var out := around.news.showing().duplicate()
	for label in around.find_children("*", "PixelLabel", true, false):
		if label.is_visible_in_tree() and not label.is_queued_for_deletion():
			out.append(label.text)
	return "\n".join(out + buttons().keys())
