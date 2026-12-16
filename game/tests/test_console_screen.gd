extends RefCounted

# The host's console in the whole scene: the key left of 1 opens it, Tab fills in, Enter runs it.

const SAM := "Sam"
const SMALLEST := Vector2i(1090, 617)


func _start(tree: SceneTree, is_host: bool) -> Array:
	var land := Homestead.start(7)
	land.arrive(SAM, Looks.clean({"name": SAM}))
	land.stand(SAM, Plot.START)
	land.take_changes()
	var was := [Session.state, Session.me, Session.world]
	Session.state = land.state
	Session.me = SAM
	Session.world = land if is_host else null
	var main: Main = load("res://view/main.tscn").instantiate()
	main.reads_command_line = false
	main.uses_router = false
	main.moves_mouse = false
	main.settings_path = "user://test_view.cfg"
	await tree.process_frame
	tree.root.add_child(main)
	main.around.arrives = false
	main._on_joined(Plot.START, 0.0)
	main.get_window().size = Vector2i(1280, 720)
	await tree.process_frame
	await tree.process_frame
	return [land, main, was]


func _end(tree: SceneTree, main: Main, was: Array) -> void:
	main.queue_free()
	await tree.process_frame
	Session.state = was[0]
	Session.me = was[1]
	Session.world = was[2]


func _press(main: Main, key: Key, letter := 0) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.unicode = letter
	event.pressed = true
	main.get_viewport().push_input(event)
	event = event.duplicate()
	event.pressed = false
	event.unicode = 0
	main.get_viewport().push_input(event)


func _type(main: Main, text: String) -> void:
	for letter in text:
		_press(main, OS.find_keycode_from_string(letter.to_upper()), letter.unicode_at(0))


func _frames(tree: SceneTree, many := 2) -> void:
	for i in many:
		await tree.process_frame


func test_the_host_sets_the_weather(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, true)
	var land: Homestead = started[0]
	var main: Main = started[1]
	var console: Console = main.around.console
	_press(main, KEY_QUOTELEFT, "`".unicode_at(0))
	await _frames(tree)
	t.ok(console.visible, "it opens")
	t.eq(console.typed(), "", "without typing the key")
	t.ok(not main.folks.keys.are_free(), "and nobody walks while it's open")
	_type(main, "wea")
	_press(main, KEY_TAB)
	t.eq(console.typed(), "weather ")
	_type(main, "st")
	_press(main, KEY_TAB)
	t.eq(console.typed(), "weather storm")
	_press(main, KEY_ENTER)
	await _frames(tree)
	t.eq(console.lines().slice(-2), ["> weather storm", ConsoleCommands.WEATHER_SET.storm])
	t.eq(Weather.now(land.state, land.state.hour).what, "storm")
	_press(main, KEY_UP)
	t.eq(console.typed(), "weather storm", "Up brings it back")
	_press(main, KEY_ESCAPE)
	await _frames(tree)
	t.ok(not console.visible, "Esc closes it")
	t.eq(main.around.has_menu(), false, "and doesn't open the menu as well")
	t.ok(main.folks.keys.are_free())
	var window := main.get_window()
	window.size = SMALLEST
	console.open()
	for i in 3:
		_type(main, "help")
		_press(main, KEY_ENTER)
	await _frames(tree, 3)
	t.eq(console.lines().size(), Console.SHOWN)
	var view := main.get_viewport_rect()
	for label in console.find_children("*", "PixelLabel", true, false):
		t.ok(view.encloses(label.get_global_rect()), "fits: %s" % label.get_global_rect())
	_press(main, KEY_QUOTELEFT, "`".unicode_at(0))
	await _frames(tree)
	t.ok(not console.visible, "the same key closes it")
	_press(main, KEY_TAB)
	t.ok(not main.around.console.visible)
	await _end(tree, main, started[2])


func test_nobody_else_gets_it(t):
	var tree: SceneTree = Engine.get_main_loop()
	var started: Array = await _start(tree, false)
	var main: Main = started[1]
	_press(main, KEY_QUOTELEFT, "`".unicode_at(0))
	await _frames(tree)
	t.ok(not main.around.console.visible)
	await _end(tree, main, started[2])
