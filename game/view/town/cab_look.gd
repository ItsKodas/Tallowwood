class_name CabLook
extends Node3D

# Wal's cab: a cream sedan with a darker stripe down its sides and a roof light reading TAXI in the game's letters. No firm's
# livery, no real brand. Each PC draws it from state.taxi (see poses), at road speed and never faster: pulling up at the stand
# at the stop and waiting there, driving off up the highway with whoever's in it, pulling in along the main street to the rank
# in the middle of town, or along the track to the mine's yard, and parked at the rank there while anyone is. It's never traffic, so it can't take a spot or block a
# car. Main has two, for the times two cabs are in sight at once.

const CREAM := Color("f2d0a2")
const STRIPE := Color("b45f28")
const ROOF_LIGHT := Color("fff3c4")
const ROOF_WORDS := Color("2a2438")
const TAXI_WORDS := "TAXI"
# As big as a car on the road, and about this high to the top of the roof light.
const SCALE := Highway.SCALE
const HIGH := 1.4
# Arriving, it's in sight for its last IN_SIGHT real seconds, so it's there through the riders' fade back in, coming at the
# road's speed and slowing all the way to a stop. At the stop it comes with the traffic, nose first: in the near lane from
# FROM_X, then from PULLS_OFF easing off the road, on the verge by ON_THE_VERGE, and stopped at the stand. It's never traffic,
# so cars can't see it: if one's in the near lane within CLEAR_BEHIND of where it would start, or over its path, as it comes
# into sight, it keeps off the lane, from VERGE_FROM, already partly onto the verge. In town it comes TOWN_FROM along the
# street to the rank. Those are for the stand and the rank; a cab that stops BEHIND another has them all moved back with it.
const IN_SIGHT := RideView.PULLS_IN + RideView.FADES
const FROM_X := Taxi.STAND.x + Traffic.CRUISE * IN_SIGHT / 2.0
const PULLS_OFF := 0.0
const ON_THE_VERGE := Taxi.STAND.x + 1.5
const VERGE_FROM := Vector2(-2.0, Plot.NEAR_LANE + (Taxi.STAND.y - Plot.NEAR_LANE) * 0.6)
const CLEAR_BEHIND := 8.0
const TOWN_FROM := 16.0
# How far either side of the near lane's middle a car is in the cab's way, with room for one keeping left for a turn, and
# a car's length past the stand.
const LANE_HALF := 1.2
const CLEAR_AHEAD := 2.5
# Leaving, it's up to the road's speed over SPEEDS_UP real seconds and holds it. At the stop it pulls out onto the land side
# of the near lane (Plot.TURNS_FROM) over PULLS_OUT along, as a car does (Traffic.TURNS_OUT), if the lane's clear as it sets
# off, or else keeps to the verge. It's drawn until it's out of sight, west of GONE_AT_STOP or GONE_ALONG from the rank, but
# never before the riders' view has gone black.
const SPEEDS_UP := 1.5
const PULLS_OUT := 6.0
# Setting off it's slow, so only a car close behind can catch it up before it's at the road's speed: within CLEAR_BEHIND of the
# land's west end, which covers one setting off from behind the stand too.
const SETS_OFF_FROM := 0.0
const GONE_AT_STOP := -30.0
const GONE_ALONG := 35.0
const SEEN_GOING := RideView.DRIVES_OFF + RideView.FADES
# One that comes into sight to find the stand or the rank taken, by a cab waiting, dropping off or standing there, or heading
# there and getting there first, stops this far behind, and eases up over EASES_UP real seconds once it's clear. In town it's
# TOWN_BEHIND, room to swing out past the cab at the rank if that one stays. A cab home stands at the stand STANDS real
# seconds after dropping everyone off, and drives on.
const BEHIND := 3.5
const TOWN_BEHIND := 5.0
const EASES_UP := 2.0
const STANDS := 1.5
# A cab at the stand only counts as there for one arriving if it sets off less than clears() before that gets there: the
# closest they come, the one easing in and the other speeding up, is then still a cab's length, with CLEARS_MARGIN to spare.
const CLEARS_MARGIN := 0.27
# A cab that drives on with nobody gone ahead of it swings out this far into the street over SWINGS_OVER along, nose first,
# past the one at the rank.
const SWINGS := 2.0
const SWINGS_OVER := 2.0
# The cab at the rank pulls in over the cab home's last seconds at the stand, from as far along as that takes at road speed.
const PARKS_IN := Taxi.DROPS_OFF * Day.SECONDS_AN_HOUR
# What the view decided about a cab is forgotten this long after it, in game hours, once that cab's long gone.
const FORGETS_AFTER := 0.5
# Its wheels, along it, as the station wagon's.
const WHEELS := [0.58, -0.58]
const WHEEL := 0.17

var _wheels: Array[MeshInstance3D] = []
# Which cab this is drawing, as its pose's id, or "".
var drawing := ""
var _rolled := 0.0
var _was: Variant = null


