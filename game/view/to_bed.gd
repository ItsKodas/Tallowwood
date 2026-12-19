class_name ToBed
extends RefCounted

# Z with a bed nearby: I walk over to it, the short way round anything solid, and get in at the end. Only my own PC knows I'm
# on my way to bed. Everyone else just sees me walk, then get in as they would for F.

# How far I'll go for a bed, along the way there. About four seconds.
const NEARBY := 15.0
# How long I wait at the bed to hear back from the host, after asking to get in.
const WAITS := 2.0
# How far from the middle of a bed someone sits on its edge to get in, across it, or along it over the foot. And how much
# further out they stand before they sit.
const SITS_IN := {"swag": 0.3, "bed": 0.36}
const FOOT := 0.85
const STANDS_OFF := 0.48

var bed := 0
# Which way I'm facing as I walk.
var facing: float:
	get:
		return _route.facing
# Beds found taken on the way, so they're not tried again.
var skip := []
# Whether I've already looked for another way, after getting stuck.
var has_looked_again := false
# Whether I've asked the host to let me in, and how long I've waited at the bed since.
var has_asked := false
var waited := 0.0

var _route: Route
# [cell, turn] of the bed, to see if anyone moves it.
var _where := []


func _init(found: Dictionary) -> void:
	bed = found.bed
	_where = found.where
	var way: Array[Vector2] = []
	way.assign(found.way)
	_route = Route.new(way)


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
	var way := Route.straighten(from, cells, blocked)
	if Route.new(way).length() > NEARBY:
		return {}
	var bed: int = goals[start if cells.is_empty() else cells[-1]]
	return {"bed": bed, "way": way, "where": [state.builds[bed].cell, state.builds[bed].turn]}


# Whether my bed's been picked up and put somewhere else.
func has_moved(state: Dictionary) -> bool:
	return state.builds.has(bed) and [state.builds[bed].cell, state.builds[bed].turn] != _where


# Where I am after walking for this long.
func step(spot: Vector2, seconds: float, blocked: Obstacles) -> Vector2:
	return _route.step(spot, seconds, blocked)


func is_there() -> bool:
	return _route.is_there()


func is_stuck() -> bool:
	return _route.is_stuck()


# Where someone gets into this bed or swag, coming from here: {side, edge, stand}. side is the way out from the middle, edge
# where they sit and stand where they stand before they sit. A long side that's free, the nearer one if both are, or else
# over the foot. Free is nothing solid where they'd stand and no wall between there and the bed. With neither, the nearer
# long side anyway.
static func way_in(build: Dictionary, from: Vector2, blocked: Obstacles) -> Dictionary:
	var middle := Plot.middle_of(build)
	var feet := Vector2.from_angle(Plot.angle_of(build) + PI / 2.0)
	var across := feet.orthogonal()
	if (from - middle).dot(across) < 0.0:
		across = -across
	var sits: float = SITS_IN.get(build.what, 0.3)
	var ways := [_way(middle, across, sits, sits + STANDS_OFF), _way(middle, -across, sits, sits + STANDS_OFF), _way(middle, feet, FOOT, FOOT + STANDS_OFF)]
	for way in ways:
		if Walking.is_free(way.stand, blocked) and Edges.is_clear(way.stand, middle, blocked.edges):
			return way
	return ways[0]


static func _way(middle: Vector2, side: Vector2, sits: float, stands: float) -> Dictionary:
	return {"side": side, "edge": middle + side * sits, "stand": middle + side * stands}
