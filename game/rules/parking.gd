class_name Parking
extends RefCounted

# Parking bays: where they go, who they're for, which vehicles fit, and how many can park tonight. The same on every PC, so
# the host and everyone placing a bay agree.
#
# For now bays only go on the roadside strip, running along the road, so every bay there is parallel and cars still move
# along the road as they always have. A bay's setting is the build's "parks", and a bay without one is for anyone.

# The gravel strip between the land and the tarmac.
const STRIP := Rect2i(0, -2, Plot.SIZE.x, 2)
const BAYS := ["parking_bay", "long_bay"]
const SETTINGS := ["anyone", "big_rigs", "deliveries", "closed"]
const NAMES := {"anyone": "Anyone", "big_rigs": "Big rigs", "deliveries": "Deliveries", "closed": "Closed"}
const BIG_RIGS := ["caravan", "semi"]
# What people walk in on. Nobody parks across one where it meets the road.
const PATHS := ["gravel_path", "stone_path", "deck"]
const WAY_IN := 3
# Once there are bays, a car that finds them full only stops on the strip where nothing's built this many rows behind it.
const BEHIND_ROWS := 3
# A vehicle fits a bay with this much to spare.
const SPARE := 0.15

const NOT_BOTH := "Bays go on the roadside or the land, not both"
const ROADSIDE_ONLY := "Roadside only for now. Driveways come next"
const PARKED_THERE := "Someone's parked there"
const LONG_ONLY := "Big rigs is for long bays"
const NO_PALLET := "No room for a pallet"
# How wide a bay's painted lines are, across.
const DRAWN_WIDE := 1.7


static func is_bay(what: String) -> bool:
	return what in BAYS


# How long it is, along the way the car parks.
static func length_of(what: String) -> float:
	return float(Things.BUILDS[what].size.y)


static func is_on_strip(build: Dictionary) -> bool:
	return STRIP.encloses(Plot.area(build))


# Why a bay can't go here, or "" if it's on the strip. The rest of what's in the way is checked as for anything else.
static func why_not_put(build: Dictionary) -> String:
	var area := Plot.area(build)
	if area.position.y >= 0:
		return ROADSIDE_ONLY
	if area.end.y > 0:
		return NOT_BOTH
	return "" if STRIP.encloses(area) else Homestead.NOT_CLEAR


static func setting(build: Dictionary) -> String:
	return build.get("parks", "anyone")


# Caravans and semis only ever use long bays, even where one might just squeeze into a parking bay.
static func fits(what: String, kind: String) -> bool:
	if kind in BIG_RIGS and what != "long_bay":
		return false
	var long: float = Traffic.LENGTHS[kind]
	return long <= length_of(what) - SPARE


# Whether this kind of vehicle may park here, going by the bay's setting. The ambulance never looks for a bay.
static func is_for(build: Dictionary, kind: String) -> bool:
	match setting(build):
		"anyone":
			return kind != "ambulance"
		"big_rigs":
			return build.what == "long_bay" and kind in BIG_RIGS
		"deliveries":
			return kind == "truck"
	return false


# The bays this kind of vehicle could park in, best first: smallest first, so cars leave long bays for the trucks. The
# delivery truck tries delivery bays before the rest.
static func usable(state: Dictionary, kind: String) -> Array[int]:
	var ids: Array[int] = []
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if is_bay(build.what) and build.get("left", 1) <= 0 and is_on_strip(build) and is_for(build, kind) and fits(build.what, kind):
			ids.append(id)
	ids.sort_custom(func(a: int, b: int) -> bool:
		var one: Array = _order(state.builds[a], kind) + [a]
		var other: Array = _order(state.builds[b], kind) + [b]
		return one < other)
	return ids


static func _order(build: Dictionary, kind: String) -> Array:
	return [0 if kind == "truck" and setting(build) == "deliveries" else 1, length_of(build.what)]


# Where a car parked in it stands, along the road.
static func spot_of(build: Dictionary) -> float:
	return Plot.middle(Plot.area(build)).x


# Where a car parked in it stands. On the strip that's where cars have always pulled over, a little nearer the road than the
# middle of its tiles, so the bay is drawn there too.
static func drawn_middle(build: Dictionary) -> Vector2:
	return Vector2(spot_of(build), Plot.LAYBY) if is_on_strip(build) else Plot.middle_of(build)


