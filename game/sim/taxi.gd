class_name Taxi
extends RefCounted

# Wal's Cabs, on the host. Anyone at the stop rings for a cab to town, or to the mine once the stop has the lease on it. It comes,
# waits by the road at the west end of the land, and friends hop in or press Coming! to hold it. Whoever's in first says Let's go,
# and off it goes. Only one leaves the stop at a time, to wherever whoever rang it said. Cabs home wait where they were let out, one
# in town and one in the mine's yard, and at five one last cab takes everyone still away, from both.
#
# state.taxi is {out, home, mine, last, empty_until}. out is the cab from the stop, home the cab home from town, mine the cab home
# from the mine, and last the last cab home. Each is {} when there's none, or {by, doing, at, until, warned, riders, holds}:
#   by: whoever says when to go. Once anyone's in, it's always one of the riders.
#   doing: "coming", "waiting" or "going".
#   at: when it pulls up (Pages.now units), or once it's going, when the ride ends. A cab home that's going and has a until
#     after its at has already dropped everyone off, and is only still drawn at the stand: see is_dropping_off.
#   until: when it leaves.
#   warned: Let's go was pressed, and everyone's been told.
#   riders: names, in the order they got in.
#   holds: {name: when} for whoever pressed Coming!, until when.
#   to: only on out, where it's going, one of RANKS. Without one it's town.
#   from: only on last, {name: where they were picked up, one of RANKS}.
# empty_until: nobody can ring for a cab before this, after one left with nobody in it.
# stand: where along the road cabs wait at the stop, picked when a cab's rung (see stand_for). Without one, as in an
#   opened save, it's STAND, just past the land's west end. A cab home picks again as it sets off.
# left_at: when a cab home last drove on from the stop. The stand stays put till it's out of sight (LINGERS).
# Every time here is in Pages.now units, day × 24 + hour. Hours of the day are turned into that with today_at.

const FARE := 10
const RINGS_FROM := 8.5
const RINGS_UNTIL := 16.0
const LAST_HOME := 17.0
const LAST_WARNING := 16.75
# In game hours. A game minute is a real second.
const COMES := 5.0 / 60.0
const WAITS := 30.0 / 60.0
const HOLDS := 25.0 / 60.0
const HOLDS_AT_MOST := 90.0 / 60.0
const WARNS := 10.0 / 60.0
const RIDE := 10.0 / 60.0
const LEAVES_BY := 16.25
const DROPS_OFF := 3.0 / 60.0
const AFTER_EMPTY := 15.0 / 60.0
# Cabs home get to the stop at least this far apart, so the stand's clear for each: the ride of the later one is a little longer.
const APART := 5.0 / 60.0

# Where the cab waits at the stop when nobody's said: on the verge just past the land's west end, facing -x, in the middle between
# the road and the land, so its nose is over neither the lane nor whoever's waiting along the land as it comes in. It's as long as a car
# and as wide as the drawn one. A cab that's rung waits by whoever rang instead, at the same depth (see stand_for). BOX is what's
# kept bare for it there: where it stands, and on to SWINGS_TO, the ground its nose swings over as it pulls in.
const STAND := Vector2(-6.5, -0.8)
const SIZE := Vector2(3.0, 1.22)
const SWINGS_TO := Vector2(-2.9, 0.25)
const BOX := Rect2(STAND - SIZE / 2.0, SWINGS_TO - STAND + SIZE / 2.0)
const CABS: Array[String] = ["out", "home", "mine", "last"]
# The cabs that come home.
const HOMEWARD: Array[String] = ["home", "mine", "last"]
# Everywhere Wal goes from the stop: the cab home from there, where it waits, in the place's own cells, how far
# across the road there its cabs drive, and its name.
const RANKS := {
	Town.IN_TOWN: {"cab": "home", "at": Town.RANK, "lane": Town.CAB_LANE, "name": "Tallowwood"},
	Mine.IN_MINE: {"cab": "mine", "at": Mine.RANK, "lane": Mine.CAB_LANE, "name": "Hollow Hill"},
}
# A cab rung waits by the road at the land's front, no nearer its ends than STANDS_IN, nor across a way in from the road
# within CLEAR_OF either side. While one's about, no car stops on the roadside from KEEPS_BEHIND west of it to KEEPS_AHEAD east
# of it, where it eases off the road and pulls out again (see CabLook), and it waits where nothing's stopped there.
const STANDS_IN := 4.0
const CLEAR_OF := 2.5
const KEEPS_BEHIND := 8.0
const KEEPS_AHEAD := 12.0
# In game hours: how long after a cab home's driven on it's still drawn going, so the stand and the cars' gap stay put.
const LINGERS := 0.1

