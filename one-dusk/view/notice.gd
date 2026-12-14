class_name Notice
extends Control

# One plain sentence or two over everything else, with up to two buttons. Enter presses the first, the orange one.

const WIDTH := 460.0
const SHADE := Color(0.13, 0.11, 0.18, 0.6)

var _text := Chunky.paragraph("", WIDTH)
var _buttons := Chunky.row([], 10)


func _init() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.add_child(ChunkyPanel.new([_text, _buttons], 18.0, 16))
	add_child(shade)
	add_child(middle)


# choices: {button text: what it does}. Every one closes the notice first.
func say(text: String, choices: Dictionary) -> void:
	_text.text = text
	for button in _buttons.get_children():
		_buttons.remove_child(button)
		button.queue_free()
	for choice in choices:
		_buttons.add_child(ChunkyButton.new([{"words": choice}], _choose.bind(choices[choice]), choice == choices.keys()[0]))
	show()


func words() -> String:
	return _text.text if visible else ""


func _choose(what: Callable) -> void:
	hide()
	what.call()


# Before anything being typed in or walked with gets it.
func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey:
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]:
		(_buttons.get_child(0) as ChunkyButton).pressed.emit()
