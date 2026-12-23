class_name Carpentry
extends RefCounted

# Drawing buildings and putting them up. Plans cost nothing, and anyone can build one, a piece at a time. The host's only,
# apart from what's static, which is the same everywhere. See Edges for how places are named.

const MOST_PLANNED := 2000
const MOST_WANTED := 300
# Take-down marks one person can have out at once.
const MOST_MARKED := 300
# Things one mark or unmark can name, so it fits in one request.
const MOST_IN_A_MARK := 120
const TOO_MANY_MARKS := "That's as many as one person can mark. Take some down first."
# Painted one by one, sent together. More wouldn't fit in one message.
const MOST_AT_ONCE := 60
# A door opens to either side, from either end.
const WAYS := 4
# How far from the wall a radio or bell off a window ledge is put down, when it can't be carried.
const INSIDE := 0.4
# What can be in the way of a build that's only planned, because it can be cleared up, or put up, before it's started.
const CAN_WAIT := ["", Homestead.CLEAR_IT, Homestead.PICK_IT_UP, Homestead.SOMEONE_THERE, Hung.ROOF_FIRST, Hung.WALL_FIRST]

const FLOOR_FIRST := "Lay a floor there first."
const NO_FIRES := "Campfires stay outside."
const ON_A_FLOOR := "There's a floor there already."
const WALLS_FIRST := "Take its walls down first."
const MOVE_IT_FIRST := "Move what's on it first."
const ALREADY := "That's already there."
const TOO_MANY := "That's as much as one person can plan. Build some of it first."

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# What people ask for, after Homestead.request has looked at it. Each gives "" if it's done, or why not.

func plan(name: String, what: String, from: Vector2i, to: Vector2i, is_area: bool) -> String:
	var state := _home().state
	if not Things.PIECES.has(what):
		return Homestead.NONSENSE
	return _plan_all(name, what, Pieces.laid(what, from, to, is_area))


# way is which way a door opens, from 0 to 3. See PieceLook.hang().
func plan_these(name: String, what: String, places: Array, way: Variant = 0) -> String:
	if not way is int or way != clampi(way, 0, WAYS - 1):
		return Homestead.NONSENSE
	if not Things.PIECES.has(what) or places.size() > MOST_AT_ONCE or not places.all(func(at): return at is Vector2i and Pieces.goes_at(what, at)):
		return Homestead.NONSENSE
	return _plan_all(name, what, places, way)


func _plan_all(name: String, what: String, places: Array, way := 0) -> String:
	var state := _home().state
	if places.is_empty():
		return Homestead.NONSENSE
	if not Unlocks.is_open(state, what):
		return Unlocks.LOCKED
	var new := places.filter(func(at): return is_new(state, what, at, way))
	if new.is_empty():
		return ALREADY
	# Nothing's drawn where a planned move is landing, or on what's moving.
	var held := Shifts.holds(state)
	if not held.is_empty():
		var why: String = Shifts.why_not_draw(state, new[0], held)
		new = new.filter(func(at): return Shifts.why_not_draw(state, at, held) == "")
		if new.is_empty():
			return why
	var mine: int = state.plans.keys().filter(func(at): return state.plans[at].by == name and not at in new).size()
	new = new.slice(0, maxi(MOST_PLANNED - mine, 0))
	if new.is_empty():
		return TOO_MANY
	_home().change({"do": "plans", "what": what, "by": name, "list": new, "way": way})
	return ""


# Whether it'd change anything to plan this here. The same door opening another way does.
static func is_new(state: Dictionary, what: String, at: Vector2i, way := 0) -> bool:
	return [piece_at(state, at), state.plans.get(at, {})].all(func(one): return one.get("what", "") != what or what == "door" and one.get("way", 0) != way)


# Open until someone shuts it again, or back to opening by itself.
func hold_door(name: String, at: Vector2i, is_open: bool) -> String:
	var land := _home()
	if land.state.walls.get(at, {}).get("what", "") != "door":
		return Homestead.GONE
	if Pieces.far_from(land.spot_of(name), at) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	for one in [at, other_door(land.state, at)]:
		if one != null and land.state.walls[one].get("is_open", false) != is_open:
			land.change({"do": "door", "at": one, "is_open": is_open})
	return ""


# The other half of a double door that's up, or null.
static func other_door(state: Dictionary, at: Vector2i) -> Variant:
	return Pieces.other_door(at, func(edge): return state.walls.get(edge, {}).get("what", "") == "door")


