class_name CabLook
extends Node3D

# Wal's cab: a cream sedan with a darker stripe down its sides and a roof light reading TAXI in the game's letters. No firm's
# livery, no real brand. Each PC draws it from state.taxi (see poses), driven as a car is (see CabDrive), at road speed and never
# faster: along the highway, off onto the verge at the stand and waiting there, and back onto the road with whoever's in it; along
# the main street to the rank in the middle of town, or along the track and into the mine's yard; and parked at the rank there
# while anyone is. It's never traffic, so it can't take a spot or block a car, and it's the cab that keeps out of their way. Main
# has a few, for the times more than one's in sight.

const CREAM := Color("f2d0a2")
const STRIPE := Color("b45f28")
const ROOF_LIGHT := Color("fff3c4")
const ROOF_WORDS := Color("2a2438")
const TAXI_WORDS := "TAXI"
# As big as a car on the road, and about this high to the top of the roof light.
const SCALE := Highway.SCALE
const HIGH := 1.4
# Brighter than its tail lights, so it shows by day as well that it's slowing.
const BRAKING := Color("d94a3d")
const BRAKES_HOT := Color("fdd97a")
const BLINKING := Color("fbb54a")
const DUST := Color("ecc79c")
const WEST := -1.0
const EAST := 1.0
# Real seconds before it stops that it's in sight from: at the stop as soon as it's rung for, and in town and at the mine from
# where the road goes out of sight, however far out the view is.
const COMES_FROM := Taxi.COMES * Day.SECONDS_AN_HOUR
const ALONG_FROM := 6.0
# When a cab to town's final about where it stops, and the cab parked there gives way to it: a little before the riders' view
# comes back. Whether it's at the rank or behind it, it's the same drive until then.
const IN_SIGHT := RideView.PULLS_IN + RideView.FADES + 0.8
# How far along it takes to ease off the highway to the stand, and back onto it, and into each rank and out. None is tighter than a
# sedan can turn, and the cars kept off the roadside (see Taxi.keeps_clear) are clear of it. Into town's it's longer, so its nose
# stays off the kerb, and the mine's has to fit between the west grid and the yard.
const PULLS_OFF := 11.0
const PULLS_OUT := 9.5
const INTO_RANK := {Town.IN_TOWN: 9.0, Mine.IN_MINE: 6.5}
const OUT_OF_RANK := 6.5
# It's never traffic, so cars can't see it. Coming to the stop it picks how it comes from these, the first that keeps clear of
# the cars there are: how many real seconds it slows over, how much early it's there, and how fast it comes, from the
# slowest car on the road to the quickest. It never slows any later than a car can. Rung for, it's only COMES_FROM away, so the
# first ones start about as far off as it can, and all of them past the edge of the screen as the game starts.
const QUICK := Traffic.CRUISE * 1.1
const SLOW := Traffic.CRUISE * 0.85
const COMES := [
	[3.2, 0.0, QUICK], [3.6, 0.0, QUICK], [2.8, 0.0, QUICK], [2.8, 0.35, QUICK], [2.8, 0.0, Traffic.CRUISE], [3.6, 0.0, Traffic.CRUISE],
	[3.2, 0.35, QUICK], [2.8, 0.7, QUICK], [2.8, 0.35, Traffic.CRUISE], [2.8, 0.0, SLOW], [2.8, 0.7, Traffic.CRUISE], [2.8, 0.35, SLOW],
	[2.8, 1.05, QUICK], [3.6, 0.35, Traffic.CRUISE], [3.2, 0.7, Traffic.CRUISE], [2.8, 1.05, Traffic.CRUISE],
	# Only these two miss some of the long, slow trucks. They start just past the edge.
	[2.8, 1.05, SLOW], [2.8, 1.4, Traffic.CRUISE],
]
# How much more room than a car takes up it leaves one, along the road and across it, and how often that's looked at, in real
# seconds. Setting off, it looks this far ahead.
const ROOM := Vector2(1.6, 0.2)
const LOOKS_EVERY := 0.15
const LOOKS_FOR := 4.0
# How far along the road from the stand the screen goes, as the game starts, and how much more touching a car counts than being
# near it, past that and within it.
const SEES := 21.0
const TOUCHES := Vector2i(10, 100)
# It blinks this long before it pulls out, and then for as long as the lane isn't clear, up to GAP_WITHIN, as it's got to be gone
# before the host's done with it. A gap's never taken as long as 2 s in the heaviest traffic. A PC that first sees it later than this
# after it could have gone takes it to have gone then.
const BLINKS := 0.6
const GAP_WITHIN := 5.0
const MISSED := 0.5
const BLINK := 0.35
# It starts blinking to pull in this far before it turns.
const SIGNALS := 5.0
# On the road it goes no nearer the back of a car ahead than KEEPS_BACK, easing off as that gets near: CLOSES tiles a second
# slower for each tile nearer. Slowing by more than SLOWING, in tiles a second each second, puts its brake lights on, for at least
# BRAKES_FOR real seconds, so they never flicker. It's drawn until it's off the end of the road with the cars.
const KEEPS_BACK := 2.5
const CLOSES := 1.0
const SLOWING := 1.0
const BRAKES_FOR := 0.25
# About how far along a car goes as it pulls out before it's in the lane.
const COMES_OUT := 4.0
const GONE_WEST := -Traffic.BEYOND
const GONE_ALONG := 48.0
const SEEN_GOING := RideView.DRIVES_OFF + RideView.FADES
# One that comes into sight to find the stand or the rank taken, by a cab waiting, dropping off or standing there, or heading
# there and getting there first, stops this far behind, and eases up over EASES_UP real seconds once it's clear, no nearer the
# one that's going than EASES_UP_TO. In town it's TOWN_BEHIND, room to turn out past the cab at the rank if that one stays. A cab
# home stands at the stand STANDS real seconds after dropping everyone off, and drives on. One behind another goes FOLLOWS after it.
const BEHIND := 3.5
const TOWN_BEHIND := 6.0
const EASES_UP := 2.0
const EASES_UP_TO := 0.4
const STANDS := 1.5
const FOLLOWS := 0.5
# A cab at the stand only counts as there for one arriving if it moves off less than clears() before that gets there: the
# closest they come, the one easing in and the other speeding up, is then still a cab's length, with CLEARS_MARGIN to spare.
const CLEARS_MARGIN := 0.27
# Going past one that stays at the rank, it's this far out from it, and back in its own lane from PAST on from it.
const SWINGS := 1.9
const PAST := 3.0
# The next cab to stand at a rank pulls in as the last one's dropped everyone at the stop. It's in sight from this long before,
# so one from the stop that sets off after that never finds it still coming.
const PARKS_FROM := 5.3
# What the view decided about a cab is forgotten this long after it, in game hours, once that cab's long gone.
const FORGETS_AFTER := 0.5
# How far its nose goes down as it slows and its tail as it pulls away, in radians. It rocks back as it stops.
const DIPS := 0.035
const SQUATS := 0.025
const ROCKS := Vector2(5.0, 9.0)
# Its wheels, along it, as the station wagon's, and how far out from its middle they are.
const WHEELS := [0.58, -0.58]
const WHEEL := 0.17
const WHEEL_OUT := 0.36

