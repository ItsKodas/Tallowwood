extends "res://tools/trailer/scene.gd"

# Where it starts: four mates walking up from the road to a run-down shack, early in the morning, with bush all round.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 7.2
const WALKS := {"Jo": [Vector2(42.4, 1.6), "axe"], "Sam": [Vector2(43.7, 2.6), "scythe"], "Bec": [Vector2(45.1, 1.5), "pickaxe"], "Tom": [Vector2(46.6, 2.3), "axe"]}
const GOES := Vector2(-1.0, 0.12)


func setup(stage) -> void:
	stage.weather("clear")
	Place.light(stage, HOUR)
	_walk(stage, 0.0)
	stage.look(Vector2(40.5, 4.0), stage.turn, stage.zoom)


func step(stage, into: float, _length: float) -> void:
	_walk(stage, into)


func _walk(stage, into: float) -> void:
	for name: String in WALKS:
		stage.mate(name, WALKS[name][0] + GOES * into, GOES.angle(), WALKS[name][1], "")
