extends "res://tools/trailer/scenes/dusk.gd"

# Everyone eating on the deck under the string lights, and the two not serving running stock in
# from the garden and wood to the fire.


func _init() -> void:
	super._init()
	luck = 19
	camera = Vector2(65, 6.2)
	does.Sam = [[0.0, Vector2(69.5, 7.5), PI, "tomatoes", ""], [0.1, Vector2(61.5, 7.5), PI, "tomatoes", ""]]
	does.Tom = [[0.0, Vector2(61.5, 6.4), 0.0, "wood", ""], [0.5, Vector2(64.3, 6.4), 0.2, "wood", ""], [2.6, Vector2(61.5, 6.4), PI, "", ""]]
