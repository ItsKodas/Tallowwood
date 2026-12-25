extends "res://tools/trailer/scene.gd"

# Close on the diner's kitchen in the rush: chips in the oil, a tray in the oven, someone on the knife and someone on the counter.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 18.8


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	stage.mate("Jo", Vector2(54.5, 4.4), -PI / 2.0, "", "")
	stage.mate("Tom", Vector2(53.5, 4.6), PI, "", "")
	stage.mate("Sam", Vector2(54.9, 7.3), PI / 2.0, "knife", "knife")
	stage.mate("Bec", Vector2(53.5, 6.5), PI, "loaves", "")
	Place.run_on(stage, HOUR, 60.0, 5, 5.0, func(left):
		# They let the line build before it starts.
		if left > 30.0:
			_serve()
	)
	Place.fry(Place.all_of("fryer")[0], 6.0)
	Place.bake(Place.all_of("oven")[0], "flour")
	stage.look(Vector2(54.3, 5.4), stage.turn, stage.zoom)


func step(_stage, _into: float, _length: float) -> void:
	_serve()


func _serve() -> void:
	Place.hand_over("Jo", Place.at("counter", Vector2i(54, 3)))
