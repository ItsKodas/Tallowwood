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

# Car parks: roads you lay, and car spaces on them. A road across the strip is a way in from the highway. They're gravel, still
# called "driveway" in saves, until asphalt goes over the top: that turns the same build into ASPHALT, and taking it up turns
# it back. Cars drive the same on both.
const DRIVEWAY := "driveway"
const ASPHALT := "asphalt_road"
const SPACE := "car_space"
# At most this many columns of the strip in one crossing, at least this many between crossings, and this many either side
# of one kept clear of bays and of anyone stopping, so cars can turn in and out.
const STRIP_MOST := 8
const RUNS_APART := 4
const TURN_ROOM := 2

const NOT_BOTH := "Bays go on the roadside or the land, not both"
const ROADSIDE_ONLY := "Bays only go beside the highway"
const CROSS_ONLY := "Roads can be up to 8 wide where they meet the highway"
const KEEP_APART := "Leave 4 tiles between roads at the highway"
const ROOM_TO_TURN := "Leave 2 tiles between a bay and a road for turning"
const ON_DRIVEWAY := "Car spaces go on a road"
const ON_LAND := "Car spaces go on the land, not the roadside"
const SPACE_ON_IT := "Take up the car space first"
const TAKE_UP_FIRST := "Take up the road first"
const FLOOR_PLANNED := "A floor's planned here"
const GRAVEL_FIRST := "Asphalt goes over a gravel road"
const IS_ASPHALT := "That's asphalt already"
const PARKED_THERE := "Someone's parked there"
const LONG_ONLY := "Big rigs is for long bays"
const NO_PALLET := "No room for a pallet"
# How wide a bay's painted lines are, across.
const DRAWN_WIDE := 1.7


static func is_bay(what: String) -> bool:
	return what in BAYS


static func is_road(what: String) -> bool:
	return what == DRIVEWAY or what == ASPHALT


static func is_car_park(what: String) -> bool:
	return is_road(what) or what == SPACE


# How long it is, along the way the car parks.
static func length_of(what: String) -> float:
	return float(Things.BUILDS[what].size.y)


static func is_on_strip(build: Dictionary) -> bool:
	return STRIP.encloses(Plot.area(build))


# Why something from the Parking tab can't go here, or "". The rest of what's in the way is checked as for anything else.
# moving is the build being moved, left out. strip is strip_of(state, moving), worked out once when checking many cells.
static func why_not_put(state: Dictionary, build: Dictionary, moving := 0, strip := {}, on := {}) -> String:
	var what: String = build.what
	var area := Plot.area(build)
	if is_bay(what):
		if area.position.y >= 0:
			return ROADSIDE_ONLY
		if area.end.y > 0:
			return NOT_BOTH
		if not STRIP.encloses(area):
			return Homestead.NOT_CLEAR
		var runs := crossings((strip if not strip.is_empty() else strip_of(state, moving)).columns)
		if runs.any(func(run: Vector2i) -> bool: return run.x < area.end.x + TURN_ROOM and run.y > area.position.x - TURN_ROOM):
			return ROOM_TO_TURN
		return ""
	var cells := Plot.cells_of(build)
	if what == ASPHALT and moving == 0:
		var under := roads_under(state, on.get(cells[0], []) if not on.is_empty() else state.builds.keys(), cells[0])
		if under.is_empty():
			return GRAVEL_FIRST
		if state.builds[under[0]].what == ASPHALT:
			return IS_ASPHALT
	elif is_road(what):
		var cell: Vector2i = cells[0]
		if STRIP.has_point(cell):
			return why_not_cross(strip if not strip.is_empty() else strip_of(state, moving), cell.x)
		if not Plot.is_land(cell):
			return Homestead.NOT_CLEAR
	elif what == SPACE:
		if not cells.all(Plot.is_land):
			return ON_LAND
		if not on.is_empty():
			for cell in cells:
				if not on.get(cell, []).any(func(id: int) -> bool: return id != moving and _is_paved(state.builds[id])):
					return ON_DRIVEWAY
		else:
			var paved := driveway_cells(state, moving)
			if not cells.all(func(cell: Vector2i) -> bool: return paved.has(cell)):
				return ON_DRIVEWAY
	for cell in cells:
		if _is_floor_planned(state, cell):
			return FLOOR_PLANNED
	return ""


