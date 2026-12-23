class_name Console
extends Control

# The host's console, a strip at the top of the screen. The key left of 1 opens and closes it, and Esc closes it too. Tab
# fills in what's being typed, again for the next that fits, and Up and Down bring back earlier lines. It only opens on the
# host's PC, and on the title screen for the few things that need no game, and only once it's been turned on in Settings: see
# ConsoleCommands for what it can do.

const WIDTH := 680.0
const MARGIN := 10.0
# Lines shown above the box, enough for all of help and what was typed for it, and how many earlier typed lines Up can reach.
const SHOWN := 15
const KEPT := 30
const HELLO := "Console. Type help to see what you can do."
const HINT := "Tab fills in. Up for the last line. Esc closes."

# Whether this PC's turned it on. Main sets it from what's kept (ViewSettings.load_console).
static var is_on := false

var _edit := LineEdit.new()
var _list := Chunky.stack([], 4)
# The most choices the hint line shows.
const HINT_MOST := 12
var _panel: ChunkyPanel
var _hint := Chunky.label("", Brush.WORDS, PlainLook.FAINT)
var _can_open: Callable
var _opens: Callable
# {text, color}, the newest last.
var _lines: Array[Dictionary] = []
var _said: Array[String] = []
# How far back Up has gone in _said, or -1 for what's being typed.
var _back := -1
# What Tab steps through, and which it's on.
var _matches: Array[String] = []
var _match := -1


# opens is what the preset command opens one with: see ConsoleCommands.run.
func _init(can_open: Callable, opens := Callable()) -> void:
	_can_open = can_open
	_opens = opens
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_edit.max_length = 80
	_edit.placeholder_text = "Type a command"
	_edit.text_changed.connect(func(_text): _forget_matches())
	_hint.can_trim = true
	_hint.at_least = WIDTH
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_top = MARGIN
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel = ChunkyPanel.new([_list, Chunky.field(_edit, WIDTH), _hint], 12.0, 8)
	middle.add_child(_panel)
	top.add_child(middle)
	add_child(top)
	# Once the lines have wrapped to the new size.
	resized.connect(_fit, CONNECT_DEFERRED)
	_add(HELLO, PlainLook.FAINT)


func open() -> void:
	show()
	_edit.grab_focus()
	_show_hint()


func close() -> void:
	_edit.release_focus()
	_edit.clear()
	_forget_matches()
	_back = -1
	hide()


func lines() -> Array[String]:
	var out: Array[String] = []
	for line in _lines:
		out.append(line.text)
	return out


func typed() -> String:
	return _edit.text


# Before anything being typed in or walked with gets it.
func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed:
		return
	var key: int = event.physical_keycode
	if key == KEY_QUOTELEFT:
		if visible:
			if not event.echo:
				close()
		elif event.echo or not _can_open.call():
			# Some other box may want it.
			return
		else:
			open()
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	if key == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		if focus != _edit:
			# The host clicked into some other box, which keeps it.
			return
	else:
		_edit.grab_focus()
	match key:
		KEY_TAB:
			_complete(event.shift_pressed)
		KEY_ENTER, KEY_KP_ENTER:
			_submit()
		KEY_UP:
			_recall(1)
		KEY_DOWN:
			_recall(-1)
		_:
			return
	get_viewport().set_input_as_handled()


func _submit() -> void:
	var line := _edit.text.strip_edges()
	_back = -1
	_put("")
	if line == "":
		return
	_said.append(line)
	_said = _said.slice(-KEPT)
	_add("> " + line, PlainLook.FAINT)
	if Session.is_in() and not Session.is_host():
		close()
		return
	for reply in ConsoleCommands.run(Session.world, line, Session.me, _opens).split("\n", false):
		_add(reply, Brush.LIGHT)


func _complete(is_back: bool) -> void:
	if _matches.is_empty():
		_matches = ConsoleCommands.completions(_edit.text, Session.world)
		_match = -1
		if _matches.size() == 1:
			var only := _matches[0]
			# A command on its own goes straight on to what can follow it.
			_put(only + (" " if ConsoleCommands.takes_more(only) else ""))
			return
		if _matches.is_empty():
			return
	_match = posmod(_match + (-1 if is_back else 1), _matches.size())
	_put(_matches[_match], true)


func _recall(step: int) -> void:
	if _said.is_empty():
		return
	_back = clampi(_back + step, -1, _said.size() - 1)
	_put("" if _back == -1 else _said[_said.size() - 1 - _back])


# Sets what's typed, which text_changed doesn't hear. Unless it keeps them, Tab starts afresh from it.
func _put(text: String, keeps_matches := false) -> void:
	_edit.text = text
	_edit.caret_column = text.length()
	if not keeps_matches:
		_forget_matches()
	_show_hint()


func _forget_matches() -> void:
	_matches.clear()
	_match = -1
	_show_hint()


func _show_hint() -> void:
	var fits := _matches if not _matches.is_empty() else ConsoleCommands.completions(_edit.text, Session.world)
	if _edit.text.strip_edges() == "" or fits.is_empty():
		_hint.text = HINT
		return
	# Only the first few: give can take a thousand things, and laying them all out in pixel letters stalls the game.
	var last_words: Array = fits.slice(0, HINT_MOST).map(func(one): return ConsoleCommands.split(one)[-1])
	if fits.size() > HINT_MOST:
		last_words.append("and %d more" % (fits.size() - HINT_MOST))
	_hint.text = "  ".join(last_words)


func _add(text: String, color: Color) -> void:
	_lines.append({"text": text, "color": color})
	_lines = _lines.slice(-SHOWN)
	for child in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	for line in _lines:
		_list.add_child(Chunky.paragraph(line.text, WIDTH, Brush.WORDS, line.color))
	_fit()


# In a small window the oldest lines make way, so the box is never off the bottom.
func _fit() -> void:
	if not is_inside_tree():
		return
	var rows := _list.get_children()
	for row: Control in rows:
		row.show()
	for row: Control in rows.slice(0, -1):
		if _panel.get_combined_minimum_size().y <= size.y - MARGIN * 2.0:
			return
		row.hide()
