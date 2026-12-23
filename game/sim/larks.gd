class_name Larks
extends RefCounted

# Mucking around with friends: click one beside you and you've got them over your head, to run off with and throw. They get
# down by holding any key for a second. The host can switch it all off (state.larks, on unless it says false).
#
# While someone's held, their person has {"lark": {by}}. Thrown or put down, it's {"lark": {to, how}} until they're on their
# feet: how is "thrown" or "hop". Otherwise it's empty or missing. The host's only, apart from what's static.

# From the middle of one to the middle of the other, and a little more for what a friend sees being a moment behind.
const REACH := 1.6
const SLACK := 0.6
# Nobody's carried for longer than this: arms get tired.
const CARRIES_FOR := 30.0
const THROWS := 4.0
const STEPS_ASIDE := 0.8
# How long a throw's in the air and how long they lie there after it, and how long it takes to hop down.
const FLIES := 0.7
const LIES := 0.8
const HOPS := 0.3
# How long before whoever did the lifting can lift anyone again, and before anyone can lift whoever they lifted, so nobody's
# picked on. Whoever was lifted can get them back straight away.
const RESTS := 15.0
const LEFT_BE := 60.0
# Thrown this lately and hit by a car, the ambulance is free: see Rescue.
const THROWN_LATELY := 5.0
# How long a key's held to get free.
const WRIGGLES := 1.0

const OFF := "The host has mucking around switched off."
const TOO_FAR := "Get right beside them first."
const ASLEEP := "%s is asleep. Leave them be."
const HAS_HANDS_FULL := "%s has their hands full."
const BUSY := "%s is busy."
const NOT_NOW := "You can't pick %s up right now."
const BREATHER := "Give %s a breather first (%d s)."
const CATCH_BREATH := "Catch your breath first (%d s)."

var _land: WeakRef
# {name: seconds} someone's been held, or has left before they're on their feet.
var _held_for := {}
var _down_for := {}
var _rests := {}
var _left_be := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


static func are_on(state: Dictionary) -> bool:
	return state.get("larks", true) != false


static func of(person: Dictionary) -> Dictionary:
	var lark: Variant = person.get("lark", {})
	return lark if lark is Dictionary else {}


# Who has this person over their head, or "".
static func held_by(person: Dictionary) -> String:
	return of(person).get("by", "")


# Who this person has over their head, or "".
static func holds(state: Dictionary, name: String) -> String:
	for other in state.people:
		if held_by(state.people[other]) == name:
			return other
	return ""


# Held, in the air or flat on the ground from it, rather than on their feet.
static func is_flat(person: Dictionary) -> bool:
	var lark := of(person)
	return not lark.is_empty() and lark.get("how", "") != "hop"


# Whether they're busy with this, one way or the other, and so can't do anything with their hands.
static func is_busy(state: Dictionary, name: String) -> bool:
	return not of(state.people[name]).is_empty() or holds(state, name) != ""


func set_on(on: bool) -> void:
	if on == are_on(_home().state):
		return
	_home().change({"do": "larks_on", "on": on})
	if not on:
		clear()


func pick_up(name: String, who: String) -> String:
	var land := _home()
	var state := land.state
	if not are_on(state):
		return OFF
	if who == name or not state.people.has(who) or not land.has_spot(who):
		return Homestead.NONSENSE
	var them: Dictionary = state.people[who]
	if them.get("asleep", false):
		return ASLEEP % who
	if not _is_up(who) or not of(them).is_empty():
		return NOT_NOW % who
	if holds(state, who) != "":
		return HAS_HANDS_FULL % who
	if _is_in_the_middle(who):
		return BUSY % who
	if not state.people[name].get("plates", []).is_empty():
		return Homestead.HANDS_HAVE_PLATES
	if _rests.has(name):
		return CATCH_BREATH % ceili(_rests[name])
	if _left_be.has(who):
		return BREATHER % [who, ceili(_left_be[who])]
	var from := land.spot_of(name)
	var at := land.spot_of(who)
	if from.distance_to(at) > REACH + SLACK or not Edges.is_clear(from, at, land.in_the_way().edges):
		return TOO_FAR
	for one in [name, who]:
		land.drop_everything(one)
	land.kitchen.stop(name)
	if not state.people[name].get("seat", {}).is_empty():
		land.set_person(name, {"seat": {}})
	_held_for[who] = 0.0
	land.set_person(who, {"lark": {"by": name}, "seat": {}})
	land.change({"do": "lark", "what": "up", "name": who, "by": name, "at": from})
	return ""


