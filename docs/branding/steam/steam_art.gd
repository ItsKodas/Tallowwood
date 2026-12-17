extends "kit.gd"
# The title scene with no sign or buttons, drawn one small pixel per screen pixel at each shape Steam wants, plus the
# sign on its own. Python scales them up by whole numbers and puts the sign on.
const SHAPES := {
	"header": Vector2i(460, 215),
	"small": Vector2i(462, 174),
	"main": Vector2i(411, 236),
	"vertical": Vector2i(250, 299),
	"background": Vector2i(480, 270),
	"lib_capsule": Vector2i(200, 300),
	"hero": Vector2i(640, 207),
}

func go(t):
	await begin(t, Vector2i(1280, 720))
	main.around.open()
	await secs(1.0)
	main.around.screen.visible = false
	main._music_button.modulate = Color(1, 1, 1, 0)
	main.title._sign.visible = false
	TitleSign.picture().save_png(OUT + "steam_sign.png")
	tree.root.min_size = Vector2i(1, 1)
	for name in SHAPES:
		tree.root.size = SHAPES[name]
		await secs(3.5)
		await snap("steam_" + name)
		var got := tree.root.get_texture().get_image().get_size()
		print(name, " ", got)
	tree.quit()
