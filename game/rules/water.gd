class_name Water
extends RefCounted

# Rain, tanks and sprinklers. What the weather gives is worked out from the save's number and the day, as in Weather, so nothing
# about the rain is saved: a tank only keeps what's in it.

# How many tiles a can, a copper one and a full tank each water.
const CAN_HOLDS := 10
const COPPER_CAN_HOLDS := 20
const TANK_HOLDS := 100
# Tiles of water a tank gets for each hour of light rain: a little off its own lid, and more for each tile of roof it
# catches the rain off. Heavy rain gives twice as much.
const LID_FILLS := 1.0
const ROOF_FILLS := 0.5
const HEAVY_TIMES := 2.0
# Rain off a roof runs into a tank this close to it, as if a pipe ran down from the gutter.
const CATCHES_WITHIN := 2.0
# How far from a sprinkler to the nearest part of a tank that it can still draw from.
const HOSE := 8.0
# How far off a row of tiles can be watered with Shift and drag, in tiles. Past that, walk to the beds.
const ROW_REACH := 5.0
# Days without water before a crop wilts and before it dies.
const WILTS_FROM := 3
const DIES_AT := 7
# Where the starter tank goes.
const STARTER_CELL := Vector2i(39, 4)
# The 12 tiles a sprinkler waters, round it: nearest first, then by y, then by x.
const SPRINKLES: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1),
	Vector2i(0, -2), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(0, 2),
]
# The 40 a wide one does: every tile within 4 steps, in the same order. Two ordinary ones do 24, so it's worth its copper.
const SPRINKLES_WIDE: Array[Vector2i] = [
	Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1),
	Vector2i(0, -2), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-2, 0), Vector2i(2, 0), Vector2i(-1, 1), Vector2i(1, 1), Vector2i(0, 2),
	Vector2i(0, -3), Vector2i(-1, -2), Vector2i(1, -2), Vector2i(-2, -1), Vector2i(2, -1), Vector2i(-3, 0),
	Vector2i(3, 0), Vector2i(-2, 1), Vector2i(2, 1), Vector2i(-1, 2), Vector2i(1, 2), Vector2i(0, 3),
	Vector2i(0, -4), Vector2i(-1, -3), Vector2i(1, -3), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-3, -1), Vector2i(3, -1), Vector2i(-4, 0),
	Vector2i(4, 0), Vector2i(-3, 1), Vector2i(3, 1), Vector2i(-2, 2), Vector2i(2, 2), Vector2i(-1, 3), Vector2i(1, 3), Vector2i(0, 4),
]
const SPRINKLERS := ["sprinkler", "wide_sprinkler"]

const NO_TANK := "No tank within 8 tiles."
const TANK_DRY := "Its tank is dry. Rain off a roof beside it, or a can, fills it."
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


# How much water someone can carry: more with a copper can anywhere on them, whichever can they pour from.
static func can_holds(person: Dictionary) -> int:
	return COPPER_CAN_HOLDS if Bag.count(person.get("bar", []) + person.get("pack", []), Things.COPPER_CAN) > 0 else CAN_HOLDS


# The tiles a sprinkler of this kind waters, from its own.
static func sprinkles(what: String) -> Array[Vector2i]:
	return SPRINKLES_WIDE if what == "wide_sprinkler" else SPRINKLES


# The hours of rain that fell between since and until: {light, heavy}. A storm day's rain is all heavy. forced is the
# weather the host set from the console, from Weather.forced_in: from its hour on, that's what falls instead.
static func rain_hours(number: int, day: int, until: float, since := Weather.DAY_START, forced: Variant = null) -> Dictionary:
	var today := Weather.day_of(number, day)
	var out := {"light": 0.0, "heavy": 0.0}
	var stop := until
	if forced is Dictionary:
		var set_from: float = forced.from
		stop = minf(until, set_from)
		var what: String = forced.what
		var hours := until - maxf(set_from, since)
		if what != "clear" and hours > 0.0:
			out["light" if what == "showers" else "heavy"] += hours
	var spells: Array = today.spells
	for spell: Dictionary in spells:
		var hours := minf(spell.to, stop) - maxf(spell.from, since)
		if hours <= 0.0:
			continue
		var key := "heavy" if spell.heavy or today.kind == "storm" else "light"
		out[key] += hours
	return out


static func has_rained(number: int, day: int, until: float, forced: Variant = null) -> bool:
	return has_rained_since(number, day, until, Weather.DAY_START, forced)


static func has_rained_since(number: int, day: int, until: float, since: float, forced: Variant = null) -> bool:
	var hours := rain_hours(number, day, until, since, forced)
	return hours.light + hours.heavy > 0.0


