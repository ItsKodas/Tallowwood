class_name Water
extends RefCounted

# Rain, the tank and sprinklers. Every stop has one tank, which came with the land: it can't be taken down, only moved. Rain gets to
# it off the roofs joined to it by pipe, and water gets to sprinklers and taps the same way (Pipes). What the weather gives is worked out
# from the save's number and the day, as in Weather, so all that's kept about rain is how much of today's the tank has had: state.rain,
# {day, to, part}. part is the bit of a tile's water left over.

const TANK := "tank"
# What opens the second size. It's never a build of its own.
const CORRUGATED := "corrugated_tank"
# How many tiles a can and a copper one each water.
# Enough for all of Dot's seeds, and a copper one holds twice as much.
const CAN_HOLDS := 12
const COPPER_CAN_HOLDS := 24
# How many drinks a water bottle holds: as many as lift anyone's top in a day (Energy.DRINKS).
const BOTTLE_HOLDS := Energy.DRINKS
# The sizes a tank comes in, smallest first, as its size field, from 0. All take up the same tiles, so a bigger one always fits. One
# with money and cost can be put in where the size before it stands, once opens (see Unlocks) is open.
const TANKS := [
	{"name": "Old timber tank", "holds": 500},
	{"name": "Corrugated tank", "holds": 1500, "money": 300, "cost": {"planks": 20, "bricks": 10}, "opens": CORRUGATED},
	{"name": "Concrete tank", "holds": 4000},
	{"name": "Steel tower", "holds": 10000},
]
# Tiles of water a tank gets for each hour of light rain: a little off its own lid, and more for each tile of roof it
# catches the rain off. Heavy rain gives twice as much.
const LID_FILLS := 1.0
const ROOF_FILLS := 0.5
const HEAVY_TIMES := 2.0
# How many hours of rain fall by bedtime, 11 pm, on a day, taking one with another, with heavy ones counted HEAVY_TIMES. Counted over
# 10,000 days of Weather.
const RAIN_A_DAY := 1.9
# The same for each season, over 1,500 days or more of each, and for summer once the rain's broken.
const RAIN_IN := {Seasons.AUTUMN: 2.1, Seasons.WINTER: 0.9, Seasons.SPRING: 1.45, Seasons.SUMMER: 0.6}
const RAIN_IN_THE_WET := 4.25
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

const TANK_DRY := "The tank's dry. Join more roof to it, or ring for a load of water."
const STAYS := "The tank stays, but you can move it."
const SIDES: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


# The tank's number, or 0 with none.
static func tank_in(state: Dictionary) -> int:
	var builds: Dictionary = state.get("builds", {})
	for id: int in builds:
		if builds[id].what == TANK:
			return id
	return 0


static func size_of(tank: Dictionary) -> int:
	return clampi(tank.get("size", 0), 0, TANKS.size() - 1)


static func holds(tank: Dictionary) -> int:
	return TANKS[size_of(tank)].holds


static func tank_name(tank: Dictionary) -> String:
	return TANKS[size_of(tank)].name


# The size that opens with this, or -1.
static func size_opened_by(what: String) -> int:
	return range(TANKS.size()).filter(func(size): return TANKS[size].get("opens", "") == what).reduce(func(_so_far, size): return size, -1)


# The next size up, if it can be bought now, or {}.
static func next_size(state: Dictionary) -> Dictionary:
	var id := tank_in(state)
	if id == 0:
		return {}
	var size := size_of(state.builds[id]) + 1
	if size >= TANKS.size() or not TANKS[size].has("opens") or not Unlocks.is_open(state, TANKS[size].opens):
		return {}
	return TANKS[size]


# How much more the tank has room for.
static func room_in(state: Dictionary) -> int:
	var id := tank_in(state)
	return maxi(holds(state.builds[id]) - level(state), 0) if id != 0 else 0


# How much is in the tank now, or 0 with none.
static func level(state: Dictionary) -> int:
	var id := tank_in(state)
	return state.builds[id].get("water", 0) if id != 0 else 0


# Whether a can can be filled at this: the tank or a pond, always, and a tap or a sink that's joined up. None of them ever runs out for a can.
static func fills_cans(state: Dictionary, id: int) -> bool:
	var build: Dictionary = state.builds[id]
	return build.get("left", 0) <= 0 and (build.what in [TANK, "pond"] or build.what in Pipes.TAPS and Pipes.is_joined(state, id))


# Whether staff fill theirs at it. A sink's for whoever's in the kitchen.
static func fills_farmhands(state: Dictionary, id: int) -> bool:
	return state.builds[id].what != Pipes.SINK and fills_cans(state, id)


