class_name Townsfolk
extends RefCounted

# Tallowwood's own eight people, who walk its main street from morning till the shops shut. They're for life and look only.
# Where each one is comes from the day and the shared clock and nothing else, so every PC draws the same street, and nothing
# about them is sent or saved. Everything here's in the town's own cells.

const HOW_MANY := 8
# The first is numbered this, and the rest count down from it. Negative, so none is ever a driver's or a crew's, as those count
# up from 1. Counting down from -1,000,000, these are the first eight in a row with four Male and four Female, at least two of
# them older, the sitter among those, and nobody the double of another or of a shopkeeper.
const ID_FROM := -1000031
const KINDS: Array[String] = ["local", "local", "local", "local", "local", "farmer", "farmer", "local"]
# Who walks with whom, the leader first: a couple, and two mates.
const PAIRS := {0: 1, 2: 3}
# These three look in the windows and the shops.
const SINGLES: Array[int] = [4, 5, 6]
# This one spends most of the day in the camp chair across from Col's.
const SITTER := 7

# The lines they walk along each footpath. The north one's as near the kerb as the verandahs' posts allow, as the painted signs
# hide the heads of anyone further in.
const NORTH_WALK := 17.45
const SOUTH_WALK := 24.6
# Either side of this is the north or the south of the street.
const MIDDLE := 21.0
# Where they cross the road: past the west end of town, clear of anywhere a cab's in sight.
const CROSSINGS: Array[float] = [-7.0]
# The middles of the gaps between the shops, which they go up to get out the back.
const SIDE_LANES: Array[float] = [17.0, 27.0, 39.0, 49.0]
# Out the back they stand along this line, clear of the shops' back walls, and walk along BACK_WALK, clear of whoever's
# standing there. Everything north of BACKS is out the back.
const AWAY_Y := 6.5
const BACK_WALK := 5.8
const BACKS := 7.0
# Whose place is how far along out the back, so two never stand in one, and a leader's just west of their follower.
const SLOTS := [1, 0, 3, 2, 4, 5, 6, 7]
# How far from the wall they look in a window.
const WINDOW_Y := 16.7
# Where someone browses in each shop: clear of its door and of the row in front of every display, facing one.
const BROWSE := {
	"lornas": {"at": Vector2(20.5, 13.5), "facing": -PI / 2.0},
	"berts": {"at": Vector2(30.5, 12.5), "facing": -PI / 2.0},
	"rays": {"at": Vector2(42.5, 13.5), "facing": -PI / 2.0},
	"cols": {"at": Vector2(6.5, 13.5), "facing": -PI / 2.0},
	"dots": {"at": Vector2(52.5, 13.5), "facing": -PI / 2.0},
}
# Where the second of a pair walks, off the first: always the same way, so a corner never makes them jump.
const FOLLOWS := Vector2(0.32, -0.32)
# How far apart two people chatting stand.
const CHAT_APART := 0.8
# How near anything solid they ever go, from their middle.
const CLEAR := 0.25
# Nobody stops this near where friends get out of the cab, or this near the cab or a shopkeeper.
const OFF_ARRIVES := 0.8
const OFF_OTHERS := 1.0

# These never change, so they're worked out once.
static var _windows: Array[Vector2] = []
# The cells nobody may stand on, and the cab at the rank.
static var _kept_clear := {}
static var _rank: Box = null
static var _keepers: Array[Vector2] = []
# {who: their own speed}
static var _speeds := {}


static func id_of(who: int) -> int:
	return ID_FROM - who


static func kind_of(who: int) -> String:
	return KINDS[who]


static func look_of(who: int) -> Dictionary:
	return Kinds.look_of(id_of(who), kind_of(who))


# The one a follower goes with, or else themselves.
static func lead_of(who: int) -> int:
	var lead: Variant = PAIRS.find_key(who)
	return who if lead == null else lead


static func role_of(who: int) -> String:
	if who == SITTER:
		return "sitter"
	return "single" if who in SINGLES else "pair"


# Added to every line they walk, so no two walk the same one.
static func lane_of(who: int) -> float:
	return -0.1 + 0.2 * who / (HOW_MANY - 1.0)


# Where they stand out the back, behind the building west of a side lane.
static func away_spot(who: int, lane: int) -> Vector2:
	return Vector2(SIDE_LANES[lane] - 2.2 - CHAT_APART * SLOTS[who], AWAY_Y)


# Where someone can stand to look in each window along the shops, from west to east.
static func windows() -> Array[Vector2]:
	if _windows.is_empty():
		var fronts := []
		for shop: String in Town.SHOPS:
			fronts.append([Town.SHOPS[shop].rect, Town.DOORS[shop]])
		for facade in Town.FACADES:
			fronts.append([facade.rect, -1])
		for front in fronts:
			for x in range(front[0].position.x + 1, front[0].end.x - 1):
				var at := Vector2(x + 0.5, WINDOW_Y)
				if x != front[1] and is_clear_to_stand(at):
					_windows.append(at)
		_windows.sort()
	return _windows


