class_name Shifts
extends RefCounted

# Planned moves, on the host: planning one, swinging at it from either end, moving it all at once when the work's done, and
# calling it off. The rules of what can move where are Shifting's, the same on every PC. While a move is planned it holds
# its place: see why_not_put and why_not_draw. state.moves is {id: {"by", "ids", "ats", "off" or "to", "pack", "set_up",
# "of"}}: pack and set_up are the swings left at each end, and of is what it's called in a note.
# "worked" is there once anyone's swung at it.

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# What the client sends for a box dragged off: the box, the builds and how many pieces it saw in it, so the host can tell
# if anything's changed since. The builds go as a PackedInt32Array so even 400 of them fit in one request.
static func box_request(state: Dictionary, box: Rect2i, off: Vector2i) -> Dictionary:
	var got := Shifting.for_box(state, box)
	var ids: Array = got.ids.duplicate()
	ids.sort()
	return {"box": box, "ids": PackedInt32Array(ids), "pieces": got.ats.size(), "off": off}


# plan_move: a box, as box_request says, or one thing, {"ids", "ats", "off"} or one build by its ghost, {"ids": [id], "ats":
# [], "to": {cell, turn[, at, angle, on, ledge]}}. Planned from anywhere, as plans are.
func plan(name: String, args: Dictionary) -> String:
	var home := _home()
	var state := home.state
	var move := _asked(state, args)
	if move.has("why"):
		return move.why
	var why := Shifting.why_not_plan(state, name, move, Shifting.moving(state))
	if why != "":
		return why
	move.erase("plans")
	move.erase("wants")
	if state.moves.values().filter(func(one): return one.by == name).size() >= Shifting.MOST_EACH:
		return Shifting.TOO_MANY
	# Anyone standing where it lands only holds it up once the work's done, so a busy pub can still be planned.
	why = Shifting.why_not_land(state, name, move, [])
	if why != "":
		return why
	var swings := Shifting.halves(Shifting.work(state, move))
	# new: only this one is news of a move being planned. Every swing at it sends the move again.
	home.change({"do": "move_plan", "id": state.next_id, "move": move.merged({"by": name, "pack": swings.x, "set_up": swings.y, "of": name_of(state, move)}), "new": true})
	return ""


# The move asked for, with the plans and planned builds in a box for why_not_plan, or {"why": why not}.
static func _asked(state: Dictionary, args: Dictionary) -> Dictionary:
	var nonsense := {"why": Homestead.NONSENSE}
	if args.has("box"):
		var saw: Variant = args.get("ids")
		if not args.box is Rect2i or not args.get("pieces") is int or not args.get("off") is Vector2i or args.has("to") or not (saw is Array or saw is PackedInt32Array):
			return nonsense
		if args.off == Vector2i.ZERO or saw.size() > Shifting.MOST or not _is_box(args.box):
			return nonsense
		var seen := Array(saw)
		if not seen.all(func(id): return id is int):
			return nonsense
		var got := Shifting.for_box(state, args.box)
		var has: Array = got.ids.duplicate()
		seen.sort()
		has.sort()
		if seen != has or args.pieces != got.ats.size():
			return {"why": Shifting.CHANGED}
		got.off = args.off
		return got
	if not args.get("ids") is Array or not args.get("ats") is Array or args.has("off") == args.has("to"):
		return nonsense
	var ids: Array = args.ids
	var ats: Array = args.ats
	if ids.size() + ats.size() > 1:
		return nonsense
	if args.has("off"):
		if not args.off is Vector2i or args.off == Vector2i.ZERO:
			return nonsense
		return {"ids": ids.duplicate(), "ats": ats.duplicate(), "off": args.off}
	# One build by its ghost, put where Move would put it.
	var to: Variant = args.to
	if ids.size() != 1 or not ids[0] is int or not to is Dictionary or not to.get("cell") is Vector2i or not to.get("turn") is int:
		return nonsense
	if not state.builds.has(ids[0]):
		return {"why": Homestead.GONE}
	var build: Dictionary = state.builds[ids[0]]
	var put := Dishes.faced(state, Homestead.where(build.what, to))
	if put.is_empty():
		return nonsense
	put.erase("what")
	if Homestead.same_place(build, Shifting.placed(build, put)):
		return nonsense
	return {"ids": ids.duplicate(), "ats": [], "to": put}