func _init() -> void:
	scale = Vector3.ONE * SCALE
	add_child(body().node())
	for along in WHEELS:
		var wheel := MeshInstance3D.new()
		wheel.mesh = VehicleLook.wheel_mesh(WHEEL, "steel")
		wheel.position = Vector3(along, WHEEL, 0.0)
		add_child(wheel)
		_wheels.append(wheel)
	# TAXI on both sides of the roof light.
	for side in [0.0, PI]:
		var words := roof_words().node()
		words.rotation.y = side
		add_child(words)
	visible = false


# The view's ride clock: the game's now, and on a PC that isn't the host, the real seconds since the last clock change, as
# Ages.creep has them, so a friend's cab and fade move smoothly between the host's changes once a second.
static func view_now(in_state: Dictionary, since_clock: float) -> float:
	return Pages.now(in_state) + minf(since_clock, 2.0 * Homestead.CLOCK_SECONDS) / Day.SECONDS_AN_HOUR


# Where the cabs are drawn in a place, at now: {at, facing, key, id}, in the place's own cells. key is the cab's
# ("out", "home", "mine", "last"), or "parked" for the one at the rank. A pose that's after the cab's ride is over, drawn from what the
# view saw, has after true. One that's another cab as well, as the cab pulling in is the one a friend's just hopped into at the
# rank, has also, with that cab's key.
# seen is the view's own memory, kept from frame to frame and filled in here: whether a cab took the lane, which spot a cab
# arriving is heading for, and which cabs arrived, to draw them driving on after the host's let them go. Each is decided once,
# so nothing jumps. cars are the cars as they're drawn, or a Callable that gives them, for whether the lane's clear. mine is the
# cab I'm riding in, or "".
static func poses(in_state: Dictionary, now: float, place: String, seen: Variant = null, cars: Variant = [], mine := "") -> Array:
	var all := found(in_state, now, place, seen, cars)
	# A last guard only: two cabs are never drawn one over the other, though the way they come and go keeps them apart. The one
	# I'm riding in matters most, then any that riders are watching, then the rest in the order they're found.
	var order := all.filter(func(pose: Dictionary) -> bool: return is_mine(pose, mine))
	order += all.filter(func(pose: Dictionary) -> bool: return not pose in order and is_watched(in_state, pose))
	order += all.filter(func(pose: Dictionary) -> bool: return not pose in order)
	var out := []
	for pose: Dictionary in order:
		if out.all(func(other: Dictionary) -> bool: return not overlaps(other, pose)):
			out.append(pose)
	return out


# Every cab there is to draw, before the guard.
static func found(in_state: Dictionary, now: float, place: String, seen: Variant = null, cars: Variant = []) -> Array:
	var memory: Dictionary = seen if seen is Dictionary else {}
	if Taxi.RANKS.has(place):
		return _at_the_rank(in_state, now, place, memory)
	return _at_the_stop(in_state, now, memory, cars) if place == Town.STOP else []


# Whether that's the cab I'm riding in, mine.
static func is_mine(pose: Dictionary, mine: String) -> bool:
	return mine != "" and not pose.get("after", false) and (pose.key == mine or mine in pose.get("also", []))


# Whether riders are watching that cab: driving off with them in it, or pulling in.
static func is_watched(in_state: Dictionary, pose: Dictionary) -> bool:
	if pose.get("after", false) or not pose.key in Taxi.CABS:
		return false
	var cab := Taxi.cab_of(in_state, pose.key)
	return cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab) and not cab.get("riders", []).is_empty()


# Whether two cabs drawn there would be one over the other: nose to tail, or side by side, is fine.
static func overlaps(one: Dictionary, other: Dictionary) -> bool:
	var apart: Vector2 = (one.at - other.at).abs()
	return apart.x < Taxi.SIZE.x and apart.y < Taxi.SIZE.y


# When that cab drives off from place, in game hours: when it left, as the host has it, but a cab home that's the same cab as
# the one pulling in to the rank waits for that to get there first. Kept once it's worked out, as it's needed after the cab
# pulling in is gone.
static func departs_at(in_state: Dictionary, key: String, seen: Dictionary, place: String) -> float:
	var cab := Taxi.cab_of(in_state, key)
	var until: float = cab.get("until", 0.0)
	if key == "out":
		return until
	var kept := "departs:%s:%s@%s" % [place, key, until]
	if not seen.has(kept):
		var to_town := _out_to(in_state, place)
		var is_coming: bool = to_town.get("doing", "") == "going"
		var heading: Variant = seen.get("to:out@%s" % to_town.get("at", 0.0))
		# Not kept until where the cab pulling in is heading's decided, as that's what says.
		if is_coming and heading == null and until >= to_town.at - IN_SIGHT / Day.SECONDS_AN_HOUR:
			return until
		var is_same: bool = is_coming and heading == Taxi.RANKS[place].at and until >= to_town.at - IN_SIGHT / Day.SECONDS_AN_HOUR
		seen[kept] = maxf(until, to_town.at) if is_same else until
	return seen[kept]


