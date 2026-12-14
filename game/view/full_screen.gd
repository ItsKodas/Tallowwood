class_name FullScreen
extends Node

# F11, or Alt and Enter, fills the screen without a border, and the same again goes back. It works everywhere, so it must be
# the last thing in the scene: that's who hears keys first, before anything that Enter would press. Godot has an Alt and
# Enter of its own, which project.godot turns off, or they'd undo each other.

var _before := Window.MODE_WINDOWED


func _input(event: InputEvent) -> void:
	if not is_switch(event):
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.is_echo():
		switch()


static func is_switch(event: InputEvent) -> bool:
	return event is InputEventKey and (event.physical_keycode == KEY_F11 or event.alt_pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER])


func switch() -> void:
	var window := get_window()
	if window.mode == Window.MODE_FULLSCREEN:
		window.mode = _before
	else:
		_before = Window.MODE_MAXIMIZED if window.mode == Window.MODE_MAXIMIZED else Window.MODE_WINDOWED
		# Not the exclusive kind, so other windows can still come in front.
		window.mode = Window.MODE_FULLSCREEN
