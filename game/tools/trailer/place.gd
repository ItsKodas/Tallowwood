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
			var counter: int = stage.put("counter", COUNTER)
			Session.world.set_build(counter, {"till": _sells_only(MENU)})
			ids.append(counter)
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


# Plates in the fridges, so the counters have something to sell.
static func stock() -> void:
	for id in Session.state.builds:
		if Session.state.builds[id].what != "fridge":
			continue
		var slots := Bag.empty(Things.BUILDS.fridge.slots)
		for dish in MENU + MENU_TWO:
			Bag.put(slots, dish, 5)
		Session.world.set_build(id, {"slots": slots})


# The place grown, over the days after the first dusk: a step a day, in GROWS. First the garden, hoed and planted, which
# comes up by the day as the game grows it. Then a second room beside the stall, with its own kitchen and a counter at its
# own serving window. Then gravel paths and a picnic area round a fire. Then string lights over the picnic area and inside.

const GROWS := ["garden", "room", "yard", "lights"]

# Out to the west of the stall, past the sign's side, where the picnic area and the garden go, and the room to the east.
const GROWN_YARD := Rect2i(33, 0, 21, 11)
# The garden: rows behind the picnic area, of what grows quickly, so it comes up over the days. Each row's crop, from the
# front.
const GARDEN := Rect2i(35, 8, 6, 2)
const CROPS := ["lettuces", "radishes"]
# How long ago the garden was planted, in the place as it is after the days: long enough that it's ripe.
const GROWN_FOR := 4
# Four tiles along the road and three back, sharing the stall's east wall, with a door through it.
const ROOM := Rect2i(46, 3, 4, 3)
const ROOM_DOOR := Vector2i(45, 4)
# The second counter, at its own serving window, far enough along from the first menu board that the board stays the
# stall's: a board is for the counter whose queue starts nearest it.
const COUNTER_TWO := Vector2i(49, 3)
const PREP_TABLE_TWO := Vector2i(46, 5)
const FRIDGE_TWO := Vector2i(48, 5)
const MENU_BOARD_TWO := Vector2i(50, 2)
# What the new room's counter sells: not what the stall's does, so a hungry traveller goes to the one with what they're after,
# and both counters get a queue.
const MENU_TWO := ["salad_sandwich", "pumpkin_wrap"]
# Gravel from the road to the stall's door, and along to the picnic area.
const PATHS: Array[Vector2i] = [Vector2i(42, 0), Vector2i(42, 1), Vector2i(42, 2), Vector2i(41, 2), Vector2i(40, 2), Vector2i(39, 2),
		Vector2i(39, 3), Vector2i(39, 4), Vector2i(39, 5)]
# Two picnic tables and a bench round a fire, with a birdbath and a flower box: different things to sit by, as a good spot
# to rest needs by day (Rest.score).
const PICNIC := {"picnic_table": [Vector2i(35, 3), Vector2i(35, 6)], "bench": [Vector2i(37, 3)], "campfire": [Vector2i(38, 6)],
		"birdbath": [Vector2i(37, 8)], "planter": [Vector2i(40, 5)]}
# Posts at the picnic area's corners, strung across it and to the stall, and a string inside the new room.
const POSTS: Array[Vector2i] = [Vector2i(34, 2), Vector2i(40, 3), Vector2i(34, 8), Vector2i(40, 7)]


# The edges of the walls round rect, with the openings in it, leaving out any it shares with what's already there.
static func _walls_round(stage, rect: Rect2i, openings: Dictionary) -> void:
	for cell in Plot.cells(rect):
		for side in Plot.SIDES:
			if rect.has_point(cell + side):
				continue
			var edge := Edges.between(cell, cell + side)
			if Session.state.walls.has(edge) and not openings.has(edge):
				continue
			stage.piece(openings.get(edge, "timber_wall"), edge)