# The painted lines, flat.
static func drawn_rect(build: Dictionary) -> Rect2:
	var area := Rect2(Plot.area(build))
	if not is_on_strip(build):
		return area
	return Rect2(area.position.x + 0.05, Plot.LAYBY - DRAWN_WIDE / 2.0, area.size.x - 0.1, DRAWN_WIDE)


# Which way a car parked in it faces. On the strip it's the way the traffic goes, whichever way the bay's turned.
static func nose(_build: Dictionary) -> Vector2:
	return Vector2.LEFT


static func kind_words(_build: Dictionary) -> String:
	return "Parallel"


# Whether a car that found the bays full could stop on the strip here: nothing built just behind it, and no bay under it.
# Ground like paths doesn't count, and neither do loose goods.
static func is_clear_behind(state: Dictionary, x: float, kind: String) -> bool:
	if is_over_a_bay(state, x, kind):
		return false
	var half: float = Traffic.LENGTHS[kind] / 2.0
	for build: Dictionary in state.builds.values():
		var what: String = build.what
		var group: String = Things.BUILDS[what].in
		if not is_bay(what) and group != "Ground" and not Things.is_loose(what):
			for cell in Plot.cells_of(build):
				if cell.y >= 0 and cell.y < BEHIND_ROWS and cell.x + 1 > x - half and cell.x < x + half:
					return false
	return true


# Whether stopping on the strip here would put any of it over a stretch marked No parking. Bays don't count: a bay has its
# own setting.
static func is_marked(state: Dictionary, x: float, kind: String) -> bool:
	return covers(state.get("no_parking", {}), x, kind)


# The columns nobody stops over: paths to the road and those marked No parking, either of which can be left out to see
# what difference it makes. {x: true}. Worked out once for a whole row of spots.
static func kept_clear(state: Dictionary, marks := true, paths := true) -> Dictionary:
	var out := path_ends(state) if paths else {}
	if marks:
		out.merge(state.get("no_parking", {}), true)
	return out


# The columns where a path comes down to the road: a path on the land's front row, with more path just behind it. A path
# that only runs along the front row isn't a way in, so cars still stop beside it. A way in wider than WAY_IN, like a
# forecourt or a boardwalk, only keeps its middle clear, so it doesn't close the whole roadside. {x: true}
static func path_ends(state: Dictionary) -> Dictionary:
	var front := {}
	var behind := {}
	for build: Dictionary in state.builds.values():
		if build.what in PATHS and build.has("cell"):
			for cell in Plot.cells_of(build):
				if cell.y == 0:
					front[cell.x] = true
				elif cell.y == 1:
					behind[cell.x] = true
	var ends := front.keys().filter(func(x: int) -> bool: return behind.has(x))
	ends.sort()
	var runs := []
	for x: int in ends:
		if not runs.is_empty() and runs[-1][-1] == x - 1:
			runs[-1].append(x)
		else:
			runs.append([x])
	var out := {}
	for run: Array in runs:
		for x: int in (run if run.size() <= WAY_IN else [run[run.size() / 2]]):
			out[x] = true
	return out


# Whether a vehicle stopped at x would be over any of these columns.
static func covers(columns: Dictionary, x: float, kind: String) -> bool:
	if columns.is_empty():
		return false
	var half: float = Traffic.LENGTHS[kind] / 2.0
	for column: int in columns:
		if column + 1 > x - half and column < x + half:
			return true
	return false


# Marks are {x: who marked it}, for a whole column of the roadside on the land's width.
static func drop_bad_marks(state: Dictionary) -> void:
	if not state.no_parking is Dictionary:
		state.no_parking = {}
	var marks: Dictionary = state.no_parking
	for x in marks.keys():
		if not (x is int and x >= 0 and x < Plot.SIZE.x and marks[x] is String):
			marks.erase(x)