const NOT_RUNNING := "Wal's runs from 8:30 am to 4 pm."
const ON_ITS_WAY := "Wal's already on the way."
const WAITING := "Wal's cab is waiting by the road."
# While there's a cab for somewhere else.
const ELSEWHERE := "Wal's taking someone to %s first. Ring again once he's gone."
const JUST_BEEN := "Wal's only just left. Give him a minute."
const NOT_YOURS := "Whoever's in the cab first says when to go."
const NO_CAB := "There's no cab to get into."
const HANDS_HAVE_PLATES := "Put the plates down first."

# Landings at the stop stay at least this far from anyone there, and from each other.
const LANDS_APART := 1.0

var _land: WeakRef
# The day town players were last warned of the last cab. Only the host's, and not saved.
var _warned_day := -1


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# No cabs at all, as a new day or an opened save has.
static func none() -> Dictionary:
	return {"out": {}, "home": {}, "mine": {}, "last": {}, "empty_until": 0.0}


static func cab_of(in_state: Dictionary, key: String) -> Dictionary:
	var taxi: Variant = in_state.get("taxi", {})
	var cab: Variant = taxi.get(key, {}) if taxi is Dictionary else {}
	return cab if cab is Dictionary else {}


# Where a cab from the stop is going.
static func goes_to(cab: Dictionary) -> String:
	return cab.to if RANKS.has(cab.get("to", "")) else Town.IN_TOWN


# Where a cab home picks people up, or did: all of RANKS it's from.
static func leaves_from(in_state: Dictionary, key: String) -> Array:
	if key != "last":
		return RANKS.keys().filter(func(place): return RANKS[place].cab == key)
	var from: Dictionary = cab_of(in_state, "last").get("from", {})
	return [Town.IN_TOWN] if from.is_empty() else RANKS.keys().filter(func(place): return place in from.values())


# The cab home that waits in a place, or "" with none there.
static func home_key(place: String) -> String:
	return RANKS[place].cab if RANKS.has(place) else ""


# An hour of today, in Pages.now units.
static func today_at(in_state: Dictionary, hour: float) -> float:
	return in_state.day * 24.0 + hour


# Where cabs wait at the stop now.
static func stand_of(in_state: Dictionary) -> Vector2:
	var taxi: Variant = in_state.get("taxi", {})
	var x: Variant = taxi.get("stand", STAND.x) if taxi is Dictionary else STAND.x
	return Vector2(float(x), STAND.y)


# Whether someone at the stop is close enough to hop in: within reach of the cab, as at the rank. Nobody can walk past the
# land's west edge, so at STAND it's the end of the land by the road, not a distance.
static func at_the_stand(in_state: Dictionary, spot: Vector2) -> bool:
	var stand := stand_of(in_state)
	if stand == STAND:
		return -1.0 <= spot.x and spot.x <= 1.0 and -2.0 <= spot.y and spot.y <= 1.5
	return Box.of(stand, SIZE).far_from(spot) <= Homestead.REACH + Homestead.REACH_SLACK


# Whether a cab's about at the stop: rung and coming, waiting or riding off, or a cab home on its way there or dropping off.
static func is_about(in_state: Dictionary) -> bool:
	if not cab_of(in_state, "out").is_empty() or HOMEWARD.any(func(key): return cab_of(in_state, key).get("doing", "") == "going"):
		return true
	var taxi: Variant = in_state.get("taxi", {})
	return taxi is Dictionary and taxi.has("left_at") and Pages.now(in_state) < taxi.left_at + LINGERS


# The roadside columns no car stops on while a cab's about, {x: true}, as Parking.kept_clear has them.
static func keeps_clear(in_state: Dictionary) -> Dictionary:
	var out := {}
	var stand := stand_of(in_state)
	if not is_about(in_state):
		return out
	for x in range(maxi(floori(stand.x - KEEPS_BEHIND), 0), mini(ceili(stand.x + KEEPS_AHEAD), Plot.SIZE.x)):
		out[x] = true
	return out


# The cab waiting at a place's rank, in the host's units.
static func rank_box(place := Town.IN_TOWN) -> Box:
	return Box.of(Places.to_sim(place, RANKS[place].at), SIZE)