# Whether the near lane's clear for it to come along, from the cars as they're drawn: [{at, kind}, ...]. A car's nose is half
# its length ahead of where it's drawn from, and a whole length behind covers any trailer. It comes from FROM_X, or sets off
# from the stand with from SETS_OFF_FROM.
static func lane_is_clear(cars: Array, from := FROM_X) -> bool:
	for car: Dictionary in cars:
		var at: Vector2 = car.at
		var long: float = VehicleLook.LONG.get(car.get("kind", ""), 0.0) * Highway.SCALE
		if absf(at.y - Plot.NEAR_LANE) < LANE_HALF and at.x + long > Taxi.STAND.x - CLEAR_AHEAD and at.x - long / 2.0 < from + CLEAR_BEHIND:
			return false
	return true


# How far it's gone, this many real seconds after setting off from a stop: up to the road's speed, then holding it.
static func driven(gone: float) -> float:
	if gone <= 0.0:
		return 0.0
	if gone < SPEEDS_UP:
		return Traffic.CRUISE / SPEEDS_UP * gone * gone / 2.0
	return Traffic.CRUISE * (gone - SPEEDS_UP / 2.0)


# At the stop, wherever the stand is (Taxi.stand_of). Everything about the stop is worked out as if the stand were at
# Taxi.STAND, with the cars moved along to match, and the poses moved back: so the cab comes, waits and goes the same way
# wherever it waits, and what the view's seen stays the same however far along that is.
static func _at_the_stop(in_state: Dictionary, now: float, seen: Dictionary, cars: Variant) -> Array:
	var along := Taxi.stand_of(in_state).x - Taxi.STAND.x
	if along == 0.0:
		return _at_the_stand(in_state, now, seen, cars)
	var moved := func() -> Array:
		var all: Array = cars.call() if cars is Callable else cars
		return all.map(func(car: Dictionary) -> Dictionary: return car.merged({"at": car.at - Vector2(along, 0.0)}, true))
	var out := []
	for pose: Dictionary in _at_the_stand(in_state, now, seen, moved):
		out.append(pose.merged({"at": pose.at + Vector2(along, 0.0)}, true))
	return out


# At the stop: the cab to town pulling up, waiting and driving off, even empty; and a cab home pulling up and driving on. Each
# pulls up at the stand, or behind it if it's taken (see _stand_is_held), and a cab to town that waits behind eases up once
# it's clear.
static func _at_the_stand(in_state: Dictionary, now: float, seen: Dictionary, cars: Variant) -> Array:
	# Cabs home first, so what's arrived is known before the cab to town's worked out.
	var homes := []
	for key in Taxi.HOMEWARD:
		var cab := Taxi.cab_of(in_state, key)
		var left := _seconds(cab.get("at", 0.0) - now)
		if cab.get("doing", "") != "going" or left > IN_SIGHT:
			continue
		var id := "%s@%s" % [key, cab.at]
		var takes_lane := _lane(seen, id, cars)
		var to := _target(seen, Town.STOP, key, id, func(): return _behind_stand(in_state, seen, key) if _stand_is_held(in_state, seen, key, cab.at, now, clears(takes_lane)) else Taxi.STAND)
		if Taxi.is_dropping_off(cab):
			_arrived(seen, Town.STOP, key, cab.at, to)
		else:
			homes.append(_pulling_up(left, key, id, takes_lane, to))
	for key in Taxi.HOMEWARD:
		var entry: Variant = seen.get("arrived:%s:%s" % [Town.STOP, key])
		if entry is Dictionary:
			var pose := _on_from_the_stand(in_state, now, entry, key, seen, cars)
			if pose.is_empty():
				seen.erase("arrived:%s:%s" % [Town.STOP, key])
			else:
				homes.append(pose)
	var out := []
	var to_town := Taxi.cab_of(in_state, "out")
	match to_town.get("doing", ""):
		"coming":
			var id := "out@%s" % to_town.at
			var left := _seconds(to_town.at - now)
			if left <= IN_SIGHT:
				if not seen.has("to:%s" % id):
					seen.erase("clears:%s:out" % Town.STOP)
				var takes_lane := _lane(seen, id, cars)
				var to := _target(seen, Town.STOP, "out", id, func(): return _behind_stand(in_state, seen, "out") if _stand_is_held(in_state, seen, "out", to_town.at, now, clears(takes_lane)) else Taxi.STAND)
				seen["gets there:%s:out" % Town.STOP] = to_town.at
				out.append(_pulling_up(left, "out", id, takes_lane, to))
		"waiting":
			seen["gets there:%s:out" % Town.STOP] = to_town.at
			out.append(_there(_out_at_stand(in_state, now, seen), PI, "out"))
		"going":
			out.append(_off_the_stand(in_state, now, seen, to_town.until, cars))
		"":
			# Gone with nobody in it: it drives off all the same. Nobody can ring again until AFTER_EMPTY after.
			var left_empty := _left_empty(in_state)
			var pose := {}
			if left_empty > 0.0 and now >= left_empty:
				pose = _off_the_stand(in_state, now, seen, left_empty, cars)
			if pose.is_empty():
				# Out of sight: where the last one stopped is forgotten, so the next one's never taken to have stopped there.
				for kept in ["to:%s:out", "clears:%s:out", "gets there:%s:out"]:
					seen.erase(kept % Town.STOP)
			else:
				out.append(pose)
	return (out + homes).filter(func(pose: Dictionary) -> bool: return not pose.is_empty())


