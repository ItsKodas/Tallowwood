class_name Benchwork
extends RefCounted

# Who's getting on with what's queued at the benches, on the host (see Benches). It's the only thing that takes anything off a bench's left: strokes
# people land, staff working there, or somebody just standing by it. Making then hands over whatever that finishes.
#
# While it's going, state.work[bench] has pace, how fast, and staff, who on staff is at it. They're only for show, so nothing here reads them back,
# and they're never saved: everyone else's PC runs left down at pace between messages.

# How often it's told, and lots are finished: any number at once, so two people flat out are no more messages than one going slowly.
const TICK := 0.25
# Speed's evened out over about this long, so strokes that turn up in a bunch don't tire anyone like a sprint would.
const EVENS_OUT := 1.0
const STOPPED := 0.1
# Told again once what everyone else sees is out by this much.
const PACE_OUT := 0.2
# Any faster than this and somebody's working at it (Benches.is_worked).
const WORKED := Benches.STANDING + 0.01
const LEFT_OUT := 0.6
# How near somebody has to come for it to count as being there, and how far they can drift off again.
const COMES_WITHIN := 2.6
const STAFF_STAYS := 0.4

var _land: WeakRef
# {name: {go, told, did, speed}} for whoever's taken hold of a bench: which time that was, how many strokes they've said, how much of what those did
# hasn't been counted towards their speed yet, and how fast that is.
var _hands := {}
# {name: {at, room}}: how much of anyone's work could still land when some last did, by the cook clock, as Anvils has it for taps. It's kept after they
# let go, so taking hold again doesn't fill it up.
var _room := {}
var _goes := 0
# {bench: {name, left}} of the staff at one, for left more seconds unless they say so again, so a look round for something else to do doesn't stop it.
# {name: bench} is who's minding which, and _minded {bench: true} the same way round.
var _staff := {}
var _minds := {}
var _minded := {}
# {bench: left} as it is on everyone else's PC by now.
var _told := {}
var _since := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Somebody takes hold. Asked again, it's a new count from nothing.
func start(name: String, id: int) -> String:
	var home := _home()
	var why := Benches.why_not(home.state, id, name)
	if why == "":
		why = home.why_not_reach(name, home.state.builds[id])
	if why != "":
		return why
	if home.is_seated(name):
		return Homestead.GET_UP_FIRST
	_goes += 1
	_hands[name] = {"go": _goes, "told": 0, "did": 0.0, "speed": _hands.get(name, {}).get("speed", 0.0)}
	home.take_in_hand(name, id, Benches.PIECE, "", _goes)
	return ""


# So many strokes, in all, since they took hold for the go'th time. Any past what could've been done by now are forgotten.
func strokes(name: String, id: int, go: int, many: int) -> String:
	var home := _home()
	var state := home.state
	var hand: Dictionary = _hands.get(name, {})
	# From before they let go, or told twice.
	if state.get("hands_on", {}).get(name, {}) != {"id": id, "piece": Benches.PIECE, "go": go} or hand.get("go", 0) != go or many <= hand.told:
		return ""
	var new: int = many - hand.told
	hand.told = many
	home.still_at_it(name)
	if not Making.has_work(state, id):
		return ""
	var now: float = state.get("cook_clock", 0.0)
	var top := Benches.top_for(state, name)
	var most := top * Benches.LATE
	var was: Dictionary = _room.get(name, {"at": now, "room": most})
	var room := minf(was.room + maxf(now - was.at, 0.0) * top, most)
	var work := minf(new * Benches.worth(Benches.motion_of(state.work[id].jobs[0].item)), room)
	_room[name] = {"at": now, "room": room - work}
	hand.did += work
	state.work[id].left -= work
	return ""


# Somebody on staff is at this one now.
func staffed(id: int, name: String) -> void:
	_staff[id] = {"name": name, "left": STAFF_STAYS}


