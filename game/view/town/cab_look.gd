class_name CabLook
extends Node3D

# Wal's cab: a cream sedan with a darker stripe down its sides and a roof light reading TAXI in the game's letters. No firm's
# livery, no real brand. Each PC draws it from state.taxi (see poses), at road speed and never faster: pulling up at the stand
# at the stop and waiting there, driving off up the highway with whoever's in it, pulling in along the main street to the rank
# in the middle of town, and parked at the rank while anyone's in town. It's never traffic, so it can't take a spot or block a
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
# Half a lane's width, and a car's length past the stand.
const LANE_HALF := 1.0
const CLEAR_AHEAD := 2.5
# Leaving, it's up to the road's speed over SPEEDS_UP real seconds and holds it. At the stop it pulls out into the near lane
# over PULLS_OUT along, as a car does (Traffic.TURNS_OUT), if the lane's clear as it sets off, or else keeps to the verge. It's
# drawn until it's out of sight, west of GONE_AT_STOP or east of GONE_IN_TOWN, but never before the riders' view has gone black.
const SPEEDS_UP := 1.5
const PULLS_OUT := 6.0
# Setting off it's slow, so only a car close behind can catch it up before it's at the road's speed: within CLEAR_BEHIND of the
# land's west end, which covers one setting off from behind the stand too.
const SETS_OFF_FROM := 0.0
const GONE_AT_STOP := -30.0
const GONE_IN_TOWN := 66.0
const SEEN_GOING := RideView.DRIVES_OFF + RideView.FADES
# One that arrives to find the stand taken by a cab waiting there, or coming to be there first, stops this far behind, and waits
# there until that one's gone. In town it's TOWN_BEHIND, room to swing out past the cab at the rank if that one stays. A cab
# home stands at the stand STANDS real seconds after dropping everyone off, and drives on.
const BEHIND := 3.5
const TOWN_BEHIND := 5.0
const STANDS := 1.5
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


# Where the cabs are drawn in a place, at now: up to two {at, facing, key, id}, in the place's own cells. key is the cab's
# ("out", "home", "last"), or "parked" for the one at the rank. A pose that's after the cab's ride is over, drawn from what the
# view saw, has after true.
# seen is the view's own memory, kept from frame to frame and filled in here: whether a cab took the lane, which spot a cab
# arriving is heading for, and which cabs arrived, to draw them driving on after the host's let them go. Each is decided once,
# so nothing jumps. cars are the cars as they're drawn, or a Callable that gives them, for whether the lane's clear.
static func poses(in_state: Dictionary, now: float, place: String, seen: Variant = null, cars: Variant = []) -> Array:
	var memory: Dictionary = seen if seen is Dictionary else {}
	var all := _in_town(in_state, now, memory) if place == Town.IN_TOWN else _at_the_stop(in_state, now, memory, cars)
	var out := []
	# Two cabs are never drawn one over the other: the one that matters less isn't drawn. The cab riders are watching matters
	# most, then the rest in the order they're found.
	var watched := all.filter(func(pose: Dictionary) -> bool: return is_watched(in_state, pose))
	for pose: Dictionary in watched + all.filter(func(pose: Dictionary) -> bool: return not pose in watched):
		if out.all(func(other: Dictionary) -> bool: return not overlaps(other, pose)):
			out.append(pose)
	return out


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


# At the stop: the cab to town pulling up, waiting and driving off, even empty; and a cab home pulling up, behind the cab to
# town if that's waiting, then driving on.
static func _at_the_stop(in_state: Dictionary, now: float, seen: Dictionary, cars: Variant) -> Array:
	var out := []
	var to_town := Taxi.cab_of(in_state, "out")
	match to_town.get("doing", ""):
		"coming":
			var id := "out@%s" % to_town.at
			var left := _seconds(to_town.at - now)
			if left <= IN_SIGHT:
				out.append(_pulling_up(left, "out", id, _lane(seen, id, cars)))
		"waiting":
			out.append(_there(Taxi.STAND, PI, "out"))
		"going":
			out.append(_off_west(Taxi.STAND, _seconds(now - to_town.until), "out", _lane(seen, "leaving@%s" % to_town.until, cars, SETS_OFF_FROM)))
		"":
			# Gone with nobody in it: it drives off all the same. Nobody can ring again until AFTER_EMPTY after.
			var left_empty := _left_empty(in_state)
			if left_empty > 0.0 and now >= left_empty:
				out.append(_off_west(Taxi.STAND, _seconds(now - left_empty), "out", _lane(seen, "leaving@%s" % left_empty, cars, SETS_OFF_FROM)))
	for key in ["home", "last"]:
		var cab := Taxi.cab_of(in_state, key)
		if Taxi.is_dropping_off(cab):
			_arrived(seen, Town.STOP, key, cab.at, _target_of(seen, Town.STOP, key, func(): return _stop_target(in_state, cab.at)))
		elif cab.get("doing", "") == "going":
			var left := _seconds(cab.at - now)
			if left <= IN_SIGHT:
				var id := "%s@%s" % [key, cab.at]
				var to := _target(seen, Town.STOP, key, id, func(): return _stop_target(in_state, cab.at))
				out.append(_pulling_up(left, key, id, _lane(seen, id, cars), to))
	for key in ["home", "last"]:
		var entry: Variant = seen.get("arrived:%s:%s" % [Town.STOP, key])
		if entry is Dictionary:
			var pose := _on_from_the_stand(in_state, now, entry, key, seen, cars)
			if pose.is_empty():
				seen.erase("arrived:%s:%s" % [Town.STOP, key])
			else:
				out.append(pose)
	return out.filter(func(pose: Dictionary) -> bool: return not pose.is_empty())