# The cab from the stop, if that's where it's going, or {}.
static func _out_to(in_state: Dictionary, place: String) -> Dictionary:
	var cab := Taxi.cab_of(in_state, "out")
	return cab if Taxi.goes_to(cab) == place else {}


# The cabs home that pick up in a place.
static func _homes_from(in_state: Dictionary, place: String) -> Array:
	return Taxi.HOMEWARD.filter(func(key): return place in Taxi.leaves_from(in_state, key))


# In town, or the mine's yard, which goes the same way: a cab home waiting at the rank and driving off, the cab to town pulling in,
# behind the cab home if that's waiting, and the one parked at the rank while anyone's in town.
static func _at_the_rank(in_state: Dictionary, now: float, place: String, seen: Dictionary) -> Array:
	var out := []
	var rank: Vector2 = Taxi.RANKS[place].at
	var keys := _homes_from(in_state, place)
	var filled := "rank filled:%s:" % place
	var gives := "gives way:%s@" % place
	var to_town := _out_to(in_state, place)
	var is_coming: bool = to_town.get("doing", "") == "going"
	# The moment the cab to town comes into sight, worked out once: it pulls in from then, and the cab parked at the rank gives
	# way to it then, so there's never a moment with neither.
	var gives_way: float = to_town.get("at", 0.0) - IN_SIGHT / Day.SECONDS_AN_HOUR
	var in_sight := is_coming and now >= gives_way
	# The cab to town pulling in is the cab at the rank from then on: one that's waiting there is drawn behind it, and one a
	# friend hops into while it pulls in is the same cab, which drives off with them once it's there (see departs_at).
	var takes_rank := false
	var same := ""
	if in_sight:
		var id := "out@%s" % to_town.at
		var to := _target(seen, place, "out", id, func(): return rank - Vector2(TOWN_BEHIND, 0.0) if _waits_at_rank(in_state, place) else rank)
		takes_rank = to == rank
		# One that stops behind is drawn on from what's seen, once the host's let it go.
		if not takes_rank:
			_arrived(seen, place, "out", to_town.at, to)
		for key in keys:
			var cab := Taxi.cab_of(in_state, key)
			var is_in: bool = cab.get("doing", "") == "waiting" or cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab) and cab.until >= gives_way
			if takes_rank and is_in:
				same = key
		var pose := _eased_in(minf(_seconds(to_town.at - now), IN_SIGHT), IN_SIGHT, to - Vector2(TOWN_FROM, 0.0), to, 0.0, "out")
		var has_gone_on: bool = same != "" and Taxi.cab_of(in_state, same).doing == "going" and now >= departs_at(in_state, same, seen, place)
		if same != "":
			pose.also = [same]
		# Once one that stopped behind is there, it's drawn from what's seen (below).
		var is_behind_and_there: bool = not takes_rank and now > to_town.at
		if not has_gone_on and not is_behind_and_there:
			out.append(pose)
	var on_the_road := false
	var dropping := {}
	# When the last cab home still on the road left the rank.
	var last_left := -INF
	for key in keys:
		var cab := Taxi.cab_of(in_state, key)
		if cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab):
			last_left = maxf(last_left, cab.until)
		if cab.get("doing", "") == "waiting":
			if not takes_rank:
				out.append(_there(rank, 0.0, key))
		elif Taxi.is_dropping_off(cab):
			dropping = cab
		elif cab.get("doing", "") == "going":
			on_the_road = true
			var departs := departs_at(in_state, key, seen, place)
			if key != same or now >= departs:
				out.append(_off_east(rank, _seconds(now - departs), key))
	var entry: Variant = seen.get("arrived:%s:out" % place)
	# From when it's there, or the host's done with it, whichever's first.
	if entry is Dictionary and (now > entry.at or not in_sight):
		var pose := _on_from_the_rank(in_state, now, place, entry, seen)
		if pose.is_empty():
			seen.erase("arrived:%s:out" % place)
		else:
			out.append(pose)
	# Parked: whoever's in town can walk to it and hop in. Never while a cab home is waiting, nor on the road unless one that
	# stopped behind it has eased up to the rank since the last cab home left, and it gives way to the cab to town, pulling away
	# as that comes into sight. As a cab home's ride ends, the next one pulls in, unless it's there already, or the cab to town
	# will come into sight before it's there.
	# A cab home leaving since it eased up means it's not there any more.
	if _waits_at_rank(in_state, place) or last_left > seen.get(filled, INF) + 0.000001:
		seen.erase(filled)
	var is_filled := seen.has(filled)
	var anyone := Taxi.who_is_at(in_state, place).any(func(name): return Homestead.where_of(in_state, name) == place)
	var is_parked := anyone and (not on_the_road or is_filled) and not _waits_at_rank(in_state, place)
	# Whether it gives way is decided once, as the cab to town comes into sight, and then it's drawn driving off until it's out
	# of sight, whoever hops in or leaves meanwhile.
	if in_sight and not seen.has(gives + str(gives_way)):
		seen[gives + str(gives_way)] = is_parked and takes_rank and (dropping.is_empty() or is_filled)
	for kept: String in seen.keys():
		if kept.begins_with(gives) and seen[kept]:
			var pose := _off_east(rank, _seconds(now - kept.get_slice("@", 1).to_float()), "parked", false, true)
			if pose.is_empty():
				seen[kept] = false
			else:
				out.append(pose)
	if is_parked and not in_sight:
		if not dropping.is_empty() and not is_filled:
			if not (is_coming and gives_way < dropping.until):
				out.append(_eased_in(_seconds(dropping.until - now), PARKS_IN, rank - Vector2(Traffic.CRUISE * PARKS_IN / 2.0, 0.0), rank, 0.0, "parked"))
		else:
			out.append(_there(rank, 0.0, "parked"))
	return out.filter(func(pose: Dictionary) -> bool: return not pose.is_empty())


