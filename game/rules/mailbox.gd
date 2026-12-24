class_name Mailbox
extends RefCounted

# The stop's mailbox. Every stop has one, by the road, which came with the land: nobody builds it and it can't be taken down, only
# moved, anywhere beside the highway. Wal's cabs pull up at it (Taxi) and deliveries are put down beside it (Traffic, Orders),
# or as near as there's room. A save from before it, with nowhere free by the road, goes without until there's somewhere, and
# everything works as it did before there were any.

const WHAT := "mailbox"
# On new land: by the road, just along from where everyone starts, and clear of the old shack and where the guide says to put the sign.
const STARTER_CELL := Vector2i(43, 0)
# Being this much further back from the road counts as being this many tiles further along it.
const BACK_COUNTS := 3
const STAYS := "The mailbox stays, but you can move it."
const BY_THE_ROAD := "The mailbox goes right beside the highway."


# Its number, or 0 with none.
static func id_in(state: Dictionary) -> int:
	for id: int in state.get("builds", {}):
		if state.builds[id].what == WHAT:
			return id
	return 0


# How far along the road it is, or this when there's none.
static func along(state: Dictionary, or_else: float) -> float:
	var id := id_in(state)
	return Plot.middle_of(state.builds[id]).x if id != 0 else or_else


# On new land its tile's cleared for it, as the starter tank's is.
static func make_room(wild: Dictionary) -> void:
	wild.erase(STARTER_CELL)


# The mailbox as a build, for land that hasn't one, or {} when it has, or when there's nowhere for it. It goes as near as it can to
# STARTER_CELL, where people can walk to it from the road, never in the only way through, or on anything that's dug, floored or
# planned, and out of the way of everything people use if there's anywhere like that.
static func missing(state: Dictionary) -> Dictionary:
	if id_in(state) != 0:
		return {}
	var room := Orders.room_in(state)
	var lines := []
	for id: int in Dishes.serving_spots(state):
		lines.append_array(Dishes.queue_spots(state, state.builds[id]).map(func(at: Vector2) -> Vector2i: return Vector2i(at.floor())))
	var landing: Dictionary = Shifting.landing(state).cells
	var far := {}
	for cell: Vector2i in room:
		if cell.y < Plot.BY_ROAD and not landing.has(cell) and not is_used(state, cell):
			far[cell] = absi(cell.x - STARTER_CELL.x) + cell.y * BACK_COUNTS + (0 if room[cell] and not cell in lines else 1000)
	var cells := far.keys()
	# The lower tile on a tie, so it's always the same.
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return far[a] < far[b] if far[a] != far[b] else a < b)
	var blocked := Plot.blocked(state)
	for cell: Vector2i in cells:
		var place := {"what": WHAT, "cell": cell, "turn": 0}
		if Homestead.why_not_there(state, place, []) == "" and not Carpentry.is_wanted_in(state, place) and Orders.leaves_a_way(place, blocked):
			return place.merged({"left": 0, "is_gift": true, "by": ""})
	return {}


# Whether someone's made something of a tile that a build going there would spoil.
static func is_used(state: Dictionary, cell: Vector2i) -> bool:
	return state.floors.has(cell) or state.roofs.has(cell) or state.soil.has(cell) or state.plans.has(Edges.of_cell(cell))
