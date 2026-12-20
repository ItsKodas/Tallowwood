class_name Selection

# What a box dragged in build mode with nothing picked takes in, and what Build letting go or Del does with it. A box is
# cells; pieces and plans count as the take-down drag counts them, walls along its edges included.


# {"plans": [where], "wants": [id], "builds": [id], "pieces": [where]} inside the box.
static func in_box(state: Dictionary, box: Rect2i) -> Dictionary:
	var low := box.position * 2
	var high := box.end * 2
	var pieces := []
	for at in Plot.cells(Rect2i(low, high - low + Vector2i.ONE)):
		if not Carpentry.piece_at(state, at).is_empty():
			pieces.append(at)
	return {
		"plans": state.plans.keys().filter(func(at): return at == at.clamp(low, high)),
		"wants": Carpentry.wanted_in(state, low, high),
		# Only what's wholly in it, so grazing the corner of a car park doesn't take it all.
		"builds": state.builds.keys().filter(func(id): return box.encloses(Plot.area(state.builds[id]))),
		"pieces": pieces,
	}


# What's held: {"box": the box it came from, or Rect2i() for one thing, "plans": [where], "wants": [id], "builds": [id],
# "pieces": [where], "strings": [id], "roofs": [a cell of it], "soil": [cell], "moves": [id]}. A box never holds the last four;
# picking one thing out does. A roof is held by one cell and stands for all of Roofs.under it.
const KINDS := ["plans", "wants", "builds", "pieces", "strings", "roofs", "soil", "moves"]

const NOT_YOURS := "Not yours: mark it in Plan first"
const MARKS_OF := "Marked by %s: take it down in Build"
const TAKE_DOWN := "Take down"
const MARK := "Mark to come down"
const CLEAR_MARKS := "Clear marks"
const CALL_OFF := "Call off the move"
# A planned move's card: whose it is, and how many swings are done of each end's.
const MOVE_OF := "%s's move: %s"
const PROGRESS := "Packed %d/%d, set up %d/%d"
# Taking down more than this many built things and pieces in Build asks first.
const ASKS_OVER := 10


static func _empty() -> Dictionary:
	var out := {"box": Rect2i()}
	for kind in KINDS:
		out[kind] = []
	return out


# What a box takes in, with the box.
static func of_box(state: Dictionary, box: Rect2i) -> Dictionary:
	var out := _empty()
	out.merge(in_box(state, box), true)
	out.box = box
	return out


# One thing: kind is one of KINDS, key is its id, or where it is, or for soil its cell.
static func of_one(kind: String, key: Variant) -> Dictionary:
	var out := _empty()
	out[kind] = [key]
	return out


# What's held, less whatever's gone. A box looks again at what it covers. {} if nothing's left.
static func still_there(state: Dictionary, held: Dictionary) -> Dictionary:
	var box: Rect2i = held.get("box", Rect2i())
	var now := of_box(state, box) if box != Rect2i() else _empty()
	if box == Rect2i():
		for kind in KINDS:
			now[kind] = held.get(kind, []).filter(func(key): return _is_there(state, kind, key))
	return now if count(now) > 0 else {}


static func _is_there(state: Dictionary, kind: String, key: Variant) -> bool:
	match kind:
		"plans":
			return state.plans.has(key)
		"wants":
			return state.wanted.has(key)
		"builds":
			return state.builds.has(key)
		"pieces":
			return not Carpentry.piece_at(state, key).is_empty()
		"strings":
			return state.get("strings", {}).has(key)
		"roofs":
			return state.get("roofs", {}).has(key)
		"soil":
			return state.soil.has(key)
	return state.get("moves", {}).has(key)


# How many things are in it.
static func count(held: Dictionary) -> int:
	var total := 0
	for kind in KINDS:
		total += held.get(kind, []).size()
	return total


# Build, letting go: every plan, planned thing and half-built thing in the box, as jobs.
static func to_build(state: Dictionary, box: Rect2i) -> Array:
	var held := in_box(state, box)
	var out := []
	for at in held.plans:
		out.append({"kind": Jobs.PIECE, "place": {"at": at}})
	for id in held.wants:
		out.append({"kind": Jobs.WANT, "place": Jobs.place_of(state.wanted[id])})
	for id in held.builds:
		if state.builds[id].get("left", 0) > 0:
			out.append({"kind": Jobs.FINISH, "place": Jobs.place_of(state.builds[id])})
	return out