# Whether the stand's taken for the cab key getting there at gets_there: by the cab to town waiting, or heading there and
# getting there first, as that waits; or by a cab home there or heading there first that won't have set off clear_by real
# seconds before this one gets there.
static func _stand_is_held(in_state: Dictionary, seen: Dictionary, key: String, gets_there: float, now: float, clear_by: float) -> bool:
	var clear_at := gets_there - clear_by / Day.SECONDS_AN_HOUR
	for other in Taxi.CABS:
		if other == key:
			continue
		var cab := Taxi.cab_of(in_state, other)
		var doing: String = cab.get("doing", "")
		var is_on_the_way: bool = doing == "coming" if other == "out" else doing == "going" and not Taxi.is_dropping_off(cab)
		if is_on_the_way and cab.at <= gets_there:
			# Even stopping behind, the cab to town's next at the stand.
			if other == "out":
				return true
			if seen.get("to:%s@%s" % [other, cab.at], Taxi.STAND) == Taxi.STAND and cab.at + STANDS / Day.SECONDS_AN_HOUR > clear_at:
				return true
		if other == "out" and doing == "waiting":
			return true
		var entry: Variant = seen.get("arrived:%s:%s" % [Town.STOP, other])
		if entry is Dictionary and entry.to == Taxi.STAND and _sets_off_from_stand(in_state, entry, now) > clear_at:
			return true
	return false


# How long before a cab gets to the stand the one there must have set off, in real seconds, for the two never to touch: it
# comes in easing to a stop over IN_SIGHT, from along the lane or the verge, while the other speeds up over SPEEDS_UP. Each is
# then a square of the time: the gap's a (A - t)^2 + b (t - S)^2, least at ab (A - S)^2 / (a + b).
static func clears(takes_lane: bool) -> float:
	var comes: float = (FROM_X if takes_lane else VERGE_FROM.x) - Taxi.STAND.x
	var a := comes / (IN_SIGHT * IN_SIGHT)
	var b := Traffic.CRUISE / (2.0 * SPEEDS_UP)
	return sqrt(Taxi.SIZE.x / a + Taxi.SIZE.x / b) + CLEARS_MARGIN


# Where the cab key stops with the stand taken: behind it, and behind any other cab that's stopped there or heading there, as the
# ones from town and the mine can get back together.
static func _behind_stand(in_state: Dictionary, seen: Dictionary, key: String) -> Vector2:
	var furthest: float = Taxi.STAND.x
	for other: String in Taxi.HOMEWARD:
		if other == key:
			continue
		var cab := Taxi.cab_of(in_state, other)
		var to: Variant = seen.get("to:%s@%s" % [other, cab.at]) if cab.get("doing", "") == "going" else null
		if to == null:
			to = seen.get("arrived:%s:%s" % [Town.STOP, other], {}).get("to")
		if to is Vector2:
			furthest = maxf(furthest, to.x)
	if key != "out" and Taxi.cab_of(in_state, "out").get("doing", "") in ["coming", "waiting"]:
		var to: Variant = seen.get("to:%s:out" % Town.STOP)
		if to is Vector2:
			furthest = maxf(furthest, to.x)
	return Vector2(furthest + BEHIND, Taxi.STAND.y)


