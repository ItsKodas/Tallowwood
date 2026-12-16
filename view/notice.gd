class_name Notice
extends Control

# One plain sentence or two over everything else, with up to two buttons. Enter presses the first, the orange one. Esc
# presses the last, unless say() is told which. It can have a box to type in as well.

const WIDTH := 460.0
const SHADE := Color(0.13, 0.11, 0.18, 0.6)

var _text := Chunky.paragraph("", WIDTH)
var _buttons := Chunky.row([], 10)
var _esc := -1
var _edit := LineEdit.new()
var _field := Chunky.field(_edit, WIDTH)


func _init() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.add_child(ChunkyPanel.new([_text, _field, _buttons], 18.0, 16))
	add_child(shade)
	add_child(middle)


# choices: {button text: what it does}. Every one closes the notice first.
func say(text: String, choices: Dictionary, esc := -1) -> void:
	_esc = esc
	_text.text = text
	_field.hide()
	for button in _buttons.get_children():
		_buttons.remove_child(button)
		button.queue_free()
	for choice in choices:
		_buttons.add_child(ChunkyButton.new([{"words": choice}], _choose.bind(choices[choice]), choice == choices.keys()[0]))
	show()


# Like say(), with what's been typed already. typed() says what's there now.
func ask(text: String, so_far: String, longest: int, choices: Dictionary) -> void:
	say(text, choices)
	_edit.max_length = longest
	_edit.text = so_far
	_field.show()
	_edit.grab_focus()
	_edit.select_all()


func typed() -> String:
	return _edit.text


func words() -> String:
	return _text.text if visible else ""


func _choose(what: Callable) -> void:
	hide()
	what.call()


# Before anything being typed in or walked with gets it.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	var is_enter: bool = event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]
	var is_esc: bool = event.physical_keycode == KEY_ESCAPE
	# Tab would move on to a box behind this one.
	if _field.visible and not is_enter and not is_esc and event.physical_keycode != KEY_TAB:
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.echo and is_enter:
		(_buttons.get_child(0) as ChunkyButton).pressed.emit()
	elif event.pressed and not event.echo and is_esc:
		(_buttons.get_child(_esc) as ChunkyButton).pressed.emit()