# Whether this kind could stop anywhere tonight, in a bay or on the strip, if it were empty.
static func has_room_for(state: Dictionary, kind: String) -> bool:
	if not usable(state, kind).is_empty():
		return true
	var by := _sign_x(state)
	var clear := kept_clear(state)
	for aside: float in Traffic.SPOTS:
		var spot := clampf(by + aside, 4.0, Plot.SIZE.x - 4.0)
		if not is_over_a_bay(state, spot, kind) and not covers(clear, spot, kind):
			return true
	return false


# The roadside columns from one to the other, either way round, kept on the land's width.
static func columns(from: int, to: int) -> Array[int]:
	var out: Array[int] = []
	for x in range(clampi(mini(from, to), 0, Plot.SIZE.x - 1), clampi(maxi(from, to), 0, Plot.SIZE.x - 1) + 1):
		out.append(x)
	return out


# Whether stopping on the strip here would put it over a bay, whoever the bay is for.
static func is_over_a_bay(state: Dictionary, x: float, kind: String) -> bool:
	var half: float = Traffic.LENGTHS[kind] / 2.0
	for build: Dictionary in state.builds.values():
		if is_bay(build.what) and build.has("cell") and is_on_strip(build):
			var area := Plot.area(build)
			if area.position.x < x + half and area.end.x > x - half:
				return true
	return false


# Whether parking this at spot would leave a free delivery bay too tight for the truck to get in or out. parked is everyone
# stopped already, as traffic has them.
static func shuts_out_deliveries(state: Dictionary, kind: String, spot: float, parked: Array) -> bool:
	if kind == "truck":
		return false
	var here := {"kind": kind, "doing": Traffic.PARKED, "spot": spot, "bay": 1}
	var truck := {"kind": "truck"}
	for id in usable(state, "truck"):
		var bay: Dictionary = state.builds[id]
		if setting(bay) != "deliveries" or parked.any(func(one: Dictionary) -> bool: return one.get("bay", 0) == id):
			continue
		if not Traffic._leaves_room(here, truck, spot_of(bay), true):
			return true
	return false


# How many cars can park tonight: one in each bay a car could really get into, with the ones before it parked, and then as
# many on the strip as traffic would really fit, round the sign, keeping to the overflow rule once there are bays.
static func capacity(state: Dictionary) -> int:
	var bays := usable(state, "car")
	var car := {"kind": "car"}
	var parked: Array[Dictionary] = []
	for id in bays:
		var spot := spot_of(state.builds[id])
		if parked.all(func(other: Dictionary) -> bool: return Traffic._leaves_room(other, car, spot, true)) and not shuts_out_deliveries(state, "car", spot, parked):
			parked.append({"kind": "car", "doing": Traffic.PARKED, "spot": spot, "bay": id})
	var by := _sign_x(state)
	var clear := kept_clear(state)
	var tried := []
	for aside: float in Traffic.SPOTS:
		var spot := clampf(by + aside, 4.0, Plot.SIZE.x - 4.0)
		if spot in tried:
			continue
		tried.append(spot)
		if is_over_a_bay(state, spot, "car") or covers(clear, spot, "car") or not bays.is_empty() and not is_clear_behind(state, spot, "car"):
			continue
		if parked.all(func(other: Dictionary) -> bool: return Traffic._leaves_room(other, car, spot)):
			parked.append({"kind": "car", "doing": Traffic.PARKED, "spot": spot, "bay": 0})
	return parked.size()


# The painted sign drivers read first: the furthest along the road, since they come from that end. Or where everyone first
# came in.
static func _sign_x(state: Dictionary) -> float:
	var out := Plot.START.x
	var found := false
	for build: Dictionary in state.builds.values():
		if build.has("sells") and build.get("left", 1) <= 0 and not build.sells.is_empty():
			var at := Plot.middle(Plot.area(build)).x
			if not found or at > out:
				out = at
				found = true
	return out


# "Parks 6 (was 10)", for while a bay or something near the road is being placed. id is the build being moved, if it's up
# already. What's being placed has no left yet, so it's counted as finished.
static func count_words(state: Dictionary, build: Dictionary, id := 0) -> String:
	var was := capacity(state)
	var with := state.duplicate()
	with.builds = state.builds.duplicate()
	with.builds[id if id != 0 else -1] = build.merged({"left": 0}, true)
	var now := capacity(with)
	return "Parks %d" % now if now == was else "Parks %d (was %d)" % [now, was]
