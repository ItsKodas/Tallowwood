extends "res://tools/trailer/scenes/kitchen.gd"

# The rush from the other side of the same kitchen: both tills going, and food on the move between them, the fryer and the bench.


func _init() -> void:
	super._init()
	luck = 11
	bread_out = 0.8
	order_takes = 2.4
	flour_in = 5.4
	camera = Vector2(55.2, 5.2)
	does = {
		"Jo": [[0.0, Vector2(54.5, 4.4), IN, "", ""], [2.2, Vector2(56.5, 4.4), IN, "hot_chips", ""], [4.2, Vector2(54.5, 4.4), IN, "", ""], [6.0, Vector2(56.5, 4.4), IN, "hot_chips", ""]],
		"Tom": [[0.0, Vector2(53.5, 4.6), PI, "", ""], [1.2, Vector2(53.6, 5.6), PI, "hot_chips", ""], [2.4, Vector2(53.5, 4.6), PI, "", ""], [4.8, Vector2(53.6, 5.6), PI, "hot_chips", ""]],
		"Sam": [[0.0, Vector2(57.2, 7.3), PI / 2.0, "", ""], [0.4, Vector2(54.9, 7.6), PI / 2.0, "lettuces", "knife"], [3.6, Vector2(57.6, 4.8), IN, "salad_sandwich", ""], [5.0, Vector2(57.2, 7.3), PI / 2.0, "", ""]],
		"Bec": [[0.0, Vector2(53.6, 6.6), PI, "", ""], [0.8, Vector2(58.8, 6.4), 0.0, "loaves", ""], [3.4, Vector2(53.6, 6.6), PI, "flour", ""], [5.4, Vector2(53.6, 6.6), PI, "", ""]],
	}
