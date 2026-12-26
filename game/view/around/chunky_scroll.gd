class_name ChunkyScroll
extends ScrollContainer

# A list that may be too long for the window. It's as tall as what's in it, up to at_most, and then the wheel moves it.

const BAR := 6.0
const ROOM := 8

var at_most := INF:
	set(value):
		if at_most != value:
			at_most = value
			_fit()

# Always at_most tall, however little is in it.
var fills := false:
	set(value):
		if fills != value:
			fills = value
			_fit()
# What's in it is as wide without the bar as with it.
var keeps_room := false:
	set(value):
		if keeps_room != value:
			keeps_room = value
			_fit()

var _list: Control
var _held := MarginContainer.new()


func _init(list: Control) -> void:
	_list = list
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_mode = Control.FOCUS_NONE
	_held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_held.mouse_filter = Control.MOUSE_FILTER_PASS
	_held.add_child(list)
	add_child(_held)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.minimum_size_changed.connect(_fit)
	var bar := get_v_scroll_bar()
	bar.custom_minimum_size.x = BAR
	for part: Array in [["scroll", PlainLook.FAINT.darkened(0.6)], ["grabber", Brush.LIGHT], ["grabber_highlight", PlainLook.HIGHLIGHT], ["grabber_pressed", PlainLook.HIGHLIGHT]]:
		var look := StyleBoxFlat.new()
		look.bg_color = part[1]
		look.content_margin_left = BAR / 2.0
		look.content_margin_right = BAR / 2.0
		bar.add_theme_stylebox_override(part[0], look)


func _ready() -> void:
	_fit()


func is_long() -> bool:
	return _list.get_combined_minimum_size().y > at_most


func _fit() -> void:
	_held.add_theme_constant_override("margin_right", ROOM if is_long() else ROOM + int(BAR) if keeps_room else 0)
	custom_minimum_size.y = at_most if fills and is_finite(at_most) else minf(_list.get_combined_minimum_size().y, at_most)
