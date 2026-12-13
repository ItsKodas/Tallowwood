class_name Notice
extends Control

# One plain sentence or two over everything else, with up to two buttons.

const WIDTH := 560.0

var _text := PlainLook.paragraph("")
var _buttons := PlainLook.row([], 12)


func _init() -> void:
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(PlainLook.FIELD, 0.75)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = WIDTH
	_buttons.alignment = BoxContainer.ALIGNMENT_END
	panel.add_child(PlainLook.stack([_text, _buttons], 20))
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	middle.add_child(panel)
	add_child(shade)
	add_child(middle)


# choices: {button text: what it does}. Every one closes the notice first. Enter presses the first.
func say(text: String, choices: Dictionary) -> void:
	_text.text = text
	for button in _buttons.get_children():
		_buttons.remove_child(button)
		button.queue_free()
	for choice in choices:
		_buttons.add_child(PlainLook.button(choice, _choose.bind(choices[choice])))
	show()
	_buttons.get_child(0).grab_focus()


func _choose(what: Callable) -> void:
	hide()
	what.call()
