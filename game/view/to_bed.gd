class_name ToBed
extends RefCounted

# Z with a bed nearby: I walk over to it, the short way round anything solid, and get in at the end. Only my own PC knows I'm
# on my way to bed. Everyone else just sees me walk, then get in as they would for F.

# How far I'll go for a bed, along the way there. About four seconds.
const NEARBY := 15.0
# This long without getting any nearer to the next corner, and I'm stuck.
const STUCK_SECONDS := 0.75
const ARRIVED := 0.02
# How long I wait at the bed to hear back from the host, after asking to get in.
const WAITS := 2.0

var bed := 0
var facing := 0.0
# Beds found taken on the way, so they're not tried again.
var skip := []
# Whether I've already looked for another way, after getting stuck.
var has_looked_again := false
# Whether I've asked the host to let me in, and how long I've waited at the bed since.
var has_asked := false
var waited := 0.0

# Where I go, one corner after another. The first is where I am.
var _way: Array[Vector2] = []
var _stuck_for := 0.0
# How near I'd got to the next corner, last time I counted it as getting nearer.
var _nearest := INF
# [cell, turn] of the bed, to see if anyone moves it.
var _where := []


func _init(found: Dictionary) -> void:
	bed = found.bed
	_where = found.where
	_way.assign(found.way)
	_way.pop_front()


# A finished bed or swag that nobody's in.
static func is_free_bed(state: Dictionary, id: int) -> bool:
	if not state.builds.has(id):
		return false
	var build: Dictionary = state.builds[id]
	if not Things.BUILDS[build.what].get("is_bed", false) or build.left > 0:
		return false
	return not state.people.values().any(func(person): return person.get("bed", 0) == id)


# {bed, way, where} for the free bed that's quickest to walk to, if it's near enough, or {}. A proper bed comes before a swag,
# which leaves you sore. The way starts where I am and ends in the middle of a tile beside the bed, on a side it's got into
# from. With only, that bed or none.
static func nearest(state: Dictionary, from: Vector2, blocked: Obstacles, skipping := [], only := 0) -> Dictionary:
	# {how sore it leaves you: [beds]}
	var kinds := {}
	for id in state.builds:
		if id in skipping or only != 0 and id != only or not is_free_bed(state, id):
			continue
		kinds.get_or_add(Things.BUILDS[state.builds[id].what].get("sore_until", 0.0), []).append(id)
	var sore := kinds.keys()
	sore.sort()
	for each in sore:
		var found := _nearest_of(state, kinds[each], from, blocked)
		if not found.is_empty():
			return found
	return {}


static func _nearest_of(state: Dictionary, beds: Array, from: Vector2, blocked: Obstacles) -> Dictionary:
	# {tile to stand on: the bed it's beside}
	var goals := {}
	for id in beds:
		var build: Dictionary = state.builds[id]
		for cell in Plot.access(build):
			if Plot.can_walk_on(cell) and not blocked.is_taken(cell) and not blocked.edges.has(Edges.between(cell, Plot.next_to(build, cell))):
				goals[cell] = id
	if goals.is_empty():
		return {}
	var start := Vector2i(from.floor())
	var cells: Variant = Plot.way(start, goals, blocked)
	if cells == null:
		return {}
	var way := _straighten(from, cells, blocked)
	var far := 0.0
	for i in way.size() - 1:
		far += way[i].distance_to(way[i + 1])
	if far > NEARBY:
		return {}
	var bed: int = goals[start if cells.is_empty() else cells[-1]]
	return {"bed": bed, "way": way, "where": [state.builds[bed].cell, state.builds[bed].turn]}


# Whether my bed's been picked up and put somewhere else.
func has_moved(state: Dictionary) -> bool:
	return state.builds.has(bed) and [state.builds[bed].cell, state.builds[bed].turn] != _where


# Straight to the furthest corner that can be walked to, then on from there.
static func _straighten(from: Vector2, cells: Array, blocked: Obstacles) -> Array[Vector2]:
	var all: Array[Vector2] = [from]
	for cell in cells:
		all.append(Vector2(cell) + Vector2.ONE * 0.5)
	var out: Array[Vector2] = [from]
	var at := 0
	while at < all.size() - 1:
		var next := all.size() - 1
		while next > at + 1 and not Arrival._is_clear(all[at], all[next], blocked):
			next -= 1
		at = next
		out.append(all[at])
	return out


# Where I am after walking for this long.
func step(spot: Vector2, seconds: float, blocked: Obstacles) -> Vector2:
	var left := Walking.SPEED * seconds
	while left > 0.0 and not _way.is_empty():
		var to := _way[0]
		var far := spot.distance_to(to)
		if far > ARRIVED:
			facing = (to - spot).angle()
		if far <= left and Walking.is_free(to, blocked):
			spot = to
			left -= far
			_way.pop_front()
			_nearest = INF
			_stuck_for = 0.0
			continue
		spot = Walking.step(spot, (to - spot).normalized(), left / Walking.SPEED, blocked)
		# Measured from the last time I got a bit nearer, not from the last frame, which can be a very short step.
		var now := spot.distance_to(to)
		if now < _nearest - ARRIVED:
			_nearest = now
			_stuck_for = 0.0
		else:
			_stuck_for += seconds
		break
	return spot


func is_there() -> bool:
	return _way.is_empty()


func is_stuck() -> bool:
	return _stuck_for >= STUCK_SECONDS
