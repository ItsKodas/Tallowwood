class_name ReadyNote
extends Control

# The corner where everyone says they're ready, in the pause and once the cooking's done: a face for each of us, with a
# tick for who is, and my button. Enter presses it too.

const MARGIN := 12.0
const GAP := 6.0
const PAD := 8.0
# In chunky pixels.
const FACE_GAP := 2.0
# What the button says changes with the phase, so a double tap on the old one mustn't press the new one.
const SETTLE_SECONDS := 1.0
const MOST_NAMES := 2
const NOT_YET := Color(1.0, 1.0, 1.0, 0.6)
const FOR := {"pause": "I'm ready", "prep": "Ready for dusk"}

var _pressed: Callable
var _deed := {}
# [{look, is_ready}].
var _faces := []
var _who := ""
var _holding_up := ""
var _button := []
var _has_mouse := false
var _phase := ""
var _settling := 0.0


# pressed(deed) does it.
func _init(pressed: Callable) -> void:
	_pressed = pressed
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_entered.connect(_light_up.bind(true))
	mouse_exited.connect(_light_up.bind(false))
	hide()


func show_view(view: Dictionary, me: String) -> void:
	if view.phase != _phase:
		_phase = view.phase
		_settling = SETTLE_SECONDS
	visible = Allowed.now("ready", view) and view.players.has(me)
	if not visible:
		return
	_deed = deed(view, me)
	_faces = faces(view, Session.looks)
	_who = words(view, me)
	_holding_up = holding_up(view)
	_button = [] if _deed.is_empty() else [{"key": "Enter"}, {"icon": "ready"}, {"words": FOR[view.phase]}]
	mouse_filter = Control.MOUSE_FILTER_IGNORE if _button.is_empty() else Control.MOUSE_FILTER_STOP
	_fit()


func covers() -> Rect2:
	return get_global_rect() if visible else Rect2()


# {} if I can't say it, or already have.
static func deed(view: Dictionary, me: String) -> Dictionary:
	return {"ask": "ready", "args": {"phase": view.phase}} if Allowed.now("ready", view) and not view.players[me].ready else {}


# Nobody if there's nobody else to wait for.
static func faces(view: Dictionary, looks: Dictionary) -> Array:
	var here := _here(view).filter(func(player): return looks.has(player))
	return [] if here.size() < 2 else here.map(func(player): return {"look": looks[player], "is_ready": view.players[player].ready})


# Who I'm waiting for, once I'm ready myself.
static func words(view: Dictionary, me: String) -> String:
	var not_yet := _here(view).filter(func(player): return not view.players[player].ready)
	return "" if not_yet.is_empty() or not_yet.has(me) else "Waiting for %s" % PlainList.of(not_yet)


# The day starts without them after a minute.
static func holding_up(view: Dictionary) -> String:
	if view.awaited.is_empty():
		return ""
	return "Waiting a minute for %s to come back." % (PlainList.of(view.awaited) if view.awaited.size() <= MOST_NAMES else "%d people" % view.awaited.size())


static func _here(view: Dictionary) -> Array:
	return view.players.keys().filter(func(player): return view.players[player].connected)


func _ready() -> void:
	get_window().size_changed.connect(_fit)


func _process(delta: float) -> void:
	_settling -= delta


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_press()


func _unhandled_input(event: InputEvent) -> void:
	if visible and not _deed.is_empty() and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_press()


func _press() -> void:
	if _settling <= 0.0:
		_pressed.call(_deed)


func _light_up(is_on: bool) -> void:
	_has_mouse = is_on
	queue_redraw()


# In the corner, as big as what's in it: the faces, then the words or my button.
func _fit() -> void:
	var faces_size := _faces_size()
	var parts := [_size_of(_holding_up), faces_size, _button_size() if not _button.is_empty() else _size_of(_who)].filter(func(part): return part != Vector2.ZERO)
	size = Vector2.ZERO
	for part in parts:
		size = Vector2(maxf(size.x, part.x), size.y + part.y + (GAP if size.y > 0.0 else 0.0)).ceil()
	position = Vector2(MARGIN, get_viewport_rect().size.y - MARGIN - size.y)
	queue_redraw()


func _faces_size() -> Vector2:
	if _faces.is_empty():
		return Vector2.ZERO
	var each := Pixels.of(self)
	var one := IconPictures.SIZE + 2.0
	return Vector2(_faces.size() * (one + FACE_GAP) - FACE_GAP, one) * each


static func _size_of(words: String) -> Vector2:
	return Vector2.ZERO if words == "" else Brush.words_size(words)


func _button_size() -> Vector2:
	return Brush.new(self).line_size(_button) + Vector2.ONE * PAD * 2.0


func _draw() -> void:
	var brush := Brush.new(self)
	var top := 0.0
	if _holding_up != "":
		var held := _size_of(_holding_up)
		brush.words(_holding_up, held / 2.0)
		top = held.y + GAP
	var x := 0.0
	for one in _faces:
		var face := Faces.of(one.look)
		brush.picture(face, Vector2(x, top), Color.WHITE if one.is_ready else NOT_YET)
		if one.is_ready:
			var tick := Icons.small("tick")
			brush.picture(tick, Vector2(x, top) + (face.get_size() - tick.get_size()) * brush.each)
		x += (face.get_width() + FACE_GAP) * brush.each
	if not _button.is_empty():
		var box := _button_size()
		var rect := Rect2(Vector2(0.0, size.y - box.y), box)
		brush.box(rect, Strip.HIGHLIGHT if _has_mouse else Brush.DARK)
		brush.line(_button, rect.position + Vector2.ONE * PAD, Brush.DARK if _has_mouse else Brush.LIGHT)
	elif _who != "":
		brush.words(_who, Vector2(_size_of(_who).x / 2.0, size.y - _size_of(_who).y / 2.0))