# Del: {"unplan": whether I've plans in it, "mine": how many, "marks": {"ids", "ats"} to mark, "unmarks": the same to
# clear, "all_marked": whether what's left to mark is all marked already, "marker": whose marks they are if none are mine,
# "friends": how many of friends' plans to clear, "jobs": [...], "asks": [[request, args]] to make at once, "at_once": how
# many strings, roofs and moves come off, "not_yours": built things left alone as they're a friend's and not marked,
# "in_moves": things left alone as a planned move holds them}. In Plan my own plans go and everything else is marked, or
# if it's all marked already, my marks in it are cleared. In Build my own plans go, friends' are cleared by walking over,
# and my own built things, nobody's, and anything marked come down. Strings and roofs come off, soil is cleared in Build,
# and a planned move is called off, in Plan or Build, the host checking reach.
static func to_clear(state: Dictionary, me: String, held: Dictionary, in_build: bool) -> Dictionary:
	var marks: Dictionary = state.get("marks", {})
	var busy := Shifting.moving(state) if not state.get("moves", {}).is_empty() else {"ids": {}, "ats": {}, "cells": {}}
	var out := {"unplan": false, "mine": 0, "marks": {"ids": [], "ats": []}, "unmarks": {"ids": [], "ats": []}, "all_marked": false,
			"marker": "", "friends": 0, "jobs": [], "asks": [], "at_once": 0, "not_yours": 0, "in_moves": 0}
	var box: Rect2i = held.get("box", Rect2i())
	var low := box.position * 2
	var high := box.end * 2
	var friends := {}
	for at: Vector2i in held.plans:
		if not state.plans.has(at):
			continue
		var by: String = state.plans[at].get("by", "")
		if by == me or by == "":
			out.unplan = true
			out.mine += 1
			if box == Rect2i():
				out.asks.append(["unplan", {"from": at, "to": at, "mine_only": true}])
		elif in_build:
			friends[by] = Rect2i(at, Vector2i.ONE) if box == Rect2i() else Rect2i(low, high - low + Vector2i.ONE)
			out.friends += 1
		else:
			out.marks.ats.append(at)
	for id: int in held.wants:
		if not state.wanted.has(id):
			continue
		var by: String = state.wanted[id].get("by", "")
		if by == me or by == "":
			out.unplan = true
			out.mine += 1
			if box == Rect2i():
				out.asks.append(["unwant", {"id": id}])
		elif in_build:
			friends[by] = Rect2i(Edges.of_cell(Plot.area(state.wanted[id]).position), Vector2i.ONE) if box == Rect2i() else Rect2i(low, high - low + Vector2i.ONE)
			out.friends += 1
		else:
			out.marks.ids.append(id)
	if box != Rect2i() and out.unplan:
		out.asks.append(["unplan", {"from": low, "to": high, "mine_only": true, "my_wants": true}])
	for who in friends:
		out.jobs.append({"kind": Jobs.UNPLAN, "place": {"rect": friends[who], "who": who}})
	for id: int in held.builds:
		if not state.builds.has(id):
			continue
		if not in_build:
			out.marks.ids.append(id)
		elif busy.ids.has(id):
			out.in_moves += 1
		elif Shifting.is_mine(state, me, id, false):
			out.jobs.append({"kind": Jobs.TAKE_DOWN, "place": Jobs.place_of(state.builds[id])})
		else:
			out.not_yours += 1
	for at: Vector2i in held.pieces:
		var piece := Carpentry.piece_at(state, at)
		if piece.is_empty():
			continue
		if not in_build:
			out.marks.ats.append(at)
		elif busy.ats.has(at):
			out.in_moves += 1
		elif Shifting.is_mine(state, me, at, false):
			out.jobs.append({"kind": Jobs.TAKE_PIECE, "place": {"at": at, "what": piece.what}})
		else:
			out.not_yours += 1
	for id: int in held.strings:
		if not state.get("strings", {}).has(id):
			continue
		var string: Dictionary = state.strings[id]
		if _is_busy(busy, string.from) and _is_busy(busy, string.to):
			out.in_moves += 1
		else:
			out.asks.append(["unhang", {"id": id}])
			out.at_once += 1
	for at: Vector2i in held.roofs:
		var cells := Roofs.under(state, at)
		if cells.is_empty():
			continue
		if cells.keys().any(func(cell): return busy.cells.has(cell)):
			out.in_moves += 1
		else:
			out.asks.append(["unroof", {"at": at}])
			out.at_once += 1
	if in_build:
		for cell: Vector2i in held.soil:
			if state.soil.has(cell):
				out.jobs.append({"kind": Jobs.CLEAR_SOIL, "place": {"cell": cell, "what": state.soil[cell].what}})
	for id: int in held.moves:
		if state.get("moves", {}).has(id):
			out.asks.append(["call_off_move", {"id": id}])
			out.at_once += 1
	# Marking what's all marked already clears my marks instead, so a box marked by mistake comes off with one more Del.
	var keys: Array = out.marks.ids + out.marks.ats
	if not keys.is_empty() and keys.all(func(key): return marks.has(key)):
		var my_own := keys.filter(func(key): return marks[key].by == me)
		# A move may need its marks, so they stay till it's called off.
		var moving := my_own.filter(func(key): return _is_busy(busy, key))
		out.in_moves += moving.size()
		if not moving.is_empty():
			my_own = my_own.filter(func(key): return not moving.has(key))
		out.unmarks = {"ids": my_own.filter(func(key): return key is int), "ats": my_own.filter(func(key): return key is Vector2i)}
		out.marks = {"ids": [], "ats": []}
		out.all_marked = true
		if my_own.is_empty() and moving.is_empty():
			out.marker = marks[keys[0]].by
	else:
		out.marks = {"ids": out.marks.ids.filter(func(key): return not marks.has(key)), "ats": out.marks.ats.filter(func(key): return not marks.has(key))}
	return out