# The body, which dips and squats on the wheels. The front wheels turn on their own.
var _shell := Node3D.new()
var _wheels: Array[MeshInstance3D] = []
var _steered: Array[Node3D] = []
var _brakes := _brake_lights().node()
# Blinking to its left and its right.
var _blinkers := {-1: _blinker(-1).node(), 1: _blinker(1).node()}
var _dust := Sparks.kicked_up(DUST, 0.3)
# Which cab this is drawing, as its pose's id, or "".
var drawing := ""
var _rolled := 0.0
var _was: Variant = null


func _init() -> void:
	scale = Vector3.ONE * SCALE
	add_child(_shell)
	_shell.add_child(body().node())
	for along: float in WHEELS:
		for side: int in [-1, 1]:
			var hub := Node3D.new()
			hub.position = Vector3(along, WHEEL, WHEEL_OUT * side)
			var wheel := MeshInstance3D.new()
			wheel.mesh = VehicleLook.wheel_mesh(WHEEL, "steel", side)
			wheel.position.z = -WHEEL_OUT * side
			hub.add_child(wheel)
			add_child(hub)
			_wheels.append(wheel)
			if along > 0.0:
				_steered.append(hub)
	# TAXI on both sides of the roof light.
	for side in [0.0, PI]:
		var words := roof_words().node()
		words.rotation.y = side
		_shell.add_child(words)
	for lamps: MeshInstance3D in [_brakes] + _blinkers.values():
		lamps.visible = false
		_shell.add_child(lamps)
	_dust.position = Vector3(WHEELS[1], 0.08, 0.0)
	add_child(_dust)
	visible = false


# The view's ride clock: the game's now, and on a PC that isn't the host, the real seconds since the last clock change, as
# Ages.creep has them, so a friend's cab and fade move smoothly between the host's changes once a second.
static func view_now(in_state: Dictionary, since_clock: float) -> float:
	return Pages.now(in_state) + minf(since_clock, 2.0 * Homestead.CLOCK_SECONDS) / Day.SECONDS_AN_HOUR


# Where the cabs are drawn in a place, at now: {at, facing, key, id}, in the place's own cells. key is the cab's
# ("out", "home", "mine", "last"), or "parked" for the one at the rank. A pose that's after the cab's ride is over, drawn from what the
# view saw, has after true. One that's another cab as well, as the cab pulling in is the one a friend's just hopped into at the
# rank, has also, with that cab's key. One that's moving can have steer, how far its front wheels are turned; dips, how far its
# nose is down; brakes, true while those lights are on; and blinks, -1 or 1 while its left or right ones are.
# seen is the view's own memory, kept from frame to frame and filled in here: how a cab comes and when it pulled out, which spot
# one arriving is heading for, and which cabs arrived or drove off, to draw them driving on after the host's let them go. Each is
# decided once, so nothing jumps. cars are the cars as they're drawn, or a Callable that gives them, to keep clear of. mine is the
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
	return CabDrive.box(one).overlaps(CabDrive.box(other))


# When that cab sets off from place, in game hours: when it left, as the host has it, but a cab home that's the same cab as
# the one pulling in to the rank waits for that to get there first. Kept once it's worked out, as it's needed after the cab
# pulling in is gone. It blinks for BLINKS before it moves.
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
		# Or it's the one that was only just pulling in to stand there.
		seen[kept] = maxf(until, to_town.at if is_same else seen.get("pulls in:%s:" % place, until))
	return seen[kept]


