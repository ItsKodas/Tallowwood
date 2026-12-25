extends "res://tools/trailer/scene.gd"

# It opens on the stop at dusk with everything going: headlights turning in off the highway, the car park filling, the fire and the
# string lights on the deck.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 18.75


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	stage.mate("Jo", Vector2(54.5, 4.4), -PI / 2.0, "", "")
	stage.mate("Bec", Vector2(56.5, 4.4), -PI / 2.0, "", "")
	stage.mate("Tom", Vector2(66.5, 8.4), PI / 2.0, "tongs", "tongs")
	stage.mate("Sam", Vector2(63.0, 6.4), 0.2, "", "")
	Place.run_on(stage, HOUR, 80.0, 3, 6.0, func(left):
		# They let the line build before it starts.
		if left > 30.0:
			_serve()
	)
	stage.look(Vector2(65, 4), stage.turn, stage.zoom)


func step(_stage, _into: float, _length: float) -> void:
	_serve()


func _serve() -> void:
	Place.hand_over("Jo", Place.at("counter", Vector2i(54, 3)))