# Puts a roof over the whole building here, or swaps the one it has. Only what's new has to be paid for.
func roof(name: String, at: Vector2i, what: String, of: String, turn: int) -> String:
	var land := _home()
	if not Roofs.is_a_roof(what, of, turn):
		return Homestead.NONSENSE
	var cells := Roofs.building(land.state, at)
	if cells.is_empty():
		return Roofs.NOT_CLOSED
	# Not over floors that are moving, nor joining a roof over them, or neither roof could come off till the move's off.
	var busy := Shifting.moving(land.state)
	if not busy.cells.is_empty():
		var roofs: Dictionary = land.state.roofs
		var joined := Roofs.spread(at, func(_from, to): return cells.has(to) or roofs.has(to))
		if joined.keys().any(func(cell): return busy.cells.has(cell)):
			return Shifting.MOVE_HERE
	if not _is_near(name, cells):
		return Homestead.TOO_FAR
	var cost := Roofs.cost(land.state, cells, of)
	var pockets := Pockets.new(land, name)
	if not pockets.take(cost.needs):
		return still_needs(cost.needs, pockets.count)
	if not pockets.give(cost.gives):
		return _home().no_room()
	pockets.keep()
	land.change({"do": "roof", "at": at, "cells": cells.keys(), "what": what, "of": of, "turn": turn, "by": name, "gives": cost.gives})
	return ""


# The lamps hanging from it come down with it.
func unroof(name: String, at: Vector2i) -> String:
	var land := _home()
	var cells := Roofs.under(land.state, at)
	if cells.is_empty():
		return Homestead.GONE
	var busy := Shifting.moving(land.state)
	if cells.keys().any(func(cell): return busy.cells.has(cell)):
		return Shifting.CALL_OFF_FIRST
	if not _is_near(name, cells):
		return Homestead.TOO_FAR
	var gives := Roofs.worth(land.state, cells)
	var lamps := Hung.under(land.state, cells)
	var ridden := Tops.given_back(land.state, lamps)
	for item in ridden:
		gives[item] = gives.get(item, 0) + ridden[item]
	var pockets := Pockets.new(land, name)
	if not pockets.give(gives):
		return _home().no_room()
	for id in lamps:
		land.change({"do": "build", "id": id, "build": null})
	pockets.keep()
	land.change({"do": "unroof", "at": at, "cells": cells.keys(), "by": name, "gives": gives})
	return ""


func _is_near(name: String, cells: Dictionary) -> bool:
	var spot := _home().spot_of(name)
	return cells.keys().any(func(cell): return Plot.far_from(spot, Rect2i(cell, Vector2i.ONE)) <= Homestead.BUILD_REACH + Homestead.REACH_SLACK)


# Someone's told that a friend cancelled their plans from this many at once. Fewer than that they'd only be pestered.
const WORTH_TELLING := 5


# The plans between two places, anyone's, or only my own with mine_only. With wants, planned builds there go too. A plan's
# only a mark that costs nothing, so anyone can cancel anyone's, from anywhere.
func unplan(name: String, from: Vector2i, to: Vector2i, mine_only := false, wants := false) -> String:
	var low := from.min(to)
	var high := from.max(to)
	var state := _home().state
	var is_going := func(one: Dictionary) -> bool: return not mine_only or one.by == name
	var plans: Array = state.plans.keys().filter(func(at): return at == at.clamp(low, high) and is_going.call(state.plans[at]))
	var things: Array = wanted_in(state, low, high).filter(func(id): return is_going.call(state.wanted[id])) if wants else []
	var whose := _whose(plans.map(func(at): return state.plans[at]) + things.map(func(id): return state.wanted[id]))
	_drop_plans(name, plans)
	for id in things:
		_home().change({"do": "wanted", "id": id, "want": null})
	for who in whose.keys():
		if whose[who] < WORTH_TELLING:
			whose.erase(who)
	tell_whose(name, whose)
	return ""


# How many of these each person planned: {name: how many}.
static func _whose(some: Array) -> Dictionary:
	var out := {}
	for one in some:
		var who: String = one.get("by", "")
		out[who] = out.get(who, 0) + 1
	return out


# Everyone else whose plans went hears who cancelled them and how many.
func tell_whose(name: String, whose: Dictionary) -> void:
	whose.erase(name)
	whose.erase("")
	if not whose.is_empty():
		_home().change({"do": "cleared_plans", "by": name, "whose": whose})


