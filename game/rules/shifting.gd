class_name Shifting
extends RefCounted

# Planned moves: what a move takes, what rides along, how much work it is, whether it can go, and the changes that make it.
# The same on every PC, so whoever's dragging sees what the host will say. A move is a group going a whole number of
# tiles, {"ids": [build id], "ats": [piece place], "off": Vector2i}, or one build put where its ghost was, {"ids": [id],
# "ats": [], "to": {cell, turn[, at, angle, on, ledge]}}. What rides on a table or a window's ledge is never in ids: it
# comes with what it's on. Places are named as in Edges, so a piece goes off * 2 half tiles.
# state.moves, kept by the host: {id: move.merged({"by", "pack", "set_up"})}.

# Things a move, and planned moves a person.
const MOST := 400
const MOST_EACH := 20

const FINISH_FIRST := "Finish it first, or clear its plans"
const NOT_YOURS := "Not yours: someone else has to mark it"
const ALREADY := "Already being moved"
const CAR_PARKS := "Move car parks one piece at a time"
const TOO_MUCH := "Too much to move at once: %d at most"
const TOO_MANY := "That's as many moves as one person can plan"
const STRINGS := "A string of lights is hung from something staying"
const ROOF := "The roof covers floor that's staying"
const NO_FLOOR := "A wall would be left without a floor"
const WHATS_ON := "Move what's on it too"
const PATH := "There's a path there"
const CHANGED := "Something's changed. Try again"
const OFF := "The move of %s is off: something in it went"
const MOVE_HERE := "A move is planned here"
const CALL_OFF_FIRST := "Call off the move first"
const LEAVES := "Leaves %s"


static func is_group(move: Dictionary) -> bool:
	return move.has("off")


# What a box dragged over the land moves: {"ids", "ats"}, and the plans and planned builds in it, {"plans", "wants"},
# which stop it (see why_not_plan) and are never kept with the move. A wall goes with the floor beside it, unless the floor
# on its other side stays, so a neighbour's shared wall stays with the neighbour.
static func for_box(state: Dictionary, box: Rect2i) -> Dictionary:
	var held := Selection.in_box(state, box)
	var floors := {}
	for at: Vector2i in held.pieces:
		if Edges.is_cell(at):
			floors[Edges.cell_of(at)] = true
	var ats := []
	for at: Vector2i in held.pieces:
		if Edges.is_cell(at) or _wall_goes(state, at, floors):
			ats.append(at)
	return {
		"ids": held.builds.filter(func(id): return not Tops.rides(state.builds[id])),
		"ats": ats,
		"plans": held.plans,
		"wants": held.wants,
	}


static func _wall_goes(state: Dictionary, edge: Vector2i, floors: Dictionary) -> bool:
	var sides := Edges.sides(edge)
	if not sides.any(func(cell): return floors.has(cell)):
		return false
	return not sides.any(func(cell): return state.floors.has(cell) and not floors.has(cell))


# What comes along: {"ids": what rides on moved tables and moved windows' ledges, "roofs": [cell] over moved floors,
# "strings": [id] with every hook moving, "marks": {key: by} on anything moving, rider or not}. index is from riding(),
# only for speed.
static func riders(state: Dictionary, move: Dictionary, index := {}) -> Dictionary:
	var ids := rider_ids(state, move, index)
	var ats: Array = move.get("ats", [])
	var roofs := []
	for at: Vector2i in ats:
		if Edges.is_cell(at) and state.roofs.has(Edges.cell_of(at)):
			roofs.append(Edges.cell_of(at))
	var keys := _keys(move.ids + ids, ats)
	var strings := []
	for id: int in state.get("strings", {}):
		var string: Dictionary = state.strings[id]
		if keys.has(string.from) and keys.has(string.to):
			strings.append(id)
	var marks := {}
	var marked: Dictionary = state.get("marks", {})
	for key in move.ids + ids + ats:
		if marked.has(key):
			marks[key] = marked[key].by
	return {"ids": ids, "roofs": roofs, "strings": strings, "marks": marks}