# At the stop, wherever the stand is (Taxi.stand_of): the cab to town pulling up, waiting and driving off, even empty; and a
# cab home pulling up and driving on. Each pulls up at the stand, or behind it if it's taken (see _stand_is_held), and a cab to
# town that waits behind eases up once it's clear. Once one's back on the road, it's drawn from what's seen until it's out of
# sight, however soon the host's done with it.
static func _at_the_stop(in_state: Dictionary, now: float, seen: Dictionary, cars: Variant) -> Array:
	var stand := Taxi.stand_of(in_state)
	var out := []
	# Cabs home first, so what's arrived is known before the cab to town's worked out.
	for key in Taxi.HOMEWARD:
		var cab := Taxi.cab_of(in_state, key)
		# Someone can hop into the next one from there in the very tick this one drops off, so it's never seen dropping off.
		var due := "due:%s:%s" % [Town.STOP, key]
		if seen.has(due) and (cab.is_empty() or cab.at != seen[due].at) and _seconds(seen[due].at - now) < MISSED:
			_arrived(seen, Town.STOP, key, seen[due].at, func() -> Vector2: return seen[due].to)
			seen.erase(due)
		if cab.get("doing", "") != "going" or _seconds(cab.at - now) > COMES_FROM:
			continue
		if Taxi.is_dropping_off(cab):
			seen.erase(due)
			# The host has it there a tick late, so it's where the last one coming was heading. If nobody here saw it come, it's
			# behind the cab to town if that's waiting.
			_arrived(seen, Town.STOP, key, cab.at, func() -> Vector2: return seen.get("to:%s:%s" % [Town.STOP, key], _behind_stand(in_state, seen, key) if _is_waiting(in_state, "out") else stand))
		else:
			out.append(_pulling_up(in_state, now, seen, cars, key, cab.at))
			seen[due] = {"at": cab.at, "to": seen["to:%s:%s" % [Town.STOP, key]]}
	for key in Taxi.HOMEWARD:
		var entry: Variant = seen.get("arrived:%s:%s" % [Town.STOP, key])
		if entry is Dictionary:
			var moves := _home_moves(in_state, now, entry, key, seen, cars)
			if now < moves:
				out.append(_standing(entry.to, WEST, key, seen.get("gets there:%s:%s" % [Town.STOP, key], entry.at), now, _home_due(in_state, now, entry, seen, cars) - BLINKS / Day.SECONDS_AN_HOUR, true))
			elif now > moves + clears() / Day.SECONDS_AN_HOUR and Taxi.cab_of(in_state, key).get("at", 0.0) != entry.at:
				seen.erase("arrived:%s:%s" % [Town.STOP, key])
	var to_town := Taxi.cab_of(in_state, "out")
	var left_at := _town_left(in_state)
	match to_town.get("doing", ""):
		"coming":
			if _seconds(to_town.at - now) <= COMES_FROM:
				if not seen.has("to:out@%s" % to_town.at):
					seen.erase("clears:%s:out" % Town.STOP)
				var pulls_up := _pulling_up(in_state, now, seen, cars, "out", to_town.at)
				# There early, it can ease up already.
				var there: float = seen["gets there:%s:out" % Town.STOP]
				out.append(pulls_up if now < there else _standing(_out_at_stand(in_state, now, seen, cars), WEST, "out", there, now))
		"waiting":
			out.append(_standing(_out_at_stand(in_state, now, seen, cars), WEST, "out", seen.get_or_add("gets there:%s:out" % Town.STOP, to_town.at), now))
	# Gone, even with nobody in it: it drives off all the same. Nobody can ring again until AFTER_EMPTY after. A friend's clock can
	# be a moment behind the news that it's gone, and it's still standing there till then.
	if left_at > 0.0 and now < left_at + FORGETS_AFTER:
		if now < _out_moves(in_state, now, seen, cars, left_at):
			var stopped: Vector2 = seen.get("to:%s:out" % Town.STOP, stand)
			var stays: bool = _leaving(seen, "out", left_at).get("from", stopped) == stopped
			out.append(_standing(stopped if stays else _out_at_stand(in_state, now, seen, cars), WEST, "out", -INF, now, left_at))
		elif to_town.is_empty():
			# Where the last one stopped is forgotten, so the next one's never taken to have stopped there.
			_forget_out(seen)
	elif to_town.is_empty():
		_forget_out(seen)
	var leaving := seen.keys().filter(func(kept: String) -> bool: return kept.begins_with("leaving:") and seen[kept].has("moves")).map(func(kept: String) -> Dictionary: return seen[kept])
	for one: Dictionary in leaving:
		var others := leaving.filter(func(other: Dictionary) -> bool: return other != one and other.has("at") and not other.has("is_gone"))
		out.append(_drives_on(one, now, cars, others, one.key != "out" or one.left_at != left_at))
	return out.filter(func(pose: Dictionary) -> bool: return not pose.is_empty())


static func _forget_out(seen: Dictionary) -> void:
	for kept in ["to:%s:out", "clears:%s:out", "gets there:%s:out"]:
		seen.erase(kept % Town.STOP)


# When the cab to town last drove off, if it's still on its way or went with nobody in it, or 0.
static func _town_left(in_state: Dictionary) -> float:
	var to_town := Taxi.cab_of(in_state, "out")
	return to_town.until if to_town.get("doing", "") == "going" else _left_empty(in_state) if to_town.is_empty() else 0.0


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
	var takes := "takes rank:%s:" % place
	var gives := "gives way:%s@" % place
	var to_town := _out_to(in_state, place)
	var is_coming: bool = to_town.get("doing", "") == "going"
	# The moment it's decided where the cab to town stops, worked out once: the cab parked at the rank gives way to it then, so
	# there's never a moment with neither.
	var gives_way: float = to_town.get("at", 0.0) - IN_SIGHT / Day.SECONDS_AN_HOUR
	var in_sight := is_coming and now >= gives_way
	if is_coming and not in_sight and _seconds(to_town.at - now) <= ALONG_FROM:
		out.append(_pulling_in(place, rank, _seconds(to_town.at - now), now, "out"))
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
			_arrived(seen, place, "out", to_town.at, func() -> Vector2: return to)
		for key in keys:
			var cab := Taxi.cab_of(in_state, key)
			var is_in: bool = cab.get("doing", "") == "waiting" or cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab) and cab.until >= gives_way
			if takes_rank and is_in:
				same = key
		seen[takes] = to_town.at if takes_rank and same == "" else INF
		var pose := _pulling_in(place, to, _seconds(to_town.at - now), now, "out")
		var has_gone_on: bool = same != "" and Taxi.cab_of(in_state, same).doing == "going" and now >= departs_at(in_state, same, seen, place)
		if same != "":
			pose.also = [same]
		# Once one that stopped behind is there, it's drawn from what's seen (below).
		var is_behind_and_there: bool = not takes_rank and now > to_town.at
		if not has_gone_on and not is_behind_and_there:
			out.append(pose)
	elif seen.has(takes):
		# It's the cab at the rank now, even with the cab home still on the road.
		if seen[takes] < INF:
			seen[filled] = seen[takes]
		seen.erase(takes)
	var on_the_road := false
	# When the last cab home still on the road left the rank, and when the next one's there to stand instead of it.
	var last_left := -INF
	var stands_from := -INF
	for key in keys:
		var cab := Taxi.cab_of(in_state, key)
		if cab.get("doing", "") == "going":
			var parks := "parks:%s:%s@%s" % [place, key, cab.get("left", cab.at - Taxi.RIDE)]
			var lands: float = cab.until if Taxi.is_dropping_off(cab) else cab.at + Taxi.DROPS_OFF
			if seen.has(parks) or _seconds(lands - now) <= PARKS_FROM:
				lands = seen.get_or_add(parks, lands)
			stands_from = maxf(stands_from, lands)
		if cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab):
			last_left = maxf(last_left, cab.until)
		if cab.get("doing", "") == "waiting":
			if not takes_rank:
				# Someone can hop in before the one that's next to stand there has quite pulled in.
				out.append(_pulling_in(place, rank, _seconds(seen.get("pulls in:%s:" % place, -INF) - now), now, key))
		elif cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab):
			on_the_road = true
			var departs := departs_at(in_state, key, seen, place)
			if now < departs and key != same:
				# A friend's clock can be a moment behind the news that it's left: then it's still standing there.
				out.append(_pulling_in(place, rank, _seconds(departs - now), now, key) if departs > cab.until else _standing(rank, EAST, key, -INF, now))
			elif now >= departs:
				out.append(_off_east(place, rank, departs, now, key))
	var entry: Variant = seen.get("arrived:%s:out" % place)
	# From when it's there, or the host's done with it, whichever's first.
	if entry is Dictionary and (now > entry.at or not in_sight):
		var pose := _on_from_the_rank(in_state, now, place, entry, seen)
		if pose.is_empty():
			seen.erase("arrived:%s:out" % place)
		else:
			out.append(pose)
	# Parked: whoever's in town can walk to it and hop in. Never while a cab home is waiting, nor on the road unless another's at
	# the rank since the last cab home left, and it gives way to the cab to town, pulling away as it's decided that takes the
	# rank. As a cab home's ride ends, the next one pulls in, unless there's one there already or about to ease up to it, or it
	# would have to give way to the cab to town before it's there.
	# A cab home leaving since it eased up means it's not there any more.
	if _waits_at_rank(in_state, place) or last_left > seen.get(filled, INF) + 0.000001:
		seen.erase(filled)
	var is_filled := seen.has(filled)
	var anyone := Taxi.who_is_at(in_state, place).any(func(name): return Homestead.where_of(in_state, name) == place)
	var is_wanted := anyone and not _waits_at_rank(in_state, place)
	var is_parked := is_wanted and (is_filled or not on_the_road and now >= stands_from)
	# Whether it gives way is decided once, and then it's drawn driving off until it's out of sight, whoever hops in or leaves
	# meanwhile.
	if in_sight and not seen.has(gives + str(gives_way)):
		seen[gives + str(gives_way)] = is_parked and takes_rank
	for kept: String in seen.keys():
		if kept.begins_with(gives) and seen[kept]:
			var pose := _off_east(place, rank, kept.get_slice("@", 1).to_float() - BLINKS / Day.SECONDS_AN_HOUR, now, "parked", false, true)
			if pose.is_empty():
				seen[kept] = false
			else:
				out.append(pose)
	if is_parked and not in_sight:
		out.append(_standing(rank, EAST, "parked", seen.get("pulls in:%s:" % place, -INF), now, gives_way - BLINKS / Day.SECONDS_AN_HOUR if is_coming else INF))
	elif is_wanted and not is_filled and not in_sight and _seconds(stands_from - now) <= PARKS_FROM and not (is_coming and gives_way < stands_from) and not seen.has("arrived:%s:out" % place):
		seen["pulls in:%s:" % place] = stands_from
		out.append(_pulling_in(place, rank, _seconds(stands_from - now), now, "parked"))
	return out.filter(func(pose: Dictionary) -> bool: return not pose.is_empty())


