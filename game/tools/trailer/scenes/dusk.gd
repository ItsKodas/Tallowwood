extends "res://tools/trailer/scene.gd"

# The stop at dusk with everything going: headlights turning in off the highway, the car park filling, the fire and the string lights
# on the deck. The rush shots are the same stop on another night, from other sides.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 18.6
# How long it's been going before the shot, in seconds, and how often one more hungry driver comes, on top of the game's own: about what
# ten friends would get.
const RUNS_FOR := 110.0
const HUNGRY_EVERY := 10.0
# They let the line build for this long before it starts.
const LINE_BUILDS := 25.0

# What each of them does, as Place.act has it. They're the two not serving.
var does := {
	"Jo": [[0.0, Vector2(54.5, 4.4), -PI / 2.0, "", ""]],
	"Bec": [[0.0, Vector2(56.5, 4.4), -PI / 2.0, "", ""]],
	"Tom": [[0.0, Vector2(61.5, 6.4), 0.0, "wood", ""], [0.2, Vector2(64.3, 6.4), 0.2, "wood", ""]],
	"Sam": [[0.0, Vector2(60.6, 2.4), 0.0, "hot_chips", ""], [0.1, Vector2(66.4, 3.4), PI / 2.0, "hot_chips", ""]],
}
# Which night it is, for the dice, and where the camera is.
var luck := 3
var camera := Vector2(65, 4)


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	_act(stage, 0.0)
	Place.run_on(stage, HOUR, RUNS_FOR, luck, HUNGRY_EVERY, func(left: float) -> void:
		if left > LINE_BUILDS:
			_serve())
	stage.look(camera, stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_act(stage, into)
	_serve()


func _act(stage, into: float) -> void:
	for name: String in does:
		Place.act(stage, name, does[name], into)


func _serve() -> void:
	Place.hand_over("Jo", Place.at("counter", Vector2i(54, 3)))
	Place.hand_over("Bec", Place.at("counter", Vector2i(56, 3)))
