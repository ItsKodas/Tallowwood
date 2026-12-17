extends "res://tools/trailer/scene.gd"

# First light over the Glass House Mountains: the title screen's own scene, without its sign or buttons.


func setup(stage) -> void:
	stage.main.around.open()
	stage.main.around.screen.visible = false
	stage.main.title._sign.visible = false
	# The road along the bottom is drawn into its own picture only once it's been seen on screen, so on the first frame it
	# would be empty, and the ground behind it would show. It's drawn from the first frame instead, then as the title does.
	stage.main.title.road.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# Opening the title starts its own song.
	stage.quiet_music()


func step(stage, into: float, _length: float) -> void:
	if into > 0.0 and stage.main.title != null:
		stage.main.title.road.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