# The second room's front, from the stall's end: three windows and the serving window.
static func room_front() -> Dictionary:
	var y := ROOM.position.y
	var out := {}
	for x in range(ROOM.position.x, ROOM.end.x):
		out[Edges.between(Vector2i(x, y - 1), Vector2i(x, y))] = "serving_window" if x == COUNTER_TWO.x else "timber_window"
	out[Edges.between(ROOM_DOOR, ROOM_DOOR + Vector2i.RIGHT)] = "door"
	return out


# One step of the place growing, in GROWS. A garden planted `ago` days ago is that much further on. Gives the ids of what
# was put.
static func grow(stage, step: String, ago := 0) -> Array:
	var ids := []
	match step:
		"garden":
			for cell in Plot.cells(GARDEN):
				Session.world.change({"do": "wild", "cell": cell, "what": ""})
				var crop: String = CROPS[(cell.y - GARDEN.position.y) % CROPS.size()]
				Session.world.change({"do": "soil", "cell": cell, "soil": Garden.plant(crop, Session.state.day - ago)})
			# A crate by the garden for what comes up.
			ids.append(stage.put("crate", Vector2i(GARDEN.end.x, GARDEN.position.y)))
		"room":
			for cell in Plot.cells(ROOM):
				stage.piece("timber_floor", Edges.of_cell(cell))
			_walls_round(stage, ROOM, room_front())
			Session.world.change({"do": "roof", "at": FLOOR.position, "cells": Plot.cells(ROOM), "what": ROOF.what, "of": ROOF.of,
					"turn": ROOF.turn, "by": Session.me, "gives": {}})
			var counter_two: int = stage.put("counter", COUNTER_TWO)
			Session.world.set_build(counter_two, {"till": _sells_only(MENU_TWO)})
			ids.append(counter_two)
			ids.append(stage.put("prep_table", PREP_TABLE_TWO))
			ids.append(stage.put("fridge", FRIDGE_TWO))
			var board: int = stage.put("menu_board", MENU_BOARD_TWO)
			Session.world.set_build(board, {"menu": MENU_TWO, "is_open": true})
			ids.append(board)
			stock()
		"yard":
			for cell in PATHS:
				ids.append(stage.put("gravel_path", cell))
			for what in PICNIC:
				for cell in PICNIC[what]:
					ids.append(stage.put(what, cell))
			# Travellers can stop for a rest, now there's somewhere to sit.
			Session.world.set_build(find("sign"), {"rests": true})
		"lights":
			var posts := []
			for cell in POSTS:
				posts.append(stage.put(Strings.POST, cell))
			ids.append_array(posts)
			# Across the picnic area, corner to corner, and from the front post to the stall's side wall.
			for ends in [[posts[0], posts[3]], [posts[1], posts[2]], [posts[0], posts[1]], [posts[1], Edges.between(Vector2i(41, 4), Vector2i(42, 4))]]:
				hang(ends[0], ends[1])
			# Inside the new room, along it.
			hang(Edges.between(ROOM_DOOR, ROOM_DOOR + Vector2i.RIGHT), Edges.between(Vector2i(ROOM.end.x - 1, 4), Vector2i(ROOM.end.x, 4)))
	return ids


# A string of lights between two hooks: posts' ids or walls' edges.
static func hang(from: Variant, to: Variant) -> void:
	var why := Strings.why_not(Session.state, "string_lights", from, to)
	if why != "":
		push_error("The trailer can't hang lights from %s to %s: %s" % [from, to, why])
		return
	Session.world.change({"do": "string", "id": Session.state.next_id, "string": {"what": "string_lights", "from": from, "to": to, "by": Session.me}})


# Travellers, from the traffic sim. Its dice are seeded so every take is the same, and no cars come along but the ones a
# scene brings. These are traffic.gd's own private fields, which the trailer sets directly: _luck (its dice), _next_id, and
# _until_next and _until_hungry (the time to the next car of each kind).
const FRAME := 1.0 / 30.0
# How long one car may take to pull in before it's given up on.
const PULLS_IN_WITHIN := 30.0