# {key: true} for everything in it, ids and places. A hook is one or the other.
static func _keys(ids: Array, ats: Array) -> Dictionary:
	var out := {}
	for key in ids + ats:
		out[key] = true
	return out


# What rides on the move's tables and windows' ledges. index is from riding(), only for speed.
static func rider_ids(state: Dictionary, move: Dictionary, index := {}) -> Array:
	if index.is_empty():
		index = riding(state)
	var out := []
	for id in move.ids:
		out.append_array(index.on.get(id, []))
	for at: Vector2i in move.get("ats", []):
		if Edges.is_edge(at):
			out.append_array(index.ledge.get(at, []))
	return out


# {"on": {table id: [id]}, "ledge": {edge: [id]}}: everything riding, found once.
static func riding(state: Dictionary) -> Dictionary:
	var out := {"on": {}, "ledge": {}}
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.get("on") is int:
			out.on.get_or_add(build.on, []).append(id)
		elif build.get("ledge") is Vector2i:
			out.ledge.get_or_add(build.ledge, []).append(id)
	return out


# Swings it takes, packing up and setting up: a third of a swing a piece and a hammer hit, and one for each slot with
# goods in it. Two at the least.
static func work(state: Dictionary, move: Dictionary) -> int:
	var hits: int = move.get("ats", []).size()
	var goods := 0
	for id in move.ids + rider_ids(state, move):
		var build: Dictionary = state.builds.get(id, {})
		if build.is_empty():
			continue
		hits += Things.BUILDS[build.what].hits
		for slot in build.get("slots", []):
			if slot != null:
				goods += 1
	return maxi(2, ceili(hits / 3.0) + goods)


# Vector2i(pack, set_up): half where it is, and the rest where it's going.
static func halves(swings: int) -> Vector2i:
	var pack := ceili(swings / 2.0)
	return Vector2i(pack, swings - pack)


# Whether this can be planned at all, before where it's going: "" or why not. busy is moving(), without any move that's
# being finished.
static func why_not_plan(state: Dictionary, me: String, move: Dictionary, busy: Dictionary) -> String:
	var ids: Array = move.get("ids", [])
	var ats: Array = move.get("ats", [])
	if not ids.all(func(id): return id is int) or not ats.all(func(at): return at is Vector2i):
		return Homestead.NONSENSE
	if ids.is_empty() and ats.is_empty():
		return Homestead.GONE
	if not ids.all(func(id): return state.builds.has(id)) or ats.any(func(at): return Carpentry.piece_at(state, at).is_empty()):
		return Homestead.GONE
	if ids.size() + ats.size() > MOST:
		return TOO_MUCH % MOST
	var all_ids: Array = ids + rider_ids(state, move)
	var busy_ids: Dictionary = busy.get("ids", {})
	var busy_ats: Dictionary = busy.get("ats", {})
	if all_ids.any(func(id): return busy_ids.has(id)) or ats.any(func(at): return busy_ats.has(at)):
		return ALREADY
	if not move.get("plans", []).is_empty() or not move.get("wants", []).is_empty():
		return FINISH_FIRST
	if all_ids.any(func(id): return state.builds[id].get("left", 0) > 0) or ats.any(func(at): return state.plans.has(at)):
		return FINISH_FIRST
	if ids.size() + ats.size() > 1 and ids.any(func(id): return Things.BUILDS[state.builds[id].what].in == "Parking"):
		return CAR_PARKS
	if not (ids + ats).all(func(key): return is_mine(state, me, key, true)):
		return NOT_YOURS
	return ""