# Whether the stand's taken for the cab key, rung for or sent home to get there at at, which will be there at gets_there: by the
# cab to town waiting, or heading there and getting there first, as that waits; or by a cab home there or heading there first
# that won't have moved off clears() before this one's there.
static func _stand_is_held(in_state: Dictionary, now: float, seen: Dictionary, cars: Variant, key: String, at: float, gets_there: float) -> bool:
	var stand := Taxi.stand_of(in_state)
	var clear_at := gets_there - clears() / Day.SECONDS_AN_HOUR
	for other in Taxi.CABS:
		if other == key:
			continue
		var cab := Taxi.cab_of(in_state, other)
		var doing: String = cab.get("doing", "")
		if _is_on_the_way(cab, other) and cab.at <= at:
			# Even stopping behind, the cab to town's next at the stand.
			if other == "out":
				return true
			if seen.get("to:%s@%s" % [other, cab.at], stand) == stand and cab.at + STANDS / Day.SECONDS_AN_HOUR > clear_at:
				return true
		if other == "out" and doing == "waiting":
			return true
		var entry: Variant = seen.get("arrived:%s:%s" % [Town.STOP, other])
		if entry is Dictionary and entry.to == stand:
			var moves := _home_moves(in_state, now, entry, other, seen, cars)
			if (moves if moves < INF else maxf(_home_due(in_state, now, entry, seen, cars), now)) > clear_at:
				return true
	return false


# Whether that cab's still coming to the stop.
static func _is_on_the_way(cab: Dictionary, key: String) -> bool:
	var doing: String = cab.get("doing", "")
	return doing == "coming" if key == "out" else doing == "going" and not Taxi.is_dropping_off(cab)


# How long before a cab gets to the stand the one there must have moved off, in real seconds, for the two never to touch: it
# comes in slowing to a stop, while the other speeds up. Each is then a square of the time: the gap's a (A - t)^2 + b (t - S)^2,
# least at ab (A - S)^2 / (a + b).
static func clears() -> float:
	var a := Traffic.CRUISE / (2.0 * CabDrive.SLOWS_OVER)
	var b := Traffic.CRUISE / (2.0 * CabDrive.SPEEDS_UP)
	return sqrt(Taxi.SIZE.x / a + Taxi.SIZE.x / b) + CLEARS_MARGIN


# Where the cab key stops with the stand taken: behind it, and behind any other cab that's stopped there or heading there, as the
# ones from town and the mine can get back together.
static func _behind_stand(in_state: Dictionary, seen: Dictionary, key: String) -> Vector2:
	var stand := Taxi.stand_of(in_state)
	var furthest: float = stand.x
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
	return Vector2(furthest + BEHIND, stand.y)


# When a cab home that's dropped everyone at the stop may move off, in game hours, or INF while it's waiting. At the stand it
# stands a moment, and goes at once if the cab to town waiting behind goes first. Behind the cab to town, it waits until that's
# gone, and follows it out.
static func _home_due(in_state: Dictionary, now: float, entry: Dictionary, seen: Dictionary, cars: Variant) -> float:
	var stood: float = entry.at + STANDS / Day.SECONDS_AN_HOUR
	var town_left := _town_left(in_state)
	if entry.to == Taxi.stand_of(in_state):
		return minf(stood, town_left) if town_left >= entry.at else stood
	if Taxi.cab_of(in_state, "out").get("doing", "") == "waiting":
		return INF
	if town_left >= entry.at:
		return maxf(_out_moves(in_state, now, seen, cars, town_left) + FOLLOWS / Day.SECONDS_AN_HOUR, stood)
	return maxf(entry.get_or_add("free_at", now), stood)


