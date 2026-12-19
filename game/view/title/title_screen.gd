class_name TitleScreen
extends Control

# The first thing anyone sees: New, Load and Co-op along the bottom, and a small Exit in the corner. The picture behind them is TitleView.

signal chosen(way: String)
signal exit_pressed
signal settings_pressed

# In small pixels of the picture behind.
const BETWEEN := 8
const BUTTONS_FROM_BOTTOM := 12
# Close to the edge, so the words stay under the buttons.
const MARGIN := 5
const CREDIT := "The Glass House Mountains are on the Country of the Jinibara and Kabi Kabi peoples."
const NOTHING_SAVED := "Nothing's saved on this PC yet"
const NEWER := "%s %s is out. Get it"
const NEWER_TIP := "Opens the download page in your web browser"

# Only the real game asks GitHub whether there's a newer one. Tests set what opens a page.
static var asks_for_updates := OS.has_feature("template")
static var opener := func(page: String): OS.shell_open(page)

var _view: TitleView
var _buttons: Array[SignButton] = []
var _exit: SignButton
var _settings: SignButton
var _credit: Control
var _version: Control
# Up in the top corner, once there's a newer version out.
var newer: ChunkyButton = null


func _init(view: TitleView, can_load: bool) -> void:
	_view = view
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add("New", chosen.emit.bind(Opening.NEW), "Start on fresh land")
	_add("Load", chosen.emit.bind(Opening.LOAD), "Carry on with saved land" if can_load else NOTHING_SAVED)
	_add("Co-op", chosen.emit.bind(Opening.COOP), "Host for your friends, or join a friend's game")
	_exit = SignButton.new("Exit", exit_pressed.emit, SignButton.SMALL)
	_exit.tooltip_text = "Close the game"
	add_child(_exit)
	_settings = SignButton.new("Settings", settings_pressed.emit, SignButton.SMALL_WIDE)
	_settings.tooltip_text = "Sound, keys and online"
	add_child(_settings)
	_buttons[1].disabled = not can_load
	_credit = _corner(CREDIT, Control.PRESET_BOTTOM_LEFT, Control.GROW_DIRECTION_END)
	_version = _corner("%s, version %s" % [Brand.NAME, Session.version], Control.PRESET_BOTTOM_RIGHT, Control.GROW_DIRECTION_BEGIN)


func _ready() -> void:
	_view.fitted.connect(_fit)
	_fit()
	if asks_for_updates:
		var updates := Updates.new(Session.version)
		updates.found.connect(show_newer)
		add_child(updates)


func show_newer(version: String, page: String) -> void:
	if newer != null:
		return
	newer = ChunkyButton.new([{"words": NEWER % [Brand.NAME, version]}], func(): opener.call(page), true)
	newer.tooltip_text = NEWER_TIP
	add_child(newer)
	_fit()


func _fit() -> void:
	# There's only room for one in a small window. The next screen says the version too.
	_version.visible = _credit.get_combined_minimum_size().x + _version.get_combined_minimum_size().x + MARGIN * 3.0 < size.x
	var wide: int = SignButton.BIG.cells.x + BETWEEN
	var left := roundi((_view.cells.x - wide * _buttons.size() + BETWEEN) / 2.0)
	for i in _buttons.size():
		_put(_buttons[i], left + wide * i)
	_put(_exit, _view.cells.x - MARGIN - _exit.cells.x)
	# Left of Exit, or above it where the big signs leave no room.
	var beside := _view.cells.x - MARGIN - _exit.cells.x - BETWEEN - _settings.cells.x
	if beside >= left + wide * _buttons.size():
		_put(_settings, beside)
	else:
		_put(_settings, _view.cells.x - MARGIN - _settings.cells.x)
		_settings.position.y -= (_exit.cells.y + BETWEEN) * _view.unit()
	if newer != null:
		newer.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, MARGIN * _view.unit())


# This far across, with its foot in line with all the others.
func _put(button: SignButton, across: int) -> void:
	button.position = Vector2(across, _view.cells.y - BUTTONS_FROM_BOTTOM - button.cells.y) * _view.unit()
	button.size = button.cells * _view.unit()
	button.queue_redraw()


func _add(words: String, on_press: Callable, tip: String) -> void:
	var button := SignButton.new(words, on_press)
	button.tooltip_text = tip
	_buttons.append(button)
	add_child(button)


func _corner(words: String, corner: int, grows: int) -> Control:
	var label := Chunky.label(words, Brush.WORDS - 2, Brush.LIGHT)
	label.is_edged = true
	label.set_anchors_and_offsets_preset(corner, Control.PRESET_MODE_MINSIZE, MARGIN)
	label.grow_horizontal = grows
	label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(label)
	return label
