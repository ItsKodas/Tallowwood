class_name SaveButton
extends BaseButton

# One save: who I am there, what the place is called, and how far along it is, or that I'd be new there.

signal pointed_at

const PAD := Vector2(8.0, 6.0)
const WIDTH := 330.0
const BETWEEN := 10.0
const LINES := 8.0
# How big the face is with its edge, in chunky pixels.
const SIDE := 13
const SMALL := Brush.WORDS - 2
const NO_NAME := "No name yet"

var _name: String
var _about: String
var _face: Texture2D
var _is_main: bool


# look is mine there, or how I'd arrive if I've never been, or {} for no face. about's first words say if I'd be new there.
func _init(name: String, about: String, look: Dictionary, main: bool) -> void:
	_name = NO_NAME if name == "" else name
	_about = about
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


func _fit() -> void:
	var high := Brush.capital() + LINES + Brush.capital(SMALL) + PAD.y * 2.0 + 4.0
	custom_minimum_size = Vector2(WIDTH, maxf(high, SIDE * Pixels.of(self) + PAD.y * 2.0)).ceil()
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	var fill := PlainLook.HIGHLIGHT if _is_main else Brush.DARK
	if is_hovered():
		fill = fill.lightened(0.2) if _is_main else ChunkyButton.LIT
	brush.box(Rect2(Vector2.ZERO, size), fill)
	var ink := Brush.DARK if _is_main else Brush.LIGHT
	var side := SIDE * brush.each
	if _face != null:
		brush.picture(_face, Vector2(PAD.x, (size.y - side) / 2.0))
	var x := PAD.x + side + BETWEEN
	var room := size.x - x - PAD.x
	var high := Brush.capital() + LINES + Brush.capital(SMALL)
	var top := (size.y - high) / 2.0
	Brush.write(self, Brush.trimmed(_name, room), Vector2(x, top + Brush.capital()), ink)
	Brush.write(self, Brush.trimmed(_about, room, SMALL), Vector2(x, top + high), ink if _is_main else Chunky.FAINT, SMALL)


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()