static func _is_floor_planned(state: Dictionary, cell: Vector2i) -> bool:
	var plan: Dictionary = state.plans.get(Edges.of_cell(cell), {})
	return not plan.is_empty() and Things.PIECES[plan.what].is_floor


static func _is_paved(build: Dictionary) -> bool:
	return is_road(build.what) and build.get("left", 0) <= 0


# Which of these builds is the finished road on this tile, as a list of one, or none.
static func roads_under(state: Dictionary, ids: Array, cell: Vector2i) -> Array:
	return ids.filter(func(id: int) -> bool: return _is_paved(state.builds[id]) and Vector2i(state.builds[id].cell) == cell)


# {cell: true} for every finished road tile, leaving out build moving.
static func driveway_cells(state: Dictionary, moving := 0) -> Dictionary:
	var out := {}
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if id != moving and _is_paved(build):
			out[Vector2i(build.cell)] = true
	return out


# The strip as driveway and bays use it: {"columns": {x: true}} with driveway in either row (built, and planned too when
# plans), and "bays": each bay's columns as Vector2i(from, to), to not included. Build moving is left out.
static func strip_of(state: Dictionary, moving := 0, plans := true) -> Dictionary:
	var columns := {}
	var bays: Array[Vector2i] = []
	var ids: Array = state.builds.keys()
	var builds: Array = state.builds.values()
	for i in ids.size():
		var id: int = ids[i]
		var build: Dictionary = builds[i]
		if id == moving or not build.has("cell"):
			continue
		# Only what starts on the strip can be on it.
		var at: Vector2i = build.cell
		if at.y >= 0:
			continue
		if is_road(build.what) and STRIP.has_point(build.cell):
			columns[build.cell.x] = true
		elif is_bay(build.what) and is_on_strip(build):
			var area := Plot.area(build)
			bays.append(Vector2i(area.position.x, area.end.x))
	if plans:
		for one: Dictionary in state.wanted.values():
			if is_road(one.what) and STRIP.has_point(one.cell):
				columns[one.cell.x] = true
	return {"columns": columns, "bays": bays}


# The runs of these columns, left to right, as Vector2i(from, to), to not included.
static func crossings(columns: Dictionary) -> Array[Vector2i]:
	var xs := columns.keys()
	xs.sort()
	var out: Array[Vector2i] = []
	for x: int in xs:
		if not out.is_empty() and out[-1].y == x:
			out[-1].y = x + 1
		else:
			out.append(Vector2i(x, x + 1))
	return out


# Most tiles of driveway one drag lays.
const MOST_LAID := 300


# The tiles of a drag from one to the other: a line along whichever way is further (along x on a tie), or the whole
# rectangle. In tile order, none off the strip and the land, and [] when there'd be too many.
static func laid(from: Vector2i, to: Vector2i, is_area: bool) -> Array[Vector2i]:
	var low := Vector2i(mini(from.x, to.x), mini(from.y, to.y))
	var high := Vector2i(maxi(from.x, to.x), maxi(from.y, to.y))
	if not is_area:
		if high.x - low.x >= high.y - low.y:
			low.y = from.y
			high.y = from.y
		else:
			low.x = from.x
			high.x = from.x
	var out: Array[Vector2i] = []
	if (high.x - low.x + 1) * (high.y - low.y + 1) > MOST_LAID:
		return out
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			if LaneMap.GRID.has_point(Vector2i(x, y)):
				out.append(Vector2i(x, y))
	return out


# {cell: Array[int]}: every build's id under each of its tiles, or only those touching within, when given. For checking many
# tiles at once.
# by_cell for the whole land, kept on each PC until a build changes, so what placing asks every frame doesn't go over every
# tile of a car park.
static var _builds_version := 0
static var _index := {}


static func builds_changed() -> void:
	_builds_version += 1


static func index_of(state: Dictionary) -> Dictionary:
	if _index.is_empty() or _index.version != _builds_version or not is_same(_index.builds, state.builds):
		_index = {"version": _builds_version, "builds": state.builds, "on": by_cell(state)}
	return _index.on