# When it did move off, or INF while it's still there.
static func _home_moves(in_state: Dictionary, now: float, entry: Dictionary, key: String, seen: Dictionary, cars: Variant) -> float:
	if not entry.has("moves"):
		var leaving := _leaving(seen, key, entry.at)
		var moves := _moves_off(leaving, entry.to, _home_due(in_state, now, entry, seen, cars), now, cars, _must_go_by(in_state, seen, key, entry.to))
		if moves == INF:
			return INF
		entry.moves = moves
	return entry.moves


# When the cab to town that left at left_at moves off, or INF while it's still there. From the stand, once it's there if it was
# still easing up to it; or from behind it, following the one that was there.
static func _out_moves(in_state: Dictionary, now: float, seen: Dictionary, cars: Variant, left_at: float) -> float:
	var leaving := _leaving(seen, "out", left_at)
	if leaving.has("moves"):
		return leaving.moves
	var stand := Taxi.stand_of(in_state)
	if not leaving.has("from"):
		var stopped: Vector2 = seen.get("to:%s:out" % Town.STOP, stand)
		var due := left_at + BLINKS / Day.SECONDS_AN_HOUR
		if stopped != stand:
			var clear := _stand_clears(in_state, seen, now, cars)
			if clear == INF:
				return INF
			if clear > left_at:
				due = maxf(due, clear + FOLLOWS / Day.SECONDS_AN_HOUR)
			else:
				due = maxf(due, clear + EASES_UP / Day.SECONDS_AN_HOUR)
				stopped = stand
		leaving.merge({"from": stopped, "due": due})
	# Still easing up, behind one that's held up.
	if now >= leaving.due and leaving.from == stand and _out_at_stand(in_state, now, seen, cars).distance_to(stand) > 0.01:
		leaving.merge({"waits": true, "looked": now}, true)
		return INF
	return _moves_off(leaving, leaving.from, leaving.due, now, cars, _must_go_by(in_state, seen, "out", leaving.from))


# What's kept of the cab key leaving the stop, the one that left, or was there, at left_at: {key, left_at}, and once it's moved
# off, from where and when it did (moves).
static func _leaving(seen: Dictionary, key: String, left_at: float) -> Dictionary:
	return seen.get_or_add("leaving:%s@%s" % [key, left_at], {"key": key, "left_at": left_at})


# When it moves off from from, or INF while it's waiting: from due, once the lane's clear, or within GAP_WITHIN or by must_by
# whatever's on the road, as another cab's nearly there. Decided once, from the cars as they're drawn.
static func _moves_off(leaving: Dictionary, from: Vector2, due: float, now: float, cars: Variant, must_by: float) -> float:
	if leaving.has("moves"):
		return leaving.moves
	leaving.looked = now
	if now < due:
		return INF
	var was_missed: bool = not leaving.has("waits") and _seconds(now - due) > MISSED
	if not was_missed and now < minf(must_by, due + GAP_WITHIN / Day.SECONDS_AN_HOUR) and not _lets_out(cars, from):
		leaving.waits = true
		return INF
	leaving.merge({"from": from, "moves": now if leaving.has("waits") else due}, true)
	return leaving.moves


# By when the cab at from has to go, as another's due there, in game hours, or INF.
static func _must_go_by(in_state: Dictionary, seen: Dictionary, key: String, from: Vector2) -> float:
	var out := INF
	for other in Taxi.CABS:
		var cab := Taxi.cab_of(in_state, other)
		if other != key and _is_on_the_way(cab, other) and seen.get("to:%s@%s" % [other, cab.at]) == from:
			var comes: Array = seen.get("comes:%s@%s" % [other, cab.at], COMES[0])
			out = minf(out, cab.at - (comes[1] + clears()) / Day.SECONDS_AN_HOUR)
	return out


# Where the cab to town is at the stop once it's there: at the stand, or behind it until it's there and the stand's clear,
# then easing up.
static func _out_at_stand(in_state: Dictionary, now: float, seen: Dictionary, cars: Variant) -> Vector2:
	var stand := Taxi.stand_of(in_state)
	var to: Vector2 = seen.get("to:%s:out" % Town.STOP, stand)
	if to == stand:
		return to
	var clear := maxf(_stand_clears(in_state, seen, now, cars), seen.get("gets there:%s:out" % Town.STOP, -INF))
	if now < clear:
		return to
	var at := to.lerp(stand, smoothstep(0.0, 1.0, _seconds(now - clear) / EASES_UP))
	# No nearer the back of the one that's going than this, if it's held up by a car.
	for kept: String in seen:
		if kept.begins_with("leaving:") and seen[kept].key != "out" and seen[kept].has("at") and not seen[kept].has("is_gone"):
			at.x = maxf(at.x, minf(seen[kept].at.x + Taxi.SIZE.x + EASES_UP_TO, to.x))
	return at


# When the stand's clear for the cab to town waiting behind, in game hours: when the cab there moves off, or INF while it hasn't,
# or while one's still pulling up to it. Kept once known, for after that cab's out of sight.
static func _stand_clears(in_state: Dictionary, seen: Dictionary, now: float, cars: Variant) -> float:
	var stand := Taxi.stand_of(in_state)
	var clear := -INF
	for key in Taxi.HOMEWARD:
		var cab := Taxi.cab_of(in_state, key)
		if _is_on_the_way(cab, key) and seen.get("to:%s@%s" % [key, cab.at]) == stand:
			return INF
		var entry: Variant = seen.get("arrived:%s:%s" % [Town.STOP, key])
		if entry is Dictionary and entry.to == stand:
			clear = maxf(clear, _home_moves(in_state, now, entry, key, seen, cars))
	var kept := "clears:%s:out" % Town.STOP
	if clear == -INF:
		return seen.get_or_add(kept, now)
	seen[kept] = clear
	return clear