# The windows a single looks in that day. All of them are dealt out afresh each day, a third each.
static func windows_of(who: int, day: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.assign(_dealt(windows(), who, day))
	return out


# And the shops they go into.
static func shops_of(who: int, day: int) -> Array[String]:
	var out: Array[String] = []
	out.assign(_dealt(Town.SHOPS.keys(), who, day))
	return out


static func _dealt(all: Array, who: int, day: int) -> Array:
	var turn := SINGLES.find(who)
	if turn < 0:
		return []
	var many := SINGLES.size()
	return range(all.size()).filter(func(i: int) -> bool: return i % many == (turn + day) % many).map(func(i: int) -> Variant: return all[i])


# Whether someone can stop here without being in anyone's way: not in a doorway or in front of a display, and not near where
# friends get out of the cab, the cab itself or a shopkeeper.
static func is_clear_to_stand(at: Vector2) -> bool:
	if _rank == null:
		_rank = Taxi.rank_box()
		var builds: Dictionary = Town.layout().builds
		for shop: String in Town.SHOPS:
			_keepers.append(Town.keeper_spot(shop))
			for y in [15, 16, 17]:
				_kept_clear[Vector2i(Town.DOORS[shop], y)] = true
			for id in Town.displays(shop):
				for cell in Town.front_cells(builds[id]):
					_kept_clear[cell] = true
	return (not _kept_clear.has(Vector2i(at.floor()))
			and Town.ARRIVES.all(func(spot: Vector2) -> bool: return spot.distance_to(at) >= OFF_ARRIVES)
			and _rank.far_from(Town.to_sim(at)) >= OFF_OTHERS
			and _keepers.all(func(spot: Vector2) -> bool: return spot.distance_to(at) >= OFF_OTHERS))


# The build of one of the town's benches.
static func bench(i: int) -> int:
	var builds: Dictionary = Town.layout().builds
	for id: int in builds:
		if builds[id].what == "bench" and builds[id].cell == Town.BENCHES[i]:
			return id
	return -1


# The bench a pair sits on that day. They swap every day.
static func bench_of(lead: int, day: int) -> int:
	return bench((day + PAIRS.keys().find(lead)) % Town.BENCHES.size())


# A place on a seat in town, as Rest.seats has the stop's: {at, facing, high, stand}. stand is where they stand before sitting.
static func seat_spot(build: int, place: int) -> Dictionary:
	var one: Dictionary = Town.layout().builds[build]
	var seat := Plot.seat(one, place, false)
	var sits: Array = Rest.SITS[one.what]
	seat.at += Vector2.from_angle(seat.facing) * sits[1]
	return {"at": seat.at, "facing": seat.facing, "high": sits[0], "stand": Plot.off_seat(one, seat, Rest.IN_FRONT)}


# The line they walk on a spot's side of the street.
static func line_y(who: int, at: Vector2) -> float:
	return (NORTH_WALK if at.y < MIDDLE else SOUTH_WALK) + lane_of(who)


# From where they've stopped out to the line they walk along.
static func to_line(who: int, at: Vector2) -> Array[Vector2]:
	var line := line_y(who, at)
	if at.y < BACKS:
		# The next side lane to the east.
		var lane: float = SIDE_LANES[SIDE_LANES.bsearch(at.x)]
		return [at, Vector2(at.x, BACK_WALK), Vector2(lane, BACK_WALK), Vector2(lane, line)]
	var shop := Town.shop_at(at)
	if shop != "":
		var door: float = Town.DOORS[shop] + 0.5
		return [at, Vector2(door, 15.5), Vector2(door, 16.5), Vector2(door, line)]
	if absf(at.y - line) < 0.01:
		return [at]
	return [at, Vector2(at.x, line)]


# The way they walk from one stop to another: out to the footpath, round by the crossing if it's over the road, and in again.
static func way(who: int, from: Vector2, to: Vector2) -> Array[Vector2]:
	if from == to:
		return [from]
	var all := to_line(who, from)
	if (from.y < MIDDLE) != (to.y < MIDDLE):
		var x := CROSSINGS[0] + lane_of(who)
		all.append(Vector2(x, line_y(who, from)))
		all.append(Vector2(x, line_y(who, to)))
	var back := to_line(who, to)
	back.reverse()
	all.append_array(back)
	var out: Array[Vector2] = []
	for at in all:
		if out.is_empty() or at != out[-1]:
			out.append(at)
	return out


static func length_of(way: Array) -> float:
	var out := 0.0
	for i in range(1, way.size()):
		out += way[i - 1].distance_to(way[i])
	return out


# The spot out the back that's the shortest walk from here. That's where they go when they're done for the day.
static func home_of(who: int, at: Vector2) -> Vector2:
	var best := away_spot(who, 0)
	var least := INF
	for lane in SIDE_LANES.size():
		var spot := away_spot(who, lane)
		var far := length_of(way(who, at, spot))
		if far < least:
			least = far
			best = spot
	return best


# Their own speed, before it wanders, in cells a second.
static func _own_speed(who: int) -> float:
	if not _speeds.has(who):
		_speeds[who] = Moving.speed_of(id_of(who), kind_of(who))
	return _speeds[who]


# The slowest they ever go, in cells a second. A pair goes at the pace of the slower of the two.
static func least_speed_of(who: int) -> float:
	var lead := lead_of(who)
	var speed := _own_speed(lead)
	if PAIRS.has(lead):
		speed = minf(speed, _own_speed(PAIRS[lead]))
	return speed * (1.0 - Moving.DRIFT)


# How many game hours the walk home could take them from here, at their slowest.
static func home_hours(who: int, at: Vector2) -> float:
	return length_of(way(who, at, home_of(who, at))) / least_speed_of(who) / Day.SECONDS_AN_HOUR