func _drop_plans(name: String, list: Array) -> void:
	if not list.is_empty():
		_home().change({"do": "plans", "what": "", "by": name, "list": list})


# Everything planned on the land: {"plans": [where], "wants": [id], "moves": [id]}. With by, only theirs.
static func planned(state: Dictionary, by := "") -> Dictionary:
	var is_in := func(one: Dictionary) -> bool: return by == "" or one.get("by", "") == by
	return {
		"plans": state.get("plans", {}).keys().filter(func(at): return is_in.call(state.plans[at])),
		"wants": state.get("wanted", {}).keys().filter(func(id): return is_in.call(state.wanted[id])),
		"moves": state.get("moves", {}).keys().filter(func(id): return is_in.call(state.moves[id])),
	}


static func how_many_planned(state: Dictionary, by := "") -> int:
	return planned(state, by).values().reduce(func(sum, some): return sum + some.size(), 0)


# Clear plans: every plan, planned build and planned move of mine, or everyone's. What's been built or part built stays,
# and a move part way through is called off with everything still where it was.
func clear_plans(name: String, everyone: bool) -> String:
	var land := _home()
	var state := land.state
	var gone := planned(state, "" if everyone else name)
	var whose := _whose(gone.plans.map(func(at): return state.plans[at]) + gone.wants.map(func(id): return state.wanted[id]) + gone.moves.map(func(id): return state.moves[id]))
	_drop_plans(name, gone.plans)
	for id in gone.wants:
		land.change({"do": "wanted", "id": id, "want": null})
	for id in gone.moves:
		land.change({"do": "move_plan", "id": id, "move": null})
	tell_whose(name, whose)
	return ""


# The planned builds that are all inside this, which is named as for unplan.
static func wanted_in(state: Dictionary, low: Vector2i, high: Vector2i) -> Array:
	return state.wanted.keys().filter(func(id):
		var area := Plot.area(state.wanted[id])
		var from := Edges.of_cell(area.position)
		var to := Edges.of_cell(area.end - Vector2i.ONE)
		return from == from.clamp(low, high) and to == to.clamp(low, high))


# Plans something from the build menu, for whoever has the goods later. From anywhere, even across the map: a plan costs
# nothing and is only a mark, and building it still needs someone there.
func want(name: String, build: Dictionary) -> String:
	var land := _home()
	# A plan never goes on a table or a ledge, and nobody plans what's only ever set down, as a town thing is.
	if build.is_empty() or Things.is_loose(build.what) or Tops.is_up(build) or Strings.is_kind(build.what) or TownStock.is_town_build(build.what) or Things.is_set_down(build.what):
		return Homestead.NONSENSE
	if not Unlocks.is_open(land.state, build.what):
		return Unlocks.LOCKED
	var why := Homestead.why_not_there(land.state, build, [])
	if not why in CAN_WAIT:
		return why
	if is_wanted_in(land.state, build):
		return Homestead.NOT_CLEAR
	why = Shifts.why_not_put(land.state, build)
	if why != "":
		return why
	if land.state.wanted.values().filter(func(one): return one.by == name).size() >= MOST_WANTED:
		return TOO_MANY
	land.change({"do": "wanted", "id": land.state.next_id, "want": build.merged({"by": name})})
	return ""


# Whether a plan for something else is in the way of this one here.
static func is_wanted_in(state: Dictionary, build: Dictionary) -> bool:
	return state.wanted.values().any(func(one): return Plot.is_clash(one, build))


# The first hit pays for it, and then it's like anything else that's being built.
func start(name: String, id: int) -> String:
	var land := _home()
	if not land.state.wanted.has(id):
		# Someone else has just started it.
		return ""
	var want: Dictionary = land.state.wanted[id]
	var off := land.why_not_touch(name, want)
	if off != "":
		return off
	var pockets := Pockets.new(land, name)
	var cost: Dictionary = Things.BUILDS[want.what].cost
	if not pockets.take(cost):
		return still_needs(cost, pockets.count)
	if land.is_too_soon(name):
		return ""
	land.placing_plan = true
	var said := land.request(name, "place", want)
	land.placing_plan = false
	return said


# Anyone's planned build, from anywhere, as with unplan.
func unwant(_name: String, id: int) -> String:
	if _home().state.wanted.has(id):
		_home().change({"do": "wanted", "id": id, "want": null})
	return ""


