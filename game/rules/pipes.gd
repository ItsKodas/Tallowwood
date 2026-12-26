class_name Pipes
extends RefCounted

# Water pipes under the ground. state.pipes is {tile: true}: they're free, take no work and go under anything on our own land.
# Pipes side by side are joined. What one runs under or beside is joined to it: the tank, a roof, a sprinkler, a tap or a sink. Whatever's
# joined to the tank works, however far off it is: there's no pressure, slope or direction to think about.
#
# What's joined is worked out once and kept until a pipe, a roof or something that takes water changes. See net().

# What takes water from the tank by pipe.
const TAP := "garden_tap"
const SINK := "sink"
# Where anyone can fill a can or a bottle, or have a drink.
const TAPS := [TAP, SINK]
const TAKERS := ["sprinkler", "wide_sprinkler"] + TAPS
# This many tiles at most in one request, as with drawing walls.
const MOST_AT_ONCE := 60
const NOT_JOINED := "Not joined to the tank."
const NOT_OUR_LAND := "Pipes only go on your own land."

static var _net := {}
# The pipes it was worked out from.
static var _of: Variant = null
static var _is_old := true
# Goes up each time, so what's drawn knows to be drawn again.
static var version := 0


# What's joined has to be worked out again.
static func changed() -> void:
	_is_old = true
	version += 1


# Whether a build changing from was to now can change what's joined. Water going in or out of the tank doesn't.
static func matters(was: Variant, now: Variant) -> bool:
	for build: Variant in [was, now]:
		if build is Dictionary and (build.what == Water.TANK or build.what in TAKERS):
			return not was is Dictionary or not now is Dictionary or was.what != now.what or not Homestead.same_place(was, now) \
				or (was.get("left", 0) > 0) != (now.get("left", 0) > 0)
	return false


# What's joined to the tank: {tank: its number or 0, cells: {tile: how many pipes from the tank}, roofs: [{cells, is_joined}],
# roof: how many tiles of roof are joined, builds: {id: true} of what takes water and is joined}. Mustn't be changed.
static func net(state: Dictionary) -> Dictionary:
	var pipes: Dictionary = state.get("pipes", {})
	if _is_old or not is_same(_of, pipes):
		_is_old = false
		_of = pipes
		_net = _work_out(state, pipes)
	return _net


static func _work_out(state: Dictionary, pipes: Dictionary) -> Dictionary:
	var out := {"tank": Water.tank_in(state), "cells": {}, "roofs": [], "roof": 0, "builds": {}}
	if out.tank != 0:
		out.cells = _spread(pipes, touching(Plot.cells_of(state.builds[out.tank])))
	for roof: Array in Water.roofs_of(state):
		var is_joined := touching(roof).keys().any(func(cell: Vector2i) -> bool: return out.cells.has(cell))
		out.roofs.append({"cells": roof, "is_joined": is_joined})
		if is_joined:
			out.roof += roof.size()
	for id: int in state.get("builds", {}):
		var build: Dictionary = state.builds[id]
		if build.what in TAKERS and touching(Plot.cells_of(build)).keys().any(func(cell: Vector2i) -> bool: return out.cells.has(cell)):
			out.builds[id] = true
	return out


# {tile: how far along the pipes} for every pipe joined to one of these tiles.
static func _spread(pipes: Dictionary, from: Dictionary) -> Dictionary:
	var out := {}
	var next: Array[Vector2i] = []
	for cell: Vector2i in from:
		if pipes.has(cell):
			out[cell] = 0
			next.append(cell)
	var at := 0
	while at < next.size():
		var cell := next[at]
		at += 1
		for side in Plot.SIDES:
			if pipes.has(cell + side) and not out.has(cell + side):
				out[cell + side] = out[cell] + 1
				next.append(cell + side)
	return out


# {tile: true}: these tiles, and those side by side with them. A pipe on any of them is joined to what's on these.
static func touching(cells: Array) -> Dictionary:
	var out := {}
	for cell: Vector2i in cells:
		out[cell] = true
	for cell: Vector2i in cells:
		for side in Plot.SIDES:
			out[cell + side] = true
	return out


# Whether something standing or planned here would have water: there's a joined pipe under it or beside it.
static func has_water(state: Dictionary, build: Dictionary) -> bool:
	var cells: Dictionary = net(state).cells
	return touching(Plot.cells_of(build)).keys().any(func(cell: Vector2i) -> bool: return cells.has(cell))


