class_name Townsfolk
extends RefCounted

# Tallowwood's own eight people, who walk its main street from morning till the shops shut. They're for life and look only.
# Where each one is comes from the day, its weather and the shared clock and nothing else, so every PC draws the same street, and
# nothing about them is sent or saved. Everything here's in the town's own cells.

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
# Where they stop on the north footpath to chat or look about: at the kerb, between the verandahs' posts, where no sign hides
# their heads and whoever's walking along goes by behind them.
const NORTH_STOPS := 17.8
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
# How far from the wall they look in a window.
const WINDOW_Y := 16.7
# Where someone browses in each shop: clear of its door and of the row in front of every display, facing one.
const BROWSE := {
	"lornas": {"at": Vector2(20.5, 13.5), "facing": -PI / 2.0},
	"berts": {"at": Vector2(32.5, 13.2), "facing": -PI / 2.0},
	"rays": {"at": Vector2(42.5, 13.5), "facing": -PI / 2.0},
	"cols": {"at": Vector2(6.5, 13.5), "facing": -PI / 2.0},
	"dots": {"at": Vector2(54.7, 13.6), "facing": -PI / 2.0},
}
# Where the second of a pair walks, off the first: always the same way, so a corner never makes them jump. It's to the left of
# them from where the town's first seen (Main.TOWN_TURN), so neither hides the other, and near enough to the kerb that the
# verandahs' signs don't hide their head. When they stop the second's to the west too, so they never step through each other.
const FOLLOWS := Vector2(-0.42, -0.16)
# How far apart two people chatting stand.
const CHAT_APART := 0.8
# How near anything solid they ever go, from their middle.
const CLEAR := 0.25
# Nobody stops this near where friends get out of the cab, or this near the cab or a shopkeeper.
const OFF_ARRIVES := 0.8
const OFF_OTHERS := 1.0

# What each does next, by a draw from 0 to 1, and how often a stroll ends with a stop to look about.
const LIKES := {
	"single": {"window": 0.35, "browse": 0.25, "stroll": 0.3, "away": 0.1},
	"pair": {"stroll": 0.35, "chat": 0.3, "bench": 0.2, "away": 0.15},
	"sitter": {"chair": 0.8, "stroll": 0.2},
}
const STOPS_TO_LOOK := 0.3
# What they do next while it's raining: only what's under cover. Whoever shelters waits under a verandah and watches the rain, and
# a pair may have a chat there instead. The sitter waits it out in one place for as long as they'd sit.
const RAIN_LIKES := {
	"single": {"window": 0.35, "browse": 0.3, "shelter": 0.35},
	"pair": {"shelter": 0.6, "shelter_chat": 0.4},
	"sitter": {"wait_out": 1.0},
}
# How long each stop is, in real seconds.
const STAYS := {
	"window": Vector2(4, 12), "browse": Vector2(8, 20), "look": Vector2(1.5, 4), "chat": Vector2(8, 25), "bench": Vector2(20, 60),
	"chair": Vector2(60, 180), "away": Vector2(20, 90),
	"shelter": Vector2(10, 40), "shelter_chat": Vector2(10, 40), "wait_out": Vector2(60, 180),
}
# They set out within half an hour of this, in hours of the day.
const FROM := 8.0
const SETS_OUT_WITHIN := 0.5
# A stroll goes anywhere between these along the street. From LATE, one on the south side keeps to the end by the crossing, so
# nobody has the whole street to walk just as the shops shut.
const STROLLS := Vector2(4.0, 60.0)
const LATE := 15.0
const LATE_SOUTH := 20.0
# How far along they look for a clear spot at a time.
const ALONG := 0.5
# How far apart the places to wait out the rain are, at least: room for a pair, and a gap before whoever's next.
const SHELTERS_APART := 2.0
# How far either way they turn, looking about.
const LOOKS_ROUND := PI / 3.0
# And watching the rain.
const WATCHES_ROUND := PI / 6.0
# How long it takes to step into a stop, and out of it again, in game hours.
const SETTLE := 0.5 / Day.SECONDS_AN_HOUR