# In town: a cab home waiting at the rank and driving off, the cab to town pulling in, behind the cab home if that's waiting,
# and the one parked at the rank while anyone's in town.
static func _in_town(in_state: Dictionary, now: float, seen: Dictionary) -> Array:
	var out := []
	var to_town := Taxi.cab_of(in_state, "out")
	var is_coming: bool = to_town.get("doing", "") == "going"
	# The cab to town pulling in is the cab at the rank from then on: one that's waiting there is drawn behind it, and one that
	# comes to wait there while it pulls in is the same cab.
	var takes_rank := false
	if is_coming and _seconds(to_town.at - now) <= IN_SIGHT:
		var id := "out@%s" % to_town.at
		var to := _target(seen, Town.IN_TOWN, "out", id, func(): return Town.RANK - Vector2(TOWN_BEHIND, 0.0) if _waits_at_rank(in_state) else Town.RANK)
		takes_rank = to == Town.RANK
		# One that stops behind is drawn on from what's seen, once the host's let it go.
		if not takes_rank:
			_arrived(seen, Town.IN_TOWN, "out", to_town.at, to)
		out.append(_eased_in(_seconds(to_town.at - now), IN_SIGHT, to - Vector2(TOWN_FROM, 0.0), to, 0.0, "out"))
	var on_the_road := false
	var dropping := {}
	for key in ["home", "last"]:
		var cab := Taxi.cab_of(in_state, key)
		if cab.get("doing", "") == "waiting":
			if not takes_rank:
				out.append(_there(Town.RANK, 0.0, key))
		elif Taxi.is_dropping_off(cab):
			dropping = cab
		elif cab.get("doing", "") == "going":
			on_the_road = true
			out.append(_off_east(Town.RANK, _seconds(now - cab.until), key))
	var entry: Variant = seen.get("arrived:%s:out" % Town.IN_TOWN)
	if entry is Dictionary and now > entry.at:
		var pose := _on_from_the_rank(in_state, now, entry, seen)
		if pose.is_empty():
			seen.erase("arrived:%s:out" % Town.IN_TOWN)
		else:
			out.append(pose)
	# Parked: whoever's in town can walk to it and hop in. Never while a cab home is on the road or waiting, and it gives way to
	# the cab to town, pulling away as that comes into sight, so the rank's never empty. As a cab home's ride ends, the next one
	# pulls in.
	var anyone := Taxi.who_is_in_town(in_state).any(func(name): return Homestead.where_of(in_state, name) == Town.IN_TOWN)
	if anyone and not on_the_road:
		var gives_way: float = to_town.get("at", 0.0) - IN_SIGHT / Day.SECONDS_AN_HOUR
		if is_coming and now >= gives_way:
			if dropping.is_empty() and takes_rank:
				out.append(_off_east(Town.RANK, _seconds(now - gives_way), "parked"))
		elif not _waits_at_rank(in_state) and not dropping.is_empty():
			out.append(_eased_in(_seconds(dropping.until - now), PARKS_IN, Town.RANK - Vector2(Traffic.CRUISE * PARKS_IN / 2.0, 0.0), Town.RANK, 0.0, "parked"))
		elif not _waits_at_rank(in_state):
			out.append(_there(Town.RANK, 0.0, "parked"))
	return out.filter(func(pose: Dictionary) -> bool: return not pose.is_empty())