# Whether someone's within reach of the cab home where they are, and there's one there: one always waits unless it's on the road.
# spot is in the place's own cells, as it's drawn.
static func by_the_rank(in_state: Dictionary, name: String, spot: Vector2) -> bool:
	var place := Homestead.where_of(in_state, name)
	if not RANKS.has(place):
		return false
	for key in [home_key(place), "last"]:
		var cab := cab_of(in_state, key)
		if cab.get("doing", "") == "going" and not is_dropping_off(cab) and place in leaves_from(in_state, key):
			return false
	return rank_box(place).far_from(Places.to_sim(place, spot)) <= Homestead.REACH


# Whether a cab home has dropped everyone at the stop and is only still drawn at the stand.
static func is_dropping_off(cab: Dictionary) -> bool:
	return cab.get("doing", "") == "going" and cab.get("until", 0.0) > cab.get("at", 0.0)


# The i-th place to land on the stop near the stand, along the front of the land: from the west end when it's STAND, or else
# either side of it in turn. Whoever lands frees it with Walking.way_out.
static func home_spot(in_state: Dictionary, i: int) -> Vector2:
	var stand := stand_of(in_state)
	if stand == STAND:
		return Vector2(1.5 + i, 0.5)
	var off := int((i + 1) / 2.0) * (1 if i % 2 == 1 else -1)
	return Vector2(clampf(floorf(stand.x) + 0.5 + off, 1.5, Plot.SIZE.x - 1.5), 0.5)


# Who's here and at one of RANKS, or in a cab to or from it.
static func who_is_at(in_state: Dictionary, place: String) -> Array:
	return who_is_away(in_state).filter(func(name): return place in [Homestead.where_of(in_state, name), rides_for(in_state, name)])


# Which of RANKS someone in a cab is going to or coming from, or "".
static func rides_for(in_state: Dictionary, name: String) -> String:
	if Homestead.where_of(in_state, name) != Town.RIDING:
		return ""
	for key in CABS:
		var cab := cab_of(in_state, key)
		if name in cab.get("riders", []):
			return goes_to(cab) if key == "out" else cab.get("from", {}).get(name, leaves_from(in_state, key)[0])
	return Town.IN_TOWN


# Who's here and anywhere but the stop: who the day's end brings home.
static func who_is_away(in_state: Dictionary) -> Array:
	return in_state.get("people", {}).keys().filter(func(name): return in_state.people[name].get("here", false) and Homestead.where_of(in_state, name) != Town.STOP)


# Why name can't ring for a cab to one of RANKS now, in the request's own words, or "". The Taxi app greys Ring Wal with it.
static func why_not_ring(in_state: Dictionary, name: String, to := Town.IN_TOWN) -> String:
	if not RANKS.has(to):
		return Homestead.NONSENSE
	if in_state.get("awaits_start", false):
		return Homestead.NOT_STARTED
	if Homestead.where_of(in_state, name) != Town.STOP:
		return Homestead.AWAY
	if to == Mine.IN_MINE and not Lease.is_held(in_state):
		return Lease.NEEDS
	if in_state.hour < RINGS_FROM or in_state.hour >= RINGS_UNTIL:
		return NOT_RUNNING
	var out := cab_of(in_state, "out")
	if not out.is_empty():
		if goes_to(out) != to and out.doing != "going":
			return ELSEWHERE % TownWords.THERE[goes_to(out)]
		return WAITING if out.doing == "waiting" else JUST_BEEN if out.doing == "going" else ON_ITS_WAY
	if Pages.now(in_state) < in_state.get("taxi", {}).get("empty_until", 0.0):
		return JUST_BEEN
	if in_state.money < FARE:
		return Orders.TOO_DEAR
	return ""


# Asking Wal's Cabs for a cab to one of RANKS. Only from the stop (Homestead's gate sees to that), never a contact, nor the day's call.
func ring(name: String, to := Town.IN_TOWN) -> String:
	var state := _home().state
	var why := why_not_ring(state, name, to)
	if why != "":
		return why
	var now := Pages.now(state)
	var stand := stand_for(name)
	if stand != stand_of(state).x:
		_home().change({"do": "taxi_cab", "cab": "stand", "taxi": stand})
	_put("out", {"to": to, "by": name, "doing": "coming", "at": now + COMES, "until": now + COMES, "warned": false, "riders": [], "holds": {}})
	_news("coming", "out")
	return ""


