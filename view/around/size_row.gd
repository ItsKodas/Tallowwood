class_name SizeRow
extends HBoxContainer

# How big words and panels are, with a button each way. Only the mouse works it.

const WIDTH := 46.0
const NAME_WIDTH := 58.0

var _ui: UiSize
var _smaller := ChunkyButton.new([{"words": "-"}], func(): _ui.step(-1))
var _bigger := ChunkyButton.new([{"words": "+"}], func(): _ui.step(1))
var _now := Chunky.label("")


func _init(ui: UiSize) -> void:
	_ui = ui
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	_smaller.tooltip_text = "Smaller boxes. Words stop shrinking before they get hard to read."
	_bigger.tooltip_text = "Bigger"
	for part in [_smaller, _now, _bigger]:
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(part)


func _ready() -> void:
	_ui.changed.connect(_look)
	_look()


func _look() -> void:
	_now.text = "%d%%" % _ui.percent()
	_smaller.disabled = not _ui.can_step(-1)
	_bigger.disabled = not _ui.can_step(1)


# What a row is for, as wide as the others, so everything beside them lines up.
static func named(words: String) -> PixelLabel:
	var out := Chunky.label(words)
	out.at_least = NAME_WIDTH
	return out