# How many tiles of water the rain has put in a tank that catches it off this many tiles of roof.
static func tank_gain(number: int, day: int, until: float, since := Weather.DAY_START, forced: Variant = null, roof := 0.0) -> int:
	var hours := rain_hours(number, day, until, since, forced)
	return roundi((hours.light + hours.heavy * HEAVY_TIMES) * fills_an_hour(roof))


# Tiles of water an hour of light rain gives a tank catching it off this many tiles of roof.
static func fills_an_hour(roof: float) -> float:
	return LID_FILLS + ROOF_FILLS * roof


# Each roof: the tiles under it that join up, side by side.
static func roofs_of(state: Dictionary) -> Array:
	var roofs: Dictionary = state.get("roofs", {})
	var seen := {}
	var out: Array = []
	for start: Vector2i in roofs:
		if seen.has(start):
			continue
		var one: Array[Vector2i] = []
		var next: Array[Vector2i] = [start]
		seen[start] = true
		while not next.is_empty():
			var cell: Vector2i = next.pop_back()
			one.append(cell)
			for step in SIDES:
				if roofs.has(cell + step) and not seen.has(cell + step):
					seen[cell + step] = true
					next.append(cell + step)
		out.append(one)
	return out


# Whether rain off this roof runs into a tank here: a tile of it within CATCHES_WITHIN tiles, edge to edge.
static func catches_off(tank: Dictionary, roof: Array) -> bool:
	var area := Plot.area(tank)
	var near := area.grow(ceili(CATCHES_WITHIN) + 1)
	for cell: Vector2i in roof:
		if near.has_point(cell) and Plot.apart(Rect2i(cell, Vector2i.ONE), area) <= CATCHES_WITHIN:
			return true
	return false


# The tanks the rain fills, as {id: tiles of roof it catches the rain off}. Tanks sharing a roof split it evenly. extra is a
# tank that isn't built yet, being placed, as id -1. Those in leave_out don't share in it, like a tank finished after the rain.
static func catches(state: Dictionary, extra := {}, leave_out := []) -> Dictionary:
	var tanks := {}
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "tank" and build.get("left", 0) <= 0 and not id in leave_out and not is_covered(state, Plot.cells_of(build)):
			tanks[id] = build
	if not extra.is_empty() and not is_covered(state, Plot.cells_of(extra)):
		tanks[-1] = extra
	var out := {}
	for id in tanks:
		out[id] = 0.0
	for roof: Array in roofs_of(state):
		var sharing := tanks.keys().filter(func(id: int) -> bool: return catches_off(tanks[id], roof))
		for id: int in sharing:
			out[id] += float(roof.size()) / sharing.size()
	return out



# Whether any of these cells is under a roof, so the rain doesn't reach it.
static func is_covered(state: Dictionary, cells: Array) -> bool:
	var roofs: Dictionary = state.get("roofs", {})
	return cells.any(func(cell): return roofs.has(cell))


# The finished tanks a sprinkler can draw from, as ids: nearest first, and the lower id if they're the same. Whether they have
# any water doesn't matter here.
static func tanks_for(state: Dictionary, sprinkler: Dictionary) -> Array:
	var from := Plot.middle_of(sprinkler)
	var found: Array = []
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what != "tank" or build.left > 0:
			continue
		var far := Plot.far_from(from, Plot.area(build))
		if far <= HOSE:
			found.append([far, id])
	found.sort_custom(func(one: Array, other: Array) -> bool: return one[0] < other[0] or (one[0] == other[0] and one[1] < other[1]))
	return found.map(func(each: Array) -> int: return each[1])


# Why a sprinkler isn't working, or "" if it is.
static func why_idle(state: Dictionary, sprinkler: Dictionary) -> String:
	var tanks := tanks_for(state, sprinkler)
	if tanks.is_empty():
		return NO_TANK
	for id: int in tanks:
		var build: Dictionary = state.builds[id]
		if build.get("water", 0) > 0:
			return ""
	return TANK_DRY


# Whether the soil there looks wet: watered today, or rained on so far today and not under a roof.
static func looks_watered(state: Dictionary, cell: Vector2i) -> bool:
	var soil: Dictionary = state.soil.get(cell, {})
	if soil.is_empty():
		return false
	if Garden.is_planted(soil) and soil.get("watered", -1) == state.day:
		return true
	return has_rained(state.number, state.day, state.hour, Weather.forced_in(state)) and not is_covered(state, [cell])


# Whether a growing crop there is dry and a can, a sprinkler or the rain would do it good.
static func needs_water(state: Dictionary, cell: Vector2i) -> bool:
	var soil: Dictionary = state.soil.get(cell, {})
	return not soil.is_empty() and Garden.is_growing(soil, state.day) and not looks_watered(state, cell)
