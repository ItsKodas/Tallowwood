extends SceneTree
# The title scene with no sign or buttons, drawn one small pixel per screen pixel at each shape Steam wants, plus the sign and the
# two halves of the name on their own. make_steam_art.py scales them up by whole numbers and puts the name on.
#
# Set APPDATA to an empty folder first, so it can't touch anyone's saves, and OUT to where the pictures go. Name shapes after "--"
# for only those. The traffic's different every time.
#   godot_console --path game --screen 1 --audio-driver Dummy -s ../docs/branding/steam/steam_art.gd

const SHAPES := {
	"header": Vector2i(460, 215),
	"small": Vector2i(462, 174),
	"main": Vector2i(411, 236),
	"vertical": Vector2i(250, 299),
	"background": Vector2i(480, 270),
	"lib_capsule": Vector2i(200, 300),
	"hero": Vector2i(640, 207),
}

# Small pixels to each cell of a letter in the headers' name, where Steam wants it to fill a third of the picture.
const BIG_CELL := 5


func _initialize() -> void:
	if OS.get_environment("OUT") == "" or OS.get_environment("APPDATA").ends_with("Roaming"):
		printerr("Set OUT, and APPDATA to an empty folder")
		quit(1)
		return
	change_scene_to_file("res://view/main.tscn")
	take.call_deferred()


func save(image: Image, called: String) -> void:
	image.save_png(OS.get_environment("OUT") + "/steam_" + called + ".png")
	print(called, " ", image.get_size())


func take() -> void:
	await create_timer(3.0).timeout
	# This script can't name any of the game's own, or they'd load before the game's ready for them.
	var main := current_scene
	main.around.open()
	# No train: the name's over the railway in the headers, and it's hard to read with one behind it.
	main.title.road.trains._until = INF
	await create_timer(1.0).timeout
	main.around.screen.visible = false
	main._music_button.modulate = Color(1, 1, 1, 0)
	main.title._sign.visible = false
	var sign: Script = load("res://view/title/title_sign.gd")
	save(sign.picture(), "sign")
	for word in ["TALLOW", "WOOD"]:
		var wordmark: Script = load("res://view/title/wordmark.gd")
		save(wordmark.picture(word, sign.CELL), "word_" + word)
		save(wordmark.picture(word, BIG_CELL), "big_word_" + word)
	root.min_size = Vector2i(1, 1)
	var wanted := OS.get_cmdline_user_args()
	for called: String in SHAPES:
		if not wanted.is_empty() and called not in wanted:
			continue
		root.size = SHAPES[called]
		await create_timer(3.5).timeout
		await RenderingServer.frame_post_draw
		save(root.get_texture().get_image(), called)
	quit()
