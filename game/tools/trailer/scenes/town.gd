extends "res://tools/trailer/scene.gd"

# The four of them out of the cab and off to Bert's, for whatever he's got in today.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 10.5
# To the door of Bert's.
const DOOR := Vector2(32.5, 16.7)
const FROM := {"Jo": Vector2(36.0, 19.6), "Sam": Vector2(37.2, 20.8), "Bec": Vector2(38.0, 19.4), "Tom": Vector2(39.2, 20.6)}
const PACE := 1.5


func _init() -> void:
	stop = "cafe"


func setup(stage) -> void:
	stage.weather("clear")
	Place.light(stage, HOUR)
	stage.go(Town.IN_TOWN)
	_walk(stage, 0.0)
	stage.look(Vector2(33.9, 18.9), stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_walk(stage, into)


func _walk(stage, into: float) -> void:
	for name: String in FROM:
		var spot: Vector2 = FROM[name].move_toward(DOOR, into * PACE)
		stage.mate(name, spot, (DOOR - spot).angle(), "", "")
