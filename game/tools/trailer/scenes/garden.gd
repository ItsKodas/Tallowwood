extends "res://tools/trailer/scene.gd"

# Mid-morning in the garden behind the diner: rows coming up, someone picking, someone watering, someone on the hoe.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 9.5


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	Place.run_on(stage, HOUR, 30.0, 12)
	_pose(stage, 0.0)
	stage.look(Vector2(48.6, 15.0), stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_pose(stage, into)


func _pose(stage, into: float) -> void:
	stage.mate("Bec", Vector2(46.5 + into * 0.5, 13.5), PI / 2.0, "watering_can", "")
	stage.mate("Tom", Vector2(50.4, 13.5), -PI / 2.0, "hoe", "hoe")
	stage.mate("Sam", Vector2(52.6 - into * 0.7, 16.5), PI, "pumpkins", "")
	stage.mate("Jo", Vector2(46.3, 19.5), PI / 2.0, "wheat", "")
