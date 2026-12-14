class_name PixelRoom
extends Control

# Room for a box to type in. The box is laid out in screen pixels and not in units, so what's typed lands on whole ones
# like every other word.

var _edit: Control
var _font_size: int
# Never less than this, whatever the window.
var _least: float


func _init(edit: Control, font_size: int) -> void:
	_edit = edit
	_font_size = font_size
	custom_minimum_size = edit.custom_minimum_size
	_least = custom_minimum_size.y
	edit.custom_minimum_size = Vector2.ZERO
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_notify_transform(true)
	add_child(edit)


func _ready() -> void:
	Engine.get_main_loop().root.size_changed.connect(_fit)
	resized.connect(_fit)
	_fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED and is_node_ready():
		_fit()


func _fit() -> void:
	var scale_now := Brush.screen_scale()
	custom_minimum_size.y = maxf(_least, ceilf(Brush.words_size("A", -1.0, _font_size).y))
	_edit.add_theme_font_size_override("font_size", Brush.dot(_font_size) * PixelFont.DOTS)
	_edit.add_theme_constant_override("caret_width", Brush.dot(_font_size))
	_edit.scale = Vector2.ONE / scale_now
	_edit.size = (size * scale_now).round()
	# The font leaves more room over its letters than under them.
	_edit.position = Brush.snapped_on(self, Vector2(0.0, -Brush.dot(_font_size) / scale_now))