# Off along the highway from where it moved off: out onto the near lane and on in the middle of it, as a car does, easing off
# behind any that are slower, and behind others, any other cabs that have just left. {} once it's off the end of the road.
static func _drives_on(leaving: Dictionary, now: float, cars: Variant, others: Array, after: bool) -> Dictionary:
	var gone := _seconds(now - leaving.moves)
	if leaving.has("is_gone") or gone < 0.0:
		return {}
	var along: float = CabDrive.driven(gone) - leaving.get("held", 0.0)
	var pose := CabDrive.pulled_out(leaving.from, WEST, Plot.NEAR_LANE, PULLS_OUT, along)
	along -= _held_up(leaving, pose.at, gone, now, cars, others)
	if leaving.held != 0.0:
		pose = CabDrive.pulled_out(leaving.from, WEST, Plot.NEAR_LANE, PULLS_OUT, along)
	if pose.at.x < GONE_WEST:
		leaving.is_gone = true
		return {}
	leaving.merge({"at": pose.at, "looked": now}, true)
	pose.brakes = now < leaving.get("brakes_until", -INF)
	return _named(_with_leaving(pose, gone, along < PULLS_OUT, gone + BLINKS), leaving.key, after)


# How much further back it is than it was a moment ago, for a car ahead of it in its lane, one pulling out into it beside it, which
# it lets in, or another cab ahead; or further on with a quicker car close behind. How far back it is in all is kept from frame to
# frame, as held.
static func _held_up(leaving: Dictionary, at: Vector2, gone: float, now: float, cars: Variant, others: Array) -> float:
	var held: float = leaving.get_or_add("held", 0.0)
	var seconds := _seconds(now - leaving.get("was", now))
	leaving.was = now
	if seconds <= 0.0 or seconds > MISSED:
		return 0.0
	var wants := CabDrive.driven(gone) - CabDrive.driven(gone - seconds)
	var was: float = leaving.get("speed", wants / seconds)
	# It picks up speed no faster than it sets off, and brakes no harder than a car does, with its brake lights on.
	var most := was + Traffic.CRUISE / CabDrive.SPEEDS_UP * seconds
	var goes := minf(wants / seconds, most) if held != 0.0 else wants / seconds
	var ahead := INF
	for car: Dictionary in _cars(cars):
		var pulls_out: bool = car.get("doing", Traffic.DRIVING) == Traffic.LEAVING and _speed(car) > 0.0
		if car.at.y > Plot.ROAD_MIDDLE and (car.at.y < Plot.ROAD_EDGE or pulls_out):
			var room: float = absf(at.x - car.at.x) - (_long(car) + Taxi.SIZE.x) / 2.0
			if car.at.y >= Plot.ROAD_EDGE and not _comes_out_ahead(car, at, was):
				continue
			if car.at.x < at.x or room < 0.0 and at.y < Plot.ROAD_EDGE:
				ahead = minf(ahead, maxf(_speed(car) + (room - KEEPS_BACK) * CLOSES, 0.0))
			elif room < KEEPS_BACK:
				goes = maxf(goes, minf(_speed(car), most))
	for other: Dictionary in others:
		if other.at.x < at.x:
			ahead = minf(ahead, maxf(other.get("speed", 0.0) + (at.x - other.at.x - Taxi.SIZE.x - KEEPS_BACK) * CLOSES, 0.0))
	goes = maxf(minf(goes, ahead), was - Traffic.BRAKES * 2.0 * seconds)
	if goes < was - SLOWING * seconds:
		leaving.brakes_until = now + BRAKES_FOR / Day.SECONDS_AN_HOUR
	leaving.speed = goes
	leaving.held = held + wants - goes * seconds
	return leaving.held - held


# Whether a car pulling out will be in the lane before the cab, going along it at speed from at, is all the way past.
static func _comes_out_ahead(car: Dictionary, at: Vector2, speed: float) -> bool:
	var goes: float = _speed(car)
	var still_to_go: float = COMES_OUT * inverse_lerp(Plot.ROAD_EDGE, Plot.LAYBY, car.at.y)
	var takes := (sqrt(goes * goes + 2.0 * Traffic.PICKS_UP * still_to_go) - goes) / Traffic.PICKS_UP
	return at.x - speed * takes > car.at.x - still_to_go - (_long(car) + Taxi.SIZE.x) / 2.0 - KEEPS_BACK


# The cab to town that stopped behind a cab home waiting at the rank: it waits there until that one's gone, then eases up to
# the rank once it's let everyone out, and is the cab parked there from then on. If the cab home went without going anywhere
# (nobody in it, so it's the one parked at the rank now), this one pulls out past it. {} once it's out of sight, or at the
# rank.
static func _on_from_the_rank(in_state: Dictionary, now: float, place: String, entry: Dictionary, seen: Dictionary) -> Dictionary:
	var to: Vector2 = entry.to
	# Once it's on its way past it goes on, whoever hops in there.
	if now < entry.get("goes_at", INF):
		if _waits_at_rank(in_state, place):
			entry.erase("goes_at")
			return _standing(to, EAST, "out", entry.at, now, INF, true)
		for key in _homes_from(in_state, place):
			var ahead := Taxi.cab_of(in_state, key)
			if ahead.get("doing", "") == "going":
				var part := _seconds(now - maxf(departs_at(in_state, key, seen, place), entry.at + Taxi.DROPS_OFF)) - BLINKS
				if part >= EASES_UP:
					seen["rank filled:%s:" % place] = ahead.get("left", ahead.at - Taxi.RIDE)
					return {}
				return _standing(to.lerp(Taxi.RANKS[place].at, smoothstep(0.0, 1.0, maxf(part, 0.0) / EASES_UP)), EAST, "out", entry.at, now, INF, true)
		entry.get_or_add("goes_at", maxf(now, entry.at + STANDS / Day.SECONDS_AN_HOUR))
		if now < entry.goes_at:
			return _standing(to, EAST, "out", entry.at, now, INF, true)
	return _off_east(place, to, entry.goes_at, now, "out", true, true)


