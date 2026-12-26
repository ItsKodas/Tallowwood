class_name ChunkyButton
extends BaseButton

# A button with icons, pictures, keys and words on it, in parts as for Brush. The orange one is the next thing to do.
# Only the mouse works it, so it never takes the keyboard from whoever is walking or typing.

const PAD := Vector2(10.0, 6.0)
# Between over and parts.
const OVER_GAP := 4.0
const LIT := Color("4a3f61")
const CANT := Color(1.0, 1.0, 1.0, 0.4)
const DOT := Color("ff8a75")

var parts: Array:
	set(value):
		parts = value
		_fit()
# A line of its own over parts, or [] for none. Both start at the left.
var over := []:
	set(value):
		over = value
		_fit()
# Room round what's on it.
var pad := PAD:
	set(value):
		pad = value
		_fit()
var is_main := false:
	set(value):
		is_main = value
		queue_redraw()
# A small square in the top right corner: something new behind it.
var has_dot := false:
	set(value):
		if has_dot != value:
			has_dot = value
			queue_redraw()
# How many of something's new behind it, in red over its top right corner.
var number := 0:
	set(value):
		if number != value:
			number = value
			queue_redraw()


func _init(with: Array, on_press := Callable(), main := false) -> void:
	parts = with
	is_main = main
	focus_mode = Control.FOCUS_NONE
	set_notify_transform(true)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for changed in [mouse_entered, mouse_exited, button_down, button_up, resized]:
		changed.connect(queue_redraw)
	toggled.connect(func(_is_on): queue_redraw())
	if on_press.is_valid():
		pressed.connect(on_press)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	if is_inside_tree():
		custom_minimum_size = (_words_size(Brush.new(self)) + pad * 2.0).ceil()
		queue_redraw()


func _words_size(brush: Brush) -> Vector2:
	var under := brush.line_size(parts)
	if over.is_empty():
		return under
	var top := brush.line_size(over)
	return Vector2(maxf(top.x, under.x), top.y + OVER_GAP + under.y)


func _draw() -> void:
	var brush := Brush.new(self)
	var fill := PlainLook.HIGHLIGHT if is_main or button_pressed and toggle_mode else Brush.DARK
	var is_lit := fill == PlainLook.HIGHLIGHT
	if is_hovered() and not disabled:
		fill = fill.lightened(0.2) if is_lit else LIT
	self_modulate = CANT if disabled else Color.WHITE
	brush.box(Rect2(Vector2.ZERO, size), fill)
	var ink := Brush.DARK if is_lit else Brush.LIGHT
	var at := ((size - _words_size(brush)) / 2.0).round()
	if not over.is_empty():
		brush.line(over, at, ink)
		at.y += brush.line_size(over).y + OVER_GAP
	brush.line(parts, at, ink)
	if has_dot:
		var side := maxf(roundf(size.y / 6.0), 3.0)
		draw_rect(Rect2(Vector2(size.x - side - 2.0, 2.0), Vector2(side, side)), DOT)
	if number > 0:
		brush.number(number, Vector2(size.x + brush.each * 3.0, -brush.each * 4.0))


func _make_custom_tooltip(for_text: String) -> Object:
	return Brush.tip(for_text)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		queue_redraw()
