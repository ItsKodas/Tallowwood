class_name TitleScreen
extends Control

# The first thing anyone sees: New, Load and Co-op big along the bottom, and Characters, Settings and Exit smaller under
# them. The picture behind them is TitleView.

signal chosen(way: String)
signal exit_pressed
signal characters_pressed
signal settings_pressed

# In small pixels of the picture behind.
const BETWEEN := 5
# Between the big row and the small one.
const ROWS_APART := 3
# Enough to clear the credit and the version along the bottom edge, even at the smallest UI size.
const BUTTONS_FROM_BOTTOM := 14
# Close to the edge, so the words stay under the buttons.
const MARGIN := 5
const CREDIT := "The Glass House Mountains are on the Country of the Jinibara and Kabi Kabi peoples."
const NOTHING_SAVED := "Nothing's saved on this PC yet"
const NEWER := "%s %s is out. Get it"
const NEWER_TIP := "Opens the download page in your web browser"
const SILENT := "Some music or sounds are missing. Unzip the whole download again, or verify the game's files on Steam."
const SILENT_WIDTH := 400.0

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
# Under the game's name, if any of the music or sounds didn't come with the game.
var silent: ChunkyPanel = null


func _init(view: TitleView, can_load: bool) -> void:
	_view = view
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add("New", chosen.emit.bind(Opening.NEW), "Start on fresh land", SignButton.BIG)
	_add("Load", chosen.emit.bind(Opening.LOAD), "Carry on with saved land" if can_load else NOTHING_SAVED, SignButton.BIG)
	_add("Co-op", chosen.emit.bind(Opening.COOP), "Host for your friends, or join a friend's game", SignButton.BIG)
	_add("Characters", characters_pressed.emit, "Make and change your characters", SignButton.SMALL_LONG)
	_settings = SignButton.new("Settings", settings_pressed.emit, SignButton.SMALL_WIDE)
	_settings.tooltip_text = "Sound, keys and online"
	add_child(_settings)
	_exit = SignButton.new("Exit", exit_pressed.emit, SignButton.SMALL)
	_exit.tooltip_text = "Close the game"
	add_child(_exit)
	_buttons[1].disabled = not can_load
	_credit = _corner(CREDIT, Control.PRESET_BOTTOM_LEFT, Control.GROW_DIRECTION_END)
	_version = _corner("%s, version %s" % [Brand.NAME, Session.version], Control.PRESET_BOTTOM_RIGHT, Control.GROW_DIRECTION_BEGIN)


func _ready() -> void:
	_view.fitted.connect(_fit)
	_fit()
	if not AudioFiles.missing().is_empty():
		show_silent()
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


func show_silent() -> void:
	if silent != null:
		return
	silent = ChunkyPanel.new([Chunky.paragraph(SILENT, SILENT_WIDTH)], 8.0)
	add_child(silent)
	_fit()


func _fit() -> void:
	# There's only room for one in a small window. The next screen says the version too.
	_version.visible = _credit.get_combined_minimum_size().x + _version.get_combined_minimum_size().x + MARGIN * 3.0 < size.x
	var under: Array[SignButton] = [_buttons[3], _settings, _exit]
	var under_top := _view.cells.y - BUTTONS_FROM_BOTTOM - _exit.cells.y
	_row(under, under_top)
	_row(_buttons.slice(0, 3), under_top - ROWS_APART - _buttons[0].cells.y)
	if newer != null:
		# In the top left corner, opposite the music button.
		newer.position = Vector2(MARGIN, MARGIN) * _view.unit()
		newer.size = newer.get_combined_minimum_size()
	if silent != null:
		var under_name := TitleView.sign_top(roundi(_view.cells.y)) + TitleSign.size().y + MARGIN
		silent.size = silent.get_combined_minimum_size()
		silent.position = Vector2((size.x - silent.size.x) / 2.0, under_name * _view.unit()).round()


# Side by side in the middle, this far down.
func _row(signs: Array[SignButton], down: int) -> void:
	var across := BETWEEN * (signs.size() - 1)
	for button in signs:
		across += button.cells.x
	var next := roundi((_view.cells.x - across) / 2.0)
	for button in signs:
		_put(button, next, down)
		next += button.cells.x + BETWEEN


# This far across and down, in small pixels.
func _put(button: SignButton, across: int, down: int) -> void:
	button.position = Vector2(across, down) * _view.unit()
	button.size = button.cells * _view.unit()
	button.queue_redraw()


func _add(words: String, on_press: Callable, tip: String, sizes: Dictionary) -> void:
	var button := SignButton.new(words, on_press, sizes)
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