# Whether it can go where it's going, and leave what stays as it should be: "" or why not. Everything's judged on the land
# with the whole move made, so a shed nudged one tile never bumps into itself. spots, where people are, only stop
# something solid landing on them. own is the move's id once it's planned, so its own landing doesn't stop it. at_done is
# for the host when the work's done: only then does a bed or seat someone's in, or something being carried, hold it up, so
# a busy pub can still be planned while it trades.
static func why_not_land(state: Dictionary, _me: String, move: Dictionary, spots: Array, own := 0, at_done := false) -> String:
	if not move.ids.all(func(id): return state.builds.has(id)) or move.get("ats", []).any(func(at): return Carpentry.piece_at(state, at).is_empty()):
		return Homestead.GONE
	return _why_not_shift(state, move, spots, own, at_done) if is_group(move) else _why_not_go(state, move, spots, own)


# One build by its ghost: as Move was, and not onto another planned move.
static func _why_not_go(state: Dictionary, move: Dictionary, spots: Array, own: int) -> String:
	var id: int = move.ids[0]
	var build := placed(state.builds[id], move.to)
	var why := Homestead.why_not_move(state, id, build, spots)
	if why != "":
		return why
	var others := moving(state)
	if build.get("on") is int and others.ids.get(build.on, own) != own:
		return MOVE_HERE
	if Tops.rides(build):
		return ""
	var cells := Plot.cells_of(build)
	var landed := landing(state, own)
	if cells.any(func(cell): return landed.cells.has(cell)):
		return Homestead.PLANNED
	if cells.any(func(cell): return others.cells.get(cell, own) != own):
		return MOVE_HERE
	return ""


