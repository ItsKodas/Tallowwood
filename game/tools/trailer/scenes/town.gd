extends "res://tools/trailer/scene.gd"

# The four of them out of the cab and off across the street to the shops.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 10.5
const WALKS := {"Jo": [Vector2(36.0, 20.3), Vector2(-1.25, -0.1)], "Sam": [Vector2(37.0, 21.3), Vector2(-1.25, -0.1)],
	"Bec": [Vector2(37.8, 20.1), Vector2(-1.25, -0.1)], "Tom": [Vector2(38.9, 21.0), Vector2(-1.25, -0.1)]}


func _init() -> void:
	stop = "cafe"


func setup(stage) -> void:
	stage.weather("clear")
	Place.light(stage, HOUR)
	stage.go(Town.IN_TOWN)
	_walk(stage, 0.0)
	stage.look(Vector2(32.5, 17.5), stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_walk(stage, into)


func _walk(stage, into: float) -> void:
	for name: String in WALKS:
		stage.mate(name, WALKS[name][0] + WALKS[name][1] * into, WALKS[name][1].angle(), "", "")
