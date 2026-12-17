extends "res://tools/trailer/scene.gd"

# First light over the Glass House Mountains: the title screen's own scene, without its sign or buttons.


func setup(stage) -> void:
	stage.main.around.open()
	stage.main.around.screen.visible = false
	stage.main.title._sign.visible = false
	# Opening the title starts its own song.
	stage.quiet_music()
