extends RefCounted

# The place the trailer films: a little roadside stall by the start, beside the highway, with a kitchen inside, a counter
# at a serving window, and a barbecue out front for travellers. The scenes that show it build it from here, so it's the same
# place in each shot. Its front faces the road.
#
# The stall goes up in STEPS, in that order. The kitchen and the counter go in before the roof, so they're seen going in.

const STEPS := ["floor", "walls", "kitchen", "counter", "roof", "sign", "bbq"]

# Four tiles along the road and three back, on the start's own clearing.
const FLOOR := Rect2i(42, 3, 4, 3)
# Just inside the serving window in the front wall, facing out to the road.
const COUNTER := Vector2i(44, 3)
const PREP_TABLE := Vector2i(42, 5)
const FRIDGE := Vector2i(44, 5)
# Near the front of the counter's queue, so it's the counter's.
const MENU_BOARD := Vector2i(46, 2)
const SIGN := Vector2i(38, 0)
# What the sign shows on its top board, from a crate beside it: what the garden grows.
const GOODS := ["lettuces", "pumpkins"]
const CRATE := Vector2i(40, 1)
# Out front and to the side, clear of the queue, for travellers to cook on.
const BBQ := Vector2i(48, 2)
const MENU := ["garden_salad", "fruit_cup"]
# Cleared of bush round the stall, out to the road.
const YARD := Rect2i(37, 0, 15, 8)
# Long grass and flowers are left at the yard's edges, this far in.
const ROUGH_EDGE := 2
const ROOF := {"what": "skillion", "of": "planks", "turn": 0}


# The front wall, from the door end: a door, a window, the serving window, a window.
static func front() -> Dictionary:
	var y := FLOOR.position.y
	return {
		Edges.between(Vector2i(42, y - 1), Vector2i(42, y)): "door",
		Edges.between(Vector2i(43, y - 1), Vector2i(43, y)): "timber_window",
		Edges.between(COUNTER + Vector2i.UP, COUNTER): "serving_window",
		Edges.between(Vector2i(45, y - 1), Vector2i(45, y)): "timber_window",
	}


# The yard is clear of bush: no trees, rocks or scrub, with long grass and flowers only at its edges.
static func clear_yard() -> void:
	var inner := YARD.grow(-ROUGH_EDGE)
	for cell in Session.state.wild.keys():
		if not YARD.has_point(cell):
			continue
		var what: String = Session.state.wild[cell]
		if inner.has_point(cell) or not what in Things.TRAMPLED:
			Session.world.change({"do": "wild", "cell": cell, "what": ""})


# One step of the stall going up. by is who did it, for who bends down to it. Gives the ids of what was put.
static func build(stage, step: String, by := "") -> Array:
	var ids := []
	match step:
		"floor":
			for cell in Plot.cells(FLOOR):
				stage.piece("timber_floor", Edges.of_cell(cell))
		"walls":
			var openings := front()
			for cell in Plot.cells(FLOOR):
				for side in Plot.SIDES:
					if FLOOR.has_point(cell + side):
						continue
					var edge := Edges.between(cell, cell + side)
					stage.piece(openings.get(edge, "timber_wall"), edge)
		"kitchen":
			ids.append(stage.put("prep_table", PREP_TABLE))
			ids.append(stage.put("fridge", FRIDGE))
		"counter":
			ids.append(stage.put("counter", COUNTER))
		"roof":
			Session.world.change({"do": "roof", "at": FLOOR.position, "cells": Plot.cells(FLOOR), "what": ROOF.what, "of": ROOF.of,
					"turn": ROOF.turn, "by": by if by != "" else Session.me, "gives": {}})
		"sign":
			var sign: int = stage.put("sign", SIGN)
			Session.world.set_build(sign, {"sells": GOODS.duplicate()})
			ids.append(sign)
			var crate: int = stage.put("crate", CRATE)
			var slots: Array = Session.state.builds[crate].slots.duplicate(true)
			for item in GOODS:
				Bag.put(slots, item, Bag.stack_of(item))
			Session.world.set_build(crate, {"slots": slots})
			ids.append(crate)
			var board: int = stage.put("menu_board", MENU_BOARD)
			Session.world.set_build(board, {"menu": MENU, "is_open": true})
			ids.append(board)
		"bbq":
			ids.append(stage.put("bbq", BBQ))
	return ids


# The whole stall, finished.
static func build_all(stage) -> void:
	for step in STEPS:
		build(stage, step)


# The first of these built here, or 0.
static func find(what: String) -> int:
	for id in Session.state.builds:
		if Session.state.builds[id].what == what:
			return id
	return 0


# Plates in the fridge, so the counter has something to sell.
static func stock() -> void:
	var fridge := find("fridge")
	var slots := Bag.empty(Things.BUILDS.fridge.slots)
	for dish in MENU:
		Bag.put(slots, dish, 5)
	Session.world.set_build(fridge, {"slots": slots})