# Into the cab waiting where they are: by the stand at the stop, or at the rank in town or the mine's yard, where it's the cab home,
# and there's one waiting as soon as anyone gets in.
func hop_in(name: String) -> String:
	var home := _home()
	var state := home.state
	var where_now := Homestead.where_of(state, name)
	var key := "out" if where_now == Town.STOP else home_key(where_now)
	if key == "":
		return Homestead.IN_THE_CAB
	var spot := home.spot_of(name)
	if key == "out":
		if cab_of(state, "out").get("doing", "") != "waiting":
			return NO_CAB
		if not at_the_stand(state, spot):
			return Homestead.TOO_FAR
	else:
		# One still at the stand at the stop, dropping friends off, is done with: a new one comes to the rank.
		var waiting := cab_of(state, key)
		if not waiting.is_empty() and waiting.doing != "waiting" and not is_dropping_off(waiting):
			return NO_CAB
		if rank_box(where_now).far_from(spot) > Homestead.REACH + Homestead.REACH_SLACK:
			return Homestead.TOO_FAR
	if not state.people[name].get("plates", []).is_empty():
		return HANDS_HAVE_PLATES
	var now := Pages.now(state)
	var cab := cab_of(state, key).duplicate(true)
	if cab.is_empty() or is_dropping_off(cab):
		cab = {"by": name, "doing": "waiting", "at": now, "until": minf(now + WAITS, today_at(state, LAST_HOME)), "warned": false, "riders": [], "holds": {}}
	if not cab.by in cab.riders:
		cab.by = name
	cab.riders.append(name)
	cab.holds.erase(name)
	home.send_to(name, Town.RIDING, Town.RIDING_SPOT)
	_put(key, cab)
	return ""


# Out of the cab while it's still waiting, back where it is.
func hop_out(name: String) -> String:
	var home := _home()
	var key := _riding_in(name)
	if key == "":
		return NO_CAB
	var cab := cab_of(home.state, key).duplicate(true)
	if cab.doing != "waiting":
		return Homestead.IN_THE_CAB
	cab.riders.erase(name)
	if cab.by == name and not cab.riders.is_empty():
		cab.by = cab.riders[0]
	_put(key, cab)
	if key == "out":
		home.send_to(name, Town.STOP, landing([]))
	else:
		var place: String = leaves_from(home.state, key)[0]
		home.send_to(name, place, _place_landing(place))
	return ""


# "Coming!": wait for me. It holds the cab for HOLDS, but never past HOLDS_AT_MOST after it pulled up, nor its cap. Once
# everyone's been warned it's leaving, it never makes it leave any sooner than they were told.
func coming(name: String) -> String:
	var home := _home()
	var state := home.state
	var where_now := Homestead.where_of(state, name)
	var key := "out" if where_now == Town.STOP else home_key(where_now)
	var cab := cab_of(state, key).duplicate(true)
	if cab.get("doing", "") != "waiting":
		return NO_CAB
	var now := Pages.now(state)
	var most := minf(cab.at + HOLDS_AT_MOST, _cap(key))
	cab.holds[name] = minf(now + HOLDS, most)
	var until := minf(maxf(cab.until, cab.holds[name]), most)
	cab.until = maxf(cab.until, until) if cab.warned else until
	_put(key, cab)
	return ""


# "Let's go", by whoever's in first. If everyone who could come is in, it goes now. Otherwise it warns everyone, and goes WARNS
# later, or once the last Coming! runs out.
func go(name: String) -> String:
	var home := _home()
	var key := _riding_in(name)
	var cab := cab_of(home.state, key) if key != "" else {}
	if cab.is_empty() or cab.by != name:
		return NOT_YOURS
	if cab.doing != "waiting":
		return ""
	if _all_in(key):
		_leave(key)
		return ""
	if cab.warned:
		return ""
	var now := Pages.now(home.state)
	var latest: float = now + WARNS
	for held: float in cab.holds.values():
		latest = maxf(latest, held)
	_put(key, cab.merged({"until": minf(latest, _cap(key)), "warned": true}, true))
	_news("leaving", key)
	return ""


