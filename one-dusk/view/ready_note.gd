class_name ReadyNote
extends Control

# The corner where everyone says they're ready, in the pause and once the cooking's done: who is, who isn't, and my
# button. Enter presses it too.

const MARGIN := 12.0
const GAP := 6.0
const PAD := 8.0
const FOR := {"pause": "I'm ready", "prep": "Ready for dusk"}

var _pressed: Callable
var _deed := {}
var _who := ""
var _button := []
var _has_mouse := false


# pressed(deed) does it.
func _init(pressed: Callable) -> void:
	_pressed = pressed
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(_light_up.bind(true))
	mouse_exited.connect(_light_up.bind(false))
	hide()


func show_view(view: Dictionary, me: String) -> void:
	visible = Allowed.now("ready", view) and view.players.has(me)
	if not visible:
		return
	_deed = deed(view, me)
	_who = words(view, me)
	_button = [] if _deed.is_empty() else [{"key": "Enter"}, {"icon": "ready"}, {"words": FOR[view.phase]}]
	mouse_filter = Control.MOUSE_FILTER_IGNORE if _button.is_empty() else Control.MOUSE_FILTER_STOP
	_fit()


func covers() -> Rect2:
	return get_global_rect() if visible else Rect2()


# {} if I can't say it, or already have.
static func deed(view: Dictionary, me: String) -> Dictionary:
	return {"ask": "ready", "args": {"phase": view.phase}} if Allowed.now("ready", view) and not view.players[me].ready else {}


# Nothing if there's nobody else to wait for.
static func words(view: Dictionary, me: String) -> String:
	var here: Array = view.players.keys().filter(func(player): return view.players[player].connected)
	if here == [me]:
		return ""
	var ready := here.filter(func(player): return view.players[player].ready)
	var not_yet := here.filter(func(player): return not view.players[player].ready)
	if ready.is_empty():
		return "Nobody's ready yet."
	return "Ready: %s" % ", ".join(ready) + ("" if not_yet.is_empty() else "\nNot yet: %s" % ", ".join(not_yet))


func _ready() -> void:
	get_window().size_changed.connect(_fit)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_pressed.call(_deed)


func _unhandled_input(event: InputEvent) -> void:
	if visible and not _deed.is_empty() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_pressed.call(_deed)


func _light_up(is_on: bool) -> void:
	_has_mouse = is_on
	queue_redraw()


# In the corner, as big as what's in it.
func _fit() -> void:
	var names := _names_size()
	var button := _button_size()
	size = Vector2(maxf(names.x, button.x), names.y + button.y + (GAP if names.y > 0.0 and button.y > 0.0 else 0.0)).ceil()
	position = Vector2(MARGIN, get_viewport_rect().size.y - MARGIN - size.y)
	queue_redraw()


func _names_size() -> Vector2:
	return Vector2.ZERO if _who == "" else Brush.words_size(_who)


func _button_size() -> Vector2:
	return Vector2.ZERO if _button.is_empty() else Brush.new(self).line_size(_button) + Vector2.ONE * PAD * 2.0


func _draw() -> void:
	var brush := Brush.new(self)
	var y := 0.0
	for line in _who.split("\n", false):
		var room := Brush.words_size(line)
		brush.words(line, Vector2(room.x / 2.0, y + room.y / 2.0))
		y += room.y
	if not _button.is_empty():
		var box := _button_size()
		var rect := Rect2(Vector2(0.0, size.y - box.y), box)
		brush.box(rect, Strip.HIGHLIGHT if _has_mouse else Brush.DARK)
		brush.line(_button, rect.position + Vector2.ONE * PAD)
