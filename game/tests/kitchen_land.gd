extends "res://tests/helper.gd"

# A kitchen to test in.


func drive(seconds: float) -> void:
	for i in int(seconds / 0.05):
		land.traffic.step(0.05)
		land.kitchen.step(0.05)


# What a counter or bell sells when it's to sell just these.
func only(items: Array) -> Dictionary:
	return Tills.only(items)


# A counter or bell sells just these from now on.
func sell(spot: int, items: Array) -> void:
	land.set_build(spot, {"till": only(items)})


func put(what: String, cell: Vector2i, extra := {}) -> int:
	var id: int = land.state.next_id
	land.change({"do": "build", "id": id, "build": {"what": what, "cell": cell, "turn": 0, "left": 0, "by": SAM}.merged(extra)})
	if Things.BUILDS[what].has("slots"):
		land.set_build(id, {"slots": Bag.empty(Things.BUILDS[what].slots)})
	return id


# A road sign, a prep table with a fridge beside it, a counter in front that sells a garden salad (and a menu board by it),
# and a crate of produce. Every walker at one speed.
var sign := 0
var table := 0
var fridge := 0
var counter := 0
var board := 0


func kitchen(names := [SAM]) -> void:
	start(names)
	clear_land()
	land.traffic._until_next = [1e9, 1e9]
	land.traffic._until_hungry = 1e9
	land.traffic.lively = false
	land.state.hour = 12.0
	table = put("prep_table", Vector2i(20, 9))
	fridge = put("fridge", Vector2i(20, 10))
	counter = put("counter", Vector2i(23, 8), {"till": only(["garden_salad"])})
	board = put("menu_board", Vector2i(25, 7), {"menu": ["garden_salad"], "is_open": true})
	sign = put("sign", Vector2i(20, 1))
	give(SAM, {"lettuces": 4, "tomatoes": 4, "radishes": 4})
	land._spots[SAM] = Vector2(21.0, 8.6)


