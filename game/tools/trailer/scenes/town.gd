extends "res://tools/trailer/scene.gd"

# The four of them out of the cab and off to Bert's, for whatever he's got in today.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 10.5
# Along the street to the kerb by Bert's, out from behind its sign.
const FROM := {"Jo": Vector2(38.6, 20.2), "Sam": Vector2(39.6, 21.2), "Bec": Vector2(40.4, 20.0), "Tom": Vector2(41.6, 21.0)}
const TO := {"Jo": Vector2(34.4, 19.1), "Sam": Vector2(35.3, 20.0), "Bec": Vector2(36.1, 19.0), "Tom": Vector2(37.1, 19.9)}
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