static func _is_busy(busy: Dictionary, key: Variant) -> bool:
	return busy.ids.has(key) if key is int else busy.ats.has(key)


# How many take-down jobs, for asking first: built things and pieces, never plans or marks or soil.
static func takes_down(out: Dictionary) -> int:
	return out.jobs.filter(func(job): return job.kind in [Jobs.TAKE_DOWN, Jobs.TAKE_PIECE]).size()


# The card: {"name", "line": a second line under it, or "", "what" (to draw it as the tray does) or "icon" ("roof", "soil" or
# "move"), "button", "greyed": why the button does nothing, or ""}. spot is where I'm standing. {} when nothing's held.
static func card(state: Dictionary, me: String, held: Dictionary, in_build: bool, spot: Vector2) -> Dictionary:
	var out := {"name": "", "line": "", "what": "", "icon": "", "button": "", "greyed": ""}
	var many := count(held)
	if many == 0:
		return out
	var did := to_clear(state, me, held, in_build)
	if many > 1:
		out.name = "%d things" % many
	else:
		_name_one(state, held, out)
	if not held.moves.is_empty():
		out.button = CALL_OFF
		var move: Dictionary = state.get("moves", {}).get(held.moves[0], {})
		if not move.is_empty() and move.by != me and not Shifts.has_theirs(state, me, move) \
				and not Shifts.ends_of(state, move).any(func(rect): return Plot.far_from(spot, rect) <= Homestead.BUILD_REACH):
			out.greyed = Hands.TOO_FAR_IN_BUILD
		return out
	if not held.roofs.is_empty() or not held.strings.is_empty() or not held.soil.is_empty():
		out.button = TAKE_DOWN
		if did.in_moves > 0:
			out.greyed = Shifting.CALL_OFF_FIRST
		elif not held.soil.is_empty():
			out.greyed = "" if in_build else Hands.SWITCH_TO_TAKE
		elif not _in_reach(state, held, spot):
			out.greyed = Hands.TOO_FAR_IN_BUILD
		return out
	if in_build:
		out.button = TAKE_DOWN
		if not did.unplan and did.friends == 0 and did.jobs.is_empty():
			out.greyed = NOT_YOURS if did.not_yours > 0 else Shifting.CALL_OFF_FIRST if did.in_moves > 0 else ""
		return out
	out.button = CLEAR_MARKS if did.all_marked and did.mine == 0 else MARK
	if did.all_marked and did.mine == 0 and did.unmarks.ids.is_empty() and did.unmarks.ats.is_empty():
		out.greyed = MARKS_OF % did.marker if did.marker != "" else Shifting.CALL_OFF_FIRST
	return out


