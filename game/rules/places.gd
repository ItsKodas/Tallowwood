class_name Places
extends RefCounted

# Everywhere a person can be, by the name in their where: the stop, Wal's cab, town and the mine. The host keeps them all on one map,
# far enough apart that nothing in one is in reach of another, and each is drawn in its own cells. Anything that asks which place
# someone's in, or whether a spot or an action belongs there, asks here, so a new place is a new row.
#
# offset is where on the host's map its cell 0, 0 is, and area the cells it covers. The stop has no area: it's wherever isn't one of the others.
# Nobody walks in the cab, so no spot sent from there is any good. blocked gives what can't be walked through, for the places nobody
# builds in. Town's never changes, and the mine's does as it's dug (see Mine.open_up). arrives is where people land, in the place's own cells. too is what can be done there besides
# Homestead.ANYWHERE, and away what someone's told who asks for anything else.
static var _ALL := {
	Town.STOP: {"offset": Vector2.ZERO},
	Town.RIDING: {"offset": Town.RIDING_SPOT, "too": Homestead.RIDING_TOO, "away": Homestead.IN_THE_CAB},
	Town.IN_TOWN: {"offset": Town.OFFSET, "area": Rect2i(Vector2i.ZERO, Town.SIZE), "blocked": Town.blocked, "arrives": Town.ARRIVES,
		"too": Homestead.IN_TOWN_TOO, "away": Homestead.AWAY},
	Mine.IN_MINE: {"offset": Mine.OFFSET, "area": Mine.AREA, "blocked": Mine.blocked, "arrives": Mine.ARRIVES,
		"too": Digging.ACTIONS + Homestead.IN_MINE_TOO, "away": Homestead.AWAY},
}


static func knows(place: Variant) -> bool:
	return place is String and _ALL.has(place)


# Whether it's somewhere to walk about, and so to draw: not the cab.
static func is_walked(place: String) -> bool:
	return place == Town.STOP or _ALL.get(place, {}).has("area")


# Where on the host's map a spot in the place's own cells is, and back.
static func to_sim(place: String, local: Vector2) -> Vector2:
	return local + _ALL[place].offset if is_walked(place) else local


static func to_local(place: String, sim: Vector2) -> Vector2:
	return sim - _ALL[place].offset if is_walked(place) else sim


# Whether a spot on the host's map is in this place. At the stop that's anywhere that isn't in another one.
static func has_spot(place: String, sim: Vector2) -> bool:
	return is_walked(place) and place_at(sim) == place


# The place a spot on the host's map is in.
static func place_at(sim: Vector2) -> String:
	for place: String in _ALL:
		if _ALL[place].has("area") and Rect2(_ALL[place].area).has_point(sim - _ALL[place].offset):
			return place
	return Town.RIDING if sim.distance_to(Town.RIDING_SPOT) < 1.0 else Town.STOP


# What can't be walked through there, in its own cells, or null at the stop, where it changes as we build.
static func blocked(place: String) -> Obstacles:
	return _ALL[place].blocked.call() if _ALL.get(place, {}).has("blocked") else null


# Why someone there can't do that, or "". Everything's for the stop unless it's said to be for somewhere else, and what's only for
# somewhere else says so itself. Nothing can be done in a place nobody's heard of.
static func why_not(place: String, action: String) -> String:
	if place == Town.STOP:
		return ""
	if not _ALL.has(place):
		return Homestead.AWAY
	return "" if action in Homestead.ANYWHERE or action in _ALL[place].too else _ALL[place].away


# Somewhere to land there, in its own cells: the first of its arrives at least Taxi.LANDS_APART from all of these, or else the i-th.
static func landing(place: String, others: Array, i := 0) -> Vector2:
	var arrives: Array[Vector2] = _ALL[place].arrives
	for spot in arrives:
		if others.all(func(other: Vector2) -> bool: return other.distance_to(spot) >= Taxi.LANDS_APART):
			return spot
	return arrives[i % arrives.size()]
