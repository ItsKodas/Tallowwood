class_name BusinessRow
extends BaseButton

# One ad in the phone book: what they sell, what they're called, what they say for themselves and their number.

const HIGH := 74.0
const PAD := 12.0
const ABOUT := Brush.WORDS - 2

var _kind: Dictionary


func _init(who: String, on_press: Callable) -> void:
	_kind = Pages.BUSINESSES[who]
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_minimum_size.y = HIGH
	for changed in [mouse_entered, mouse_exited]:
		changed.connect(queue_redraw)
	resized.connect(_fit)
	pressed.connect(on_press)


func _ready() -> void:
	get_window().size_changed.connect(_fit)
	_fit()


func _x() -> float:
	return PAD * 2.0 + Icons.texture(_kind.icon).get_width() * Brush.new(self).each


func _about_at() -> float:
	return PAD + Brush.words_size(_kind.name, -1.0, Brush.WORDS + 2).y + 2.0


func _fit() -> void:
	if size.x > _x() * 1.5:
		custom_minimum_size.y = maxf(HIGH, ceilf(_about_at() + Brush.words_size(_kind.about, size.x - _x() - PAD, ABOUT).y + PAD))
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	var paper := PagesPanel.PAPER.lightened(0.6 if is_hovered() else 0.35)
	brush.box(Rect2(Vector2.ZERO, size), paper, PagesPanel.INK)
	brush.picture(Icons.texture(_kind.icon), Vector2(PAD, PAD))
	Brush.write(self, _kind.name, Vector2(_x(), PAD + Brush.line_up(Brush.WORDS + 2)), PagesPanel.INK, Brush.WORDS + 2)
	var phone: String = _kind.phone
	# The name matters more.
	if _x() + Brush.words_size(_kind.name, -1.0, Brush.WORDS + 2).x + PAD < size.x - PAD - Brush.words_size(phone).x:
		Brush.write(self, phone, Vector2(size.x - PAD - Brush.words_size(phone).x, PAD + Brush.line_up()), Color("b23a34"))
	Brush.write(self, _kind.about, Vector2(_x(), _about_at() + Brush.line_up(ABOUT)), PagesPanel.FAINT_INK, ABOUT, size.x - _x() - PAD)
