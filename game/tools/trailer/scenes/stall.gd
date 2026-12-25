extends "res://tools/trailer/scene.gd"

# The farm stall out the front: crates of what the garden grew, and an honesty box.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 16.9

var _sent := 0


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	stage.mate("Bec", Vector2(26.6, 2.5), -PI / 2.0, "tomatoes", "")
	stage.mate("Tom", Vector2(30.6, 2.5), -PI / 2.0, "pumpkins", "")
	stage.mate("Jo", Vector2(38.0, 9.0), 0.0, "", "")
	stage.mate("Sam", Vector2(39.0, 9.0), 0.0, "", "")
	Place.run_on(stage, HOUR, 50.0, 31, 0.0, _send)
	stage.look(Vector2(27.6, 1.2), stage.turn, stage.zoom)


func _send(left: float) -> void:
	if _sent < 5 and left <= 45.0 - _sent * 6.0:
		Session.world.traffic.add(true, "car", [["tomatoes", "pumpkins", "strawberries", "lettuces", "potatoes"][_sent]])
		_sent += 1
