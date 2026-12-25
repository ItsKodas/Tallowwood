extends "res://tools/trailer/scenes/dusk.gd"

# The rush: the car park filling up, car after car, seen from the other side of it.


func setup(stage) -> void:
	super.setup(stage)
	stage.look(Vector2(72, 6), stage.turn, stage.zoom)