# These never change, so they're worked out once.
static var _windows: Array[Vector2] = []
static var _shelters: Array[Vector2] = []
# The cells the rain doesn't reach: the shops, and under the verandahs.
static var _covered := {}
# The cells nobody may stand on, and the cab at the rank.
static var _kept_clear := {}
static var _rank: Box = null
static var _keepers: Array[Vector2] = []
# {cell: [[Box, round]]} of the posts, poles, seats, gums and the rest that someone there could be too near.
static var _things := {}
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


# Added to the line along each footpath and to the crossing, so no two walk quite the same one there.
static func lane_of(who: int) -> float:
	return -0.1 + 0.2 * who / (HOW_MANY - 1.0)


# Where they stand out the back, behind the building west of a side lane, each in a place of their own.
static func away_spot(who: int, lane: int) -> Vector2:
	return Vector2(SIDE_LANES[lane] - 2.2 - CHAT_APART * who, AWAY_Y)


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
	out.assign(_dealt(windows(), who, day, SINGLES))
	return out


# And the shops they go into.
static func shops_of(who: int, day: int) -> Array[String]:
	var out: Array[String] = []
	out.assign(_dealt(Town.SHOPS.keys(), who, day, SINGLES))
	return out


# Where someone can wait out the rain under the verandahs, with room beside them for the other of a pair, from west to east.
static func shelters() -> Array[Vector2]:
	if _shelters.is_empty():
		var beside := Vector2(-CHAT_APART, 0.0)
		var at := Vector2(0.0, NORTH_STOPS)
		while at.x < Town.SIZE.x:
			if is_covered(at) and is_covered(at + beside) and _can_stop(at, beside):
				_shelters.append(at)
				at.x += SHELTERS_APART
			else:
				at.x += ALONG
	return _shelters