# Each building with plans left, the biggest first: {pieces, size, drew: [names], needs: {item: many}}. Tiles that touch are one building.
static func still_needed(state: Dictionary) -> Array:
	var tiles := {}
	for cell in state.floors:
		tiles[cell] = true
	for at in state.plans:
		if Edges.is_cell(at):
			tiles[Edges.cell_of(at)] = true
	var of := {}
	var out := []
	for at in state.plans:
		var first := _tile_of(at, tiles)
		if not of.has(first):
			var one := {"pieces": 0, "size": Vector2i.ZERO, "drew": [], "needs": {}}
			var around := Rect2i(first, Vector2i.ONE)
			of[first] = one
			var next := [first]
			while not next.is_empty():
				var cell: Vector2i = next.pop_back()
				around = around.merge(Rect2i(cell, Vector2i.ONE))
				for side in Plot.SIDES:
					if tiles.has(cell + side) and not of.has(cell + side):
						of[cell + side] = one
						next.append(cell + side)
			one.size = around.size
			out.append(one)
		var building: Dictionary = of[first]
		building.pieces += 1
		if not state.plans[at].by in building.drew:
			building.drew.append(state.plans[at].by)
		var cost: Dictionary = Things.PIECES[state.plans[at].what].cost
		for item in cost:
			building.needs[item] = building.needs.get(item, 0) + cost[item]
	out.sort_custom(func(a, b): return a.pieces > b.pieces)
	return out


static func _tile_of(at: Vector2i, tiles: Dictionary) -> Vector2i:
	if Edges.is_cell(at):
		return Edges.cell_of(at)
	var both := Edges.sides(at)
	return both[0] if tiles.has(both[0]) else both[1]


# Who drew and who built all of the building that's here: {drew: [names], built: [names]}.
static func makers(state: Dictionary, at: Vector2i) -> Dictionary:
	var out := {"drew": [], "built": []}
	for cell in Houses.building_of(state, _tile_of(at, state.floors)):
		for piece in [state.floors[cell]] + Edges.around(cell).filter(func(edge): return state.walls.has(edge)).map(func(edge): return state.walls[edge]):
			for field in out:
				# Nobody knows who built the old shack.
				if piece[field] != "" and not piece[field] in out[field]:
					out[field].append(piece[field])
	return out


# One hit puts up one piece.
func build(name: String, at: Vector2i) -> String:
	var land := _home()
	var state := land.state
	if not state.plans.has(at):
		# Someone else has just done it.
		return "" if not piece_at(state, at).is_empty() else Homestead.GONE
	at = first_for(state, at)
	if Pieces.far_from(land.spot_of(name), at) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	var plan: Dictionary = state.plans[at]
	var why := why_not(state, plan.what, at, land.spots_here())
	if why != "":
		return why
	var pockets := Pockets.new(land, name)
	var cost: Dictionary = Things.PIECES[plan.what].cost
	if not pockets.take(cost):
		return still_needs(cost, pockets.count)
	var back := {}
	if Edges.is_cell(at):
		for id in _builds_on(state, Edges.cell_of(at)):
			if Things.BUILDS[state.builds[id].what].in == "Ground":
				back = Things.BUILDS[state.builds[id].what].cost.duplicate()
	var old := piece_at(state, at)
	# A radio or bell on the ledge comes to whoever swaps the window, unless the new one has a ledge just as high.
	var riders: Array[int] = []
	if Edges.is_edge(at) and not old.is_empty() and Tops.LEDGES.get(old.what, -1.0) != Tops.LEDGES.get(plan.what, -2.0):
		riders = Tops.riders_at(state, at)
	# So does a lamp on a wall that won't be a solid one any more.
	if Edges.is_edge(at) and not plan.what in Hung.WALLS:
		riders.append_array(Hung.on_wall(state, at))
	var ridden := Tops.given_back(state, riders)
	for item in ridden:
		back[item] = back.get(item, 0) + ridden[item]
	if not old.is_empty() and not old.get("old", false):
		for item in Things.PIECES[old.what].cost:
			back[item] = back.get(item, 0) + Things.PIECES[old.what].cost[item]
	if not pockets.give(back):
		return _home().no_room()
	if land.is_too_soon(name):
		return ""
	if Edges.is_cell(at):
		for id in _builds_on(state, Edges.cell_of(at)):
			if Things.BUILDS[state.builds[id].what].in == "Ground":
				land.change({"do": "build", "id": id, "build": null})
	for id in riders:
		land.change({"do": "build", "id": id, "build": null})
	pockets.keep()
	land.change({"do": "piece", "at": at, "piece": {"what": plan.what, "drew": plan.by, "built": name}.merged({"way": plan.way} if plan.has("way") else {})})
	# Both halves of a double door open the same way, which is the way the last one does.
	var other: Variant = other_door(land.state, at) if plan.what == "door" else null
	if other != null:
		var half: Dictionary = land.state.walls[other]
		var way: int = half.get("way", 0)
		if (way ^ int(plan.get("way", 0))) & 1 == 1:
			land.change({"do": "piece", "at": other, "piece": half.merged({"way": way ^ 1}, true)})
	for credit in [["drew", plan.by], ["built", name]]:
		var so_far: Dictionary = land.today.get_or_add(credit[0], {})
		so_far[credit[1]] = so_far.get(credit[1], 0) + 1
	return ""


