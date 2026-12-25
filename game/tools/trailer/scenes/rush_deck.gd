extends "res://tools/trailer/scenes/dusk.gd"

# Everyone eating on the deck under the string lights, and the two not serving coming round from the kitchen and back: chips for a
# table, and wood for the fire.


func _init() -> void:
	super._init()
	luck = 14
	camera = Vector2(65, 6.2)
	does.Sam = [[0.0, Vector2(60.6, 2.4), 0.0, "hot_chips", ""], [0.1, Vector2(61.6, 2.4), 0.0, "hot_chips", ""], [0.5, Vector2(62.8, 3.3), PI / 2.0, "hot_chips", ""], [2.8, Vector2(61.6, 2.4), PI, "", ""], [3.4, Vector2(60.6, 2.4), PI, "", ""]]
	does.Tom = [[0.0, Vector2(61.5, 4.4), PI / 2.0, "wood", ""], [0.1, Vector2(61.5, 6.4), 0.0, "wood", ""], [1.2, Vector2(64.3, 6.4), 0.2, "wood", ""], [3.0, Vector2(61.5, 6.4), PI, "", ""], [4.0, Vector2(61.5, 4.4), -PI / 2.0, "", ""]]