static func _why_not_shift(state: Dictionary, move: Dictionary, spots: Array, own: int, at_done: bool) -> String:
	var off: Vector2i = move.off
	var half := off * 2
	var ats: Array = move.ats
	var rode := riders(state, move)
	var all_ids: Array = move.ids + rode.ids
	var moving_ats := _keys([], ats)
	var moving_ids := _keys(all_ids, [])
	for at: Vector2i in ats:
		if not Pieces.is_on_land(at + half):
			return Homestead.NOT_CLEAR
	# Nothing there that stays, and nothing planned.
	var landed := landing(state, own)
	var wanted := {}
	for want: Dictionary in state.wanted.values():
		for cell in Plot.cells_of(want):
			wanted[cell] = true
	for at: Vector2i in ats:
		var to: Vector2i = at + half
		if not moving_ats.has(to) and not Carpentry.piece_at(state, to).is_empty():
			return Homestead.NOT_CLEAR
		if state.plans.has(to):
			return Homestead.PLANNED
		if Edges.is_cell(to):
			if wanted.has(Edges.cell_of(to)) or landed.cells.has(Edges.cell_of(to)):
				return Homestead.PLANNED
		elif landed.edges.has(to) or _is_wanted_over(state, to):
			return Homestead.PLANNED
	var after := after_state(state, move, rode)
	var others := moving(state)
	for id: int in move.ids:
		var build: Dictionary = after.builds[id]
		if Tops.rides(build):
			continue
		var cells := Plot.cells_of(build)
		if Carpentry.is_wanted_in(state, build) or cells.any(func(cell): return landed.cells.has(cell)):
			return Homestead.PLANNED
		if cells.any(func(cell): return others.cells.get(cell, own) != own):
			return MOVE_HERE
	# Builds that stay, on the ground, by tile.
	var staying := {}
	for id: int in state.builds:
		if not moving_ids.has(id) and not Tops.rides(state.builds[id]):
			for cell in Plot.cells_of(state.builds[id]):
				staying.get_or_add(cell, []).append(id)
	var old_floors := {}
	for at: Vector2i in ats:
		if Edges.is_cell(at):
			old_floors[Edges.cell_of(at)] = true
	# What's on each tile with it moved, worked out once: a floor's checked against only what's on its own tile, a wall
	# against what's beside it, and a build against what's near it. The answers are the same as with the whole land, and
	# a pub's checked in a few milliseconds rather than a fifth of a second.
	var on := Parking.by_cell(after)
	for at: Vector2i in ats:
		if not Edges.is_cell(at):
			continue
		var here := {}
		for id: int in on.get(Edges.cell_of(at + half), []):
			here[id] = after.builds[id]
		var why := Carpentry.why_not({"wild": after.wild, "soil": after.soil, "builds": here}, Carpentry.piece_at(state, at).what, at + half, spots)
		if why != "":
			return why
		var under: Array = staying.get(Edges.cell_of(at + half), [])
		if under.any(func(id): return Things.BUILDS[state.builds[id].what].in == "Ground"):
			return PATH
		# What stood on a floor that's moving is told below.
		if under.any(func(id): return not Plot.cells_of(state.builds[id]).any(func(cell): return old_floors.has(cell))):
			return Homestead.NOT_CLEAR
	# A wall's only in the way of what's on its two tiles or just past its ends, and of strings, which need their posts.
	var posts := {}
	for string: Dictionary in after.strings.values():
		for hook in [string.from, string.to]:
			if hook is int and after.builds.has(hook):
				posts[hook] = after.builds[hook]
	for at: Vector2i in ats:
		if not Edges.is_edge(at):
			continue
		var to: Vector2i = at + half
		var along := Vector2i(0, 1) if to.x & 1 == 0 else Vector2i(1, 0)
		var near := posts.duplicate()
		for cell in Edges.sides(to):
			for one in [cell - along, cell, cell + along]:
				for id: int in on.get(one, []):
					near[id] = after.builds[id]
		var why := Carpentry.why_not({"floors": after.floors, "strings": after.strings, "builds": near}, Carpentry.piece_at(state, at).what, to, spots)
		if why != "":
			return why
	for id: int in all_ids:
		var why := Homestead.why_not_there(after, after.builds[id], spots, id, {"on": on})
		if why == "":
			why = Parking.why_not_lift(state, id)
		if why == "" and at_done:
			why = Homestead.why_not_touch_seat(state, id)
		if why == "" and at_done and Homestead.carried_by(state, id) != "":
			why = Homestead.CARRIED
		if why != "":
			return why
	# What's left behind.
	for cell: Vector2i in old_floors:
		for edge in Edges.around(cell):
			if after.walls.has(edge) and not Edges.sides(edge).any(func(side): return after.floors.has(side)):
				return NO_FLOOR
	for cell: Vector2i in old_floors:
		if staying.has(cell):
			return WHATS_ON
	var keys := _keys(all_ids, ats)
	for string: Dictionary in state.get("strings", {}).values():
		if keys.has(string.from) != keys.has(string.to):
			return STRINGS
	for id: int in rode.strings:
		var string: Dictionary = after.strings[id]
		var flat := Strings.flat_ends(after, string)
		var why := Strings.why_not_span(after, flat[0], flat[1], [string.from, string.to].filter(func(hook): return hook is Vector2i))
		if why != "":
			return why
	var seen := {}
	for cell: Vector2i in rode.roofs:
		if seen.has(cell):
			continue
		var stretch := Roofs.under(state, cell)
		seen.merge(stretch)
		if stretch.keys().any(func(one): return not old_floors.has(one)):
			return ROOF
	return ""


# A planned build on both sides of an edge, as a build that's up would be in the way of a wall there.
static func _is_wanted_over(state: Dictionary, edge: Vector2i) -> bool:
	var both := Edges.sides(edge)
	return state.wanted.values().any(func(one): return Plot.box_of(one).overlaps(Box.of_rect(Edges.rect(edge))) if one.has("at") else both.all(func(cell): return Plot.area(one).has_point(cell)))