# Out of every cab, as they go away: whoever's left in says when to go.
func forget(name: String) -> void:
	var state := _home().state
	for key in CABS:
		var cab := cab_of(state, key)
		if cab.is_empty() or not (name in cab.riders or cab.holds.has(name) or cab.by == name):
			continue
		cab = cab.duplicate(true)
		cab.riders.erase(name)
		cab.holds.erase(name)
		if cab.by == name:
			cab.by = cab.riders[0] if not cab.riders.is_empty() else ""
		_put(key, cab)


# The day's over: anyone in town, riding or in the mine is back at the stop, and there are no cabs. Nobody pays.
func bring_everyone_home() -> void:
	var home := _home()
	var landed: Array = []
	for name in who_is_away(home.state):
		var spot := landing(landed)
		landed.append(spot)
		home.send_to(name, Town.STOP, spot)
	for key in CABS:
		if not cab_of(home.state, key).is_empty():
			_put(key, {})


func step(_seconds: float) -> void:
	var state := _home().state
	var now := Pages.now(state)
	_step_out(now)
	if state.hour >= LAST_WARNING and _warned_day != state.day:
		_warned_day = state.day
		var away := _waiting_for_the_last()
		if not away.is_empty():
			_home().change({"do": "taxi", "what": "last_warning", "cab": "last", "by": "", "riders": away})
	# Before the cabs home, so one waiting until five takes everyone left there with it.
	if state.hour >= LAST_HOME:
		_last_cab(now)
	for key in HOMEWARD:
		_step_home(key, now)


func _step_out(now: float) -> void:
	var cab := cab_of(_home().state, "out")
	if cab.is_empty():
		return
	match cab.doing:
		"coming":
			if now >= cab.at:
				_put("out", cab.merged({"doing": "waiting", "at": now, "until": minf(now + WAITS, _cap("out"))}, true))
				_news("here", "out")
		"waiting":
			if now >= cab.until or cab.warned and _all_in("out"):
				_leave("out")
		"going":
			if now >= cab.at:
				_arrive_there(cab)


func _step_home(key: String, now: float) -> void:
	var cab := cab_of(_home().state, key)
	if cab.is_empty():
		return
	if cab.doing == "waiting":
		if now >= cab.until or cab.warned and _all_in(key):
			_leave(key)
	elif is_dropping_off(cab):
		if now >= cab.until:
			_put(key, {})
	elif now >= cab.at:
		_arrive_home(key, cab)


# It leaves: with anyone in, they pay, once, whatever's left up to the fare. With nobody in, it's gone, and the one from the stop needs a
# rest before anyone rings again.
func _leave(key: String, what := "left") -> void:
	var home := _home()
	var cab := cab_of(home.state, key)
	var now := Pages.now(home.state)
	if cab.riders.is_empty():
		_put(key, {})
		if key == "out":
			home.change({"do": "taxi_cab", "cab": "empty_until", "taxi": now + AFTER_EMPTY})
		return
	home.pay_town(mini(FARE, home.state.money))
	_put(key, cab.merged({"doing": "going", "at": now + RIDE if key == "out" else _gets_home(key, now), "until": now, "left": now}, true))
	_news(what, key)


# When a cab home setting off now gets to the stop: RIDE later, or once the stand's clear of the others on their way there.
func _gets_home(key: String, now: float) -> float:
	var others := HOMEWARD.filter(func(other): return other != key and cab_of(_home().state, other).get("doing", "") == "going").map(func(other): return cab_of(_home().state, other).at)
	others.sort()
	var at := now + RIDE
	for other: float in others:
		if absf(at - other) < APART:
			at = other + APART
	return at


# Everyone out where the cab from the stop was going. Only in town is there a trip to count what's bought on.
func _arrive_there(cab: Dictionary) -> void:
	var home := _home()
	var place := goes_to(cab)
	var arrived: Array = cab.riders.filter(func(name): return home.state.people.get(name, {}).get("here", false) and Homestead.where_of(home.state, name) == Town.RIDING)
	var town: Dictionary = home.state.get("town", {}).duplicate(true)
	var trips: Dictionary = town.get_or_add("trips", {})
	var landed: Array = []
	for i in arrived.size():
		var spot := _place_landing(place, landed, i)
		landed.append(spot)
		home.send_to(arrived[i], place, spot)
		# A second trip the same day keeps what the first carried and has coming.
		trips.get_or_add(arrived[i], {"carried": {}, "coming": {}})
	if not arrived.is_empty() and place == Town.IN_TOWN:
		home.change({"do": "town", "town": town})
	_put("out", {})
	home.change({"do": "taxi", "what": "in_town" if place == Town.IN_TOWN else "there", "cab": "out", "by": cab.by, "riders": arrived})