# Driving off east along the main street, or the mine's track, from a stop at from: blinking from sets_off, then out into its lane.
# With passes, it's out past the cab at the rank first. {} once it's out of sight.
static func _off_east(place: String, from: Vector2, sets_off: float, now: float, key: String, passes := false, after := false) -> Dictionary:
	var gone := _seconds(now - sets_off) - BLINKS
	var along := CabDrive.driven(gone)
	if along > GONE_ALONG and gone >= SEEN_GOING:
		return {}
	if gone < 0.0:
		return _standing(from, EAST, key, -INF, now, sets_off, after)
	var rank: Vector2 = Taxi.RANKS[place].at
	var lane: float = Taxi.RANKS[place].lane
	var past := Vector2(rank.x + PAST, maxf(lane, rank.y + SWINGS))
	var pose := CabDrive.pulled_out(from, EAST, past.y if passes else lane, OUT_OF_RANK, along)
	if passes and pose.at.x > past.x:
		pose = CabDrive.pulled_out(past, EAST, lane, OUT_OF_RANK, pose.at.x - past.x)
	return _named(_with_leaving(pose, gone, along < OUT_OF_RANK, gone + BLINKS), key, after)


# Pulling up at the stop to be there at at: from the near lane, off onto the verge, to the stand or behind it. How it comes and
# where it's heading are decided once, as it comes into sight.
static func _pulling_up(in_state: Dictionary, now: float, seen: Dictionary, cars: Variant, key: String, at: float) -> Dictionary:
	var id := "%s@%s" % [key, at]
	var stand := Taxi.stand_of(in_state)
	var left := _seconds(at - now)
	var comes: Array = seen.get("comes:%s" % id, [])
	if comes.is_empty():
		comes = _how_it_comes(cars, stand, left)
	var to := _target(seen, Town.STOP, key, id, func() -> Vector2: return _behind_stand(in_state, seen, key) if _stand_is_held(in_state, now, seen, cars, key, at, at - comes[1] / Day.SECONDS_AN_HOUR) else stand)
	if not seen.has("comes:%s" % id):
		# Behind one that's still on its way it comes just as that does, so it's as far behind it all along.
		if to != stand:
			var ahead := _comes_ahead(in_state, seen, key, at)
			comes = ahead if not ahead.is_empty() else _how_it_comes(cars, to, left)
		seen["comes:%s" % id] = comes
	left -= comes[1]
	seen["gets there:%s:%s" % [Town.STOP, key]] = at - comes[1] / Day.SECONDS_AN_HOUR
	return _named(_with_arriving(_comes(to, left, comes), left, comes[0], PULLS_OFF, now, comes[2]), key)


# How the last cab on its way to the stop ahead of the cab key, there at at, is coming, or [].
static func _comes_ahead(in_state: Dictionary, seen: Dictionary, key: String, at: float) -> Array:
	var out := []
	var last := -INF
	for other in Taxi.CABS:
		var cab := Taxi.cab_of(in_state, other)
		if other != key and _is_on_the_way(cab, other) and cab.at <= at and cab.at > last and seen.has("comes:%s@%s" % [other, cab.at]):
			last = cab.at
			out = seen["comes:%s@%s" % [other, cab.at]]
	return out


# On its way to stop at to, this many real seconds before it does, comes being one of COMES.
static func _comes(to: Vector2, left: float, comes: Array) -> Dictionary:
	return CabDrive.pulling_in(to, WEST, Plot.NEAR_LANE, PULLS_OFF, CabDrive.still_to_go(left, comes[0], comes[2]))


# Which of COMES keeps clearest of the cars there are, all going on as they are, with this many real seconds to go.
static func _how_it_comes(cars: Variant, stand: Vector2, left: float) -> Array:
	var on_the_road := _cars(cars)
	var best: Array = COMES[0]
	var least := INF
	for one: Array in COMES:
		var hits := _hits(on_the_road, stand, left, func(after: float) -> Dictionary: return _comes(stand, left - after - one[1], one))
		if hits < least:
			least = hits
			best = one
		if hits == 0:
			break
	return best


# Whether the lane's clear for it to pull out from from, with the cars all going on as they are.
static func _lets_out(cars: Variant, from: Vector2) -> bool:
	return _hits(_cars(cars), from, LOOKS_FOR, func(after: float) -> Dictionary: return CabDrive.pulled_out(from, WEST, Plot.NEAR_LANE, PULLS_OUT, CabDrive.driven(after))) == 0


# How many times it comes too near a car over the next this many real seconds, drawn where drives says after so many. One it would
# touch counts as TOUCHES of those, as with no gap anywhere it's better close to a car than through it, and out of sight than not.
static func _hits(cars: Array, by: Vector2, seconds: float, drives: Callable) -> int:
	var out := 0
	var near := cars.filter(func(car: Dictionary) -> bool: return car.at.y > Plot.ROAD_MIDDLE and (car.at.y < Plot.ROAD_EDGE or _speed(car) > 0.0))
	if near.is_empty():
		return 0
	for i in ceili(seconds / LOOKS_EVERY):
		var after := i * LOOKS_EVERY
		var pose: Dictionary = drives.call(after)
		var box := CabDrive.box(pose)
		for car: Dictionary in near:
			var at: Vector2 = car.at + Vector2(_speed(car) * WEST * after, 0.0)
			var takes := Vector2(_long(car), Highway.WIDE)
			if box.overlaps(Box.of(at, takes + ROOM)):
				out += 1 if not box.overlaps(Box.of(at, takes)) else TOUCHES.y if absf(pose.at.x - by.x) < SEES else TOUCHES.x
	return out


static func _cars(cars: Variant) -> Array:
	return cars.call() if cars is Callable else cars


static func _long(car: Dictionary) -> float:
	return VehicleLook.LONG.get(car.get("kind", ""), VehicleLook.LONG.car) * Highway.SCALE


# As fast as the road, unless it says.
static func _speed(car: Dictionary) -> float:
	return car.get("speed", Traffic.CRUISE)


# Pulling in to a rank, or to behind it, with this many real seconds until it would be at the rank. Stopping further back it's
# there sooner, so it's the same drive up to where it slows.
static func _pulling_in(place: String, to: Vector2, left: float, now: float, key: String) -> Dictionary:
	left -= (Taxi.RANKS[place].at.x - to.x) / Traffic.CRUISE
	var pose := CabDrive.pulling_in(to, EAST, Taxi.RANKS[place].lane, INTO_RANK[place], CabDrive.still_to_go(left))
	return _named(_with_arriving(pose, left, CabDrive.SLOWS_OVER, INTO_RANK[place], now), key)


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


