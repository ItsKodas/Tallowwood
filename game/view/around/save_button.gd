class_name SaveButton
extends BaseButton

# One save: who I am there, what the place is called, and how far along it is, or that I'd be new there.

signal pointed_at

const PAD := Vector2(8.0, 6.0)
const WIDTH := 330.0
const BETWEEN := 10.0
const LINES := 8.0
# Between the lines when there are three, so a list of them still fits the smallest window.
const CLOSER := 3.0
# How big the face is with its edge, in chunky pixels.
const SIDE := 13
const SMALL := Brush.WORDS - 2
const NO_NAME := "No name yet"

var _name: String
var _about: String
# "New here." on a line of its own above about, or "".
var _new_here: String
# The same with more in it, drawn instead when it fits whole, or "".
var _fuller: String
var _face: Texture2D
var _is_main: bool


# look is mine there, or how I'd arrive if I've never been, or {} for no face. about is how far along it is, and is never
# cut short. new_here is "" unless I'd be new there, and fuller is new_here with more in it, shown only if it all fits.
func _init(name: String, about: String, look: Dictionary, main: bool, new_here := "", fuller := "") -> void:
	_name = NO_NAME if name == "" else name
	_about = about
	_new_here = new_here
	_fuller = fuller
	_face = null if look.is_empty() else Faces.of(look)
	_is_main = main
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for changed in [mouse_entered, mouse_exited, button_down, button_up, resized]:
		changed.connect(queue_redraw)
	mouse_entered.connect(pointed_at.emit)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


# Wide enough for the whole of about, however long that is, and a line taller when I'd be new there.
func _fit() -> void:
	var high := _words_high() + PAD.y * 2.0 + 4.0
	var wide := Brush.words_size(_about, -1.0, SMALL).x + PAD.x * 2.0 + SIDE * Pixels.of(self) + BETWEEN
	custom_minimum_size = Vector2(maxf(WIDTH, wide), maxf(high, SIDE * Pixels.of(self) + PAD.y * 2.0)).ceil()
	queue_redraw()


# The name and the lines under it.
func _words_high() -> float:
	return Brush.capital() + (_between() + Brush.capital(SMALL)) * (2 if _new_here != "" else 1)


func _between() -> float:
	return CLOSER if _new_here != "" else LINES


# The line saying I'd be new there: the fuller one if it fits whole, else new_here. "" if I've been there.
func shown_new_here() -> String:
	if _fuller != "" and Brush.words_size(_fuller, -1.0, SMALL).x <= about_room():
		return _fuller
	return _new_here


# How wide the words beside the face can be.
func about_room() -> float:
	return size.x - PAD.x - SIDE * Brush.new(self).each - BETWEEN - PAD.x


func _draw() -> void:
	var brush := Brush.new(self)
	var fill := PlainLook.HIGHLIGHT if _is_main else Brush.DARK
	if is_hovered():
		fill = fill.lightened(0.2) if _is_main else ChunkyButton.LIT
	brush.box(Rect2(Vector2.ZERO, size), fill)
	var ink := Brush.DARK if _is_main else Brush.LIGHT
	var faint := ink if _is_main else Chunky.FAINT
	var side := SIDE * brush.each
	if _face != null:
		brush.picture(_face, Vector2(PAD.x, (size.y - side) / 2.0))
	var x := PAD.x + side + BETWEEN
	var room := about_room()
	var y := (size.y - _words_high()) / 2.0 + Brush.capital()
	Brush.write(self, Brush.trimmed(_name, room), Vector2(x, y), ink)
	for line in ([shown_new_here()] if _new_here != "" else []) + [Brush.trimmed(_about, room, SMALL)]:
		y += _between() + Brush.capital(SMALL)
		Brush.write(self, line, Vector2(x, y), faint, SMALL)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()
