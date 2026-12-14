class_name Placing
extends Control

# Choosing a spot with the mouse, for parking and building. Where the mouse points is outlined on the ground, and a
# click does it, or says why not. E, Esc or walking off leaves it for later.
# It's opened with a deed: {place, hint, focus}. place(view, me, spot) is one of PlaceSpots. focus is the spot on the
# map for the camera to look at meanwhile.

const GLIDE := 8.0
const WALKED_OFF := 0.5

# In the world, so whoever made this adds it there.
var outline := SpotOutline.new()
# What to do, for the prompt.
var hint := ""

var _main: Main
var _deed := {}
var _opened_at := Vector2.ZERO
# In the window. The world can move under it while it stays still.
var _mouse := Vector2.ZERO
# How far the camera has gone from me towards the focus, from 0 to 1.
var _gone := 0.0
var _focus := Vector2.ZERO


func _init(main: Main) -> void:
	_main = main
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_open() -> bool:
	return not _deed.is_empty()


func open(deed: Dictionary) -> void:
	_deed = deed
	_focus = deed.focus
	_opened_at = _main.crew.spot
	_mouse = get_global_mouse_position()
	hint = deed.hint + "\nE or Esc: leave it"
	mouse_filter = Control.MOUSE_FILTER_STOP


func close() -> void:
	_deed = {}
	hint = ""
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	outline.show_at(Rect2(), true)


# Once a frame, before the camera moves.
func step(seconds: float) -> void:
	_gone = lerpf(_gone, 1.0 if is_open() else 0.0, 1.0 - exp(-GLIDE * seconds))
	if not is_open():
		return
	var spot := _spot_at(_mouse)
	if spot.is_empty() or _main.crew.spot.distance_to(_opened_at) > WALKED_OFF:
		close()
		return
	outline.show_at(spot.rect, spot.why == "")


# Where the camera should look, if it would be here without this.
func looks_at(spot: Vector2) -> Vector2:
	return spot.lerp(_focus, _gone)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.global_position
	if not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	var spot := _spot_at(_mouse)
	if spot.get("why", "") != "":
		_main.hands.refusals.say(spot.why)
	elif not spot.get("do", {}).is_empty():
		close()
		_main.hands.do(spot.do)


func _unhandled_input(event: InputEvent) -> void:
	if is_open() and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("use")):
		get_viewport().set_input_as_handled()
		close()


func _spot_at(at: Vector2) -> Dictionary:
	if not _main.place.view.players.has(Session.me):
		return {}
	return _deed.place.call(_main.place.view, Session.me, _main.screen.on_ground(at))
