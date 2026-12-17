class_name BuildMode
extends Node

# B: planning and building from above. The camera roams the land on WASD while my character stays where it is, and the
# tray stays open until B or Esc. It never pauses the game.

signal opened
signal closed

const PLACE := "place"
const TAKE_DOWN := "take down"
const MOVE := "move"
const ROOF := "roof"
# Tiles a second the camera roams.
const PAN_SPEED := 14.0

var is_on := false
# Build, rather than Plan: my character walks over and does the jobs.
var is_build := true
var tool := PLACE
# Where the camera looks, on the ground.
var eye := Vector2.ZERO
var top_down := false

var _main: Main


func _init(main: Main) -> void:
	_main = main
	is_build = ViewSettings.load_build_side(main.settings_path)
	top_down = ViewSettings.load_build_top_down(main.settings_path)


# Only awake, on my feet, and not talking or behind the Esc menu.
func can_open() -> bool:
	if not Session.is_in() or _main.folks.is_asleep() or _main.folks.is_out() or _main.folks.is_seated():
		return false
	return _main.talk == null and not _main.around.has_menu() and _main.around.arrival == null


func open() -> void:
	if is_on or not can_open():
		return
	_main.map.close()
	if _main.panel != null:
		_main.close_panel()
	_main.hands.stop()
	_main.hands.let_go()
	is_on = true
	tool = PLACE
	eye = _main.folks.spot
	_main.folks.keys.take(self)
	opened.emit()


func close() -> void:
	if not is_on:
		return
	is_on = false
	_main.hands.stop()
	_main.folks.keys.give_back(self)
	closed.emit()


func toggle() -> void:
	if is_on:
		close()
	else:
		open()


# Esc: what's picked goes first, then build mode.
func back() -> void:
	if _main.hands.mode != "":
		_main.hands.stop()
	else:
		close()


func flip_side() -> void:
	is_build = not is_build
	ViewSettings.save_build_side(is_build, _main.settings_path)


# Build mode's keys. Turning and zooming the picture work as ever; nothing else from the game does, so no panel opens
# under the tray.
func hear_key(event: InputEventKey) -> void:
	match event.physical_keycode:
		KEY_B:
			close()
		KEY_SPACE:
			eye = _main.folks.spot
		KEY_TAB:
			flip_side()
		KEY_Q:
			_main.turn_camera(-1)
		KEY_E:
			_main.turn_camera(1)
		KEY_MINUS, KEY_KP_SUBTRACT:
			_main.screen.zoom(-1)
		KEY_EQUAL, KEY_KP_ADD:
			_main.screen.zoom(1)


func step(seconds: float) -> void:
	if not is_on:
		return
	if not Session.is_in() or _main.folks.is_asleep() or _main.folks.is_out():
		close()
		return
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if keys != Vector2.ZERO and _main.folks.keys.are_free_but(self):
		eye += Iso.map_direction(keys) * PAN_SPEED * seconds
	eye = eye.clamp(MapView.AREA.position, MapView.AREA.end)