static func quiet_traffic(luck: int, first_id: int) -> Traffic:
	var traffic: Traffic = Session.world.traffic
	traffic._luck.seed = luck
	traffic._next_id = first_id
	traffic._until_next = [1e9, 1e9]
	traffic._until_hungry = 1e9
	# Anyone resting with a barbecue free cooks on it.
	traffic.grill_odds = 1.0
	return traffic


# Brings travellers in, one car after another, running the game on before the shot until each has pulled in. Each of cars is
# {kind, comes, within}, where comes is "eat" for a hungry one who'll queue at the stall's counter, "eat_two" for one who'll
# queue at the new room's, or "rest" for one who stops for a rest and may cook on the barbecue. While each chooses where to
# stop, the game's own No parking marks keep it to within, columns along the road from and to, so it stops where it's seen
# or out of the way; the marks are lifted after. Once they're all parked, the game runs on for `after` seconds, so they've
# got out and are where they were going. The mates stand where they are the whole time, and the hour is put back after.
static func bring(cars: Array, after: float) -> void:
	var traffic: Traffic = Session.world.traffic
	var hour: float = Session.state.hour
	var brought := []
	for car in cars:
		var within: Vector2i = car.get("within", Vector2i(0, Plot.SIZE.x))
		var kept_clear := [Vector2i(0, within.x - 1), Vector2i(within.y + 1, Plot.SIZE.x)].filter(func(columns): return columns.y >= columns.x)
		for columns in kept_clear:
			_keep_clear(columns, true)
		var vehicle := traffic.add(true, car.kind)
		match car.comes:
			"eat":
				vehicle.merge({"wants": [], "rests": false, "hungry": MENU.duplicate()}, true)
			"eat_two":
				vehicle.merge({"wants": [], "rests": false, "hungry": MENU_TWO.duplicate()}, true)
			_:
				vehicle.merge({"rests": true, "wants": []}, true)
		brought.append(vehicle)
		_run_until(func(): return vehicle.doing != Traffic.DRIVING or not vehicle in traffic.vehicles, PULLS_IN_WITHIN)
		for columns in kept_clear:
			_keep_clear(columns, false)
	_run_until(func(): return brought.all(func(one): return one.doing != Traffic.PULLING_IN), PULLS_IN_WITHIN)
	_run_until(func(): return false, after)
	Session.state.hour = hour
	# What the run did reaches the screen on the first frame.
	Session.traffic_moved.emit(traffic.packed())


# The game, run on until it's true, or for so long at most.
static func _run_until(is_done: Callable, longest: float) -> void:
	var ran := 0.0
	while ran < longest and not is_done.call():
		Session.world.tick(FRAME)
		ran += FRAME


static func _keep_clear(columns: Vector2i, is_on: bool) -> void:
	Session.world.change({"do": "no_parking", "by": Session.me, "from": columns.x, "to": columns.y, "is_on": is_on})


# The yard cleared out to the grown place.
static func clear_grown_yard() -> void:
	var inner := GROWN_YARD.grow(-ROUGH_EDGE)
	for cell in Session.state.wild.keys():
		if not GROWN_YARD.has_point(cell):
			continue
		var what: String = Session.state.wild[cell]
		if inner.has_point(cell) or not what in Things.TRAMPLED:
			Session.world.change({"do": "wild", "cell": cell, "what": ""})


# The place grown up to and including step, as it is after the days: the stall, stocked, every step of GROWS to there, and
# the garden ripe.
static func build_grown(stage, last_step := "lights") -> void:
	clear_grown_yard()
	build_all(stage)
	for step in GROWS:
		grow(stage, step, GROWN_FOR)
		if step == last_step:
			break
	stock()


# A till that sells just these dishes.
static func _sells_only(items: Array) -> Dictionary:
	return {"items": items.duplicate(), "every_dish": false, "everything": false, "is_open": true}
