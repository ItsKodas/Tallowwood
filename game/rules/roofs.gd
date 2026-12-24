class_name Roofs
extends RefCounted

# Which buildings can have a roof, and the shapes one can be. state.roofs has every tile that's under one: {cell: {what, of, turn, by}},
# where what is one of DESIGNS and of is one of COVERS. A copper tile has laid too, the day it went on, which its colour goes by.
# Everything's worked out from the floor, the same on every PC.

const DESIGNS := {
	"gable": {"name": "Gable", "about": "Two slopes with a ridge along the middle.", "turns": 2},
	"hip": {"name": "Hipped", "about": "Slopes up from every side.", "turns": 1},
	"skillion": {"name": "One slope", "about": "Up from one side to the other, like a farm shed.", "turns": 4},
	"flat": {"name": "Flat front", "about": "Flat, behind low walls, like an old shop.", "turns": 1},
}
# What it's covered in, one for each tile.
const COVERS := {"planks": "Shingles", "bricks": "Tiles", "copper_sheets": "Copper"}
const COPPER := "copper_sheets"
# Copper looks a step older every this many days: bright, brown, brown going green, then green for good.
const AGES_EVERY := 5
const OLDEST := 3

const NOT_CLOSED := "Close in all the walls first."
const ROOF_FIRST := "Take the roof off first."
# How far the edge sticks out past the walls, how much it goes up for each tile, and the most it ever does.
const EAVES := 0.4
const SLOPE := 0.55
const HIGHEST := 2.4
const LEANS := 0.28
const LEANS_HIGHEST := 1.5


# Every tile of the closed-in building here, as {cell: true}, or {} if it isn't one. Rooms beside each other are one building, and
# floor outside the walls, like a verandah, isn't part of it.
static func building(state: Dictionary, cell: Vector2i) -> Dictionary:
	var closed := _closed_in(state, cell) if state.floors.has(cell) else {}
	return spread(cell, func(_from, to): return closed.has(to)) if closed.has(cell) else {}


# Every one of them on the land.
static func buildings(state: Dictionary) -> Array:
	var out := []
	var seen := {}
	for cell in state.floors:
		if seen.has(cell):
			continue
		seen.merge(spread(cell, func(_from, to): return state.floors.has(to)))
		var closed := _closed_in(state, cell)
		while not closed.is_empty():
			var one := spread(closed.keys()[0], func(_from, to): return closed.has(to))
			out.append(one)
			for done in one:
				closed.erase(done)
	return out


# All the floor on the land that the weather can't get to, as {cell: true}.
static func closed(state: Dictionary) -> Dictionary:
	var floors: Dictionary = state.floors
	var walls: Dictionary = state.walls
	var out := {}
	var next: Array[Vector2i] = []
	for cell: Vector2i in floors:
		out[cell] = true
		for side in Plot.SIDES:
			if not floors.has(cell + side) and not walls.has(cell * 2 + side + Vector2i.ONE):
				next.append(cell)
				break
	# From each of those, the weather gets everywhere there's no wall in the way.
	while not next.is_empty():
		var cell: Vector2i = next.pop_back()
		if out.erase(cell):
			for side in Plot.SIDES:
				if out.has(cell + side) and not walls.has(cell * 2 + side + Vector2i.ONE):
					next.append(cell + side)
	return out


# All the floor joined to this tile that the weather can't get to.
static func _closed_in(state: Dictionary, cell: Vector2i) -> Dictionary:
	var floor := spread(cell, func(_from, to): return state.floors.has(to))
	var is_open := {}
	for one in floor:
		if not is_open.has(one) and Plot.SIDES.any(func(side): return not floor.has(one + side) and not state.walls.has(Edges.between(one, one + side))):
			is_open.merge(spread(one, func(from, to): return floor.has(to) and not is_open.has(to) and not state.walls.has(Edges.between(from, to))))
	for one in is_open:
		floor.erase(one)
	return floor


# Every tile under the same stretch of roof as this one.
static func under(state: Dictionary, cell: Vector2i) -> Dictionary:
	var roofs: Dictionary = state.get("roofs", {})
	return spread(cell, func(_from, to): return roofs.has(to)) if roofs.has(cell) else {}


# How many separate copper roofs there are: stretches of copper with something else, or nothing, all round them.
static func copper_ones(state: Dictionary) -> int:
	var roofs: Dictionary = state.get("roofs", {})
	var seen := {}
	var many := 0
	for cell in roofs:
		if roofs[cell].of == COPPER and not seen.has(cell):
			seen.merge(spread(cell, func(_from, to): return roofs.has(to) and roofs[to].of == COPPER))
			many += 1
	return many