# Everything it cost comes back, after any radio or bell on its ledge, or the lamps on it. The old shack's pieces cost nothing (Shack).
func take_down(name: String, at: Vector2i) -> String:
	var land := _home()
	var piece := piece_at(land.state, at)
	if piece.is_empty():
		return Homestead.GONE
	if Shifts.is_moving(land.state, at):
		return Shifting.CALL_OFF_FIRST
	if Pieces.far_from(land.spot_of(name), at) > Homestead.BUILD_REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	if Edges.is_cell(at):
		var cell := Edges.cell_of(at)
		if not _builds_on(land.state, cell).is_empty():
			return MOVE_IT_FIRST
		if land.state.roofs.has(cell):
			return Roofs.ROOF_FIRST
		for side in Plot.SIDES:
			if land.state.walls.has(Edges.between(cell, cell + side)) and not land.state.floors.has(cell + side):
				return WALLS_FIRST
	var pockets := Pockets.new(land, name)
	var riders: Array[int] = []
	if Edges.is_edge(at):
		riders = Tops.riders_at(land.state, at) + Hung.on_wall(land.state, at)
	var cost := Tops.given_back(land.state, riders)
	if not piece.get("old", false):
		var own_cost: Dictionary = Things.PIECES[piece.what].cost
		for item in own_cost:
			cost[item] = cost.get(item, 0) + own_cost[item]
	# Strings hung on a wall come down with it.
	var strings := Strings.on_hook(land.state, at) if Edges.is_edge(at) else ([] as Array[int])
	for string in strings:
		var own: Dictionary = Things.BUILDS[land.state.strings[string].what].cost
		for item in own:
			cost[item] = cost.get(item, 0) + own[item]
	var back := cost.duplicate()
	# Radios and bells that don't fit stay, on the floor on this side of where the window was. A lamp has nothing to stay on.
	var set_down: Array[int] = []
	if not pockets.give(cost):
		# Someone shut in with their hands full still has to get out, even if it's wasted.
		if Edges.is_cell(at) or not _is_shut_in(name):
			return _home().no_room()
		pockets.reach_everywhere()
		var lost := pockets.give_what_fits(cost)
		for item in lost:
			back[item] -= lost[item]
			if back[item] == 0:
				back.erase(item)
		# The last of each kind are the ones that didn't fit.
		var short := lost.duplicate()
		for i in range(riders.size() - 1, -1, -1):
			var gives := Things.given_back(land.state.builds[riders[i]].what)
			if Tops.is_up(land.state.builds[riders[i]]) and gives.keys().all(func(item): return short.get(item, 0) >= gives[item]):
				for item in gives:
					short[item] -= gives[item]
				set_down.append(riders[i])
	for id in riders:
		if id in set_down:
			_set_down_inside(name, id, at)
		else:
			land.change({"do": "build", "id": id, "build": null})
	for string in strings:
		land.change({"do": "string", "id": string, "string": null})
	land.change({"do": "piece", "at": at, "piece": null})
	pockets.keep()
	land.change({"do": "piece_removed", "by": name, "at": at, "gives": back})
	return ""


