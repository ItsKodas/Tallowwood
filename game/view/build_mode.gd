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
	eye = _main.folks.spot
	_main.folks.keys.take(self)
	_main.hands.in_build = true
	# Anything can have changed while I was away, and the whole list is mine to do again.
	_main.worker.jobs.clear_budget()
	_main.worker.jobs.wake_all()
	_main.tray.visible = true
	_main.tray.show_counts(_main.tray_counts())
	set_side(is_build)
	pick_tool(PLACE)
	opened.emit()


func close() -> void:
	if not is_on:
		return
	is_on = false
	_main.hands.stop()
	_main.hands.in_build = false
	_main.hands.build_tool = ""
	# Out of build mode, my character only does what I can pay for now, whatever's added to the storage after.
	if Session.is_in():
		_main.worker.jobs.set_budget(Session.state, Session.me)
	_main.tray.visible = false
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


func set_side(build: bool) -> void:
	if build != is_build:
		ViewSettings.save_build_side(build, _main.settings_path)
	is_build = build
	_main.tray.set_side(build)
	_main.hands.is_build_side = build
	# Move and Roof are only for Build.
	if not build and tool in [MOVE, ROOF]:
		pick_tool(PLACE)


func pick_tool(picked: String) -> void:
	if picked in [MOVE, ROOF] and not is_build:
		return
	tool = picked
	_main.tray.set_tool(picked)
	_main.hands.build_tool = picked
	if picked == TAKE_DOWN:
		_main.hands.start_taking_down()
	else:
		_main.hands.stop()


# Something from the tray to place, or a piece of a building to draw.
func pick(what: String, is_piece: bool) -> void:
	pick_tool(PLACE)
	if is_piece:
		PieceKinds.remember(what)
		_main.hands.start_drawing(what)
	elif Strings.is_kind(what):
		_main.hands.start_hanging(what)
	else:
		_main.hands.start_placing(what)


func toggle_top_down() -> void:
	top_down = not top_down
	ViewSettings.save_build_top_down(top_down, _main.settings_path)


# Build mode's keys. Turning and zooming the picture work as ever, and so do turning, spinning and freely placing what I'm
# putting down; nothing else from the game does, so no panel opens under the tray.
func hear_key(event: InputEvent) -> void:
	if event.is_action_pressed("build_mode"):
		close()
	elif event.is_action_pressed("back_to_me"):
		eye = _main.folks.spot
	elif event.is_action_pressed("plan_build"):
		set_side(not is_build)
	elif event.is_action_pressed("take_down"):
		pick_tool(PLACE if tool == TAKE_DOWN else TAKE_DOWN)
	elif event.is_action_pressed("top_down"):
		toggle_top_down()
	elif event.is_action_pressed("turn"):
		if _main.hands.mode in [Hands.PLACING, Hands.MOVING]:
			_main.hands.start_spinning()
		# A door opens another way. Stone or timber walls, floors and windows are each picked from the tray here, so Turn
		# doesn't swap them.
		elif _main.hands.mode == Hands.DRAWING and _main.hands.what == "door":
			_main.hands.turn_it()
	# The next kind of what I'm drawing, even part-way through a drag.
	elif event.is_action_pressed("next_kind"):
		if _main.hands.mode == Hands.DRAWING and PieceKinds.kinds_of(_main.hands.what).size() > 1:
			var kind := PieceKinds.next(_main.hands.what)
			_main.hands.swap_piece(kind)
			_main.tray.choose_kind(kind)
	elif event.is_action_pressed("place_freely"):
		if _main.hands.can_tilt():
			_main.hands.toggle_grid()
	elif event.is_action_pressed("turn_left"):
		_main.turn_camera(-1)
	elif event.is_action_pressed("turn_right"):
		_main.turn_camera(1)
	elif event.is_action_pressed("zoom_out"):
		_main.screen.zoom(-1)
	elif event.is_action_pressed("zoom_in"):
		_main.screen.zoom(1)
	elif event.is_action_pressed("expressions"):
		_main.open_wheel_if_free()


func step(seconds: float) -> void:
	if not is_on:
		return
	if not Session.is_in() or _main.folks.is_asleep() or _main.folks.is_out():
		close()
		return
	var keys := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if keys != Vector2.ZERO and _main.folks.keys.are_free_but(self):
		eye += Iso.map_direction(keys) * PAN_SPEED * seconds
		# Moving the camera round counts as being here, however long the key's held.
		_main.worker.touched()
	eye = eye.clamp(MapView.AREA.position, MapView.AREA.end)
