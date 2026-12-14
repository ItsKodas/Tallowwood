class_name StationPanel
extends PanelContainer

# The one panel on the screen. It shows whatever page(view, me) says, and follows the live view. A page is:
#   {title, lines: [words], rows: [see PanelRow], box: {hint, letters}}    box is a place to type, if there is one
#   {} means what I opened has gone away, and the panel closes
# A button's deed goes out through chose, for Hands to do. Three parts of a deed are the panel's own:
#   note      words to write under the row instead of asking for anything
#   typed     the argument that gets what's typed in the box
#   closes    the panel closes once the host has said yes
# Opened by Hands. E, Esc and the button close it.

signal chose(deed: Dictionary)
signal closed

const WIDTH := 440.0
const MARGIN := 16.0
const GAP := 12
const QUIET_BUTTON := &"QuietButton"
const QUIET := Color("584b7a")

var _page: Callable
var _showing := {}
var _notes := {}
# Every row by its key.
var _shown := {}
var _title := PlainLook.label("", PlainLook.BIG)
var _lines := PlainLook.paragraph("", PlainLook.SMALL, PlainLook.CREAM)
var _box := LineEdit.new()
var _rows := PlainLook.stack([], GAP)
var _scroll := ScrollContainer.new()
var _inside: VBoxContainer


func _init(page: Callable) -> void:
	_page = page
	theme = _theme()
	add_theme_stylebox_override("panel", NoteLook.box(Overlay.INK, Overlay.PAPER, 18.0, 14.0))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var close_button := PlainLook.button("Close", close, PlainLook.SMALL)
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.theme_type_variation = QUIET_BUTTON
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	_box.text_submitted.connect(func(_text): _box.release_focus())
	_inside = PlainLook.stack([PlainLook.row([_title, close_button]), _lines, _box, _scroll], GAP)
	add_child(_inside)
	_rows.minimum_size_changed.connect(_fit)
	_inside.minimum_size_changed.connect(_fit)


func _ready() -> void:
	get_parent_control().resized.connect(_fit)
	_fit()


func title() -> String:
	return _title.text


func show_view(view: Dictionary, me: String) -> void:
	var page: Dictionary = _page.call(view, me)
	if page.is_empty():
		close()
	elif page != _showing:
		_showing = page
		_show_page(page)


func close() -> void:
	closed.emit()


func clear_box() -> void:
	_box.clear()


# Ahead of the box, which would keep Esc for itself.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


# E only gets here if nobody is typing.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("use"):
		get_viewport().set_input_as_handled()
		close()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_box.release_focus()


func _show_page(page: Dictionary) -> void:
	_title.text = page.title
	_lines.text = "\n".join(page.lines)
	_lines.visible = not page.lines.is_empty()
	_box.visible = page.has("box")
	if page.has("box"):
		_box.placeholder_text = page.box.hint
		_box.max_length = page.box.letters
	var keys: Array = page.rows.map(func(row): return row.key)
	for key in _shown.keys():
		if not keys.has(key):
			_rows.remove_child(_shown[key])
			_shown[key].queue_free()
			_shown.erase(key)
			_notes.erase(key)
	for i in keys.size():
		if not _shown.has(keys[i]):
			_shown[keys[i]] = PanelRow.new(keys[i])
			_shown[keys[i]].chose.connect(_on_chose)
			_rows.add_child(_shown[keys[i]])
		_rows.move_child(_shown[keys[i]], i)
		_shown[keys[i]].show_row(page.rows[i], _notes.get(keys[i], ""))


func _on_chose(key: String, deed: Dictionary) -> void:
	_box.release_focus()
	if deed.has("note"):
		_notes[key] = deed.note
		_show_page(_showing)
		return
	if deed.has("typed"):
		deed = deed.duplicate(true)
		deed.args[deed.typed] = _box.text
	chose.emit(deed)


# As tall as it needs to be, up to the height of the window. Longer lists scroll.
func _fit() -> void:
	if not is_inside_tree():
		return
	var room := get_parent_control().size
	var edges := get_theme_stylebox("panel").get_minimum_size().y
	var rest := _inside.get_combined_minimum_size().y - _scroll.get_combined_minimum_size().y + edges
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, room.y - MARGIN * 2.0 - rest)
	size = Vector2(WIDTH, rest + _scroll.custom_minimum_size.y)
	position = Vector2(room.x - WIDTH - MARGIN, (room.y - size.y) / 2.0).round()


# The usual look, with a second, quieter button.
static func _theme() -> Theme:
	var out := PlainLook.theme()
	out.set_type_variation(QUIET_BUTTON, "Button")
	var shades := {"normal": QUIET, "hover": QUIET.lightened(0.12), "pressed": QUIET.darkened(0.12), "disabled": QUIET}
	for state in shades:
		var box: StyleBoxFlat = out.get_stylebox(state, "Button").duplicate()
		box.bg_color = shades[state]
		out.set_stylebox(state, QUIET_BUTTON, box)
	for color in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		out.set_color(color, QUIET_BUTTON, PlainLook.CREAM)
	return out