static func by_cell(state: Dictionary, within := Rect2i()) -> Dictionary:
	var out := {}
	var is_all := within.size == Vector2i.ZERO
	# Nothing's bigger than a long bay, so anything starting further off than that can't touch.
	var near := within.grow(12)
	var ids: Array = state.builds.keys()
	var builds: Array = state.builds.values()
	for i in ids.size():
		var id: int = ids[i]
		var build: Dictionary = builds[i]
		if not is_all and not build.has("at"):
			var cell: Vector2i = build.cell
			if not near.has_point(cell) or not Plot.area(build).intersects(within):
				continue
		for cell in Plot.cells_of(build):
			if out.has(cell):
				out[cell].append(id)
			else:
				out[cell] = [id]
	return out


# Why driveway can't go in column x of the strip, or "".
static func why_not_cross(strip: Dictionary, x: int) -> String:
	var columns: Dictionary = strip.columns
	var from := x
	while columns.has(from - 1):
		from -= 1
	var to := x + 1
	while columns.has(to):
		to += 1
	if to - from > STRIP_MOST:
		return CROSS_ONLY
	# The run stops where the columns do, so any driveway this near belongs to another crossing.
	for near in range(from - RUNS_APART, from) + range(to, to + RUNS_APART):
		if columns.has(near):
			return KEEP_APART
	for bay: Vector2i in strip.bays:
		if bay.x < to + TURN_ROOM and bay.y > from - TURN_ROOM:
			return ROOM_TO_TURN
	return ""


# The columns where driveway crosses the strip, and TURN_ROOM either side, on the land's width. Nobody stops there. {x: true}
static func driveway_ends(state: Dictionary) -> Dictionary:
	var out := {}
	for run in crossings(strip_of(state, 0, false).columns):
		for x in range(maxi(run.x - TURN_ROOM, 0), mini(run.y + TURN_ROOM, Plot.SIZE.x)):
			out[x] = true
	return out


# Why this can't be taken up or moved as far as car parks go, or "": driveway with a car space on it stays.
static func why_not_lift(state: Dictionary, id: int) -> String:
	var build: Dictionary = state.builds[id]
	if not is_road(build.what):
		return ""
	for other: Dictionary in state.builds.values():
		if other.what == SPACE and Plot.area(other).has_point(build.cell):
			return SPACE_ON_IT
	return ""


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
			return kind in Traffic.DELIVERS
	return false


# The bays this kind of vehicle could park in, best first: smallest first, so cars leave long bays for the trucks. The
# delivery truck tries delivery bays before the rest.
static func usable(state: Dictionary, kind: String) -> Array[int]:
	var ids: Array[int] = []
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if _is_bay_up(build) and is_for(build, kind) and fits(build.what, kind):
			ids.append(id)
	ids.sort_custom(func(a: int, b: int) -> bool:
		var one: Array = _order(state.builds[a], kind) + [a]
		var other: Array = _order(state.builds[b], kind) + [b]
		return one < other)
	return ids


# A finished bay on the roadside.
static func _is_bay_up(build: Dictionary) -> bool:
	return is_bay(build.what) and build.get("left", 1) <= 0 and is_on_strip(build)


# Every finished bay on the roadside, whoever it's for, kept until a build's put up, moved, finished or taken down, which makes
# a new Zones index.
static var _bays_index: Variant = null
static var _bays_up := []


# Whether usable would find this kind of vehicle anything, without going through every build.
static func has_usable(state: Dictionary, kind: String) -> bool:
	var index := Zones.index(state)
	if not is_same(_bays_index, index):
		_bays_index = index
		_bays_up = []
		for id: int in state.builds:
			if state.builds[id].what in BAYS and _is_bay_up(state.builds[id]):
				_bays_up.append(id)
	return _bays_up.any(func(id): return is_for(state.builds[id], kind) and fits(state.builds[id].what, kind))


static func _order(build: Dictionary, kind: String) -> Array:
	return [0 if kind in Traffic.DELIVERS and setting(build) == "deliveries" else 1, length_of(build.what)]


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
# Ground like paths doesn't count, and neither do loose goods or the mailbox.
static func is_clear_behind(state: Dictionary, x: float, kind: String) -> bool:
	if is_over_a_bay(state, x, kind):
		return false
	var half: float = Traffic.LENGTHS[kind] / 2.0
	for build: Dictionary in state.builds.values():
		var what: String = build.what
		var group: String = Things.BUILDS[what].in
		if group != "Parking" and group != "Ground" and what != Mailbox.WHAT and not Things.is_loose(what) and not Tops.rides(build):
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
	if paths:
		out.merge(driveway_ends(state), true)
	if marks:
		out.merge(state.get("no_parking", {}), true)
		# Where Wal's cab is pulling in, waiting or pulling out again.
		out.merge(Taxi.keeps_clear(state), true)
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