# Every tile that can be got to from here, a step at a time. can is called with the tile it's on and the next.
static func spread(cell: Vector2i, can: Callable) -> Dictionary:
	var out := {cell: true}
	var next := [cell]
	while not next.is_empty():
		var one: Vector2i = next.pop_back()
		for side in Plot.SIDES:
			if not out.has(one + side) and can.call(one, one + side):
				out[one + side] = true
				next.append(one + side)
	return out


# What's still to pay for a roof here, and what comes back from the one that's there: {needs, gives}.
static func cost(state: Dictionary, cells: Dictionary, of: String) -> Dictionary:
	var needs := {of: cells.size()}
	var gives := worth(state, cells)
	var same := mini(needs[of], gives.get(of, 0))
	for pile in [needs, gives]:
		pile[of] = pile.get(of, 0) - same
		if pile[of] == 0:
			pile.erase(of)
	return {"needs": needs, "gives": gives}


# What went into the roof over these.
static func worth(state: Dictionary, cells: Dictionary) -> Dictionary:
	var out := {}
	for cell in cells:
		if state.roofs.has(cell):
			out[state.roofs[cell].of] = out.get(state.roofs[cell].of, 0) + 1
	return out


# How old a copper tile looks on this day, from 0 to OLDEST. One that doesn't say when it was laid looks new.
static func age(tile: Dictionary, day: int) -> int:
	return clampi((day - laid_on(tile, day)) / AGES_EVERY, 0, OLDEST)


# The day this tile's copper went on, or today if it isn't copper yet, or doesn't say, or says something silly.
static func laid_on(tile: Dictionary, day: int) -> int:
	var laid: Variant = tile.get("laid")
	return laid if tile.get("of") == COPPER and laid is int and laid >= 1 and laid <= day else day


# How old each of these looks as copper, as {cell: age}. What isn't copper yet would be new.
static func ages(state: Dictionary, cells: Dictionary) -> Dictionary:
	var out := {}
	var day: int = state.get("day", 1)
	for cell in cells:
		out[cell] = age(state.roofs.get(cell, {}), day)
	return out


# For a save where a copper tile's day is missing or silly: it counts as laid today, and gets older from here.
static func fill_in(state: Dictionary) -> void:
	for cell in state.roofs:
		if state.roofs[cell].get("of") == COPPER:
			state.roofs[cell].laid = laid_on(state.roofs[cell], state.day)


static func is_a_roof(what: Variant, of: Variant, turn: Variant) -> bool:
	return what is String and DESIGNS.has(what) and of is String and COVERS.has(of) and turn is int and turn == clampi(turn, 0, DESIGNS[what].turns - 1)


static func is_sound(land: Dictionary) -> bool:
	var roofs: Variant = land.get("roofs", {})
	return roofs is Dictionary and roofs.keys().all(func(cell):
		return cell is Vector2i and land.get("floors", {}).has(cell) and roofs[cell] is Dictionary and roofs[cell].get("by") is String and is_a_roof(roofs[cell].get("what"), roofs[cell].get("of"), roofs[cell].get("turn")))


# Every rectangle of tiles that couldn't be any bigger. The roof over any shape of floor is the highest of a simple one over each.
static func rects(cells: Dictionary) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	if cells.is_empty():
		return out
	var all := Rect2i(cells.keys()[0], Vector2i.ONE)
	for cell in cells:
		all = all.merge(Rect2i(cell, Vector2i.ONE))
	for top in range(all.position.y, all.end.y):
		# Which columns are still all floor from the top down to here.
		var is_whole := {}
		for x in range(all.position.x, all.end.x):
			is_whole[x] = true
		for bottom in range(top, all.end.y):
			var from := all.position.x
			for x in range(all.position.x, all.end.x + 1):
				if x < all.end.x:
					is_whole[x] = is_whole[x] and cells.has(Vector2i(x, bottom))
				if x == all.end.x or not is_whole[x]:
					var rect := Rect2i(from, top, x - from, bottom - top + 1)
					if rect.size.x > 0 and not _has_row(cells, rect, top - 1) and not _has_row(cells, rect, bottom + 1):
						out.append(rect)
					from = x + 1
	return out


static func _has_row(cells: Dictionary, rect: Rect2i, y: int) -> bool:
	return range(rect.position.x, rect.end.x).all(func(x): return cells.has(Vector2i(x, y)))
