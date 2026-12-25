extends "res://tools/trailer/scene.gd"

# Down in the mine, by the ore cart, all four swinging at the rock by lantern light.

const Place := preload("res://tools/trailer/place.gd")
const AT := {"Jo": Vector2(46.5, -170.6), "Sam": Vector2(48.4, -174.8), "Bec": Vector2(51.4, -173.4), "Tom": Vector2(50.4, -171.0)}
const FACES := {"Jo": PI, "Sam": -PI / 2.0, "Bec": 0.0, "Tom": 0.4}

const LANTERNS: Array[Vector2i] = [Vector2i(47, -172), Vector2i(50, -173), Vector2i(49, -170)]


func _init() -> void:
	stop = "rust"


func setup(stage) -> void:
	stage.weather("clear")
	Place.light(stage, 12.0)
	for cell in LANTERNS:
		Session.state.mine.lanterns[cell] = Lanterns.STANDS
	stage.go(Mine.IN_MINE)
	for name: String in AT:
		Session.world.set_person(name, {"off_hand": {"item": "flashlight", "count": 1}, "light_on": true})
	_pose(stage)
	stage.look(Vector2(48.5, -172), stage.turn, stage.zoom)


func step(stage, _into: float, _length: float) -> void:
	_pose(stage)


func _pose(stage) -> void:
	for name: String in AT:
		stage.mate(name, AT[name], FACES[name], "bronze_pickaxe" if Things.ITEMS.has("bronze_pickaxe") else "pickaxe", "pickaxe")