# When a cab home that's dropped everyone at the stop sets off, in game hours, or INF while it's waiting. At the stand it
# stands a moment, and goes at once if the cab to town waiting behind goes first. Behind the cab to town, it waits until that's
# gone, and follows it out.
static func _sets_off_from_stand(in_state: Dictionary, entry: Dictionary, now: float) -> float:
	var stood: float = entry.at + STANDS / Day.SECONDS_AN_HOUR
	var to_town := Taxi.cab_of(in_state, "out")
	var left_empty := _left_empty(in_state)
	var town_left := -INF
	if to_town.get("doing", "") == "going" and to_town.until >= entry.at:
		town_left = to_town.until
	elif to_town.is_empty() and left_empty >= entry.at:
		town_left = left_empty
	if entry.to == Taxi.STAND:
		return minf(stood, town_left) if town_left > -INF else stood
	if to_town.get("doing", "") == "waiting":
		return INF
	if town_left > -INF:
		return maxf(town_left, stood)
	return maxf(entry.get_or_add("free_at", now), stood)


# A cab home that's dropped everyone at the stop, from where it stopped: standing, then driving on. {} once it's out of sight.
static func _on_from_the_stand(in_state: Dictionary, now: float, entry: Dictionary, key: String, seen: Dictionary, cars: Variant) -> Dictionary:
	var sets_off := _sets_off_from_stand(in_state, entry, now)
	if now < sets_off:
		return _there(entry.to, PI, key, true)
	return _off_west(entry.to, _seconds(now - sets_off), key, _lane(seen, "leaving@%s" % sets_off, cars, SETS_OFF_FROM), true)


# Where the cab to town is at the stop once it's there: at the stand, or behind it until it's there and the stand's clear,
# then easing up.
static func _out_at_stand(in_state: Dictionary, now: float, seen: Dictionary) -> Vector2:
	var to: Vector2 = seen.get("to:%s:out" % Town.STOP, Taxi.STAND)
	if to == Taxi.STAND:
		return to
	var clears := maxf(_stand_clears(in_state, seen, now), seen.get("gets there:%s:out" % Town.STOP, -INF))
	if now < clears:
		return to
	return to.lerp(Taxi.STAND, smoothstep(0.0, 1.0, _seconds(now - clears) / EASES_UP))


# When the stand's clear for the cab to town waiting behind, in game hours: when the cab there sets off, or INF while one's
# still pulling up to it. Kept once known, for after that cab's out of sight.
static func _stand_clears(in_state: Dictionary, seen: Dictionary, now: float) -> float:
	var clears := -INF
	for key in Taxi.HOMEWARD:
		var cab := Taxi.cab_of(in_state, key)
		if cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab) and seen.get("to:%s@%s" % [key, cab.at]) == Taxi.STAND:
			return INF
		var entry: Variant = seen.get("arrived:%s:%s" % [Town.STOP, key])
		if entry is Dictionary and entry.to == Taxi.STAND:
			clears = maxf(clears, _sets_off_from_stand(in_state, entry, now))
	var kept := "clears:%s:out" % Town.STOP
	if clears == -INF:
		return seen.get_or_add(kept, now)
	seen[kept] = clears
	return clears


# The cab to town driving off from where it waited, from until; if it was still easing up to the stand, on from there.
static func _off_the_stand(in_state: Dictionary, now: float, seen: Dictionary, until: float, cars: Variant) -> Dictionary:
	var pose := _off_west(_out_at_stand(in_state, until, seen), _seconds(now - until), "out", _lane(seen, "leaving@%s" % until, cars, SETS_OFF_FROM))
	if not pose.is_empty():
		pose.at = Vector2(minf(pose.at.x, _out_at_stand(in_state, now, seen).x), pose.at.y)
	return pose


# The cab to town that stopped behind a cab home waiting at the rank: it waits there until that one's gone, then eases up to
# the rank once it's let everyone out, and is the cab parked there from then on. If the cab home went without going anywhere
# (nobody in it, so it's the one parked at the rank now), this one swings out past it. {} once it's out of sight, or at the
# rank.
static func _on_from_the_rank(in_state: Dictionary, now: float, place: String, entry: Dictionary, seen: Dictionary) -> Dictionary:
	var to: Vector2 = entry.to
	if _waits_at_rank(in_state, place):
		return _there(to, 0.0, "out", true)
	for key in _homes_from(in_state, place):
		var ahead := Taxi.cab_of(in_state, key)
		if ahead.get("doing", "") == "going":
			var part := _seconds(now - maxf(ahead.until, entry.at + Taxi.DROPS_OFF)) / EASES_UP
			if part >= 1.0:
				seen["rank filled:%s:" % place] = ahead.get("left", ahead.at - Taxi.RIDE)
				return {}
			return _there(to.lerp(Taxi.RANKS[place].at, smoothstep(0.0, 1.0, maxf(part, 0.0))), 0.0, "out", true)
	return _off_east(to, _seconds(now - entry.get_or_add("free_at", now)), "out", true, true)