# On the land or the roadside strip, where anything can be.
static func _is_box(box: Rect2i) -> bool:
	return box.has_area() and Rect2i(Vector2i.ZERO, Plot.SIZE).merge(Parking.STRIP).encloses(box)


# What a note calls it: one thing's name, or how many things.
static func name_of(state: Dictionary, move: Dictionary) -> String:
	var many: int = move.ids.size() + move.ats.size()
	if many != 1:
		return "%d things" % many
	if not move.ids.is_empty():
		return Things.BUILDS[state.builds[move.ids[0]].what].name
	return Things.PIECES[Carpentry.piece_at(state, move.ats[0]).what].name


# work_move: one swing, at the build hammer's pace, at whichever end has work left that I'm in build reach of. Packing up
# comes first if I can reach both. Once both ends are done, the host looks at it all again and moves it, or says why not,
# and the job waits.
func work(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not state.moves.has(id):
		return Homestead.GONE
	var move: Dictionary = state.moves[id]
	var ends := ends_of(state, move)
	if ends.is_empty():
		return Homestead.GONE
	var spot := home.spot_of(name)
	var near := ends.map(func(rect): return Plot.far_from(spot, rect) <= Homestead.BUILD_REACH + Homestead.REACH_SLACK)
	var end := -1
	if move.pack > 0 and near[0]:
		end = 0
	elif move.set_up > 0 and near[1]:
		end = 1
	elif move.pack > 0 or move.set_up > 0 or not near.has(true):
		return Homestead.TOO_FAR
	if home.is_too_soon(name):
		return ""
	if end >= 0:
		var field := "pack" if end == 0 else "set_up"
		move = move.merged({field: move[field] - 1, "worked": true}, true)
		home.change({"do": "move_plan", "id": id, "move": move})
		home.resting.worked(name, Energy.MEDIUM)
		var rect: Rect2i = ends[end]
		home.change({"do": "move_tap", "by": name, "id": id, "at": spot.clamp(Vector2(rect.position), Vector2(rect.end))})
	if move.pack > 0 or move.set_up > 0:
		return ""
	return _finish(name, id)


# Moves it all at once, if it can still go: "" or why not.
func _finish(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	var move: Dictionary = state.moves[id]
	var busy := Shifting.moving(state)
	for field in busy:
		var held: Dictionary = busy[field]
		for key in held.keys():
			if held[key] == id:
				held.erase(key)
	var why := Shifting.why_not_plan(state, move.by, move, busy)
	if why == "":
		why = Shifting.why_not_land(state, move.by, move, home.standing(), id, true)
	var all_ids: Array = move.ids + Shifting.riders(state, move).ids
	if why == "":
		why = _why_in_use(name, all_ids, move)
	if why != "":
		return why
	var roofs := home.watering.joined_of(Shifting.riders(state, move).roofs)
	for change in Shifting.changes(state, name, move):
		home.change(change)
	home.watering.after_roofs_moved(roofs, move.get("off", Vector2i.ZERO))
	for one in all_ids:
		home.traffic.has_moved(one)
		home.staff.has_moved(one)
	home.change({"do": "move_plan", "id": id, "move": null})
	return ""


# A car using a car park, a bed or seat someone's in, something being carried, or a bench someone else is working at. A prep table that moves away stops
# whoever's making something at it, as walking away does (see Kitchen.step).
func _why_in_use(name: String, ids: Array, move: Dictionary) -> String:
	var home := _home()
	var state := home.state
	for one in ids:
		var build: Dictionary = state.builds[one]
		if home._is_in_use(build, one):
			return Parking.PARKED_THERE
		var why := Homestead.why_not_touch_seat(state, one)
		if why != "":
			return why
		if Homestead.carried_by(state, one) != "":
			return Homestead.CARRIED
		why = Benches.why_not_lift(state, one, name)
		if why != "":
			return why
	if not Shifting.is_group(move) and home._is_on_a_way(Shifting.placed(state.builds[move.ids[0]], move.to)):
		return Parking.PARKED_THERE
	return ""


# call_off_move: anyone's, from anywhere, as with any plan. Everything in it stays where it is.
func call_off(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	if not state.moves.has(id):
		return Homestead.GONE
	var move: Dictionary = state.moves[id]
	home.change({"do": "move_plan", "id": id, "move": null})
	# Work lost is worth a word. One nobody had started just goes, like any one plan.
	if is_started(move):
		home.carpentry.tell_whose(name, {move.get("by", ""): 1})
	return ""


# Whether any of the work on it's been done. Kept on the move, as goods going in or out of it change how much work it is.
static func is_started(move: Dictionary) -> bool:
	return move.get("worked", false)


# The tiles it covers where it is, and where it's going: [Rect2i, Rect2i], or [] if nothing in it is there.
static func ends_of(state: Dictionary, move: Dictionary) -> Array:
	var low := Vector2i.MAX
	var high := Vector2i.MIN
	for one in move.ids:
		if state.builds.has(one):
			var area := Plot.area(state.builds[one])
			low = low.min(area.position)
			high = high.max(area.end)
	for at: Vector2i in move.ats:
		if Edges.is_cell(at):
			low = low.min(Edges.cell_of(at))
			high = high.max(Edges.cell_of(at) + Vector2i.ONE)
		else:
			# Along the wall, on the line between its tiles.
			var middle := Edges.middle(at)
			var along := Vector2(0.0, 0.5) if at.x & 1 == 0 else Vector2(0.5, 0.0)
			low = low.min(Vector2i((middle - along).floor()))
			high = high.max(Vector2i((middle + along).ceil()))
	if low == Vector2i.MAX:
		return []
	var from := Rect2i(low, high - low)
	if Shifting.is_group(move):
		return [from, Rect2i(from.position + move.off, from.size)]
	if not state.builds.has(move.ids[0]):
		return []
	return [from, Plot.area(Shifting.placed(state.builds[move.ids[0]], move.to))]


# After any change: if something in a move has gone, not by the move itself, the move goes too, and everyone's told. was is
# the build as it was before the change. Something loose that's gone because it was emptied, a pile picked up or a pallet
# opened, only drops out of the move, which goes on with the rest, or goes if that was all of it.
func after_change(what: Dictionary, was: Variant = null) -> void:
	if what.get("moved", false):
		return
	var key: Variant = null
	if what.do == "build" and what.build == null:
		key = what.id
	elif what.do == "piece" and what.piece == null:
		key = what.at
	else:
		return
	var home := _home()
	var moves: Dictionary = home.state.get("moves", {})
	var is_loose: bool = was is Dictionary and Things.is_loose(was.what)
	for id in moves.keys():
		var move: Dictionary = moves[id]
		if not (move.ids if key is int else move.ats).has(key):
			continue
		if is_loose and move.ids.size() + move.ats.size() > 1:
			home.change({"do": "move_plan", "id": id, "move": move.merged({"ids": move.ids.filter(func(one): return one != key)}, true)})
			continue
		home.change({"do": "move_plan", "id": id, "move": null})
		home.change({"do": "move_off", "id": id, "of": move.of})


# Why a build can't go here while moves are planned, or "": not on what's moving (a floor, a wall, or a table or a window's ledge),
# and not where a move is landing.
static func why_not_put(state: Dictionary, build: Dictionary) -> String:
	if state.get("moves", {}).is_empty():
		return ""
	var busy := Shifting.moving(state)
	if build.get("on") is int and busy.ids.has(build.on) or build.get("ledge") is Vector2i and busy.ats.has(build.ledge):
		return Shifting.MOVE_HERE
	if Hung.is_hung(build.what) and Hung.move_of(busy, build) != 0:
		return Shifting.MOVE_HERE
	if Tops.rides(build):
		return ""
	var cells := Plot.cells_of(build)
	if cells.any(func(cell): return busy.cells.has(cell)):
		return Shifting.MOVE_HERE
	var landed := Shifting.landing(state)
	if cells.any(func(cell): return landed.cells.has(cell)):
		return Homestead.PLANNED
	for edge: Vector2i in landed.edges:
		var both := Edges.sides(edge)
		if (Plot.box_of(build).overlaps(Box.of_rect(Edges.rect(edge))) if build.has("at") else both.all(func(cell): return cells.has(cell))):
			return Homestead.PLANNED
	return ""


# The same for a piece drawn at a place. held is from holds(), worked out once for many places.
static func why_not_draw(state: Dictionary, at: Vector2i, held := {}) -> String:
	if held.is_empty():
		held = holds(state)
	if held.is_empty():
		return ""
	var busy: Dictionary = held.busy
	var landed: Dictionary = held.landed
	if busy.ats.has(at):
		return Shifting.MOVE_HERE
	if Edges.is_cell(at):
		return Homestead.PLANNED if landed.cells.has(Edges.cell_of(at)) else ""
	var both := Edges.sides(at)
	if both.any(func(cell): return busy.cells.has(cell)):
		return Shifting.MOVE_HERE
	if landed.edges.has(at) or both.all(func(cell): return landed.cells.has(cell)):
		return Homestead.PLANNED
	return ""


# Whether a pile put down on this tile would be in a planned move's way: on a floor that's moving, or where a move's
# landing. held is from holds(), worked out once for many tiles.
static func is_held_cell(held: Dictionary, cell: Vector2i) -> bool:
	return not held.is_empty() and (held.busy.cells.has(cell) or held.landed.cells.has(cell))


# What every planned move has in it and where they're landing, or {} if there aren't any.
static func holds(state: Dictionary) -> Dictionary:
	if state.get("moves", {}).is_empty():
		return {}
	return {"busy": Shifting.moving(state), "landed": Shifting.landing(state)}


# Whether this build, or the piece at this place, is in a planned move, riding along or not.
static func is_moving(state: Dictionary, key: Variant) -> bool:
	if state.get("moves", {}).is_empty():
		return false
	var busy := Shifting.moving(state)
	return busy.ids.has(key) if key is int else busy.ats.has(key)


# Moves that make no sense, or whose things are gone, are dropped when a save opens, and so is a later one holding the
# same thing as an earlier one.
static func drop_bad(state: Dictionary) -> void:
	var moves: Dictionary = state.moves
	for id in moves.keys():
		if not id is int or not _is_sound(state, moves[id]):
			moves.erase(id)
	var ids := moves.keys()
	ids.sort()
	var held := {}
	for id: int in ids:
		var move: Dictionary = moves[id]
		var keys: Array = move.ids + Shifting.riders(state, move).ids + move.ats
		if keys.any(func(key): return held.has(key)):
			moves.erase(id)
			continue
		for key in keys:
			held[key] = true
		state.next_id = maxi(state.next_id, id + 1)


static func _is_sound(state: Dictionary, move: Variant) -> bool:
	if not move is Dictionary or not move.get("by") is String or not move.get("of") is String:
		return false
	if not move.get("pack") is int or not move.get("set_up") is int or move.pack < 0 or move.set_up < 0:
		return false
	if not move.get("ids") is Array or not move.get("ats") is Array or move.has("off") == move.has("to"):
		return false
	var ids: Array = move.ids
	var ats: Array = move.ats
	if ids.size() + ats.size() == 0 or ids.size() + ats.size() > Shifting.MOST:
		return false
	if not ids.all(func(id): return id is int and state.builds.has(id)):
		return false
	if not ats.all(func(at): return at is Vector2i and not Carpentry.piece_at(state, at).is_empty()):
		return false
	if move.has("off"):
		return move.off is Vector2i and move.off != Vector2i.ZERO
	var to: Variant = move.to
	if ids.size() != 1 or not ats.is_empty() or not to is Dictionary or not to.get("cell") is Vector2i or not to.get("turn") is int:
		return false
	return not Homestead.where(state.builds[ids[0]].what, to).is_empty()