# The land as it would be with a group moved: builds, floors, walls, roofs and strings copied where they change, and
# everything else the same dictionaries as state's. rode is riders(), only for speed.
static func after_state(state: Dictionary, move: Dictionary, rode := {}) -> Dictionary:
	if rode.is_empty():
		rode = riders(state, move)
	var off: Vector2i = move.off
	var half := off * 2
	var out := state.duplicate()
	out.builds = state.builds.duplicate()
	for id in move.ids + rode.ids:
		out.builds[id] = shifted(state.builds[id], off)
	out.floors = state.floors.duplicate()
	out.walls = state.walls.duplicate()
	for at: Vector2i in move.ats:
		if Edges.is_cell(at):
			out.floors.erase(Edges.cell_of(at))
		else:
			out.walls.erase(at)
	for at: Vector2i in move.ats:
		var piece := Carpentry.piece_at(state, at)
		if Edges.is_cell(at):
			out.floors[Edges.cell_of(at) + off] = piece
		else:
			out.walls[at + half] = piece
	out.roofs = state.roofs.duplicate()
	for cell in rode.roofs:
		out.roofs.erase(cell)
	for cell in rode.roofs:
		out.roofs[cell + off] = state.roofs[cell]
	out.strings = state.get("strings", {}).duplicate()
	for id in rode.strings:
		out.strings[id] = _string_shifted(state.strings[id], half)
	return out


# A build gone off whole tiles, and anything riding it with it.
static func shifted(build: Dictionary, off: Vector2i) -> Dictionary:
	var out := build.duplicate(true)
	if out.get("cell") is Vector2i:
		out.cell += off
	if out.get("at") is Vector2:
		out.at += Vector2(off)
	if out.get("ledge") is Vector2i:
		out.ledge += off * 2
	return out


# One build put where to says, as Move puts it: only where it is changes.
static func placed(build: Dictionary, to: Dictionary) -> Dictionary:
	var out := build.duplicate(true)
	for field in ["at", "angle", "on", "ledge"]:
		out.erase(field)
	out.merge(to, true)
	return out


static func _string_shifted(string: Dictionary, half: Vector2i) -> Dictionary:
	var out := string.duplicate()
	for end in ["from", "to"]:
		if out[end] is Vector2i:
			out[end] += half
	return out


# Where every planned move but except_id is going, so nothing else goes there: {"cells": {cell: move id}, "edges": {edge:
# move id}}. What rides is never in the way, so it isn't there.
static func landing(state: Dictionary, except_id := 0) -> Dictionary:
	var out := {"cells": {}, "edges": {}}
	var moves: Dictionary = state.get("moves", {})
	for id in moves:
		if id == except_id:
			continue
		var move: Dictionary = moves[id]
		for one in move.ids:
			if not state.builds.has(one):
				continue
			var build := shifted(state.builds[one], move.off) if is_group(move) else placed(state.builds[one], move.to)
			if not Tops.rides(build):
				for cell in Plot.cells_of(build):
					out.cells[cell] = id
		if is_group(move):
			for at: Vector2i in move.ats:
				var to: Vector2i = at + move.off * 2
				if Edges.is_cell(to):
					out.cells[Edges.cell_of(to)] = id
				else:
					out.edges[to] = id
	return out


# What every planned move has in it: {"ids": {id: move id}, riders too, "ats": {at: move id}, "cells": {cell of a
# moving floor: move id}}.
static func moving(state: Dictionary) -> Dictionary:
	var out := {"ids": {}, "ats": {}, "cells": {}}
	var moves: Dictionary = state.get("moves", {})
	if moves.is_empty():
		return out
	var index := riding(state)
	for id in moves:
		var move: Dictionary = moves[id]
		for one in move.ids + rider_ids(state, move, index):
			out.ids[one] = id
		for at: Vector2i in move.get("ats", []):
			out.ats[at] = id
			if Edges.is_cell(at):
				out.cells[Edges.cell_of(at)] = id
	return out


# What the preview says when storage in it would leave a zone someone's painted or named, or "".
static func zone_note(state: Dictionary, move: Dictionary) -> String:
	var zones: Dictionary = state.get("zones", {})
	for id in move.ids:
		var build: Dictionary = state.builds.get(id, {})
		if build.is_empty() or not Zones.is_storage(build):
			continue
		var was := Zones.zone_at(state, Zones.cell_of(state, build))
		if was == 0 or not zones[was].get("is_painted", false):
			continue
		var now := shifted(build, move.off) if is_group(move) else placed(build, move.to)
		if Zones.zone_at(state, Zones.cell_of(state, now)) != was and Zones.joins(state, now, id) != was:
			return LEAVES % zones[was].name
	return ""


