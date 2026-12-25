extends "res://tools/trailer/scenes/dusk.gd"

# The whole place going at once, from behind. The camera stays outside the diner and nobody walks behind it, so its roof
# stays on.


func _init() -> void:
	super._init()
	luck = 33
	camera = Vector2(59, 1)
	does.Tom = [[0.0, Vector2(64.3, 6.4), 0.2, "wood", ""]]
	does.Sam = [[0.0, Vector2(66.4, 3.4), PI / 2.0, "hot_chips", ""]]