# A cab home that's dropped everyone at the stop: it stands a moment, then drives on. One that stopped behind the cab to town
# waits there until that's gone, and follows it out the way it went. {} once it's out of sight.
static func _on_from_the_stand(in_state: Dictionary, now: float, entry: Dictionary, key: String, seen: Dictionary, cars: Variant) -> Dictionary:
	var to: Vector2 = entry.to
	var stood: float = entry.at + STANDS / Day.SECONDS_AN_HOUR
	var lane_id := "leaving@%s" % stood
	var sets_off := stood
	if to != Taxi.STAND:
		var ahead := Taxi.cab_of(in_state, "out")
		var left_empty := _left_empty(in_state)
		if ahead.get("doing", "") == "waiting":
			sets_off = INF
		elif ahead.get("doing", "") == "going":
			lane_id = "leaving@%s" % ahead.until
			sets_off = maxf(ahead.until, stood)
		elif ahead.is_empty() and left_empty >= entry.at:
			lane_id = "leaving@%s" % left_empty
			sets_off = maxf(left_empty, stood)
		else:
			sets_off = maxf(entry.get_or_add("free_at", now), stood)
	if now < sets_off:
		return _there(to, PI, key, true)
	return _off_west(to, _seconds(now - sets_off), key, _lane(seen, lane_id, cars, SETS_OFF_FROM), true)


# The cab to town that stopped behind a cab home waiting at the rank: it waits there until that one's gone, and follows it out
# along the street. If it went without going anywhere (nobody in it, so it's the one parked at the rank now), this one swings
# out past it. {} once it's out of sight.
static func _on_from_the_rank(in_state: Dictionary, now: float, entry: Dictionary, _seen: Dictionary) -> Dictionary:
	var to: Vector2 = entry.to
	var ahead := Taxi.cab_of(in_state, "home")
	if _waits_at_rank(in_state):
		return _there(to, 0.0, "out", true)
	if ahead.get("doing", "") == "going" and not Taxi.is_dropping_off(ahead):
		return _off_east(to, _seconds(now - maxf(ahead.until, entry.at)), "out", false, true)
	return _off_east(to, _seconds(now - entry.get_or_add("free_at", now)), "out", true, true)


# Driving off west along the highway from a stop at from: along the near lane, pulling out into it as a car does, or with
# takes_lane false along the verge. {} once it's out of sight.
static func _off_west(from: Vector2, gone: float, key: String, takes_lane: bool, after := false) -> Dictionary:
	var along := driven(gone)
	var x := from.x - along
	if x < GONE_AT_STOP and gone >= SEEN_GOING:
		return {}
	var y := lerpf(from.y, Plot.NEAR_LANE, smoothstep(0.0, PULLS_OUT, along)) if takes_lane else from.y
	return _there(Vector2(x, y), PI, key, after)


# Driving off east along the main street from a stop at from, swinging out into the street first, nose first, if swings. {}
# once it's out of sight.
static func _off_east(from: Vector2, gone: float, key: String, swings := false, after := false) -> Dictionary:
	var along := driven(gone)
	var x := from.x + along
	if x > GONE_IN_TOWN and gone >= SEEN_GOING:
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


# Where a cab home getting there at gets_there stops at the stop: at the stand, or behind the cab to town if that's waiting
# there or will be there first.
static func _stop_target(in_state: Dictionary, gets_there: float) -> Vector2:
	var to_town := Taxi.cab_of(in_state, "out")
	var is_first: bool = to_town.get("doing", "") == "coming" and to_town.get("at", INF) <= gets_there
	return Taxi.STAND + Vector2(BEHIND, 0.0) if _is_waiting(in_state, "out") or is_first else Taxi.STAND


static func _is_waiting(in_state: Dictionary, key: String) -> bool:
	return Taxi.cab_of(in_state, key).get("doing", "") == "waiting"


# Whether a cab home's waiting at the rank in town.
static func _waits_at_rank(in_state: Dictionary) -> bool:
	return _is_waiting(in_state, "home") or _is_waiting(in_state, "last")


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


# The latest spot that cab was seen heading for in the place, or decide's.
static func _target_of(seen: Dictionary, place: String, key: String, decide: Callable) -> Vector2:
	return seen.get("to:%s:%s" % [place, key], decide.call())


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
static func follow_all(looks: Array, in_state: Dictionary, now: float, place: String, cars: Variant, seen: Dictionary) -> Array:
	for key: String in seen.keys():
		if "@" in key and key.get_slice("@", 1).to_float() < now - FORGETS_AFTER:
			seen.erase(key)
	var all := poses(in_state, now, place, seen, cars)
	var left := all.duplicate()
	var free := []
	for look: CabLook in looks:
		var i := left.find_custom(func(pose: Dictionary) -> bool: return pose.id == look.drawing)
		if i >= 0:
			look.show_pose(left[i])
			left.remove_at(i)
		else:
			free.append(look)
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
