class_name Shack
extends RefCounted

# The run-down shack that stands beside the starter tank on new land, for the first-days guide to show how building works by
# mending it. It's ordinary pieces, so it can be added to, moved or taken down, but its first ones carry old: true. An old piece
# was never paid for, so it gives nothing back and counts for no deed, and it opens nothing.
#
# Places are named as in Edges, from the shack's top left tile, so it's still found after it's been moved.

const SIZE := Vector2i(5, 3)
# A tile between it and the starter tank, so there's a short pipe to lay.
const CELL := Vector2i(33, 2)
# In the middle of the front, facing the highway.
const WINDOW := Vector2i(5, 0)
# At the tank end, the way everyone comes from.
const DOOR := Vector2i(10, 3)
const NO_FLOOR: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2)]
const NO_WALL: Array[Vector2i] = [Vector2i(3, 6), Vector2i(5, 6), Vector2i(7, 6), Vector2i(0, 3)]
# A wheelie bin against its front, clear of the window's queue and round the corner from its door.
const BIN := Vector2i(4, -1)
# A crate beside the bin, in front where it's easy to see, with the first person's tools and Dot's seeds in it. Whoever joins later has their
# own tools on them. It's bigger inside than one that's built, so all of it fits.
const CRATE := Vector2i(5, -1)
const LEFT_BEHIND := {Things.AXE: 1, Things.PICKAXE: 1, Things.SCYTHE: 1, Things.HOE: 1, Things.WATERING_CAN: 1, "lettuce_seeds": 4, "tomato_seeds": 4, "radish_seeds": 4}
# From its door to the clearing where everyone starts, so no trees are in the way of getting to it or seeing it.
const WAY_IN := Rect2i(38, 1, 4, 3)
# Behind the starter tank, for the guide's workbench, stockpile and garden, and along the road in front, for what sells
# (GuideSpots). No trees or rocks, so it all fits.
const YARD := Rect2i(38, 6, 8, 8)
const FRONT := Rect2i(30, 0, 19, 4)
# The garden in the yard, a row for each kind of Dot's seeds, from the shack's top left tile. Grass has to go too, to dig it.
const PATCH := Rect2i(6, 9, 4, 3)
# How far in front of the window stays clear, for a queue, on the tiles each side of it as well.
const QUEUE := 3
# With fewer of its first pieces than this still together, it's not the shack any more.
const FEWEST := 11


# On new land, before there's anything else on it.
static func put_up(state: Dictionary) -> void:
	var here := Rect2i(CELL, SIZE)
	# All round it too, so nobody's shut in by the trees.
	for cell in Plot.cells(here.grow(1)) + Plot.cells(queue(CELL)) + Plot.cells(WAY_IN) + Plot.cells(Rect2i(CELL + PATCH.position, PATCH.size)):
		state.wild.erase(cell)
	for cell in Plot.cells(YARD) + Plot.cells(FRONT):
		if not state.wild.get(cell, "") in Things.TRAMPLED:
			state.wild.erase(cell)
	for cell in Plot.cells(here):
		if not cell - CELL in NO_FLOOR:
			state.floors[cell] = _piece("timber_floor")
	for edge in _edges():
		if not edge in NO_WALL:
			state.walls[edge + CELL * 2] = _piece("serving_window" if edge == WINDOW else "door" if edge == DOOR else "timber_wall")
	# It came with the land, as the starter tank did, so putting it up was no deed.
	Homestead.apply(state, {"do": "build", "id": state.next_id, "build": {"what": "bin", "cell": CELL + BIN, "turn": 0, "left": 0, "is_gift": true, "by": ""}})
	var slots := LEFT_BEHIND.keys().map(func(item): return {"item": item, "count": LEFT_BEHIND[item]})
	Homestead.apply(state, {"do": "build", "id": state.next_id, "build": {"what": "crate", "cell": CELL + CRATE, "turn": 0, "left": 0, "is_gift": true, "by": "", "slots": slots}})


# Whether this has any of the first person's tools still in it. They can be taken out but never put back.
static func has_tools(build: Dictionary) -> bool:
	return build.get("slots") is Array and build.slots.any(func(slot): return slot != null and slot.item in Things.TOOLS)


static func _piece(what: String) -> Dictionary:
	return {"what": what, "drew": "", "built": "", "old": true}


# Every edge round the outside.
static func _edges() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in SIZE.x:
		out.append_array([Vector2i(x * 2 + 1, 0), Vector2i(x * 2 + 1, SIZE.y * 2)])
	for y in SIZE.y:
		out.append_array([Vector2i(0, y * 2 + 1), Vector2i(SIZE.x * 2, y * 2 + 1)])
	return out


