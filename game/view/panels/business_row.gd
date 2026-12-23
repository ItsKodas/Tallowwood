class_name BusinessRow
extends BaseButton

# Someone to ring for deliveries: what they sell, what they're called, their number and what they say for themselves.

const HIGH := 74.0
const PAD := 12.0
const ABOUT := Brush.WORDS - 2

# Which business it is, as Pages has it.
var who: String
var _kind: Dictionary


func _init(whose: String, on_press: Callable) -> void:
	who = whose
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


func _words_wide() -> float:
	return maxf(size.x - _x() - PAD, 1.0)


# The name can take two lines on a phone.
func _phone_at() -> float:
	return PAD + Brush.words_size(_kind.name, _words_wide(), Brush.WORDS + 2).y + 2.0


func _about_at() -> float:
	return _phone_at() + Brush.words_size(_kind.phone).y + 2.0


func _fit() -> void:
	if size.x > _x() * 1.5:
		custom_minimum_size.y = maxf(HIGH, ceilf(_about_at() + Brush.words_size(_kind.about, _words_wide(), ABOUT).y + PAD))
	queue_redraw()


func _draw() -> void:
	var brush := Brush.new(self)
	var paper := DeliveryApp.PAPER.lightened(0.6 if is_hovered() else 0.35)
	brush.box(Rect2(Vector2.ZERO, size), paper, DeliveryApp.INK)
	brush.picture(Icons.texture(_kind.icon), Vector2(PAD, PAD))
	Brush.write(self, _kind.name, Vector2(_x(), PAD + Brush.line_up(Brush.WORDS + 2)), DeliveryApp.INK, Brush.WORDS + 2, _words_wide())
	Brush.write(self, _kind.phone, Vector2(_x(), _phone_at() + Brush.line_up()), Color("b23a34"))
	Brush.write(self, _kind.about, Vector2(_x(), _about_at() + Brush.line_up(ABOUT)), DeliveryApp.FAINT_INK, ABOUT, _words_wide())