# The changes that make the move, in order, each marked "moved": roofs off, pieces off, pieces on, builds and what rides on
# them, roofs on, strings, marks put back where they now are, and one "moved" for everyone's job lists.
static func changes(state: Dictionary, by: String, move: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rode := riders(state, move)
	var all_ids: Array = move.ids + rode.ids
	var half := Vector2i.ZERO
	if is_group(move):
		var off: Vector2i = move.off
		half = off * 2
		if not rode.roofs.is_empty():
			out.append({"do": "unroof", "at": rode.roofs[0], "cells": rode.roofs.duplicate(), "by": by, "gives": {}})
		for at: Vector2i in move.ats:
			out.append({"do": "piece", "at": at, "piece": null})
		for at: Vector2i in move.ats:
			out.append({"do": "piece", "at": at + half, "piece": Carpentry.piece_at(state, at).duplicate(true)})
		for id in all_ids:
			out.append({"do": "build", "id": id, "build": shifted(state.builds[id], off)})
		var roofs := {}
		for cell: Vector2i in rode.roofs:
			var roof: Dictionary = state.roofs[cell]
			roofs.get_or_add([roof.what, roof.of, roof.turn, roof.by], []).append(cell + off)
		for key: Array in roofs:
			out.append({"do": "roof", "at": roofs[key][0], "cells": roofs[key], "what": key[0], "of": key[1], "turn": key[2], "by": key[3], "gives": {}})
		for id: int in rode.strings:
			var string: Dictionary = state.strings[id]
			if string.from is Vector2i or string.to is Vector2i:
				out.append({"do": "string", "id": id, "string": _string_shifted(string, half)})
	else:
		var id: int = move.ids[0]
		var build: Dictionary = state.builds[id]
		var moved := placed(build, move.to)
		out.append({"do": "build", "id": id, "build": moved})
		for rider in rode.ids:
			out.append({"do": "build", "id": rider, "build": state.builds[rider].merged(Tops.carried(state.builds[rider], build, moved), true)})
	var marks := {}
	for key in rode.marks:
		marks.get_or_add(rode.marks[key], []).append(key + half if key is Vector2i else key)
	for marker in marks:
		out.append({"do": "marks", "by": marker, "keys": marks[marker], "on": true})
	var news := {"do": "moved", "by": by, "ids": all_ids, "ats": move.ats.duplicate()}
	if is_group(move):
		news.off = move.off
	else:
		news.to = move.to.duplicate()
	out.append(news)
	for change in out:
		change.moved = true
	return out


# Whether I can take it down (for_moving false) or move it: it's mine, or nobody's, or it's marked. Only a mark by someone
# else lets me move a friend's things; my own mark is enough to take them down. key is a build's or planned build's id, or
# where a piece or a plan is.
static func is_mine(state: Dictionary, me: String, key: Variant, for_moving: bool) -> bool:
	var maker: Variant = _maker_of(state, key)
	if maker == null:
		return false
	if maker == "" or maker == me:
		return true
	var mark: Dictionary = state.get("marks", {}).get(key, {})
	if mark.is_empty():
		return false
	return not for_moving or mark.get("by", "") != me


# Who made it, "" for nobody, or null if it isn't there.
static func _maker_of(state: Dictionary, key: Variant) -> Variant:
	var one := {}
	var field := "by"
	if key is int:
		one = state.builds.get(key, state.wanted.get(key, {}))
	elif key is Vector2i:
		one = Carpentry.piece_at(state, key)
		field = "built"
		if one.is_empty():
			one = state.plans.get(key, {})
			field = "by"
	if one.is_empty():
		return null
	var maker: Variant = one.get(field, "")
	return maker if maker is String else ""