# Where an arriving cab's heading: decided once, and kept as the place's latest for that cab.
static func _target(seen: Dictionary, place: String, key: String, id: String, decide: Callable) -> Vector2:
	var at := "to:%s" % id
	if not seen.has(at):
		seen[at] = decide.call()
	seen["to:%s:%s" % [place, key]] = seen[at]
	return seen[at]


# It's arrived, or will at at: kept, so it's still drawn once the host's let it go.
static func _arrived(seen: Dictionary, place: String, key: String, at: float, to: Callable) -> void:
	var entry: Dictionary = seen.get_or_add("arrived:%s:%s" % [place, key], {})
	if entry.get("at", -1.0) != at:
		entry.clear()
		entry.merge({"at": at, "to": to.call()})


# Standing, in line with the road: rocking back as it stopped at stopped, and blinking to pull out from blinks_from.
static func _standing(at: Vector2, way: float, key: String, stopped: float, now: float, blinks_from := INF, after := false) -> Dictionary:
	var pose := CabDrive.straight(at, way)
	pose.dips = _rocks(_seconds(now - stopped))
	pose.blinks = 1 if _is_blink(_seconds(now - blinks_from)) else 0
	return _named(pose, key, after)


# With its lights and its nose as they are this many real seconds before it stops, blinking to its left, the side it pulls off
# to, from SIGNALS before it eases over within long. It comes at speed until it slows.
static func _with_arriving(pose: Dictionary, left: float, slows_over: float, long: float, now: float, speed := Traffic.CRUISE) -> Dictionary:
	pose.brakes = left > 0.0 and left < slows_over
	pose.dips = DIPS * smoothstep(slows_over, slows_over - 0.5, left) if left > 0.0 else _rocks(-left)
	pose.blinks = -1 if left > 0.0 and CabDrive.still_to_go(left, slows_over, speed) < long + SIGNALS and _is_blink(_seconds(now)) else 0
	return pose


# This many real seconds after it's moved off, blinking to its right while it's pulling out, from as long ago as blinks_for.
static func _with_leaving(pose: Dictionary, gone: float, pulls_out: bool, blinks_for: float) -> Dictionary:
	pose.dips = -SQUATS * smoothstep(0.0, 0.3, gone) * (1.0 - smoothstep(CabDrive.SPEEDS_UP / 2.0, CabDrive.SPEEDS_UP, gone))
	pose.blinks = 1 if pulls_out and _is_blink(blinks_for) else 0
	return pose


# How far its nose is down this many real seconds after it's stopped.
static func _rocks(since: float) -> float:
	return DIPS * exp(-ROCKS.x * since) * cos(ROCKS.y * since) if since >= 0.0 and since < 2.0 else 0.0


# Whether a blinker's lit, this many real seconds after it's put on.
static func _is_blink(since: float) -> bool:
	return since >= 0.0 and fposmod(since, BLINK * 2.0) < BLINK


static func _named(pose: Dictionary, key: String, after := false) -> Dictionary:
	pose.merge({"key": key, "id": ("after " + key) if after else key})
	if after:
		pose.after = true
	return pose


# Game hours as real seconds.
static func _seconds(hours: float) -> float:
	return hours * Day.SECONDS_AN_HOUR


# Whether it kicks up dust where it's drawn in a place: with its back wheels off the highway, and everywhere at the mine.
static func _is_on_dirt(place: String, pose: Dictionary) -> bool:
	return place == Mine.IN_MINE or place == Town.STOP and pose.at.y - sin(pose.facing) * CabDrive.AXLE > Plot.ROAD_TO


# When something kept for a cab was last wanted: the time it's for, but a cab leaving the stop can wait a long while there first,
# behind another one or for a gap, so it's from when it was last looked at.
static func _last_needed(seen: Dictionary, key: String) -> float:
	var time := key.get_slice("@", 1).to_float()
	return maxf(time, seen[key].get("looked", time)) if key.begins_with("leaving:") else time


# Each cab drawn where it is, at now, by one of looks: one drawing a cab goes on drawing it, so its wheels roll on. Gives the
# poses.
static func follow_all(looks: Array, in_state: Dictionary, now: float, place: String, cars: Variant, seen: Dictionary, mine := "") -> Array:
	for key: String in seen.keys():
		if "@" in key and _last_needed(seen, key) < now - FORGETS_AFTER:
			seen.erase(key)
	var all := poses(in_state, now, place, seen, cars, mine)
	for pose: Dictionary in all:
		pose.on_dirt = _is_on_dirt(place, pose)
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
		_dust.emitting = false
		return
	position = Vector3(where.at.x, 0.0, where.at.y)
	rotation.y = -where.facing
	var at := Vector2(position.x, position.z)
	var moved: float = (at - _was).dot(Vector2.from_angle(where.facing)) / SCALE if _was != null else 0.0
	_was = at
	_rolled += moved
	for wheel in _wheels:
		wheel.rotation.z = -_rolled / WHEEL
	for hub in _steered:
		hub.rotation.y = -where.get("steer", 0.0)
	_shell.rotation.z = -where.get("dips", 0.0)
	_brakes.visible = where.get("brakes", false)
	for side: int in _blinkers:
		_blinkers[side].visible = where.get("blinks", 0) == side
	_dust.emitting = moved > 0.01 and where.get("on_dirt", false)


# Its brake lights lit, over its tail lights: one at each side, hot in the middle.
static func _brake_lights() -> Blocks:
	var blocks := Blocks.new()
	for z in [-0.23, 0.23]:
		blocks.box(Vector3(-0.95, 0.42, z), Vector3(0.05, 0.15, 0.24), Blocks.lamp(BRAKING))
		blocks.box(Vector3(-0.96, 0.42, z), Vector3(0.05, 0.08, 0.12), Blocks.lamp(BRAKES_HOT))
	return blocks


# Its blinkers on one side, lit: round the corners, front and back, so they show from the side as well.
static func _blinker(side: int) -> Blocks:
	var blocks := Blocks.new()
	for x in [-0.9, 0.9]:
		blocks.box(Vector3(x, 0.42, 0.35 * side), Vector3(0.15, 0.15, 0.13), Blocks.lamp(BLINKING))
	return blocks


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
