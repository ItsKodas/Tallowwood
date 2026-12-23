class_name BuildMode
extends Node

# B: planning and building from above. The camera roams the land on the walking keys, or by dragging with the right
# button, while the Pan keys (the arrows) walk my character. That's Swap with walking, on to start with; turned off in
# Settings → Controls, it's the other way round. The tray stays open until B or Esc. With nothing picked from the tray, clicking and dragging select. It never pauses the game.

signal opened
signal closed

# Nothing from the tray, or something picked from it: clicking and dragging select, or put it down.
const PLACE := "place"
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
# Follow me: the camera stays on my character as it walks, until I pan away.
var follows := false

var _main: Main
# Where the right button went down, or null while it's up.
var _right_from: Variant = null
# Where the pointer was at the last pan of a right drag.
var _right_at := Vector2.ZERO
# Past the drag distance: it's a pan, not a click.
var _is_panning := false


func _init(main: Main) -> void:
	_main = main
	is_build = ViewSettings.load_build_side(main.settings_path)
	top_down = ViewSettings.load_build_top_down(main.settings_path)
	follows = ViewSettings.load_build_follow(main.settings_path)


# Only awake, on my feet, and not talking or behind the Esc menu.
func can_open() -> bool:
	if not Session.is_in() or _main.folks.is_asleep() or _main.folks.is_out() or _main.folks.is_seated() or Larks.is_busy(Session.state, Session.me):
		return false
	return _main.talk == null and not _main.around.has_menu() and _main.around.arrival == null


func open() -> void:
	if is_on or not can_open():
		return
	_main.map.close()
	if _main.panel != null:
		_main.put_off_panel()
	_main.hands.stop()
	_main.hands.let_go()
	is_on = true
	eye = _main.folks.spot
	_main.folks.keys.take(self)
	_main.folks.lets_walk = self
	_right_from = null
	_is_panning = false
	_main.hands.in_build = true
	# Anything can have changed while I was away, and the whole list is mine to do again.
	_main.worker.jobs.clear_budget()
	_main.worker.jobs.wake_all()
	_main.tray.visible = true
	_main.tray.show_counts(_main.tray_counts())
	set_side(is_build)
	pick_tool(PLACE)
	_main.tray.show_follow(follows)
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
	_main.folks.lets_walk = null
	_right_from = null
	_is_panning = false
	closed.emit()


func toggle() -> void:
	if is_on:
		close()
	else:
		open()


# Esc: what's picked goes first, then Roof, then build mode.
func back() -> void:
	if _main.hands.mode != "":
		_main.hands.stop()
	elif tool == ROOF:
		pick_tool(PLACE)
	else:
		close()


func set_side(build: bool) -> void:
	if build != is_build:
		ViewSettings.save_build_side(build, _main.settings_path)
	is_build = build
	_main.tray.set_side(build)
	_main.hands.is_build_side = build
	# Roof is only for Build.
	if not build and tool == ROOF:
		pick_tool(PLACE)


func pick_tool(picked: String) -> void:
	if picked == ROOF and not is_build:
		return
	tool = picked
	_main.tray.set_tool(picked)
	_main.hands.build_tool = picked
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


# Follow me on or off. On, the camera goes straight back to me.
func set_follow(on: bool) -> void:
	if on != follows:
		ViewSettings.save_build_follow(on, _main.settings_path)
	follows = on
	_main.tray.show_follow(on)
	if on:
		eye = _main.folks.spot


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
	if not Session.is_in() or _main.folks.is_asleep() or _main.folks.is_out() or Larks.is_busy(Session.state, Session.me):
		close()
		return
	var keys := pan_keys()
	if keys != Vector2.ZERO and _main.folks.keys.are_free_but(self):
		# Panning away lets go of me.
		if follows:
			set_follow(false)
		eye += Iso.map_direction(keys) * PAN_SPEED * seconds
		# Moving the camera round counts as being here, however long the key's held.
		_main.worker.touched()
	if is_walking():
		_main.worker.touched()
	if follows:
		eye = _main.folks.spot
	eye = eye.clamp(MapView.AREA.position, MapView.AREA.end)


# Where the keys that move the camera point, on the screen: the Pan keys, or the walking keys with Swap with walking on.
func pan_keys() -> Vector2:
	return Folks.wasd() if Keys.build_swap else Folks.pans()


# Whether I'm walking my character with the keys. Its jobs wait while I do, in Plan as in Build, or the two would pull it
# different ways.
func is_walking() -> bool:
	return is_on and _main.folks.can_walk() and _main.folks.walking_keys() != Vector2.ZERO


# The right button down on the land: a pan if it's dragged, a click if it isn't.
func press_right(at: Vector2) -> void:
	_right_from = at
	_right_at = at
	_is_panning = false


# The pointer moved. Once past the drag distance from where the right button went down, the camera follows, so the ground
# that was under the pointer stays under it. With the button up (its letting go went to a panel), the drag's over.
func slide_right(at: Vector2, is_down: bool) -> void:
	if _right_from == null:
		return
	if not is_down:
		_right_from = null
		_is_panning = false
		return
	if not _is_panning and at.distance_to(_right_from) <= Hands.DRAGS_FROM:
		return
	_is_panning = true
	if follows:
		set_follow(false)
	var ground: Callable = _main.hands.ground_under
	eye += ground.call(_right_at) - ground.call(at)
	_right_at = at
	_main.worker.touched()


# The right button came up. Whether that was a click: it went down on the land and never got as far as a pan.
func let_go_right() -> bool:
	var is_click := _right_from != null and not _is_panning
	_right_from = null
	_is_panning = false
	return is_click