# Where its top left tile is now, or null once too little of it's left to mend. It's found by its window or its door, whichever
# has most of the rest of it round it, as either could have been moved by itself.
static func where(state: Dictionary) -> Variant:
	var best: Variant = null
	var most := FEWEST - 1
	for edge: Vector2i in state.walls:
		var piece: Dictionary = state.walls[edge]
		if not piece.get("old", false) or not piece.what in ["serving_window", "door"]:
			continue
		var off := edge - (WINDOW if piece.what == "serving_window" else DOOR)
		if off.x & 1 == 1 or off.y & 1 == 1:
			continue
		var many := _left_at(state, off / 2)
		if many > most:
			best = off / 2
			most = many
	return best


# How many of its first pieces are where they'd be with its top left tile here.
static func _left_at(state: Dictionary, at: Vector2i) -> int:
	return Plot.cells(Rect2i(at, SIZE)).filter(func(cell): return state.floors.get(cell, {}).get("old", false)).size() \
		+ _edges().filter(func(edge): return state.walls.get(edge + at * 2, {}).get("old", false)).size()


# The tiles it covers, hole and all, or none.
static func area(state: Dictionary) -> Rect2i:
	var at: Variant = where(state)
	return Rect2i(at, SIZE) if at != null else Rect2i()


# In front of its window, for whoever lines up there.
static func queue(at: Vector2i) -> Rect2i:
	return Rect2i(at + Vector2i(WINDOW.x / 2 - 1, -QUEUE), Vector2i(3, QUEUE))


# The gaps left in its floor and its walls, whatever's gone since as well as what was missing to start with. Closed in some other
# way, made smaller or built on to, there are none.
static func floor_gaps(state: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not building(state).is_empty():
		return out
	for cell in Plot.cells(area(state)):
		if not state.floors.has(cell):
			out.append(Edges.of_cell(cell))
	return out


static func wall_gaps(state: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var at: Variant = where(state)
	if at == null or not building(state).is_empty():
		return out
	for edge in _edges():
		if not state.walls.has(edge + at * 2):
			out.append(edge + at * 2)
	return out


# Every tile of the building it's in once that's closed in, or {}.
static func building(state: Dictionary) -> Dictionary:
	var at: Variant = where(state)
	return Roofs.building(state, inside(at)) if at != null else {}


# The tile just inside the window.
static func inside(at: Vector2i) -> Vector2i:
	return at + Vector2i(WINDOW.x / 2, 0)


# The first gap that can't be filled yet because something's there, or null. Someone standing there will move.
static func blocked(state: Dictionary, gaps: Array[Vector2i]) -> Variant:
	for at in gaps:
		var why := Carpentry.why_not(state, "timber_floor" if Edges.is_cell(at) else "timber_wall", at, [])
		if not why in ["", Carpentry.FLOOR_FIRST]:
			return at
	return null


# What it all takes to mend, from how it was found.
static func planks() -> int:
	return NO_FLOOR.size() * floor_planks() + NO_WALL.size() * wall_planks() + SIZE.x * SIZE.y


# How many planks it still takes.
static func still_takes(state: Dictionary) -> int:
	return floor_gaps(state).size() * floor_planks() + wall_gaps(state).size() * wall_planks() + roof_planks(state)


static func floor_planks() -> int:
	return Things.PIECES.timber_floor.cost.planks


static func wall_planks() -> int:
	return Things.PIECES.timber_wall.cost.planks


# What its roof still takes. One roof goes over everything joined to it, so it's all of that once it's closed in, less what comes
# back from any roof that's on part of it. Till then, a plank for each of its own tiles.
static func roof_planks(state: Dictionary) -> int:
	var cells := building(state)
	if cells.is_empty():
		return Plot.cells(area(state)).filter(func(cell): return not state.roofs.has(cell)).size()
	if cells.keys().all(func(cell): return state.roofs.has(cell)):
		return 0
	return Roofs.cost(state, cells, "planks").needs.get("planks", 0)


# Whether it's whole again: closed in, with a roof on.
static func is_mended(state: Dictionary) -> bool:
	return where(state) != null and still_takes(state) == 0


# Any closed-in building with a roof on it, the shack or not.
static func is_any_roofed(state: Dictionary) -> bool:
	return Roofs.buildings(state).any(func(cells): return cells.keys().all(func(cell): return state.roofs.has(cell)))
