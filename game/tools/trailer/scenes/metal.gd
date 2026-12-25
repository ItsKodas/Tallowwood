extends "res://tools/trailer/scene.gd"

# Late in the day at the furnace and the anvil: the bellows, a pour, and a tool being hammered out.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 19.3


var _into := 0.0


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	Place.light(stage, HOUR)
	var furnace: int = Place.all_of("furnace")[0]
	Session.world.set_build(furnace, {"pot": {"item": "copper_bars", "bars": 4, "melted": 4}, "bars_of": "copper_bars", "moulds": []})
	Session.world.set_build(stage.put("forge", Vector2i(14, 6)), {"fire": 6})
	for cell: Vector2i in [Vector2i(7, 6), Vector2i(16, 6), Vector2i(13, 10)]:
		stage.put("lantern", cell)
	_pose(stage)
	stage.look(Vector2(13.0, 7.8), stage.turn, stage.zoom)


func step(stage, into: float, length: float) -> void:
	_into = into
	# A mould filled on every beat.
	var furnace: int = Place.all_of("furnace")[0]
	var moulds: Array = Session.state.builds[furnace].moulds
	if moulds.size() < mini(int(into / length * 4.0) + 1, 4):
		Session.world.set_build(furnace, {"moulds": moulds + [Session.state.cook_clock + Smelting.COOLS]})
	_pose(stage)


func _pose(stage) -> void:
	stage.mate("Tom", Vector2(12.0, 7.4), PI / 2.0, "", "bellows")
	stage.mate("Jo", Vector2(14.5, 7.4), PI / 2.0, "", "mallet")
	stage.mate("Bec", Vector2(9.0, 7.4), PI / 2.0, "", "spanner")
	stage.mate("Sam", Vector2(18.6 - _into * 1.1, 7.6), PI, "copper_bars", "")