# They've let go, for whatever reason.
func let_go(name: String) -> void:
	_hands.erase(name)


func step(seconds: float) -> void:
	var state := _home().state
	for id in state.work:
		if id is int and Making.has_work(state, id):
			state.work[id].left -= _alone(id) * seconds
	_since += seconds
	if _since >= TICK:
		_tick(_since)
		_since = 0.0
	for id in _staff.keys():
		_staff[id].left -= seconds
		if _staff[id].left <= 0.0:
			_staff.erase(id)


# How fast it goes without counting strokes. Standing there never adds to real work.
func _alone(id: int) -> float:
	if _staff.has(id):
		return Benches.STAFF
	return Benches.STANDING if _minded.has(id) and _by_hand(id) < Benches.STANDING else 0.0


func _by_hand(id: int) -> float:
	return Benches.working_at(_home().state, id).reduce(func(sum, name): return sum + _hands.get(name, {}).get("speed", 0.0), 0.0)


func _tick(seconds: float) -> void:
	var home := _home()
	var state := home.state
	for name in _hands:
		var hand: Dictionary = _hands[name]
		# Strokes that turned up all at once are spread over as long as they'd take, so a bad line's never a sprint.
		var did := minf(hand.did, Benches.top_for(state, name) * seconds)
		hand.did -= did
		hand.speed = lerpf(hand.speed, did / seconds, minf(seconds / EVENS_OUT, 1.0))
		if hand.speed < STOPPED:
			hand.speed = 0.0
		else:
			home.resting.toiled(name, Benches.tires(hand.speed) * seconds)
	_see_who_minds()
	for id in state.work.keys():
		if id is int:
			# Where everyone else's has got to by now.
			_told[id] = maxf(_told.get(id, state.work[id].left) - state.work[id].get("pace", 0.0) * seconds, 0.0)
			home.making.finish_lots(id)
			if state.work.has(id):
				_tell(id)
	for id in _told.keys():
		if not state.work.has(id):
			_told.erase(id)


# Everyone up and about minds the nearest bench with something to do, whatever else they're doing.
func _see_who_minds() -> void:
	var home := _home()
	var state := home.state
	var going: Array = state.work.keys().filter(func(id): return id is int and Making.has_work(state, id) and Benches.is_bench(state.builds.get(id)) and Homestead.hands_on_by(state, id) == "")
	var had := _minds
	_minds = {}
	_minded.clear()
	if going.is_empty():
		return
	for name in home.people_here():
		var person: Dictionary = state.people[name]
		if not home.has_spot(name) or person.asleep or Rescue.is_out(person):
			continue
		var at := home.spot_of(name)
		var best := 0
		var least := INF
		for id: int in going:
			var far := Plot.far_from(at, Plot.area(state.builds[id]))
			if far < least and far <= (Dishes.STAYS_WITHIN if had.get(name, 0) == id else COMES_WITHIN):
				best = id
				least = far
		if best != 0:
			_minds[name] = best
			_minded[best] = true


func _tell(id: int) -> void:
	var home := _home()
	var work: Dictionary = home.state.work[id]
	var pace := 0.0
	if Making.has_work(home.state, id):
		pace = _by_hand(id) + _alone(id)
	var staff: String = _staff.get(id, {}).get("name", "")
	# What everyone has.
	var was: float = work.get("pace", 0.0)
	if absf(pace - was) < PACE_OUT and (pace > 0.0) == (was > 0.0) and (pace > WORKED) == (was > WORKED) and staff == work.get("staff", "") and absf(_told[id] - maxf(work.left, 0.0)) < LEFT_OUT:
		return
	_told[id] = maxf(work.left, 0.0)
	home.change({"do": "bench", "id": id, "left": work.left, "pace": pace, "staff": staff})


# Everything about this bench has just been told.
func has_told(id: int) -> void:
	_told[id] = maxf(_home().state.work.get(id, {}).get("left", 0.0), 0.0)