# Whether a water bottle can be filled at this: anywhere a can can, but for a pond.
static func fills_bottles(state: Dictionary, id: int) -> bool:
	return state.builds[id].what != "pond" and fills_cans(state, id)


# How many drinks someone's bottle has in it, or 0 with no bottle on them.
static func sips(person: Dictionary) -> int:
	return person.get("sips", 0) if has_bottle(person) else 0


# Whether they've a bottle on them that isn't full.
static func has_room(person: Dictionary) -> bool:
	return has_bottle(person) and sips(person) < BOTTLE_HOLDS


static func has_bottle(person: Dictionary) -> bool:
	return Bag.count(person.get("bar", []) + person.get("pack", []), Things.BOTTLE) > 0


# How much water someone can carry: more with a copper can anywhere on them, whichever can they pour from.
static func can_holds(person: Dictionary) -> int:
	return COPPER_CAN_HOLDS if Bag.count(person.get("bar", []) + person.get("pack", []), Things.COPPER_CAN) > 0 else CAN_HOLDS


# The tiles a sprinkler of this kind waters, from its own.
static func sprinkles(what: String) -> Array[Vector2i]:
	return SPRINKLES_WIDE if what == "wide_sprinkler" else SPRINKLES


# The hours of rain that fell between since and until: {light, heavy}. A storm day's rain is all heavy. forced is the
# weather the host set from the console, from Weather.forced_in: from its hour on, that's what falls instead.
static func rain_hours(number: int, day: int, until: float, since := Weather.DAY_START, forced: Variant = null, began := Seasons.NEVER) -> Dictionary:
	var today := Weather.day_of(number, day, began)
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


static func has_rained(number: int, day: int, until: float, forced: Variant = null, began := Seasons.NEVER) -> bool:
	var hours := rain_hours(number, day, until, Weather.DAY_START, forced, began)
	return hours.light + hours.heavy > 0.0


# Whether it's rained here today, up to this hour.
static func has_rained_by(state: Dictionary, hour: float) -> bool:
	return has_rained(state.number, state.day, hour, Weather.forced_in(state), Seasons.began(state))


# Tiles of water an hour of light rain puts in the tank: off its own lid, unless it's under a roof, and off every roof joined to it.
static func fills_an_hour(state: Dictionary) -> float:
	var id := tank_in(state)
	if id == 0:
		return 0.0
	return (0.0 if is_covered(state, Plot.cells_of(state.builds[id])) else LID_FILLS) + ROOF_FILLS * Pipes.net(state).roof


# About how much the rain brings in a day at this time of year, taking the wet with the dry.
static func brings_a_day(state: Dictionary) -> int:
	return roundi(fills_an_hour(state) * rain_a_day(state))


static func rain_a_day(state: Dictionary) -> float:
	var day := int(state.get("day", 1))
	if day < Seasons.began(state):
		return RAIN_A_DAY
	return RAIN_IN_THE_WET if Seasons.is_the_wet(day) else RAIN_IN[Seasons.of(day)]


# How much everything growing wants in a day without rain.
static func uses_a_day(state: Dictionary) -> int:
	return state.soil.values().filter(func(soil: Dictionary) -> bool: return Garden.is_growing(soil, state.day)).size()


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


# Whether any of these cells is under a roof, so the rain doesn't reach it.
static func is_covered(state: Dictionary, cells: Array) -> bool:
	var roofs: Dictionary = state.get("roofs", {})
	return cells.any(func(cell): return roofs.has(cell))


# Why a sprinkler, a tap or a sink isn't working, or "" if it is. The last two always give water once they're joined.
static func why_idle(state: Dictionary, id: int) -> String:
	if not Pipes.is_joined(state, id):
		return Pipes.NOT_JOINED
	return TANK_DRY if level(state) <= 0 and state.builds[id].what in SPRINKLERS else ""


# Whether the soil there looks wet: watered today, or rained on so far today and not under a roof.
static func looks_watered(state: Dictionary, cell: Vector2i) -> bool:
	var soil: Dictionary = state.soil.get(cell, {})
	if soil.is_empty():
		return false
	if Garden.is_planted(soil) and soil.get("watered", -1) == state.day:
		return true
	return has_rained_by(state, state.hour) and not is_covered(state, [cell])


# Whether a growing crop there is dry and a can, a sprinkler or the rain would do it good.
static func needs_water(state: Dictionary, cell: Vector2i) -> bool:
	var soil: Dictionary = state.soil.get(cell, {})
	return not soil.is_empty() and Garden.is_growing(soil, state.day) and not looks_watered(state, cell)