# A radio or bell off a ledge, put on the ground just inside, on the side of the wall someone is.
func _set_down_inside(name: String, id: int, edge: Vector2i) -> void:
	var land := _home()
	var spot := land.spot_of(name)
	var middle := Edges.middle(edge)
	var mine: Vector2 = Edges.sides(edge).map(func(cell): return Vector2(cell) + Vector2.ONE * 0.5).reduce(func(best, one): return one if spot.distance_to(one) < spot.distance_to(best) else best)
	var radio: Dictionary = land.state.builds[id].duplicate()
	radio.erase("ledge")
	radio.merge(Plot.anywhere(radio.what, middle + (mine - middle).normalized() * INSIDE, radio.angle), true)
	land.change({"do": "build", "id": id, "build": radio})
	land.change({"do": "placed", "by": name, "id": id})


func _is_shut_in(name: String) -> bool:
	var road := {}
	for x in Plot.SIZE.x:
		road[Vector2i(x, -1)] = true
	return Plot.way(Vector2i(_home().spot_of(name).floor()), road, _home().in_the_way()) == null


# Not what's up on a table or a ledge.
static func _builds_on(state: Dictionary, cell: Vector2i) -> Array:
	return state.builds.keys().filter(func(id): return not Tops.rides(state.builds[id]) and cell in Plot.cells_of(state.builds[id]))


# The finished piece here, or {}.
static func piece_at(state: Dictionary, at: Vector2i) -> Dictionary:
	return state.floors.get(Edges.cell_of(at), {}) if Edges.is_cell(at) else state.walls.get(at, {})


# What has to go up before this plan can: its floor, if that's only planned too, or itself.
static func first_for(state: Dictionary, at: Vector2i) -> Vector2i:
	if Edges.is_edge(at):
		var both := Edges.sides(at)
		if not both.any(func(cell): return state.floors.has(cell)):
			for cell in both:
				if state.plans.has(Edges.of_cell(cell)):
					return Edges.of_cell(cell)
	return at


# Why this can't go up here yet, or "". spots are where people are standing.
static func why_not(state: Dictionary, what: String, at: Vector2i, spots: Array) -> String:
	if not Pieces.goes_at(what, at):
		return Homestead.NONSENSE
	if Edges.is_cell(at):
		var cell := Edges.cell_of(at)
		if state.wild.has(cell) and not state.wild[cell] in Things.TRAMPLED:
			return Homestead.CLEAR_IT
		if Garden.is_planted(state.soil.get(cell, {})):
			return Farming.GROWING
		# A floor would bury driveway or a car space.
		if _builds_on(state, cell).any(func(id): return Things.BUILDS[state.builds[id].what].in == "Parking"):
			return Parking.TAKE_UP_FIRST
		return NO_FIRES if _builds_on(state, cell).any(func(id): return state.builds[id].what == "campfire") else ""
	var both := Edges.sides(at)
	if not both.any(func(cell): return state.floors.has(cell)):
		return FLOOR_FIRST
	if not Strings.crossing(state, at).is_empty():
		return Strings.IN_THE_WAY
	if state.builds.values().any(func(one): return not Tops.rides(one) and (Plot.box_of(one).overlaps(Box.of_rect(Edges.rect(at))) if one.has("at") else both.all(func(cell): return Plot.area(one).has_point(cell)))):
		return Homestead.NOT_CLEAR
	if Things.PIECES[what].stops and spots.any(func(spot): return Edges.rect(at).grow(Walking.ELBOW - Walking.CLOSE * 2.0).has_point(spot)):
		return Homestead.SOMEONE_THERE
	return ""


# The first thing there isn't enough of. has says how many there are of something.
static func still_needs(cost: Dictionary, has: Callable) -> String:
	for item in cost:
		var short: int = cost[item] - has.call(item)
		if short > 0:
			return "Needs %s." % Things.some(item, short, "more ")
	return ""


# Whether what a save says about buildings makes sense.
static func is_sound(land: Dictionary) -> bool:
	for field in ["floors", "walls", "plans", "wanted"]:
		if not land.get(field, {}) is Dictionary:
			return false
	for cell in land.get("floors", {}):
		if not cell is Vector2i or not _is_a_piece(land.floors[cell], Edges.of_cell(cell), ["drew", "built"]):
			return false
	for at in land.get("walls", {}):
		if not at is Vector2i or Edges.is_cell(at) or not _is_a_piece(land.walls[at], at, ["drew", "built"]):
			return false
	return Roofs.is_sound(land)


