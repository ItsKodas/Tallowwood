class_name Hung
extends RefCounted

# Lamps that hang: one from the roof over its tile, above whatever's there, and one on a wall. Each is lined up with the
# tiles like any build, and one on a wall is on its tile's side of the wall that turn points at. They're only ever in the
# way of another like them (Tops.rides), and come back to whoever takes the roof or the wall away.

# What a lamp can go on. A door swings, and a window's all gap.
const WALLS := ["timber_wall", "stone_wall"]

# How far from the middle of its tile one on a wall is.
const OFF_MIDDLE := 0.3

const NO_ROOF := "That hangs from a roof."
const NO_WALL := "That goes on a solid wall."
# These two can wait while it's only planned. See Carpentry.CAN_WAIT.
const ROOF_FIRST := "Put a roof on first."
const WALL_FIRST := "Build the wall first."


# "roof", "wall" or "", for what it hangs from.
static func from(what: String) -> String:
	return Things.BUILDS[what].get("hangs", "")


static func is_hung(what: String) -> bool:
	return from(what) != ""


# The wall's edge for one that goes on a wall.
static func edge_of(build: Dictionary) -> Vector2i:
	return Edges.of_cell(build.cell) + Plot.side_way("front", build.turn)


# Which way round it goes for a wall on this edge of its tile.
static func turn_to(cell: Vector2i, edge: Vector2i) -> int:
	return maxi(range(4).find_custom(func(turn: int) -> bool: return Edges.of_cell(cell) + Plot.side_way("front", turn) == edge), 0)


# Whether there's a wall it can go on here, up or planned.
static func has_wall(state: Dictionary, edge: Vector2i) -> bool:
	return [state.walls, state.get("plans", {})].any(func(of: Dictionary) -> bool: return of.get(edge, {}).get("what", "") in WALLS)


# Where it hangs on the map: over the middle of its tile, or just off its wall.
static func spot_of(build: Dictionary) -> Vector2:
	var middle := Plot.middle_of(build)
	return middle if from(build.what) == "roof" else middle + Vector2(Plot.side_way("front", build.turn)) * OFF_MIDDLE


static func is_clash(one: Dictionary, other: Dictionary) -> bool:
	return one.what == other.what and one.cell == other.cell and (from(one.what) == "roof" or one.turn == other.turn)


# Why this can't hang here, or "".
static func why_not(state: Dictionary, build: Dictionary, moving := 0) -> String:
	if not Plot.is_land(build.cell):
		return Homestead.NOT_CLEAR
	var why := _why_not_from(state, build)
	if why != "":
		return why
	for id: int in state.builds:
		if id != moving and state.builds[id].what == build.what and is_clash(build, state.builds[id]):
			return Homestead.NOT_CLEAR
	return ""


static func _why_not_from(state: Dictionary, build: Dictionary) -> String:
	var plans: Dictionary = state.get("plans", {})
	if from(build.what) == "roof":
		if state.roofs.has(build.cell):
			return ""
		return ROOF_FIRST if state.floors.has(build.cell) or plans.has(Edges.of_cell(build.cell)) else NO_ROOF
	var edge := edge_of(build)
	if state.walls.get(edge, {}).get("what", "") in WALLS:
		return ""
	return WALL_FIRST if plans.get(edge, {}).get("what", "") in WALLS else NO_WALL


# The lamps hanging from the roof over these tiles.
static func under(state: Dictionary, cells: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id: int in state.builds:
		if from(state.builds[id].what) == "roof" and cells.has(state.builds[id].cell):
			out.append(id)
	return out


# The lamps on either side of this wall.
static func on_wall(state: Dictionary, edge: Vector2i) -> Array[int]:
	var out: Array[int] = []
	for id: int in state.builds:
		if from(state.builds[id].what) == "wall" and edge_of(state.builds[id]) == edge:
			out.append(id)
	return out


# Which planned move has what this hangs from, or none. busy is Shifting.moving().
static func move_of(busy: Dictionary, build: Dictionary, none := 0) -> int:
	return busy.cells.get(build.cell, none) if from(build.what) == "roof" else busy.ats.get(edge_of(build), none)