func _arrive_home(key: String, cab: Dictionary) -> void:
	var home := _home()
	var arrived: Array = cab.riders.filter(func(name): return home.state.people.get(name, {}).get("here", false) and Homestead.where_of(home.state, name) == Town.RIDING)
	var landed: Array = []
	var from := {}
	for name in arrived:
		from[name] = rides_for(home.state, name)
	for name in arrived:
		var spot := landing(landed)
		landed.append(spot)
		home.send_to(name, Town.STOP, spot)
	var now := Pages.now(home.state)
	_put(key, cab.merged({"at": now, "until": now + DROPS_OFF, "riders": [], "holds": {}}, true))
	home.change({"do": "taxi", "what": "home", "cab": key, "by": cab.by, "riders": arrived, "from": from})


# From five, anyone still away goes home straight away, for one fare: from town in the cab home if one's waiting, with everyone in
# it, or else in the last cab. With anyone at the mine, the last cab picks up from both, along with whoever's in a cab waiting at
# either.
func _last_cab(now: float) -> void:
	var state := _home().state
	var away := _waiting_for_the_last()
	if away.any(func(name): return Homestead.where_of(state, name) == Mine.IN_MINE) or _is_waiting_with_riders("mine"):
		for place: String in RANKS:
			var key := home_key(place)
			if _is_waiting_with_riders(key):
				away.append_array(cab_of(state, key).riders)
		_send_last(away, now)
		return
	var waiting := cab_of(_home().state, "home")
	if waiting.get("doing", "") == "waiting":
		waiting = waiting.duplicate(true)
		for name in away:
			waiting.riders.append(name)
			_home().send_to(name, Town.RIDING, Town.RIDING_SPOT)
		if not waiting.by in waiting.riders and not waiting.riders.is_empty():
			waiting.by = waiting.riders[0]
		_put("home", waiting)
		_leave("home")
		# Those swept in hear why, as they would in the last cab.
		if not away.is_empty():
			_home().change({"do": "taxi", "what": "last", "cab": "home", "by": waiting.by, "riders": away})
		return
	if not away.is_empty():
		_send_last(away, now)


# The last cab, with these in it, or in the one that's already left. Some may be in a cab that was waiting, which goes.
func _send_last(away: Array, now: float) -> void:
	var state := _home().state
	var cab := cab_of(state, "last").duplicate(true)
	var is_new := cab.is_empty() or is_dropping_off(cab)
	if is_new:
		cab = {"by": away[0], "doing": "waiting", "at": now, "until": now, "warned": true, "riders": [], "holds": {}, "from": {}}
	for name: String in away:
		var is_riding := Homestead.where_of(state, name) == Town.RIDING
		cab.get_or_add("from", {})[name] = rides_for(state, name) if is_riding else Homestead.where_of(state, name)
		cab.riders.append(name)
		if not is_riding:
			_home().send_to(name, Town.RIDING, Town.RIDING_SPOT)
	for key in ["home", "mine"]:
		if cab_of(state, key).get("doing", "") == "waiting":
			_put(key, {})
	_put("last", cab)
	if is_new:
		_leave("last", "last")


func _is_waiting_with_riders(key: String) -> bool:
	var cab := cab_of(_home().state, key)
	return cab.get("doing", "") == "waiting" and not cab.riders.is_empty()


# Everyone in one of RANKS and not in a cab.
func _who_is_out_at(place: String) -> Array:
	var state := _home().state
	return _home().connected().filter(func(name): return Homestead.where_of(state, name) == place)


# Who the last cab's for. Not anyone the console sent to the mine, who's there to try it out, whatever the hour.
func _waiting_for_the_last() -> Array:
	var out := []
	for place: String in RANKS:
		out.append_array(_who_is_out_at(place).filter(func(name): return not _home().digging.was_sent(name)))
	return out


# The cab name is in, or "".
func _riding_in(name: String) -> String:
	if Homestead.where_of(_home().state, name) != Town.RIDING:
		return ""
	for key in CABS:
		if name in cab_of(_home().state, key).get("riders", []):
			return key
	return ""


# Whether everyone in the cab's place is in it: everyone connected at the stop for the one from there, or in town or at the mine for
# a cab home.
func _all_in(key: String) -> bool:
	var home := _home()
	var riders: Array = cab_of(home.state, key).get("riders", [])
	var place: String = Town.STOP if key == "out" else leaves_from(home.state, key)[0]
	return home.connected().all(func(name): return name in riders or Homestead.where_of(home.state, name) != place)


