class_name MyEyes
extends RefCounted

# First person, for a look round what's been built: the console's fpv. The mouse looks and I walk as usual, but nothing can be done till it's
# off again. Main steps it each frame. Whatever needs the screen or the mouse, such as a panel, a talk, build mode or going to bed, has the
# camera I play with back while it's there. It's only for the stop, so leaving that turns it off.

const EYES_HIGH := 1.15
const SITS_HIGH := 0.82
const SITS_IN := 6.0
# Radians for each pixel the mouse goes, and how far up and down I can look.
const LOOKS := 0.0022
const MOST_UP := deg_to_rad(80.0)

var _main: Control
var _facing := 0.0
var _tilt := 0.0
var _high := EYES_HIGH
var _has_mouse := false
# What's hidden for it, that nothing else puts back each frame, and whether it was there.
var _was := {}


func _init(main: Control) -> void:
	_main = main


# Whether it's what's on the screen.
func is_shown() -> bool:
	return _main.screen.is_first_person


# Before anyone's moved this frame.
func step(seconds: float) -> void:
	# With the console turned off in Settings there'd be no way to type it again.
	if ConsoleCommands.is_first_person and (not Session.is_in() or _main.folks.is_away() or not Console.is_on):
		ConsoleCommands.is_first_person = false
	var wants := ConsoleCommands.is_first_person and _can_show()
	if wants and not is_shown():
		_facing = _main.folks.facing
		_tilt = 0.0
		# Jobs would walk me about.
		_main.take_over()
		_main.folks.hides_me = true
	elif not wants and is_shown():
		_put_back()
	_main.folks.looks_out = _facing if wants else null
	# In another window, the mouse is for that. The tests' windows are never the one in front.
	_hold_mouse(wants and _is_free() and (_main.get_window().has_focus() or not _main.moves_mouse))
	if wants:
		_main.folks.facing = wrapf(_facing, -PI, PI)
		_high = lerpf(_high, SITS_HIGH if _main.folks.is_seated() else EYES_HIGH, 1.0 - exp(-SITS_IN * seconds))
		look()


# From where I am now.
func look() -> void:
	var at: Vector2 = _main.folks.spot
	_main.screen.look_out(Vector3(at.x, _high, at.y), _facing, _tilt)


# After everything's said whether it's there: only the world is, and the menus and the console over it.
func clear_screen(parts: Array) -> void:
	for part: Node in parts:
		if not _was.has(part):
			_was[part] = part.visible
		part.visible = false


# Whether it was for me. Esc still works, and the console, which hears its key first. The Off hand's key is the flashlight's, with no click.
func hear(event: InputEvent) -> bool:
	if not is_shown() or not _is_free():
		return false
	if event is InputEventMouseMotion:
		# It may only be crossing the window, with another one in front.
		if not _has_mouse:
			return true
		_facing = wrapf(_facing + event.screen_relative.x * LOOKS, -PI, PI)
		_tilt = clampf(_tilt - event.screen_relative.y * LOOKS, -MOST_UP, MOST_UP)
		return true
	if event.is_action_pressed("off_hand") and Homestead.has_flashlight(Session.state.people[Session.me]):
		Session.ask("light")
	return not event.is_action("ui_cancel")


func _can_show() -> bool:
	var folks: Folks = _main.folks
	return _main.is_at_stop() and not folks.is_asleep() and not folks.is_larking() and not _main.build_mode.is_on and not _main.map.visible \
		and _main.panel == null and _main.talk == null and _main.around.arrival == null and _main.around.showing == "" and not _main.found_view.visible \
		and not _main.loading.is_busy


# Whether the mouse is mine to look with.
func _is_free() -> bool:
	return not _main.around.has_menu() and not _main.around.notice.visible and not _main.around.console.visible


func _hold_mouse(is_held: bool) -> void:
	if _has_mouse == is_held:
		return
	_has_mouse = is_held
	if _main.moves_mouse:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if is_held else Input.MOUSE_MODE_VISIBLE


func _put_back() -> void:
	_main.screen.look_down()
	_main.folks.hides_me = false
	_high = EYES_HIGH
	for part: Node in _was:
		part.visible = _was[part]
	_was = {}
	# This one's only said to be there or not when an order changes.
	_main._orders_are_old = true