# The same for where the line cars wait behind to leave is a Stop: {x: true}.
static func drop_bad_stop_lines(state: Dictionary) -> void:
	if not state.stop_lines is Dictionary:
		state.stop_lines = {}
	for x in state.stop_lines.keys():
		if not (x is int and x >= 0 and x < Plot.SIZE.x and state.stop_lines[x] is bool):
			state.stop_lines.erase(x)


# The plans for asphalt on this tile.
static func asphalt_plans(state: Dictionary, cell: Vector2i) -> Array:
	return state.wanted.keys().filter(func(id: int) -> bool: return state.wanted[id].what == ASPHALT and Vector2i(state.wanted[id].cell) == cell)


# Whether this kind could stop anywhere tonight, in a bay or on the strip, if it were empty.
static func has_room_for(state: Dictionary, kind: String) -> bool:
	return _has_room(_roadside(state), kind)


# Only what's by the road changes the count: a copy of the state with just that, so counting doesn't go over a whole car
# park for every spot. The road sign counts wherever it is, and so does anything placed anywhere.
static func _roadside(state: Dictionary) -> Dictionary:
	var near := {}
	var ids: Array = state.builds.keys()
	var builds: Array = state.builds.values()
	for i in ids.size():
		var build: Dictionary = builds[i]
		if build.what == "sign" or not build.has("cell") or build.cell.y < BEHIND_ROWS:
			near[ids[i]] = build
	var out := state.duplicate()
	out.builds = near
	return out


static func _has_room(state: Dictionary, kind: String) -> bool:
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
	if kind in Traffic.DELIVERS:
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


# How many cars can park by the road tonight: one in each bay a car could really get into, with the ones before it
# parked, and then as many on the strip as traffic would really fit, round the sign, keeping to the overflow rule once
# there are bays.
static func capacity(state: Dictionary) -> int:
	return _count(_roadside(state))


# How many cars can park tonight, the phone's count: the roadside, and every car space cars can drive into and back out of.
static func tonight(state: Dictionary) -> int:
	return capacity(state) + Traffic.routable_spaces(LaneMap.of(state))


static func _count(state: Dictionary) -> int:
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


# The finished sign drivers read first: the furthest along the road, since they come from that end. Or where everyone first
# came in.
static func _sign_x(state: Dictionary) -> float:
	var out := Plot.START.x
	var found := false
	for build: Dictionary in state.builds.values():
		if build.what == "sign" and build.get("left", 1) <= 0:
			var at := Plot.middle(Plot.area(build)).x
			if not found or at > out:
				out = at
				found = true
	return out


# "Parks 6 (was 10)", for while a bay or something near the road is being placed. id is the build being moved, if it's up
# already. What's being placed has no left yet, so it's counted as finished.
static func count_words(state: Dictionary, build: Dictionary, id := 0) -> String:
	return count_change(state, with_builds(state, [build], id))


static func count_change(was: Dictionary, now: Dictionary) -> String:
	var before := capacity(was)
	var after := capacity(now)
	return "Parks %d" % after if after == before else "Parks %d (was %d)" % [after, before]


const BIG_RIGS_NOWHERE := "Big rigs: nowhere to stop"


# Whether these builds would leave the big rigs nowhere at all to stop.
static func big_rig_words(was: Dictionary, now: Dictionary) -> String:
	return BIG_RIGS_NOWHERE if has_room_for(was, "semi") and not has_room_for(now, "semi") else ""


# A copy of the state with these builds in, finished: the first as build moving when it isn't 0, the rest as new.
static func with_builds(state: Dictionary, builds: Array, moving := 0) -> Dictionary:
	var out := state.duplicate()
	out.builds = state.builds.duplicate()
	var next := -1
	for i in builds.size():
		var build: Dictionary = builds[i]
		if i == 0 and moving != 0:
			out.builds[moving] = build.merged({"left": 0}, true)
		else:
			out.builds[next] = build.merged({"left": 0}, true)
			next -= 1
	return out
