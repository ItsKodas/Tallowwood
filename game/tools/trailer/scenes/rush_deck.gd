extends "res://tools/trailer/scenes/dusk.gd"

# Everyone eating on the deck under the string lights, and snags on the barbecue.


func setup(stage) -> void:
	super.setup(stage)
	stage.look(Vector2(65, 6.5), stage.turn, stage.zoom)