# The ones that are someone's that day, a pair's by their leader. They're dealt out so nobody waits where another is.
static func shelters_of(lead: int, day: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	out.assign(_dealt(shelters(), lead, day, PAIRS.keys() + SINGLES + [SITTER]))
	return out


# Whether the rain doesn't reach someone here.
static func is_covered(at: Vector2) -> bool:
	if _covered.is_empty():
		var roofs: Array[Rect2i] = Town.street().verandahs
		for shop: String in Town.SHOPS:
			roofs.append(Town.SHOPS[shop].rect)
		for rect in roofs:
			for x in range(rect.position.x, rect.end.x):
				for y in range(rect.position.y, rect.end.y):
					_covered[Vector2i(x, y)] = true
	return _covered.has(Vector2i(at.floor()))


static func _dealt(all: Array, who: int, day: int, among: Array) -> Array:
	var turn := among.find(who)
	if turn < 0:
		return []
	var many := among.size()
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
	var spots: Array[Vector2] = []
	for lane in SIDE_LANES.size():
		spots.append(away_spot(who, lane))
	return _nearest(who, at, spots)


# The spot that's the shortest walk from here.
static func _nearest(who: int, at: Vector2, spots: Array[Vector2]) -> Vector2:
	var best := spots[0]
	var least := INF
	for spot in spots:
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


# How fast they walk, this many real seconds after FROM. It's never under least_speed_of.
static func speed_of(who: int, walked: float) -> float:
	return _own_speed(who) * Moving.drift(id_of(who), walked)


# Everything they do in a day, one leg after another: {doing, way, starts, ends, facing, high, from, with}.
# - doing is "walk", "stand", "sit" or "away". Only the first leg and the last are away: out the back in the day, they're
#   standing there.
# - way is where they walk, or just the spot they stop at. from is where the walk there left them.
# - starts and ends are hours of the day. high is how high they sit, or -1.
# - with is where the follower of a pair stops, out the back too: {at, facing, high, from}. It's {} on a walk, and for anyone
#   on their own.
# A follower's legs are their leader's. number is the save's, for the day's weather, forced is from Weather.forced_in, and began from Seasons.began. The same
# person, day and weather always give the same legs, whoever works them out.
# Each choice goes by the weather as it's made, never by what's coming, so if the host changes the weather partway through a day,
# everything up to then stays as it was. Only their last change of the day is kept, so a second one can put people somewhere else.
static func day_of(who: int, day: int, number: int, forced: Variant = null, began := Seasons.NEVER) -> Array[Dictionary]:
	var lead := lead_of(who)
	var role := role_of(lead)
	var rains := Weather.rains(number, day, forced, began)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([id_of(lead), day, "day"])
	var first := _stop("away", lead, day, 0.0, Vector2.ZERO, 1.0, luck)
	first.merge({"doing": "away", "starts": 0.0, "ends": FROM + luck.randf_range(0.0, SETS_OUT_WITHIN)}, true)
	var legs: Array[Dictionary] = [first]
	var at: Vector2 = first.from
	var was := "away"
	# Which way along the street they last went.
	var going := 1.0
	while true:
		var now: float = legs[-1].ends
		var likes: Dictionary = (RAIN_LIKES if _next_rain(rains, now) == now else LIKES)[role]
		var pick := Kinds.weighted(likes, luck.randf())
		if pick == "browse" and not Town.is_open(now):
			pick = "window"
		elif pick == "stroll" and luck.randf() < STOPS_TO_LOOK:
			pick = "look"
		elif pick == "bench" and now >= LATE and at.y < MIDDLE:
			# It's a long way round to a bench and home again. Late in the day that mostly wouldn't fit, and what doesn't fit ends
			# their day, so they'd be home early. They have a chat on this side instead.
			pick = "chat"
		var stop := _stop(pick, lead, day, now, at, going, luck)
		var stays: Vector2 = STAYS.get(pick, Vector2.ZERO)
		var stay := luck.randf_range(stays.x, stays.y) / Day.SECONDS_AN_HOUR
		var walk := _walk(lead, at, stop.from, now)
		# They only start what they can finish and still be home by the time the shops shut, and a longer stay's cut short for it.
		var leaves_by := Town.SHUTS - home_hours(lead, stop.from)
		if walk.ends + stays.x / Day.SECONDS_AN_HOUR > leaves_by:
			break
		stay = minf(stay, leaves_by - walk.ends)
		if not (is_covered(stop.way[0]) and (stop.with.is_empty() or is_covered(stop.with.at))):
			# Rain gets them up, and if it's raining by the time they're there, they don't stop at all.
			var rain := _next_rain(rains, walk.ends)
			stay = 0.0 if rain == walk.ends else minf(stay, rain + SETTLE - walk.ends)
		if pick == was and stop.from == at:
			# They're there already, so they just stay on.
			legs[-1].ends += stay
			continue
		if walk.ends > now:
			legs.append(walk)
		if stay > 0.0:
			stop.starts = walk.ends
			stop.ends = walk.ends + stay
			legs.append(stop)
		if stop.from.x != at.x:
			going = signf(stop.from.x - at.x)
		at = stop.from
		was = pick
	if at.y < BACKS and legs[-1].doing != "walk":
		# Out the back already, so that was their last stop.
		legs[-1].merge({"doing": "away", "ends": 24.0}, true)
		return legs
	var home := home_of(lead, at)
	if home != at:
		legs.append(_walk(lead, at, home, legs[-1].ends))
	var last := _out_back(lead, home, luck)
	last.merge({"doing": "away", "starts": legs[-1].ends, "ends": 24.0}, true)
	legs.append(last)
	return legs


# The hour rain's next seen falling, from this one on: this one if it's raining now, or INF if there's no more that day.
static func _next_rain(rains: Array[Dictionary], hour: float) -> float:
	for rain in rains:
		if hour < rain.to:
			return maxf(rain.from, hour)
	return INF


# Where they are at that hour of a day_of, and what they look like they're doing: {at, facing, high, is_away, is_walking}.
static func pose(who: int, legs: Array, hour: float) -> Dictionary:
	# The last leg that's started.
	var low := 0
	var high := legs.size() - 1
	while low < high:
		var middle := (low + high + 1) / 2
		if legs[middle].starts <= hour:
			low = middle
		else:
			high = middle - 1
	var leg: Dictionary = legs[low]
	var is_behind := lead_of(who) != who
	var out := {"at": leg.way[0], "facing": leg.facing, "high": -1.0, "is_away": leg.doing == "away", "is_walking": leg.doing == "walk"}
	if out.is_walking:
		var left := length_of(leg.way) * clampf(inverse_lerp(leg.starts, leg.ends, hour), 0.0, 1.0)
		for i in range(1, leg.way.size()):
			var piece: Vector2 = leg.way[i] - leg.way[i - 1]
			out.at = leg.way[i - 1] + piece.limit_length(left)
			out.facing = piece.angle()
			left -= piece.length()
			if left <= 0.0:
				break
		if is_behind:
			out.at += FOLLOWS
		return out
	var stop: Dictionary = leg.with if is_behind else {"at": leg.way[0], "facing": leg.facing, "high": leg.high, "from": leg.from}
	# How much of the step into it they've done, or have left of the step out.
	var since: float = (hour - leg.starts) / SETTLE
	var until: float = (leg.ends - hour) / SETTLE
	out.at = stop.from.lerp(stop.at, clampf(minf(since, until), 0.0, 1.0))
	out.facing = stop.facing
	# They sit down once they're half way to the seat, and stand up before they leave it.
	if since >= 0.5 and until >= 1.0:
		out.high = stop.high
	return out


static func _walk(lead: int, from: Vector2, to: Vector2, starts: float) -> Dictionary:
	var along := way(lead, from, to)
	var walked := (starts - FROM) * Day.SECONDS_AN_HOUR
	var speed := speed_of(lead, walked)
	if PAIRS.has(lead):
		speed = minf(speed, speed_of(PAIRS[lead], walked))
	return {"doing": "walk", "way": along, "starts": starts, "ends": starts + length_of(along) / speed / Day.SECONDS_AN_HOUR,
		"facing": 0.0, "high": -1.0, "from": from, "with": {}}


# Someone's next stop, as a leg with no times yet, from where they are and which way they were going.
static func _stop(pick: String, lead: int, day: int, now: float, at: Vector2, going: float, luck: RandomNumberGenerator) -> Dictionary:
	# A pair stop side by side, along the street.
	var beside := Vector2(-CHAT_APART, 0.0) if PAIRS.has(lead) else Vector2.ZERO
	match pick:
		"window":
			var mine := windows_of(lead, day)
			return _stand(lead, mine[luck.randi() % mine.size()], -PI / 2.0)
		"browse":
			var mine := shops_of(lead, day)
			var spot: Dictionary = BROWSE[mine[luck.randi() % mine.size()]]
			return _stand(lead, spot.at, spot.facing)
		"stroll", "look":
			# Along the footpath they're on, looking over the road if they stop.
			var is_north := at.y < MIDDLE
			var y := NORTH_STOPS if is_north and pick == "look" else line_y(lead, at)
			var to := Vector2(luck.randf_range(STROLLS.x, STROLLS.y if is_north or now < LATE else LATE_SOUTH), y)
			to = _clear_along(to, -1.0 if to.x < at.x else 1.0, beside)
			var over := PI / 2.0 if is_north else -PI / 2.0
			var facing := over + luck.randf_range(-LOOKS_ROUND, LOOKS_ROUND)
			return _stand(lead, to, facing, beside, over + luck.randf_range(-LOOKS_ROUND, LOOKS_ROUND))
		"chat":
			# On the footpath they're on, by where they come out to it.
			var spot := to_line(lead, at)[-1]
			if spot.y < MIDDLE:
				spot.y = NORTH_STOPS
			return _stand(lead, _clear_along(spot, going, beside), PI, beside, 0.0)
		"bench":
			return _sit(bench_of(lead, day), true)
		"chair":
			return _sit(Town.on_show("camp_chair"), false)
		"shelter", "shelter_chat", "wait_out":
			var spot := _shelter(lead, day, at, luck)
			if pick == "shelter_chat":
				return _stand(lead, spot, PI, beside, 0.0)
			var over := PI / 2.0
			return _stand(lead, spot, over + luck.randf_range(-WATCHES_ROUND, WATCHES_ROUND), beside,
				over + luck.randf_range(-WATCHES_ROUND, WATCHES_ROUND))
	return _out_back(lead, away_spot(lead, luck.randi() % SIDE_LANES.size()), luck)


# Where they wait out the rain next: the nearest of their places if they're coming in out of it, or else any
# of them, the one they're at included.
static func _shelter(lead: int, day: int, at: Vector2, luck: RandomNumberGenerator) -> Vector2:
	var mine := shelters_of(lead, day)
	return mine[luck.randi() % mine.size()] if is_covered(at) else _nearest(lead, at, mine)


# Out the back: a pair chat there, and anyone else has a look at the hills.
static func _out_back(lead: int, at: Vector2, luck: RandomNumberGenerator) -> Dictionary:
	var facing := PI if PAIRS.has(lead) else -PI / 2.0 + luck.randf_range(-LOOKS_ROUND, LOOKS_ROUND)
	return _stand(lead, at, facing, Vector2(-CHAT_APART, 0.0), 0.0)


# beside is where a pair's follower stands, off their leader.
static func _stand(lead: int, at: Vector2, facing: float, beside := Vector2.ZERO, their_facing := 0.0) -> Dictionary:
	var with := {"at": at + beside, "facing": their_facing, "high": -1.0, "from": at + FOLLOWS} if PAIRS.has(lead) else {}
	return {"doing": "stand", "way": [at] as Array[Vector2], "facing": facing, "high": -1.0, "from": at, "with": with}


static func _sit(build: int, is_pair: bool) -> Dictionary:
	var seat := seat_spot(build, 1 if is_pair else 0)
	var with := {}
	if is_pair:
		with = seat_spot(build, 0)
		with.erase("stand")
		with.from = seat.stand + FOLLOWS
	return {"doing": "sit", "way": [seat.at] as Array[Vector2], "facing": seat.facing, "high": seat.high, "from": seat.stand, "with": with}


# The nearest spot along the footpath where they and whoever's beside them can stop: on the way they're going, or else back.
static func _clear_along(from: Vector2, going: float, beside: Vector2) -> Vector2:
	for step: float in [going * ALONG, -going * ALONG]:
		var at := from
		while at.x >= STROLLS.x and at.x <= STROLLS.y:
			if _can_stop(at, beside):
				return at
			at.x += step
	return from


# Whether they and whoever's beside them can stop here, with nothing between them.
static func _can_stop(at: Vector2, beside: Vector2) -> bool:
	var parts := [0.0] if beside == Vector2.ZERO else [0.0, 0.5, 1.0]
	return parts.all(func(part: float) -> bool: return _is_clear_of_things(at + beside * part) and is_clear_to_stand(at + beside * part))


# Whether a spot's CLEAR of every post, pole, seat and gum.
static func _is_clear_of_things(at: Vector2) -> bool:
	if _things.is_empty():
		var blocked := Town.blocked()
		var bodies: Array = blocked.boxes.values().map(func(box: Box) -> Array: return [box, 0.0])
		for cell: Vector2i in blocked.grown:
			bodies.append(WildBody.of(cell, blocked.grown[cell]))
		for body: Array in bodies:
			for cell in body[0].around(1):
				_things.get_or_add(cell, []).append(body)
	return _things.get(Vector2i(at.floor()), []).all(func(body: Array) -> bool: return body[0].far_from(at) >= CLEAR + body[1])
