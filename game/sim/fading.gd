class_name Fading
extends RefCounted

# What the dark of the mine does to whoever's in it, by Gloom's numbers: how bad it is for each of them, passing out from it, and who wakes them.
# The host's only. A friend can wake someone by standing next to them, or light can. With neither, or if they ask, they're walked out to the yard.
#
# While someone's passed out from it, their person has {"out": {at, dark}}: see Rescue.

const LOOKS_EVERY := 0.25
# Everyone's told how bad it is for someone each time it's moved this much, and their PC eases from one to the next.
const TELLS_EVERY := 0.05

# {name: how bad it is}, as it is now. state.gloom is as everyone was last told.
var _levels := {}
# {name: {"since": how long they've been out, "stood": how long something's been waking them, "steps": how many steps' walk it is to them (see
# Mine.steps_from), "floors": Mine.floors as that was worked out}}
var _out := {}
var _since_look := 0.0

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func step(seconds: float) -> void:
	_since_look += seconds
	if _since_look < LOOKS_EVERY:
		return
	var home := _home()
	for name: String in home.connected():
		if _out.has(name):
			_lie(name, _since_look)
		elif not Rescue.is_out(home.state.people[name]):
			_look_at(name, _since_look)
	_since_look = 0.0


func _look_at(name: String, seconds: float) -> void:
	var home := _home()
	var is_there: bool = Homestead.where_of(home.state, name) == Mine.IN_MINE and home.has_spot(name) and not home.state.people[name].asleep
	if not is_there and not _levels.has(name):
		return
	var spot := home.digging.spot_in(name) if is_there else Vector2.ZERO
	var is_in_light := not is_there or Gloom.is_lit(home.state, spot)
	var lasts := Gloom.LASTS if Perks.has(home.state, Whose.id_of(home.state, name), Trades.MINER, Perks.DARK_EYES) else 1.0
	_put(name, Gloom.after(_levels.get(name, 0.0), seconds, is_in_light, not is_in_light and _has_light(name, spot), lasts))
	if _levels.get(name, 0.0) >= 1.0:
		_pass_out(name)


# Whether someone has a light in their hands, or a friend near enough has.
func _has_light(name: String, spot: Vector2) -> bool:
	var home := _home()
	return home.digging.people_in().any(func(other: String) -> bool:
		var person: Dictionary = home.state.people[other]
		# What's in their hand is only what their PC says, so they've to have one.
		var has_lantern: bool = home.digging.held_by(other) == Lanterns.ITEM and Carry.count(person, Lanterns.ITEM) > 0
		if not home.has_spot(other) or not (has_lantern or person.get("light_on", false) and Homestead.has_flashlight(person)):
			return false
		var there := home.digging.spot_in(other)
		return other == name or there.distance_to(spot) <= Gloom.SHARES_LIGHT and Mine.is_underground(there) and Mine.clear_line(there, spot))


func _put(name: String, level: float) -> void:
	if level > 0.0:
		_levels[name] = level
	else:
		_levels.erase(name)
	var told := Gloom.of(_home().state, name)
	if level != told and (level <= 0.0 or level >= 1.0 or absf(level - told) >= TELLS_EVERY):
		_home().change({"do": "gloom", "name": name, "level": level})


func _pass_out(name: String) -> void:
	var home := _home()
	home.finding.drop(name, Mine.IN_MINE, {"dark": true})
	_out[name] = {"since": 0.0, "stood": 0.0}
	home.change({"do": "passed_out", "by": name, "at": home.state.people[name].out.at, "can_wait": _nearest(name) < Mine.FAR})


# Everyone else at the mine who's on their feet.
func _up_beside(name: String) -> Array:
	var home := _home()
	return home.digging.people_in().filter(func(other: String) -> bool: return other != name and home.has_spot(other) and not Rescue.is_out(home.state.people[other]))


# How many steps' walk off the nearest friend is who's up, down in the tunnels and near enough to come, or Mine.FAR.
func _nearest(name: String) -> int:
	var home := _home()
	var one: Dictionary = _out[name]
	if one.get("floors") != Mine.floors:
		one.floors = Mine.floors
		one.steps = Mine.steps_from(Vector2i(home.state.people[name].out.at.floor()), Gloom.COMES_FROM)
	return _up_beside(name).map(home.digging.spot_in).filter(Mine.is_underground) \
		.reduce(func(least: int, spot: Vector2) -> int: return mini(least, one.steps.get(Vector2i(spot.floor()), Mine.FAR)), Mine.FAR)


func _lie(name: String, seconds: float) -> void:
	var home := _home()
	if Homestead.where_of(home.state, name) != Mine.IN_MINE or not Rescue.is_from_dark(home.state.people[name]):
		let_go(name)
		return
	var one: Dictionary = _out[name]
	var at: Vector2 = home.state.people[name].out.at
	var by := _up_beside(name).filter(func(other: String) -> bool:
		var there := home.digging.spot_in(other)
		return there.distance_to(at) <= Gloom.WAKES_WITHIN and Mine.clear_line(there, at))
	one.since += seconds
	one.stood = one.stood + seconds if not by.is_empty() or Gloom.is_by_lamp(home.state, at) else 0.0
	if one.stood >= Gloom.WAKES_AFTER:
		_out.erase(name)
		_put(name, Gloom.WAKES_AT)
		home.set_person(name, {"out": {}})
		home.change({"do": "came_to", "by": name, "woken_by": "" if by.is_empty() else by[0], "at": at})
	elif one.stood <= 0.0 and one.since >= _waits(_nearest(name)):
		_walk_out(name)


# How long someone's left lying, with the nearest friend this many steps off.
static func _waits(nearest: int) -> float:
	return Gloom.WAITS_ALONE if nearest >= Mine.FAR else Gloom.WAITS_AT_MOST if nearest <= Gloom.NEARLY_THERE else Gloom.WAITS


# They'd sooner not wait for anyone.
func walk_me_out(name: String) -> String:
	if not _out.has(name):
		return Homestead.NONSENSE
	# Not off a key they were tapping as they went.
	if _out[name].since >= Gloom.ASKS_AFTER:
		_walk_out(name)
	return ""


# Someone's taken out of the mine, or up some other way. How bad it is goes by itself, as they're out of the dark.
func let_go(name: String) -> void:
	_out.erase(name)
	var home := _home()
	if home.state.people.has(name) and Rescue.is_from_dark(home.state.people[name]):
		home.set_person(name, {"out": {}})


# Out to the yard, where there's daylight, or at least no rock. Everything they had, they still have.
func _walk_out(name: String) -> void:
	var home := _home()
	_out.erase(name)
	_put(name, 0.0)
	var others := home.digging.people_in().filter(func(other: String) -> bool: return other != name and home.has_spot(other)).map(home.digging.spot_in)
	home.send_to(name, Mine.IN_MINE, Mine.to_sim(Places.landing(Mine.IN_MINE, others, others.size())))
	home.set_person(name, {"out": {}})
	home.change({"do": "came_to", "by": name, "woken_by": "", "is_in_yard": true, "at": home.digging.spot_in(name)})


# Anyone out from it is up again where they lay, as at three, so they're found like everyone else.
func wake_all() -> void:
	for name: String in _out.keys():
		let_go(name)


# The night's over, and everyone's home.
func clear() -> void:
	wake_all()
	for name: String in _levels.keys():
		_put(name, 0.0)


# Someone's gone from the game.
func forget(name: String) -> void:
	_out.erase(name)
	_put(name, 0.0)
