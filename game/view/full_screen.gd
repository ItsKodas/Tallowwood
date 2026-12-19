class_name FullScreen
extends Node

# F11, or Alt and Enter, fills the screen without a border, and the same again goes back. It works everywhere, so it must be
# the last thing in the scene: that's who hears keys first, before anything that Enter would press. Godot has an Alt and
# Enter of its own, which project.godot turns off, or they'd undo each other.
#
# It also keeps how the window was for next time: its size, and whether it was maximised or filled the screen. The game
# starts the same way.

# When the window goes to or from the full screen, however that was asked.
signal changed

var _before := Window.MODE_WINDOWED
var settings_path: String
# Only the real game keeps its window. A test window may share the player's settings and mustn't take over their screen.
var _keeps: bool
var _smallest: Vector2i
# How the window is, kept as it changes: once it's closing it may already be minimised.
var _size := Vector2i.ZERO
var _screen := -1
var _maximized := false
var _full := false
# While F11 changes the window, which passes through sizes in between.
var _switching := false


func _init(path := ViewSettings.SETTINGS_FILE, keeps := false, smallest := Vector2i.ONE) -> void:
	settings_path = path
	_keeps = keeps
	_smallest = smallest


func _ready() -> void:
	var window := get_window()
	_size = window.size
	_screen = window.current_screen
	if remembers():
		var kept := ViewSettings.load_window(settings_path)
		if kept["screen"] >= 0 and kept["screen"] < DisplayServer.get_screen_count():
			window.current_screen = kept["screen"]
		if kept["size"] != null:
			# The title bar and edges go round the size kept, and must fit on the screen too.
			var room := DisplayServer.screen_get_usable_rect(window.current_screen)
			var edges := window.get_size_with_decorations() - window.size
			var size := fitted(kept["size"], _smallest, room.size - edges)
			window.size = size
			# Centred with its edges, taking the sides and bottom as the same width and the rest as the title bar.
			var corner := room.position + (room.size - size - edges) / 2
			window.position = corner + Vector2i(edges.x / 2, edges.y - edges.x / 2)
			_size = size
		if kept.maximized:
			window.mode = Window.MODE_MAXIMIZED
		if kept.full_screen:
			_before = Window.MODE_MAXIMIZED if kept.maximized else Window.MODE_WINDOWED
			# Not the exclusive kind, so other windows can still come in front.
			window.mode = Window.MODE_FULLSCREEN
	_note(window)
	window.size_changed.connect(func(): _note(window))


# Not for a window with nothing to show, or a test window kept from taking the keyboard.
func remembers() -> bool:
	return _keeps and DisplayServer.get_name() != "headless" and not ProjectSettings.get_setting("display/window/size/no_focus", false)


# A kept size that still fits this screen, and isn't smaller than the game allows.
static func fitted(size: Vector2i, smallest: Vector2i, room: Vector2i) -> Vector2i:
	return size.min(room).max(smallest)


func _input(event: InputEvent) -> void:
	if not is_switch(event):
		return
	get_viewport().set_input_as_handled()
	if event.pressed and not event.is_echo():
		switch()


# Whether it's full screen, as asked.
func is_full() -> bool:
	return _full


static func is_switch(event: InputEvent) -> bool:
	return event is InputEventKey and (event.physical_keycode == KEY_F11 or event.alt_pressed and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER])


func switch() -> void:
	var window := get_window()
	var full := window.mode != Window.MODE_FULLSCREEN
	_note(window)
	_switching = true
	if full:
		_before = Window.MODE_MAXIMIZED if window.mode == Window.MODE_MAXIMIZED else Window.MODE_WINDOWED
		# Not the exclusive kind, so other windows can still come in front.
		window.mode = Window.MODE_FULLSCREEN
	else:
		window.mode = _before
	_switching = false
	# As asked, not as the window says, as some only change a moment later.
	_full = full
	_maximized = _before == Window.MODE_MAXIMIZED
	_keep()
	changed.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_note(get_window())
		_keep()


func _note(window: Window) -> void:
	if _switching:
		return
	var was_full := _full
	match window.mode:
		Window.MODE_WINDOWED:
			_size = window.size
			_screen = window.current_screen
			_maximized = false
			_full = false
		Window.MODE_MAXIMIZED:
			_screen = window.current_screen
			_maximized = true
			_full = false
		Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN:
			_screen = window.current_screen
			_maximized = _before == Window.MODE_MAXIMIZED
			_full = true
	if _full != was_full:
		changed.emit()


func _keep() -> void:
	if remembers():
		ViewSettings.save_window(_size, _screen, _maximized, _full, settings_path)
