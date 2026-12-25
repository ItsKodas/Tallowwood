extends "res://tools/trailer/scene.gd"

# The building from "walls" as a bakery, a while later: bread in the ovens, flour being ground, and a line at the counter.

const Place := preload("res://tools/trailer/place.gd")
const HOUR := 15.5
const SELLS := "loaves"

var luck := 33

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
	_restock()
	# Nobody pulls in without one. Out of the picture, as its lettering is too small to read in the film.
	Place.clear(Rect2i(66, 0, 2, 1), true)
	stage.put("sign", Vector2i(66, 0))
	stage.put("planter", Vector2i(47, 2))
	stage.put("lantern", Vector2i(45, 1))
	stage.put("lantern", Vector2i(53, 1))
	for counter: int in Place.all_of("counter"):
		Session.world.set_build(counter, {"till": Tills.only([SELLS])})
	stage.put("hanging_lamp", Vector2i(51, 5))
	_pose(stage, 0.0)
	Place.run_on(stage, HOUR, 60.0, luck, 0.0, _send)
	for i in 2:
		Place.bake(Place.all_of("oven")[i], "flour")
	stage.look(Vector2(49.4, 4.9), stage.turn, stage.zoom)


func _send(left: float) -> void:
	# They'd buy the lot in a minute.
	_restock()
	# The line builds for a while before it starts.
	if left > 20.0:
		_serve()
	if _sent < 9 and left <= 52.0 - _sent * 4.0:
		Session.world.traffic.add(true, "car", [SELLS])
		_sent += 1


func step(stage, into: float, _length: float) -> void:
	_pose(stage, into)
	_serve()


func _pose(stage, into: float) -> void:
	Place.act(stage, "Jo", [[0.0, Vector2(48.5, 4.4), -PI / 2.0, "", ""]], into)
	Place.act(stage, "Bec", [[0.0, Vector2(47.8, 6.4), PI / 2.0, "loaves", ""], [0.3, Vector2(47.5, 5.4), PI, "loaves", ""], [1.6, Vector2(47.8, 6.4), PI / 2.0, "", ""]], into)
	Place.act(stage, "Sam", [[0.0, Vector2(51.0, 6.6), PI / 2.0, "", "knife"]], into)
	Place.act(stage, "Tom", [[0.0, Vector2(49.4, 6.5), PI / 2.0, "", Messages.MILLING[0]]], into)


func _restock() -> void:
	var slots := Bag.empty(Things.BUILDS.shelves.slots)
	Bag.put(slots, SELLS, 400, {"day": Ages.today})
	Session.world.set_build(Place.all_of("shelves")[0], {"slots": slots})


func _serve() -> void:
	Place.hand_over("Jo", Place.all_of("counter")[0])
