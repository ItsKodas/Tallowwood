class_name FullScreen
extends Node

# F11, or Alt and Enter, fills the screen without a border, and the same again goes back. It works everywhere, so it must be
# the last thing in the scene: that's who hears keys first, before anything that Enter would press. Godot has an Alt and
# Enter of its own, which project.godot turns off, or they'd undo each other.
#
# It also keeps how the window was for next time: its size, and whether it was maximised or filled the screen. The game
# starts the same way.

var _before := Window.MODE_WINDOWED
var settings_path: String
# How the window is, kept as it changes: once it's closing it may already be minimised.
var _size := Vector2i.ZERO
var _maximized := false
var _full := false


func _init(path := ViewSettings.SETTINGS_FILE) -> void:
	settings_path = path


func _ready() -> void:
	var window := get_window()
	_size = window.size
	if remembers():
		var kept := ViewSettings.load_window(settings_path)
		if kept["size"] != null:
			var room := DisplayServer.screen_get_usable_rect(window.current_screen)
			var size := fitted(kept["size"], window.min_size, room.size)
			window.size = size
			window.position = room.position + (room.size - size) / 2
			_size = size
		if kept.maximized:
			window.mode = Window.MODE_MAXIMIZED
		if kept.full_screen:
			_before = Window.MODE_MAXIMIZED if kept.maximized else Window.MODE_WINDOWED
			# Not the exclusive kind, so other windows can still come in front.
			window.mode = Window.MODE_FULLSCREEN
	_note(window)
	window.size_changed.connect(func(): _note(window))


# Not for a window with nothing to show, or a test window kept from taking the keyboard, which may share the player's
# settings and mustn't take over their screen.
static func remembers() -> bool:
	return DisplayServer.get_name() != "headless" and not ProjectSettings.get_setting("display/window/size/no_focus", false)


# A kept size that still fits this screen, and isn't smaller than the game allows.
static func fitted(size: Vector2i, smallest: Vector2i, room: Vector2i) -> Vector2i:
	return size.min(room).max(smallest)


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
		window.mode = Window.MODE_FULLSCREEN
	_note(window)
	_keep()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_keep()


func _note(window: Window) -> void:
	match window.mode:
		Window.MODE_WINDOWED:
			_size = window.size
			_maximized = false
			_full = false
		Window.MODE_MAXIMIZED:
			_maximized = true
			_full = false
		Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN:
			_maximized = _before == Window.MODE_MAXIMIZED
			_full = true


func _keep() -> void:
	if remembers():
		ViewSettings.save_window(_size, _maximized, _full, settings_path)