static func _name_one(state: Dictionary, held: Dictionary, out: Dictionary) -> void:
	if not held.moves.is_empty():
		var move: Dictionary = state.moves[held.moves[0]]
		out.name = MOVE_OF % [move.by, Shifts.name_of(state, move)]
		out.line = progress(state, move)
		out.icon = "move"
	elif not held.roofs.is_empty():
		out.name = "Roof"
		out.icon = "roof"
	elif not held.soil.is_empty():
		var soil: Dictionary = state.soil[held.soil[0]]
		out.name = Things.ITEMS[soil.what].name if Garden.is_planted(soil) else "Tilled soil"
		out.icon = "soil"
	elif not held.strings.is_empty():
		out.what = state.strings[held.strings[0]].what
		out.name = Things.BUILDS[out.what].name
	elif not held.builds.is_empty():
		var build: Dictionary = state.builds[held.builds[0]]
		out.what = build.what
		out.name = Things.BUILDS[out.what].name
		# Who found a find, or who a town pallet's from.
		out.line = TownWords.pallet(build.from_town) if build.get("from_town") is Array else TownWords.found_by(state, out.what)
	elif not held.pieces.is_empty():
		out.what = Carpentry.piece_at(state, held.pieces[0]).what
		out.name = Things.PIECES[out.what].name
	elif not held.plans.is_empty():
		out.what = state.plans[held.plans[0]].what
		out.name = "Plan: %s" % Things.PIECES[out.what].name
	else:
		out.what = state.wanted[held.wants[0]].what
		out.name = "Plan: %s" % Things.BUILDS[out.what].name


# How far the work on a move has got at each end. What's done is worked out from what's left, as the move only keeps that,
# so if goods are taken out partway it never comes out as less than nothing.
static func progress(state: Dictionary, move: Dictionary) -> String:
	var whole := Shifting.halves(Shifting.work(state, move))
	var pack := maxi(whole.x, move.pack)
	var set_up := maxi(whole.y, move.set_up)
	return PROGRESS % [pack - move.pack, pack, set_up - move.set_up, set_up]


# Whether a roof or string is within build reach.
static func _in_reach(state: Dictionary, held: Dictionary, spot: Vector2) -> bool:
	if not held.strings.is_empty():
		return Strings.far_from(state, state.strings[held.strings[0]], spot) <= Homestead.BUILD_REACH
	for cell: Vector2i in Roofs.under(state, held.roofs[0]):
		if Plot.far_from(spot, Rect2i(cell, Vector2i.ONE)) <= Homestead.BUILD_REACH:
			return true
	return false


# What Del would do, for the note by the pointer.
static func describe(out: Dictionary) -> String:
	var parts := []
	if out.mine > 0:
		parts.append("%d of yours %s" % [out.mine, "goes" if out.mine == 1 else "go"])
	var marking: int = out.marks.ids.size() + out.marks.ats.size()
	if marking > 0:
		parts.append("%d marked to come down" % marking)
	var unmarking: int = out.unmarks.ids.size() + out.unmarks.ats.size()
	if unmarking > 0:
		parts.append("%d %s cleared" % [unmarking, "mark" if unmarking == 1 else "marks"])
	if out.friends > 0:
		parts.append("%d of friends' to clear" % out.friends)
	var taking := takes_down(out)
	if taking > 0:
		parts.append("%d to take down" % taking)
	var clearing: int = out.jobs.filter(func(job): return job.kind == Jobs.CLEAR_SOIL).size()
	if clearing > 0:
		parts.append("%d to clear" % clearing)
	if out.at_once > 0:
		parts.append("%d to come off" % out.at_once)
	var key := Keys.cap("delete_picked")
	return "%s: %s" % [key, ", ".join(parts)] if not parts.is_empty() else "Nothing here for %s" % key


# As many marks as there's room for.
static func trimmed(marks: Dictionary, room: int) -> Dictionary:
	var keys: Array = (marks.ids + marks.ats).slice(0, maxi(room, 0))
	return {"ids": keys.filter(func(key): return key is int), "ats": keys.filter(func(key): return key is Vector2i)}


# Marks to ask for, a request at a time.
static func chunks(marks: Dictionary) -> Array:
	var keys: Array = marks.ids + marks.ats
	var out := []
	for i in range(0, keys.size(), Carpentry.MOST_IN_A_MARK):
		var some := keys.slice(i, i + Carpentry.MOST_IN_A_MARK)
		out.append({"ids": some.filter(func(key): return key is int), "ats": some.filter(func(key): return key is Vector2i)})
	return out
