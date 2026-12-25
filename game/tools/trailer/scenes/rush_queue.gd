extends "res://tools/trailer/scenes/dusk.gd"

# The line at the counters, close up, with the mates flat out behind it.


func setup(stage) -> void:
	super.setup(stage)
	stage.look(Vector2(55.8, 3.4), stage.turn, stage.zoom)