# way is the angle on the map.
func throw(name: String, way: float) -> String:
	var who := holds(_home().state, name)
	if who == "" or not is_finite(way):
		return Homestead.NONSENSE
	var from := _home().spot_of(name)
	_let_go(who, "thrown", lands_at(from, Vector2.from_angle(way), THROWS, _home().in_the_way()))
	return ""


func put_down(name: String) -> String:
	var who := holds(_home().state, name)
	if who == "":
		return Homestead.NONSENSE
	_hop_down(who)
	return ""


# They've held a key for long enough.
func wriggle(name: String) -> String:
	if held_by(_home().state.people[name]) == "":
		return Homestead.NONSENSE
	_hop_down(name)
	return ""


# How far they'd get going straight that way on foot, so nobody goes through a wall or ends up anywhere they couldn't walk.
static func lands_at(from: Vector2, way: Vector2, far: float, blocked: Obstacles) -> Vector2:
	var spot := from
	for i in ceili(far / 0.1) * 2:
		var next := Walking.step(spot, way, 0.1 / Walking.SPEED, blocked)
		if (next - spot).dot(way) < 0.02:
			break
		spot = next
		if from.distance_to(spot) >= far:
			break
	return spot


# To whichever side of whoever has them there's most room.
func _hop_down(who: String) -> void:
	var land := _home()
	var by := held_by(land.state.people[who])
	var from := land.spot_of(by) if land.has_spot(by) else land.spot_of(who)
	var best := from
	for i in 8:
		var to := lands_at(from, Vector2.from_angle(TAU * i / 8.0), STEPS_ASIDE, land.in_the_way())
		if to.distance_to(from) > best.distance_to(from) + 0.05:
			best = to
	_let_go(who, "hop", best)


func _let_go(who: String, how: String, to: Vector2) -> void:
	var land := _home()
	var by := held_by(land.state.people[who])
	_held_for.erase(who)
	_down_for[who] = FLIES + LIES if how == "thrown" else HOPS
	_left_be[who] = LEFT_BE
	_rests[by] = RESTS
	land.set_person(who, {"lark": {"to": to, "how": how}})
	land.stand(who, to)
	land.change({"do": "lark", "what": how, "name": who, "by": by, "at": to})


func step(seconds: float) -> void:
	for list: Dictionary in [_rests, _left_be]:
		for name in list.keys():
			list[name] -= seconds
			if list[name] <= 0.0:
				list.erase(name)
	var land := _home()
	for name in land.state.people:
		var lark := of(land.state.people[name])
		if lark.is_empty():
			continue
		if not land.has_spot(name):
			land.set_person(name, {"lark": {}})
		elif lark.has("by"):
			_held_for[name] = _held_for.get(name, 0.0) + seconds
			if not land.has_spot(lark.by) or not _is_up(lark.by) or _held_for[name] >= CARRIES_FOR:
				_hop_down(name)
			else:
				land.stand(name, land.spot_of(lark.by))
		else:
			_down_for[name] = _down_for.get(name, 0.0) - seconds
			if _down_for[name] <= 0.0:
				_down_for.erase(name)
				land.set_person(name, {"lark": {}})


# Making something by hand, with plates to serve or talking to a driver: not the time.
func _is_in_the_middle(name: String) -> bool:
	var land := _home()
	return land.state.get("prepping", {}).has(name) or land.state.get("hands_on", {}).has(name) or not land.state.people[name].get("plates", []).is_empty() \
		or land.traffic.shoppers.any(func(one): return one.get("chatting", "") == name)


# Whether a friend's only just thrown them, so what comes of it isn't their fault.
func was_just_thrown(name: String) -> bool:
	return of(_home().state.people[name]).get("how", "") == "thrown" or _left_be.get(name, 0.0) > LEFT_BE - THROWN_LATELY


# Here at the stop, awake and not knocked down.
func _is_up(name: String) -> bool:
	var state := _home().state
	var person: Dictionary = state.people.get(name, {})
	return person.get("here", false) and not person.get("asleep", false) and not Rescue.is_out(person) and Homestead.where_of(state, name) == Town.STOP


# Someone's leaving the stop or the game: whoever they have gets down, and nobody has them.
func forget(name: String) -> void:
	var state := _home().state
	var who := holds(state, name)
	if who != "":
		_hop_down(who)
	if state.people.has(name) and not of(state.people[name]).is_empty():
		_home().set_person(name, {"lark": {}})
	_held_for.erase(name)
	_down_for.erase(name)


# Everyone's on their feet, at the end of the day or once it's switched off.
func clear() -> void:
	_held_for.clear()
	_down_for.clear()
	_rests.clear()
	_left_be.clear()
	for name in _home().state.people:
		if not of(_home().state.people[name]).is_empty():
			_home().set_person(name, {"lark": {}})
