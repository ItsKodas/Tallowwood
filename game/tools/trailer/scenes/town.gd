extends "res://tools/trailer/scene.gd"

# The four of them out of the cab and off to Bert's, for whatever he's got in today.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 10.5
# From the street to the door of Bert's, and the footpath by it.
const FROM := {"Jo": Vector2(35.0, 19.4), "Sam": Vector2(36.0, 21.4), "Bec": Vector2(36.4, 20.2), "Tom": Vector2(38.0, 20.8)}
const TO := {"Jo": Vector2(32.5, 16.6), "Sam": Vector2(34.0, 17.3), "Bec": Vector2(33.6, 16.4), "Tom": Vector2(34.4, 18.6)}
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
		var spot: Vector2 = FROM[name].move_toward(TO[name], into * PACE)
		stage.mate(name, spot, (TO[name] - spot).angle() if spot != TO[name] else -PI / 2.0, "", "")
