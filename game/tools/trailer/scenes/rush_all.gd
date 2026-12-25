extends "res://tools/trailer/scenes/dusk.gd"

# The whole place going at once, from behind. The camera stays outside the diner, so its roof stays on.


func _init() -> void:
	super._init()
	luck = 33
	camera = Vector2(59, 1)
