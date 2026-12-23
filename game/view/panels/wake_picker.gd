class_name WakePicker
extends HBoxContainer

# A time today to wake up at, wound back with - and on with +, or with the wheel over it, or the arrow keys. Held down, it goes
# by quarters of an hour and then from hour to hour. One the clock's caught up with moves on with it.

signal changed

const LARGE := 46
# Room round - and +.
const PAD := Vector2(16.0, 6.0)
const HOLD_SECONDS := 0.4
const EVERY_SECONDS := 0.1
# After this long it goes from hour to hour, slower so there's time to stop.
const HOURS_AFTER := 1.2
const EVERY_HOUR_SECONDS := 0.2
# It starts on the first whole hour at least this far off: a short nap, so taking it straight away costs little.
const STARTS_AFTER := 1.0
const TIP := "Hold to go faster. The mouse wheel and the arrow keys work too."

var hour := 0.0

var _time := Chunky.label("", LARGE)
var _how_long := Chunky.label("", Brush.WORDS, Chunky.FAINT)
var _minus := _button("minus", -1)
var _plus := _button("plus", 1)
var _soonest := 0.0
var _way := 0
# The arrow key that's winding it, if it isn't the mouse.
var _key := KEY_NONE
var _held := 0.0
var _until_next := 0.0


func _init() -> void:
	add_theme_constant_override("separation", 0)
	for label in [_time, _how_long]:
		label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var face := Face.new([_time, _how_long], 10.0, 6)
	face.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_plus.is_second_half = true
	for part in [_minus, face, _plus]:
		add_child(part)
	_soonest = Day.soonest_wake(Session.state.hour)
	hour = minf(ceilf(Session.state.hour + STARTS_AFTER), Day.CAN_SLEEP_FROM)
	_write()


func is_held() -> bool:
	return _way != 0


# Left and Right. True when the key was for this.
func hear_key(event: InputEvent) -> bool:
	if not event is InputEventKey or not event.physical_keycode in [KEY_LEFT, KEY_RIGHT]:
		return false
	_wind(-1 if event.physical_keycode == KEY_LEFT else 1, event.physical_keycode)
	return true


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			_go_to(hour + Day.WAKE_STEP * (1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1))
		accept_event()


# The button never hears that it was let go if the window goes away first.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_way = 0


func _button(icon: String, way: int) -> KeepBox.Way:
	var out := KeepBox.Way.new([{"icon": icon}])
	out.pad = PAD
	out.tooltip_text = TIP
	out.button_down.connect(_wind.bind(way))
	out.button_up.connect(func(): _way = 0)
	return out


func _process(delta: float) -> void:
	if not Session.is_in():
		return
	var soonest := Day.soonest_wake(Session.state.hour)
	if soonest != _soonest:
		_soonest = soonest
		_go_to(hour)
	if _key != KEY_NONE and not Input.is_physical_key_pressed(_key):
		_key = KEY_NONE
		_way = 0
	if _way == 0:
		return
	_held += delta
	_until_next -= delta
	if _until_next > 0.0:
		return
	if _held > HOURS_AFTER:
		_until_next = EVERY_HOUR_SECONDS
		_go_to(floorf(hour) + 1.0 if _way > 0 else ceilf(hour) - 1.0)
	else:
		_until_next = EVERY_SECONDS
		_go_to(hour + _way * Day.WAKE_STEP)


func _wind(way: int, key := KEY_NONE) -> void:
	_way = way
	_key = key
	_held = 0.0
	_until_next = HOLD_SECONDS
	_go_to(hour + way * Day.WAKE_STEP)


func _go_to(wanted: float) -> void:
	hour = clampf(wanted, minf(_soonest, Day.CAN_SLEEP_FROM), Day.CAN_SLEEP_FROM)
	_write()
	changed.emit()


# How long is by the clock in the corner, which shows quarters too.
func _write() -> void:
	_time.text = Day.words(hour)
	_how_long.text = "In " + Day.how_long(hour - floorf(Session.state.hour / Day.WAKE_STEP) * Day.WAKE_STEP)
	_minus.disabled = hour <= _soonest
	_plus.disabled = hour >= Day.CAN_SLEEP_FROM


# The middle of it. Its left edge is the right one of -, so there's a single line between them.
class Face extends ChunkyPanel:
	func _draw() -> void:
		var brush := Brush.new(self)
		brush.box(Rect2(-brush.each, 0.0, size.x + brush.each, size.y), fill)
