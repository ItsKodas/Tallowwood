class_name Idlers
extends RefCounted

# Who's just been standing there, on the host. Staff make way for any of us, but someone who's stood still for IDLE_AFTER
# without doing anything is only in the way: staff work round them as if they weren't there, and nudge them a step aside.

const IDLE_AFTER := 10.0
# Moving any less than this isn't going anywhere.
const STIRS := 0.15
# Someone nudged is a moment getting there, longer over a slow connection, and that isn't them stirring.
const SETTLES := 1.5
# How far they're nudged, how close to where staff stand is in the way, and the least that's clear of it.
const STEPS_ASIDE := 1.0
const IN_THE_WAY := 0.75
const LEAST := 0.8
# With nowhere to nudge them to, or a nudge that came to nothing, it's this long before the next.
const RESTS := 5.0
const SAYS := ["'Scuse me!", "Just squeezing past!", "Coming through!", "Mind if I get in there?"]

var _land: WeakRef
# {name: {at, still, settles, rests}}: where they stopped, for how long, and what's left of a nudge and until the next.
var _stood := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func step(seconds: float) -> void:
	var home := _home()
	for name: String in _stood.keys():
		if not home.has_spot(name) or not home.state.people.get(name, {}).get("here", false):
			_stood.erase(name)
	for name: String in home.people_here():
		if not home.has_spot(name):
			continue
		var at := home.spot_of(name)
		var one: Dictionary = _stood.get_or_add(name, {"at": at, "still": 0.0, "settles": 0.0, "rests": 0.0})
		one.settles = maxf(0.0, one.settles - seconds)
		one.rests = maxf(0.0, one.rests - seconds)
		if one.settles > 0.0:
			one.at = at
		if at.distance_to(one.at) > STIRS or _is_at_something(name):
			one.at = at
			one.still = 0.0
		else:
			one.still += seconds


# They've asked for something.
func did_something(name: String) -> void:
	if _stood.has(name):
		_stood[name].still = 0.0


# What their own PC says they're busy with: using a tool counts, and only having crafting open doesn't.
func heard_working(name: String, work: String) -> void:
	if not work in ["", Messages.THINKS]:
		did_something(name)


func is_idle(name: String) -> bool:
	return _stood.has(name) and _stood[name].still >= IDLE_AFTER


func rename(from: String, to: String) -> void:
	People.rekey(_stood, from, to)


# Whoever's idle right where a walker's about to stand to work at this build is nudged off it. Each player's own PC moves
# them, so this only says where to.
func nudge_from(spot: Vector2, build: Dictionary, walker: Dictionary) -> void:
	var home := _home()
	for name: String in _stood:
		var one: Dictionary = _stood[name]
		if not is_idle(name) or one.rests > 0.0 or not _is_on_their_feet(name) or home.spot_of(name).distance_to(spot) >= IN_THE_WAY:
			continue
		one.rests = RESTS
		var to: Variant = _aside(home.spot_of(name), spot, build, walker)
		if to == null:
			continue
		one.settles = SETTLES
		home.change({"do": "nudged", "name": name, "to": to})
		home.change({"do": "says", "id": walker.id, "words": SAYS.pick_random()})


# Where to nudge someone to: a step off, somewhere they could walk straight to, clear of where the walker stands and of where
# anyone serves at another till or another of the staff is working. Beside the build before out behind it. Null if there's nowhere.
func _aside(from: Vector2, spot: Vector2, build: Dictionary, walker: Dictionary) -> Variant:
	var home := _home()
	var blocked := home.in_the_way()
	var back := (spot - Plot.middle_of(build)).normalized()
	var best: Variant = null
	var most := -INF
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0)
		var to := Larks.lands_at(spot, way, STEPS_ASIDE, blocked) if Walking.is_free(spot, blocked) else Larks.lands_at(from, way, STEPS_ASIDE, blocked)
		var clear := to.distance_to(spot)
		if clear < LEAST or _is_someones_post(to, build, walker):
			continue
		# As far off as a whole step, then beside it, then the side of it they're on already.
		var score := minf(clear, STEPS_ASIDE) * 4.0 - absf(way.dot(back)) + 0.5 * way.dot(from - spot)
		if score > most + 0.001:
			most = score
			best = to
	return best


func _is_someones_post(at: Vector2, not_this: Dictionary, not_them: Dictionary) -> bool:
	var state := _home().state
	if _home().staff.walkers.any(func(one): return one.id != not_them.id and one.doing == "at_post" and one.at.distance_to(at) < IN_THE_WAY):
		return true
	for build: Dictionary in state.builds.values():
		if build.what in ["counter", "bell"] and build.left <= 0 and Plot.middle_of(build) != Plot.middle_of(not_this) and Plot.middle_of(build).distance_to(at) < 3.0 \
				and Dishes.is_serving_spot(state, build) and Dishes.is_behind(state, build, at):
			return true
	return false


# Busy with their hands at something here, which ends by itself once they've left it alone too long, or talking to someone.
func _is_at_something(name: String) -> bool:
	var home := _home()
	return home.state.get("prepping", {}).has(name) or home.state.get("hands_on", {}).has(name) \
		or Making.is_going(home.state, name) \
		or home.traffic.shoppers.any(func(one): return one.get("chatting", "") == name)


func _is_on_their_feet(name: String) -> bool:
	var person: Dictionary = _home().state.people[name]
	return not person.get("asleep", false) and not Rescue.is_out(person) and person.get("seat", {}).is_empty() and Larks.of(person).is_empty() \
		and Homestead.where_of(_home().state, name) == Town.STOP
