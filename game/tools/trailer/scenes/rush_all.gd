extends "res://tools/trailer/scenes/dusk.gd"

# The whole place going at once, from the bush behind it.


func setup(stage) -> void:
	super.setup(stage)
	stage.look(Vector2(58, 8), stage.turn, stage.zoom)
