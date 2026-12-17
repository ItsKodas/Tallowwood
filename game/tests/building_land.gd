extends "res://tests/helper.gd"

# What the tests about drawing and building share. Sam stands at 22.5, 4.5 and Jo at 21, 4.5.

const CELL := Vector2i(23, 5)

var here := Edges.of_cell(CELL)
# The side of that tile furthest from Sam.
var wall := Edges.between(CELL, CELL + Vector2i.RIGHT)


func begin(names := [SAM, JO]) -> void:
	start(names)
	clear_land()
	for name in names:
		land.set_person(name, {"bar": Bag.empty(Things.BAR)})
	land.take_changes()


func draw(what: String, from: Vector2i, to := from, is_area := false, name := SAM) -> String:
	return land.request(name, "plan", {"what": what, "from": from, "to": to, "is_area": is_area})


func hit(at: Vector2i, name := SAM) -> String:
	land._time += 1.0
	return land.request(name, "build_piece", {"at": at})


func take(at: Vector2i, name := SAM) -> String:
	return land.request(name, "take_piece", {"at": at})


func raise(what: String, at: Vector2i) -> void:
	land.change({"do": "piece", "at": at, "piece": {"what": what, "drew": SAM, "built": SAM}})


# Hands full: the hotbar and the backpack.
func fill_bar(name: String) -> void:
	land.set_person(name, {"bar": range(Things.BAR).map(func(_i): return {"item": "flowers", "count": Things.STACK})})
	fill_pack(name)