# The latest a cab leaves: one from the stop by LEAVES_BY, so nobody gets there late, and a cab home by LAST_HOME.
func _cap(key: String) -> float:
	return today_at(_home().state, LEAVES_BY if key == "out" else LAST_HOME)


# Somewhere to land at the stop, near the stand, at least LANDS_APART from anyone at the stop and from those landing with them.
func landing(landed: Array) -> Vector2:
	var home := _home()
	var blocked := home.in_the_way()
	var others: Array = home.spots_here() + landed
	for i in Plot.SIZE.x - 2:
		var spot := Walking.way_out(home_spot(home.state, i), blocked)
		if others.all(func(other: Vector2) -> bool: return other.distance_to(spot) >= LANDS_APART):
			return spot
	return Walking.way_out(home_spot(home.state, 0), blocked)


# Where along the road a cab rung by name waits: by the road at the land's front, as near as it can be to where they are, not
# across a way in from the road, and where no car's stopped or stopping on the roadside it pulls in and out over. While a cab's
# still about, it's where that one is. With nowhere, it's STAND.
func stand_for(name: String) -> float:
	var home := _home()
	if is_about(home.state):
		return stand_of(home.state).x
	return _free_stand(home.spot_of(name).x if home.has_spot(name) else STANDS_IN)


# The free stand nearest near: not across a path to the road, with no driveway into a car park, and no car stopped or
# stopping on the roadside, where it pulls in and out. STAND if there's none.
func _free_stand(near: float) -> float:
	var home := _home()
	var state := home.state
	var paths := Parking.path_ends(state)
	var driveways := Parking.driveway_ends(state)
	var stopped := home.traffic.vehicles.filter(func(one: Dictionary) -> bool: return Traffic.is_on_strip(one)).map(func(one: Dictionary) -> float: return one.get("spot", one.x))
	var best := STAND.x
	for x in range(ceili(STANDS_IN), floori(Plot.SIZE.x - STANDS_IN) + 1):
		var at := float(x)
		if absf(at - near) >= absf(best - near) and best != STAND.x:
			continue
		if paths.keys().any(func(column: int) -> bool: return column + 1 > at - CLEAR_OF and column < at + CLEAR_OF):
			continue
		if driveways.keys().any(func(column: int) -> bool: return column + 1 > at - KEEPS_BEHIND and column < at + KEEPS_AHEAD):
			continue
		if stopped.any(func(spot: float) -> bool: return spot > at - KEEPS_BEHIND - Traffic.LENGTHS.semi / 2.0 and spot < at + KEEPS_AHEAD + Traffic.LENGTHS.semi / 2.0):
			continue
		best = at
	return best


# Somewhere to stand by a place's rank, at least LANDS_APART from everyone there and from those landing with them, if there's room.
func _place_landing(place: String, landed := [], i := 0) -> Vector2:
	var home := _home()
	var others: Array = _who_is_out_at(place).filter(func(name): return home.has_spot(name)).map(func(name): return home.spot_of(name))
	others.append_array(landed)
	return Places.to_sim(place, Places.landing(place, others.map(func(other): return Places.to_local(place, other)), i))


func _put(key: String, cab: Dictionary) -> void:
	var home := _home()
	var was := cab_of(home.state, key)
	if key != "out" and cab.get("doing", "") == "going" and was.get("doing", "") != "going" and not is_about(home.state):
		# A cab home setting off finds its stand afresh: cars may have stopped where the last one was.
		var x := _free_stand(stand_of(home.state).x)
		if x != stand_of(home.state).x:
			home.change({"do": "taxi_cab", "cab": "stand", "taxi": x})
	if key != "out" and cab.is_empty() and was.get("doing", "") == "going":
		home.change({"do": "taxi_cab", "cab": "left_at", "taxi": Pages.now(home.state)})
	home.change({"do": "taxi_cab", "cab": key, "taxi": cab})


func _news(what: String, key: String) -> void:
	var cab := cab_of(_home().state, key)
	var news := {"do": "taxi", "what": what, "cab": key, "by": cab.get("by", ""), "riders": cab.get("riders", []).duplicate()}
	if key == "out":
		news.to = goes_to(cab)
	_home().change(news)
