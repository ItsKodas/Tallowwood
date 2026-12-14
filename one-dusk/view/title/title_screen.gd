class_name TitleScreen
extends Control

# The first thing anyone sees: New, Load and Co-op along the bottom. The picture behind them is TitleView.

signal chosen(way: String)

# In small pixels of the picture behind.
const BETWEEN := 8
const BUTTONS_FROM_BOTTOM := 12
# Close to the edge, so the words stay under the buttons.
const MARGIN := 5
const CREDIT := "The Glass House Mountains are on the Country of the Jinibara and Kabi Kabi peoples."
const NOTHING_SAVED := "Nothing's saved on this PC yet"

var _view: TitleView
var _buttons: Array[SignButton] = []


func _init(view: TitleView, can_load: bool) -> void:
	_view = view
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add("New", Opening.NEW, "Start a new truck stop")
	_add("Load", Opening.LOAD, "Carry on from a saved day" if can_load else NOTHING_SAVED)
	_add("Co-op", Opening.COOP, "Host for your friends, or join them")
	_buttons[1].disabled = not can_load
	_corner(CREDIT, Control.PRESET_BOTTOM_LEFT, Control.GROW_DIRECTION_END)
	_corner("One Dusk, build %s" % Session.version, Control.PRESET_BOTTOM_RIGHT, Control.GROW_DIRECTION_BEGIN)


func _ready() -> void:
	_view.fitted.connect(_fit)
	_fit()


func _fit() -> void:
	var each := _view.unit()
	var wide := SignButton.CELLS.x + BETWEEN
	var left := roundi((_view.cells.x - wide * _buttons.size() + BETWEEN) / 2.0)
	for i in _buttons.size():
		_buttons[i].position = Vector2(left + wide * i, _view.cells.y - BUTTONS_FROM_BOTTOM - SignButton.CELLS.y) * each
		_buttons[i].size = SignButton.CELLS * each
		_buttons[i].queue_redraw()


func _add(words: String, way: String, tip: String) -> void:
	var button := SignButton.new(words, chosen.emit.bind(way))
	button.tooltip_text = tip
	_buttons.append(button)
	add_child(button)


func _corner(words: String, corner: int, grows: int) -> void:
	var label := Chunky.label(words, Brush.WORDS - 2, Brush.LIGHT)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, MARGIN)
	label.grow_horizontal = grows
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(label)