# Driving off west along the highway from a stop at from: along the near lane, pulling out into it as a car does, or with
# takes_lane false along the verge. {} once it's out of sight.
static func _off_west(from: Vector2, gone: float, key: String, takes_lane: bool, after := false) -> Dictionary:
	var along := driven(gone)
	var x := from.x - along
	if x < GONE_AT_STOP and gone >= SEEN_GOING:
		return {}
	var y := lerpf(from.y, Plot.TURNS_FROM, smoothstep(0.0, PULLS_OUT, along)) if takes_lane else from.y
	return _there(Vector2(x, y), PI, key, after)


# Driving off east along the main street, or the mine's track, from a stop at from, swinging out into the street first, nose first, if swings. {}
# once it's out of sight.
static func _off_east(from: Vector2, gone: float, key: String, swings := false, after := false) -> Dictionary:
	var along := driven(gone)
	var x := from.x + along
	if along > GONE_ALONG and gone >= SEEN_GOING:
		return {}
	if not swings:
		return _there(Vector2(x, from.y), 0.0, key, after)
	var part := clampf(along / SWINGS_OVER, 0.0, 1.0)
	var y := from.y + SWINGS * smoothstep(0.0, 1.0, part)
	# Which way it's heading: the swing's slope, as smoothstep's is 6 p (1 - p).
	return _there(Vector2(x, y), atan(SWINGS / SWINGS_OVER * 6.0 * part * (1.0 - part)), key, after)


# Pulling up at the stand, or at to behind it, with this many seconds to go, or {} while it's still further off: slowing from
# the road's speed, nose west all the way, along the near lane then easing off onto the verge, or with takes_lane false from
# partly onto the verge already. id says which pull-up it is, as pulling_up.
static func _pulling_up(left: float, key: String, id: String, takes_lane: bool, to := Taxi.STAND) -> Dictionary:
	if left > IN_SIGHT:
		return {}
	var shift := to.x - Taxi.STAND.x
	var t := 1.0 - pow(maxf(left, 0.0) / IN_SIGHT, 2.0)
	var from := Vector2(FROM_X + shift, Plot.NEAR_LANE) if takes_lane else VERGE_FROM + Vector2(shift, 0.0)
	var x := lerpf(from.x, to.x, t)
	var off := smoothstep(minf(PULLS_OFF + shift, from.x), ON_THE_VERGE + shift, x)
	var out := _there(Vector2(x, lerpf(from.y, to.y, off)), PI, key)
	out.pulling_up = id
	return out


# Easing to a stop at to from from, over this many seconds, with left of them to go: it starts at no more than the road's speed.
# {} while it's further off.
static func _eased_in(left: float, over: float, from: Vector2, to: Vector2, facing: float, key: String) -> Dictionary:
	if left > over:
		return {}
	return _there(from.lerp(to, 1.0 - pow(maxf(left, 0.0) / over, 2.0)), facing, key)


static func _is_waiting(in_state: Dictionary, key: String) -> bool:
	return Taxi.cab_of(in_state, key).get("doing", "") == "waiting"


# Whether a cab home's waiting at a place's rank.
static func _waits_at_rank(in_state: Dictionary, place: String) -> bool:
	return _homes_from(in_state, place).any(func(key): return _is_waiting(in_state, key))


# When the cab to town last drove off with nobody in it, or 0.
static func _left_empty(in_state: Dictionary) -> float:
	var taxi: Variant = in_state.get("taxi", {})
	var until: float = taxi.get("empty_until", 0.0) if taxi is Dictionary else 0.0
	return until - Taxi.AFTER_EMPTY if until > 0.0 else 0.0


# Whether that cab comes or goes along the lane: decided once, from the cars drawn as it first comes into sight or sets off.
static func _lane(seen: Dictionary, id: String, cars: Variant, from := FROM_X) -> bool:
	var key := "lane:%s" % id
	if not seen.has(key):
		seen[key] = lane_is_clear(cars.call() if cars is Callable else cars, from)
	return seen[key]


# Where an arriving cab's heading: decided once, as it first comes into sight, and kept as the place's latest for that cab.
static func _target(seen: Dictionary, place: String, key: String, id: String, decide: Callable) -> Vector2:
	var at := "to:%s" % id
	if not seen.has(at):
		seen[at] = decide.call()
	seen["to:%s:%s" % [place, key]] = seen[at]
	return seen[at]


# It's arrived, or will at at: kept, so it's still drawn once the host's let it go.
static func _arrived(seen: Dictionary, place: String, key: String, at: float, to: Vector2) -> void:
	var entry: Dictionary = seen.get_or_add("arrived:%s:%s" % [place, key], {})
	if entry.get("at", -1.0) != at:
		entry.clear()
		entry.merge({"at": at, "to": to})


static func _there(at: Vector2, facing: float, key: String, after := false) -> Dictionary:
	var out := {"at": at, "facing": facing, "key": key, "id": ("after " + key) if after else key}
	if after:
		out.after = true
	return out