# Plans cost nothing, so any that don't make sense are dropped. They're never a reason not to open a save.
# Take-down marks: {key: {"by": name}}, where the key is the id of a build or a planned build, or where a piece or a plan is.
# Marks go on anything there, from anywhere, as a plan does. As many as fit go on, and past that it says so.
func mark(name: String, ids: Array, ats: Array) -> String:
	var state := _home().state
	var once := {}
	for key in _marked_keys(state, ids, ats):
		if not state.marks.has(key):
			once[key] = true
	var keys := once.keys()
	if keys.is_empty():
		return "" if not _marked_keys(state, ids, ats).is_empty() else Homestead.GONE
	var room: int = MOST_MARKED - state.marks.values().filter(func(one): return one.by == name).size()
	var why := ""
	if keys.size() > room:
		keys = keys.slice(0, maxi(room, 0))
		why = TOO_MANY_MARKS
	if not keys.is_empty():
		_home().change({"do": "marks", "by": name, "keys": keys, "on": true})
	return why


# My own marks clear from anywhere, and a friend's only from close by. Not on anything in a planned move, as the move may
# need them: that's called off first.
func unmark(name: String, ids: Array, ats: Array) -> String:
	var state := _home().state
	var spot := _home().spot_of(name)
	var busy := Shifting.moving(state)
	var in_moves: Array = (ids + ats).filter(func(key): return state.marks.has(key) and (busy.ids.has(key) if key is int else busy.ats.has(key)))
	var keys: Array = (ids + ats).filter(func(key):
		if not state.marks.has(key) or in_moves.has(key):
			return false
		if state.marks[key].by == name:
			return true
		var far: float = Pieces.far_from(spot, key) if key is Vector2i else Plot.far_from(spot, Plot.area(_marked_thing(state, key)))
		return far <= Homestead.BUILD_REACH + Homestead.REACH_SLACK)
	if not keys.is_empty():
		_home().change({"do": "marks", "by": name, "keys": keys, "on": false})
	elif (ids + ats).any(func(key): return state.marks.has(key) and not in_moves.has(key)):
		return Homestead.TOO_FAR
	return Shifting.CALL_OFF_FIRST if not in_moves.is_empty() else ""


# The keys of those that are there to mark: builds and planned builds by id, and pieces and plans by where they are.
static func _marked_keys(state: Dictionary, ids: Array, ats: Array) -> Array:
	return ids.filter(func(id): return state.builds.has(id) or state.wanted.has(id)) + ats.filter(func(at): return state.plans.has(at) or not piece_at(state, at).is_empty())


static func _marked_thing(state: Dictionary, id: int) -> Dictionary:
	return state.builds.get(id, state.wanted.get(id, {}))


static func drop_bad_marks(land: Dictionary) -> void:
	for key in land.marks.keys():
		var one: Variant = land.marks[key]
		var is_there: bool = key is int and (land.builds.has(key) or land.wanted.has(key)) or key is Vector2i and (land.plans.has(key) or not piece_at(land, key).is_empty())
		if not is_there or not one is Dictionary or not one.get("by") is String:
			land.marks.erase(key)


static func drop_bad_plans(land: Dictionary) -> void:
	for at in land.plans.keys():
		if not at is Vector2i or not _is_a_piece(land.plans[at], at, ["by"]):
			land.plans.erase(at)
	for id in land.wanted.keys():
		if not id is int or not _is_a_want(land.wanted[id]):
			land.wanted.erase(id)


static func _is_a_want(want: Variant) -> bool:
	return (want is Dictionary and not Tops.is_up(want) and want.get("what") is String and Things.BUILDS.has(want.what) and not Things.is_loose(want.what) and not Strings.is_kind(want.what) and want.get("cell") is Vector2i and want.get("turn") is int
		and want.turn == clampi(want.turn, 0, 3) and want.get("by") is String
		and (not want.has("at") or not Homestead.where(want.what, want).is_empty()) and Plot.cells_of(want).all(Plot.is_land))


static func _is_a_piece(piece: Variant, at: Vector2i, names: Array) -> bool:
	return piece is Dictionary and piece.get("what") is String and Things.PIECES.has(piece.what) and Pieces.goes_at(piece.what, at) and names.all(func(field): return piece.get(field) is String) and piece.get("way", 0) is int and piece.get("way", 0) == clampi(piece.get("way", 0), 0, WAYS - 1) and piece.get("is_open", false) is bool and piece.get("old", false) is bool
