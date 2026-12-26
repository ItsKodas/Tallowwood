extends SceneTree
# The Steam screenshots that show the game's own screen: a truck stop at night, build mode and the map. 1920 by 1080.
# The other screenshots are the trailer's scenes, from website/art/stop.gd, made three times bigger with no smoothing.
#
# Set APPDATA to an empty folder first, so it can't touch anyone's saves, and OUT to where the pictures go. "build", "night" and
# "map" are store_05, store_06 and store_11 in screenshots/, which is in the order they're shown.
#   godot_console --path game --screen 1 --resolution 1920x1080 --audio-driver Dummy -s ../docs/branding/steam/steam_shots.gd
#
# There are a few of the night, as somebody's words can be behind a panel. Pick the best.
#
# It says once that _asked_look has no name, as it goes into the game without its opening screens. That's only this script.


func _initialize() -> void:
	if OS.get_environment("OUT") == "" or OS.get_environment("APPDATA").ends_with("Roaming"):
		printerr("Set OUT, and APPDATA to an empty folder")
		quit(1)
		return
	root.size = Vector2i(1920, 1080)
	change_scene_to_file("res://view/main.tscn")
	take.call_deferred()


func secs(many: float) -> void:
	await create_timer(many).timeout


func snap(called: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/" + called + ".png")


func press(code: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = down
		Input.parse_input_event(event)
		await process_frame


# The stop runs quicker than usual for a while, so there are people about.
func run_for(milliseconds: int, times: int) -> void:
	var session := root.get_node("Session")
	var began := Time.get_ticks_msec()
	while Time.get_ticks_msec() - began < milliseconds:
		for i in times:
			session.world.tick(0.05)
		await process_frame


func take() -> void:
	await secs(3.0)
	# This script can't name any of the game's own, or they'd load before the game's ready for them.
	var session := root.get_node("Session")
	var presets: Script = load("res://sim/presets.gd")
	var looks: Script = load("res://net/looks.gd")
	var main := current_scene
	session.host(looks.clean({"name": "Koda", "hair": "wavy"}), presets.save_of("truckstop", session.player_hosting()), 7799, false)
	await secs(1.0)
	presets.hand_out(session.world, session.me, "truckstop")
	session.state.place_name = "Big Gum"
	main.around._swap("")
	session.ask("start_day", {})
	main._guide.modulate = Color(1, 1, 1, 0)
	await run_for(11000, 5)
	# Long enough for the news at the bottom to go.
	await secs(7.0)
	# A room marked out beside the kitchen, and somebody off to build it.
	var pieces: Script = load("res://rules/pieces.gd")
	var edges: Script = load("res://rules/edges.gd")
	var spot := Vector2i(main.folks.spot)
	var a: Variant = edges.of_cell(spot + Vector2i(1, 0))
	var b: Variant = edges.of_cell(spot + Vector2i(3, 2))
	for kind in ["timber_floor", "timber_wall"]:
		session.world.change({"do": "plans", "what": kind, "by": "Koda", "list": pieces.laid(kind, a, b, true)})
	# Long enough for anything it just said to go.
	await secs(6.0)
	await press(KEY_B)
	var pointer := InputEventMouseMotion.new()
	pointer.position = Vector2(1500, 300)
	root.push_input(pointer)
	await secs(1.5)
	await snap("build")
	await press(KEY_B)
	await secs(0.8)
	session.state.hour = 17.6
	await run_for(9000, 3)
	await secs(9.0)
	await snap("night")
	for more in 3:
		await secs(4.0)
		await snap("night_%d" % (more + 2))
	await press(KEY_M)
	await secs(1.2)
	await snap("map")
	quit()
