class_name PanelRow
extends VBoxContainer

# One row of a panel, from a page: {key, name, detail, buttons: [{text, do}]}. With a name, the buttons go beside
# the words, or under them if it's wide. Without one, the button comes first and the detail explains it.
# The same nodes are kept while the world changes behind the panel, so a click is never lost halfway.

signal chose(key: String, deed: Dictionary)

var key := ""

var _deeds: Array[Dictionary] = []
var _buttons: Array[Button] = []
var _name := PlainLook.paragraph("")
var _detail := PlainLook.paragraph("", PlainLook.SMALL, PlainLook.FAINT)
var _note := PlainLook.paragraph("", PlainLook.SMALL, PlainLook.AMBER)
var _words: VBoxContainer
var _beside := PlainLook.row([], 8)
var _below := PlainLook.row([], 8)


func _init(row_key: String) -> void:
	key = row_key
	add_theme_constant_override("separation", 4)
	_words = PlainLook.stack([_name, _detail], 2)
	_words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_beside.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part in [PlainLook.row([_words, _beside], 12), _below, _note]:
		add_child(part)


func show_row(row: Dictionary, note: String) -> void:
	var is_choice: bool = row.name == ""
	_set_words(_name, row.name)
	_set_words(_detail, row.detail)
	_set_words(_note, note)
	_below.visible = is_choice or row.get("wide", false)
	_beside.visible = not _below.visible and not row.buttons.is_empty()
	_words.get_parent().visible = not is_choice or row.detail != ""
	move_child(_below, 0 if is_choice else 1)
	_deeds.assign(row.buttons.map(func(button): return button.do))
	while _buttons.size() < row.buttons.size():
		_buttons.append(_make_button(_buttons.size()))
	for i in _buttons.size():
		_buttons[i].visible = i < row.buttons.size()
		if _buttons[i].visible:
			_show_button(_buttons[i], row.buttons[i], is_choice)


func _show_button(button: Button, what: Dictionary, is_choice: bool) -> void:
	var side := _below if _below.visible else _beside
	if button.get_parent() != side:
		if button.get_parent() != null:
			button.get_parent().remove_child(button)
		side.add_child(button)
	button.text = what.text
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL if is_choice else Control.SIZE_SHRINK_BEGIN
	# Tasting is quieter than the button beside it that does something.
	button.theme_type_variation = StationPanel.QUIET_BUTTON if what.do.has("note") and not is_choice else &""


func _make_button(number: int) -> Button:
	var out := PlainLook.button("", func(): chose.emit(key, _deeds[number]))
	# No keyboard focus, or Space and Enter would press it.
	out.focus_mode = Control.FOCUS_NONE
	return out


static func _set_words(label: Label, words: String) -> void:
	label.text = words
	label.visible = words != ""
