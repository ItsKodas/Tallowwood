extends "res://tools/trailer/scene.gd"

# The building from "walls" as a bakery, a while later: bread and pies in the ovens, flour being ground, and a line at the counter.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 15.5
const PIE := "pie"

var _baked: Array[String] = []
var _sent := 0


func setup(stage) -> void:
	stage.weather("clear")
	Place.clear(Place.YARD, true)
	for edge in Place.shop_floor():
		stage.piece("timber_floor", edge)
	for wall in Place.shop_walls():
		stage.piece(wall[1], wall[0])
	Place.roof_shop()
	Place.fit_out(stage)
	_baked = [Pastries.id_of("pie", ["pumpkins", "wings"]), Pastries.id_of("roll", ["wings"]), Pastries.id_of("pasty", ["potatoes", "wings"]), "loaves"]
	stage.put("shelves", Vector2i(46, 5), 1)
	_restock()
	stage.put("sign", Vector2i(43, 0))
	stage.put("planter", Vector2i(47, 2))
	stage.put("lantern", Vector2i(45, 1))
	stage.put("lantern", Vector2i(53, 1))
	for counter: int in Place.all_of("counter"):
		Session.world.set_build(counter, {"till": Tills.only(_baked)})
	for x: int in [48, 51]:
		stage.put("hanging_lamp", Vector2i(x, 5))
	_pose(stage)
	Place.run_on(stage, HOUR, 60.0, 21, 0.0, _send)
	for i in 2:
		Place.bake(Place.all_of("oven")[i], "flour" if i == 0 else Pastries.raw_of(_baked[0]))
	stage.look(Vector2(49.4, 4.9), stage.turn, stage.zoom)

func _send(left: float) -> void:
	# They'd buy the lot in a minute.
	_restock()
	# The line builds for a while before it starts.
	if left > 20.0:
		_serve()
	if _sent < 9 and left <= 52.0 - _sent * 4.0:
		Session.world.traffic.add(true, "car", [_baked[_sent % _baked.size()]])
		_sent += 1


func step(stage, _into: float, _length: float) -> void:
	_pose(stage)
	_serve()


func _pose(stage) -> void:
	stage.mate("Jo", Vector2(48.5, 4.4), -PI / 2.0, "", "")
	stage.mate("Bec", Vector2(48.0, 6.2), PI / 2.0, "loaves", "")
	stage.mate("Sam", Vector2(51.2, 6.3), PI / 2.0, "knife", "knife")
	stage.mate("Tom", Vector2(49.5, 6.2), PI / 2.0, "", Messages.MILLING[0])


func _restock() -> void:
	var slots := Bag.empty(Things.BUILDS.shelves.slots)
	for item: String in _baked:
		Bag.put(slots, item, 12, {"day": Ages.today})
	Session.world.set_build(Place.all_of("shelves")[0], {"slots": slots})


func _serve() -> void:
	Place.hand_over("Jo", Place.all_of("counter")[0])
