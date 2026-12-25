extends "res://tools/trailer/scene.gd"

# The sun goes down over the whole stop in one bar, and the lights come on.

const Place := preload("res://tools/trailer/place.gd")
const HOURS := Vector2(17.0, 18.9)


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	stage.mate("Jo", Vector2(54.5, 4.4), -PI / 2.0, "", "")
	stage.mate("Bec", Vector2(56.5, 4.4), -PI / 2.0, "", "")
	stage.mate("Tom", Vector2(66.5, 8.4), PI / 2.0, "tongs", "tongs")
	stage.mate("Sam", Vector2(47.5, 5.0), PI, "", "")
	Place.run_on(stage, HOURS.x, 40.0, 14, 12.0)
	stage.look(Vector2(56, 1.5), stage.turn, stage.zoom)


func step(stage, into: float, length: float) -> void:
	Place.light(stage, lerpf(HOURS.x, HOURS.y, into / length))
