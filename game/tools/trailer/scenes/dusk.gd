extends "res://tools/trailer/scene.gd"

# It opens on the stop at dusk with everything going: headlights turning in off the highway, the car park filling, the fire and the
# string lights on the deck. The rush shots are the same stop on another night, from other sides.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 18.6
# How long it's been going before the shot, and how often one more hungry driver comes, both in seconds.
const RUNS_FOR := 90.0
const HUNGRY_EVERY := 5.0
# They let the line build for this long before it starts.
const LINE_BUILDS := 25.0
const MATES_AT := {"Jo": [Vector2(54.5, 4.4), -PI / 2.0, "", ""], "Bec": [Vector2(56.5, 4.4), -PI / 2.0, "", ""],
	"Tom": [Vector2(66.5, 8.4), PI / 2.0, "tongs", "tongs"], "Sam": [Vector2(63.0, 6.4), 0.2, "", ""]}

# Which night it is, for the dice, and where the camera is.
var luck := 3
var camera := Vector2(65, 4)


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	for name: String in MATES_AT:
		stage.mate(name, MATES_AT[name][0], MATES_AT[name][1], MATES_AT[name][2], MATES_AT[name][3])
	Place.run_on(stage, HOUR, RUNS_FOR, luck, HUNGRY_EVERY, func(left: float) -> void:
		if left > LINE_BUILDS:
			_serve())
	stage.look(camera, stage.turn, stage.zoom)


func step(_stage, _into: float, _length: float) -> void:
	_serve()


func _serve() -> void:
	Place.hand_over("Jo", Place.at("counter", Vector2i(54, 3)))
