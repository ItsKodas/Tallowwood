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
# STARTER_CELL, where people can walk to it from the road, and out of the way of everything people use if there's anywhere like that.
static func missing(state: Dictionary) -> Dictionary:
	if id_in(state) != 0:
		return {}
	var room := Orders.room_in(state)
	var lines := []
	for id: int in Dishes.serving_spots(state):
		lines.append_array(Dishes.queue_spots(state, state.builds[id]).map(func(at: Vector2) -> Vector2i: return Vector2i(at.floor())))
	var landing: Dictionary = Shifting.landing(state).cells
	var best := {}
	var least := INF
	for cell: Vector2i in room:
		if cell.y >= Plot.BY_ROAD or landing.has(cell):
			continue
		var far: float = absi(cell.x - STARTER_CELL.x) + cell.y * BACK_COUNTS + (0.0 if room[cell] and not cell in lines else 1000.0)
		# The lower tile on a tie, so it's always the same.
		if far > least or far == least and cell > best.cell:
			continue
		var place := {"what": WHAT, "cell": cell, "turn": 0}
		if Homestead.why_not_there(state, place, []) != "" or Carpentry.is_wanted_in(state, place):
			continue
		best = place
		least = far
	return best.merged({"left": 0, "is_gift": true, "by": ""}) if not best.is_empty() else {}