# Game hours as real seconds.
static func _seconds(hours: float) -> float:
	return hours * Day.SECONDS_AN_HOUR


# Each cab drawn where it is, at now, by one of looks: one drawing a cab goes on drawing it, so its wheels roll on. Gives the
# poses.
static func follow_all(looks: Array, in_state: Dictionary, now: float, place: String, cars: Variant, seen: Dictionary, mine := "") -> Array:
	for key: String in seen.keys():
		if "@" in key and key.get_slice("@", 1).to_float() < now - FORGETS_AFTER:
			seen.erase(key)
	var all := poses(in_state, now, place, seen, cars, mine)
	var left := all.duplicate()
	var free := []
	for look: CabLook in looks:
		var i := left.find_custom(func(pose: Dictionary) -> bool: return pose.id == look.drawing)
		if i >= 0:
			look.show_pose(left[i])
			left.remove_at(i)
		else:
			free.append(look)
	# The rest go to whichever drawings are free, the one I'm riding in first, as poses has them.
	for look: CabLook in free:
		look.show_pose(left.pop_front() if not left.is_empty() else {})
	return all


# Where Hiding looks for it, as it's drawn now.
func seen_spots() -> Array:
	return Hiding.spots_along(Vector2(position.x, position.z), -rotation.y, Taxi.SIZE.x, Taxi.SIZE.y, HIGH)


# Drawn there, or hidden for {}.
func show_pose(where: Dictionary) -> void:
	visible = not where.is_empty()
	drawing = where.get("id", "")
	if not visible:
		_was = null
		return
	position = Vector3(where.at.x, 0.0, where.at.y)
	rotation.y = -where.facing
	var at := Vector2(position.x, position.z)
	if _was != null:
		_rolled += (at - _was).dot(Vector2.from_angle(where.facing)) / SCALE
	_was = at
	for wheel in _wheels:
		wheel.rotation.z = -_rolled / WHEEL


# A sedan: a long low body with a boot, a cabin of glass in the middle, and a darker stripe along each side.
static func body() -> Blocks:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, 0.34, 0.0), Vector3(1.86, 0.24, 0.76), CREAM)
	blocks.box(Vector3(0.0, 0.36, 0.0), Vector3(1.87, 0.06, 0.78), STRIPE)
	# Bonnet and boot, a touch lighter on top.
	blocks.box(Vector3(0.64, 0.47, 0.0), Vector3(0.52, 0.05, 0.7), CREAM.lightened(0.08))
	blocks.box(Vector3(-0.72, 0.47, 0.0), Vector3(0.38, 0.05, 0.7), CREAM.lightened(0.08))
	# The cabin: glass all round, with cream pillars and roof.
	blocks.box(Vector3(-0.06, 0.58, 0.0), Vector3(0.86, 0.22, 0.64), VehicleLook.GLASS)
	for x in [-0.47, -0.06, 0.35]:
		blocks.box(Vector3(x, 0.58, 0.0), Vector3(0.06, 0.23, 0.68), CREAM)
	blocks.box(Vector3(-0.08, 0.72, 0.0), Vector3(0.8, 0.05, 0.66), CREAM.lightened(0.12))
	# The roof light, a box of warm light across the roof.
	blocks.box(Vector3(-0.08, 0.84, 0.0), Vector3(0.52, 0.19, 0.2), Blocks.lamp(ROOF_LIGHT))
	blocks.box(Vector3(-0.08, 0.755, 0.0), Vector3(0.56, 0.02, 0.24), STRIPE)
	blocks.box(Vector3(-0.94, 0.42, 0.0), Vector3(0.04, 0.08, 0.7), Blocks.lamp(VehicleLook.TAIL))
	# Grille, bumper and headlights, as every car has.
	blocks.box(Vector3(0.92, 0.36, 0.0), Vector3(0.04, 0.24, 0.3), VehicleLook.TYRE)
	blocks.box(Vector3(0.95, 0.18, 0.0), Vector3(0.06, 0.08, 0.68), VehicleLook.CHROME)
	for z in [-0.24, 0.24]:
		blocks.box(Vector3(0.93, 0.38, z), Vector3(0.05, 0.14, 0.15), Blocks.lamp(VehicleLook.HEADLIGHT))
	blocks.box(Vector3(-0.95, 0.2, 0.0), Vector3(0.06, 0.08, 0.68), VehicleLook.CHROME)
	return blocks


# TAXI on the roof light's side that looks out to -z, as big as the game's letters ever are on a sign, so it reads.
static func roof_words() -> Blocks:
	var blocks := Blocks.new()
	var rows := PixelFont.rows_of(TAXI_WORDS)
	var dot := Vector2(0.46 / (rows[0] as String).length(), 0.15 / rows.size())
	TownThingsLook._words(blocks, rows, ROOF_WORDS, Vector3(-0.08, 0.84 + rows.size() * dot.y / 2.0, -0.101), dot)
	return blocks
