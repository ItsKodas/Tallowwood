extends SceneTree

# Draws the sign that shows while the game opens, before anything of ours can run:
# godot --headless --path . -s tools/make_splash.gd


func _init() -> void:
	var picture := TitleSign.picture()
	picture.resize(picture.get_width() * PixelScreen.SHRINK, picture.get_height() * PixelScreen.SHRINK, Image.INTERPOLATE_NEAREST)
	picture.save_png("res://view/splash.png")
	quit()