static func is_joined(state: Dictionary, id: int) -> bool:
	return net(state).builds.has(id)


# The finished things that take water and aren't joined, as ids, lowest first. With is_all, those half built count too.
static func left_out(state: Dictionary, is_all := false) -> Array:
	var joined: Dictionary = net(state).builds
	var out: Array = state.builds.keys().filter(func(id: int) -> bool:
		var build: Dictionary = state.builds[id]
		return build.what in TAKERS and not joined.has(id) and (is_all or build.get("left", 0) <= 0))
	out.sort()
	return out


# The same for those only planned so far.
static func planned_left_out(state: Dictionary) -> Array:
	var out: Array = state.get("wanted", {}).keys().filter(func(id: int) -> bool:
		return state.wanted[id].what in TAKERS and not has_water(state, state.wanted[id]))
	out.sort()
	return out


# The tiles to lay so water gets from the tank to any of these tiles, the shortest way and as straight as it can: none when it's there
# already, or if there's no way. Pipes that are down already are used where they help, joined or not.
static func way(state: Dictionary, goals: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var now := net(state)
	if now.tank == 0 or goals.keys().any(func(cell: Vector2i) -> bool: return now.cells.has(cell)):
		return out
	return _way_from(state, _starts(state, now), goals)


# {tile: 0 with a pipe on it that's joined, 1 beside the tank without one}.
static func _starts(state: Dictionary, now: Dictionary) -> Dictionary:
	var from := {}
	for cell: Vector2i in now.cells:
		from[cell] = 0
	for cell: Vector2i in touching(Plot.cells_of(state.builds[now.tank])):
		if Plot.is_land(cell) and not from.has(cell):
			from[cell] = 1
	return from


static func _way_from(state: Dictionary, from: Dictionary, goals: Dictionary) -> Array[Vector2i]:
	var pipes: Dictionary = state.get("pipes", {})
	var far := {}
	# {tile: the one it was got to from}
	var came := {}
	# {how many to lay: the tiles that far off, to look at next}
	var rows := [[], []]
	for cell: Vector2i in from:
		far[cell] = from[cell]
		rows[from[cell]].append(cell)
	var end: Variant = null
	var at := 0
	while at < rows.size() and end == null:
		var row: Array = rows[at]
		var i := 0
		while i < row.size():
			var cell: Vector2i = row[i]
			i += 1
			if far[cell] != at:
				continue
			if goals.has(cell):
				end = cell
				break
			for side in Plot.SIDES:
				var to := cell + side
				var many: int = at + (0 if pipes.has(to) else 1)
				if Plot.is_land(to) and many < far.get(to, 1 << 30):
					far[to] = many
					came[to] = cell
					if many >= rows.size():
						rows.append([])
					rows[many].append(to)
		at += 1
	var out: Array[Vector2i] = []
	if end == null:
		return out
	# Back to where it started, straight on wherever that's as short. Along pipes that are there already, the way it came.
	var cell: Vector2i = end
	var going := Vector2i.ZERO
	while true:
		if not pipes.has(cell):
			out.append(cell)
		if not came.has(cell):
			break
		if pipes.has(cell):
			going = came[cell] - cell
		elif far.get(cell + going, -1) != far[cell] - 1 or going == Vector2i.ZERO:
			going = came[cell] - cell
		cell += going
	out.reverse()
	return out


# Where a pipe has to get to, to join a build: under it.
static func goals_of(build: Dictionary) -> Dictionary:
	var out := {}
	for cell in Plot.cells_of(build):
		if Plot.is_land(cell):
			out[cell] = true
	return out


# And to join a roof: anywhere along the outside of it, or under it if that's nearer.
static func goals_of_roof(roof: Array) -> Dictionary:
	var out := {}
	for cell: Vector2i in touching(roof):
		if Plot.is_land(cell):
			out[cell] = true
	return out


# Every tile to lay to join these up to the tank, one after another, so later ones use the pipes of those before. what is the ids of
# builds, plans too, and with roofs, every roof that isn't joined as well. Nothing's changed in state.
static func way_to_all(state: Dictionary, ids: Array, roofs := false) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var now := net(state)
	if now.tank == 0:
		return out
	var goals := []
	if roofs:
		for roof: Dictionary in now.roofs:
			if not roof.is_joined:
				goals.append(goals_of_roof(roof.cells))
	for id: int in ids:
		var build: Dictionary = state.builds.get(id, state.get("wanted", {}).get(id, {}))
		if not build.is_empty():
			goals.append(goals_of(build))
	return lay_to(state, goals)


# The same for these goals, each {tile: true}, nearest the tank first.
static func lay_to(state: Dictionary, goals: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if Water.tank_in(state) == 0:
		return out
	var tank := Plot.middle_of(state.builds[Water.tank_in(state)])
	var by_far := goals.filter(func(goal: Dictionary) -> bool: return not goal.is_empty()).map(func(goal: Dictionary) -> Array:
		return [goal.keys().map(func(cell: Vector2i) -> float: return (Vector2(cell) + Vector2.ONE / 2.0).distance_to(tank)).min(), goal])
	by_far.sort_custom(func(one: Array, other: Array) -> bool: return one[0] < other[0])
	# A copy that only pipes are added to.
	var trial := {"builds": state.builds, "pipes": state.get("pipes", {}).duplicate()}
	var ring := touching(Plot.cells_of(state.builds[Water.tank_in(state)]))
	for each: Array in by_far:
		var joined := _spread(trial.pipes, ring)
		if each[1].keys().any(func(cell: Vector2i) -> bool: return joined.has(cell)):
			continue
		for cell in _way_from(trial, _starts(trial, {"cells": joined, "tank": Water.tank_in(state)}), each[1]):
			trial.pipes[cell] = true
			out.append(cell)
	return out


# The tiles to lay after the tank's moved from was, so everything it had joined stays joined.
static func way_after_move(state: Dictionary, was: Dictionary) -> Array[Vector2i]:
	var pipes: Dictionary = state.get("pipes", {})
	var goals := []
	var seen := {}
	for cell: Vector2i in touching(Plot.cells_of(was)):
		if pipes.has(cell) and not seen.has(cell):
			var run := _spread(pipes, {cell: true})
			seen.merge(run)
			goals.append(run)
	return lay_to(state, goals)


# Which way water runs along the joined pipes: {[tile, the way to the next one nearer the tank]: whether it's coming in along there, from
# a roof, or going out to whatever takes water}. Pipes to nothing have none: it only sits in them. For drawing it.
static func runs(state: Dictionary) -> Dictionary:
	var now := net(state)
	var out := {}
	for roof: Dictionary in now.roofs:
		if roof.is_joined:
			_run(now.cells, nearest_joined(now.cells, roof.cells), true, out)
	# What takes water has the last word where they share a pipe.
	var ids: Array = now.builds.keys()
	ids.sort()
	for id: int in ids:
		_run(now.cells, nearest_joined(now.cells, Plot.cells_of(state.builds[id])), false, out)
	return out


# The joined pipe touching these tiles that's fewest from the tank, under them if there's one there. Null if none does.
static func nearest_joined(joined: Dictionary, cells: Array) -> Variant:
	for all: Array in [cells, touching(cells).keys()]:
		var best: Variant = null
		for cell: Vector2i in all:
			if joined.has(cell) and (best == null or joined[cell] < joined[best]):
				best = cell
		if best != null:
			return best
	return null


# The same for one, from this pipe back to the tank.
static func _run(joined: Dictionary, from: Variant, comes_in: bool, out: Dictionary) -> void:
	if from == null:
		return
	var cell: Vector2i = from
	while joined[cell] > 0:
		var side := Vector2i.ZERO
		for each in Plot.SIDES:
			if joined.get(cell + each, 1 << 30) < joined[cell]:
				side = each
				break
		out[[cell, side]] = comes_in
		cell += side


# What a save says about pipes, made sound: only tiles on our land.
static func drop_bad(state: Dictionary) -> void:
	var pipes: Variant = state.get("pipes")
	state.pipes = {}
	if pipes is Dictionary:
		for cell: Variant in pipes:
			if cell is Vector2i and Plot.is_land(cell):
				state.pipes[cell] = true
	changed()


# The host's part of asking for pipes. Gives why not, or "".

static func why_not_lay(cells: Array) -> String:
	if cells.is_empty() or cells.size() > MOST_AT_ONCE or not cells.all(func(cell: Variant) -> bool: return cell is Vector2i):
		return Homestead.NONSENSE
	return "" if cells.all(Plot.is_land) else NOT_OUR_LAND
