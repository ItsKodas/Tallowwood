class_name Resting
extends RefCounted

# What work, rest and food do to everyone's energy, by Energy's numbers. The host's only. It has it to the last bit, and everyone's told each time it's
# changed enough to see.

# What has to change for everyone to be told: this much of what's left, or of the top, and never more often than this, in seconds.
const TELLS_EVERY := 2.0
const TELLS_TOP_EVERY := 1.0
const TELLS_AT_MOST := 0.25

# {name: as Energy has it}, as it is now. state.energy is as everyone was last told.
var _now := {}
# {name: who they're eating with, by name}, for whoever's food has been stretched already.
var _with := {}
var _since_told := 0.0

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_now = land.state.energy.duplicate(true)


func _home() -> Homestead:
	return _land.get_ref()


# seconds of real time, in which the clock went on to later. Before anyone's woken by it.
func step(seconds: float, later: float) -> void:
	var home := _home()
	if not Energy.is_on(home.state):
		return
	_since_told += seconds
	var is_time := _since_told >= TELLS_AT_MOST
	for name: String in home.connected():
		_now[name] = Energy.after(_of(name), home.state.hour, later, _rests(name), home.state.people[name].asleep)
		if is_time:
			_tell(name)
	if is_time:
		_since_told = 0.0
		_eat_together()


func _of(name: String) -> Dictionary:
	return _now[name] if _now.has(name) else Energy.fresh()


func _rests(name: String) -> float:
	var home := _home()
	var person: Dictionary = home.state.people[name]
	if Rescue.is_out(person):
		return Energy.STANDING
	if person.asleep:
		return Energy.IN_BED if _slept_in(person) == "bed" else Energy.LYING
	return Energy.SITTING if not person.get("seat", {}).is_empty() else Energy.STANDING


# "bed", "swag" or "ground", for someone who's asleep.
func _slept_in(person: Dictionary) -> String:
	var build: Dictionary = _home().state.builds.get(person.bed, {})
	if build.is_empty():
		return "ground"
	return "swag" if Things.BUILDS[build.what].has("sore_until") else "bed"


func _put(name: String, one: Dictionary, is_told := true) -> void:
	_now[name] = one
	if is_told:
		_tell(name, true)


func _tell(name: String, is_now := false) -> void:
	var one: Dictionary = _now[name]
	var told: Variant = _home().state.energy.get(name)
	if told is Dictionary and not is_now and absf(one.now - told.now) < TELLS_EVERY and absf(one.top - told.top) < TELLS_TOP_EVERY and one.boost == told.boost \
			and (one.now < one.top or told.now >= told.top) and (one.now <= 0.0) == (told.now <= 0.0):
		return
	_home().change({"do": "energy", "name": name, "energy": one.duplicate()})


# So many blows that did something, each as long as an unhurried swing takes, at one of Energy's rates. A slow swing costs no more.
func worked(name: String, rate: float, blows := 1) -> void:
	toiled(name, rate * Homestead.SWING_SECONDS * blows)


# So much, for work that isn't counted in swings.
func toiled(name: String, much: float) -> void:
	if Energy.is_on(_home().state) and _home().state.people.has(name):
		_put(name, Energy.used(_of(name), much), false)


# Someone's asked to eat what's in a hotbar slot, or with slot -1, a plate in their hands. item is what they saw there.
func eat(name: String, slot: int, item: String) -> String:
	var home := _home()
	if not Energy.is_on(home.state):
		return Energy.OFF
	var kind := Energy.kind_of(item)
	if kind == "":
		return Energy.NOT_FOOD
	var food := {}
	if slot == -1:
		var plates: Array = home.state.people[name].get("plates", []).duplicate(true)
		var i := plates.map(func(plate: Dictionary) -> String: return plate.dish).find(item)
		if i < 0:
			return Homestead.GONE
		food = plates.pop_at(i)
		# That lets go of the order it was for too.
		home.set_person(name, {"plates": plates})
	else:
		var carry := home.carried(name)
		if slot < 0 or slot >= carry.bar.size() or carry.bar[slot] == null or carry.bar[slot].item != item:
			return Homestead.GONE
		food = Bag.draw(carry.bar, slot, 1)[0]
		home.set_carried(name, carry)
	var cents := home.costs.eaten(item)
	var maker := Whose.name_of(home.state, str(food.get("by", "")))
	_feed(name, kind)
	home.change({"do": "eaten", "by": name, "item": item, "kind": kind, "maker": "" if maker == name else maker, "cents": cents, "at": home.spot_of(name)})
	return ""


# Someone's asked for a drink, at a tap or a sink that's joined to the tank, or with an id of 0 out of their water bottle.
func drink(name: String, id: int) -> String:
	var home := _home()
	if not Energy.is_on(home.state):
		return Energy.OFF
	var why := home.watering.draw_drink(name, id)
	if why != "":
		return why
	_feed(name, "drink")
	# Quiet out of a bottle, as eating is. At a tap or a sink the water's heard: see LandSounds.splash_of.
	home.change({"do": "drank", "by": name, "id": id, "at": home.spot_of(name)})
	return ""


func _feed(name: String, kind: String) -> void:
	var home := _home()
	var one := _of(name)
	# The first bite of the morning clears half of how groggy they still are.
	var person: Dictionary = home.state.people[name]
	if not one.is_fed and home.state.hour < person.sore_until:
		home.set_person(name, {"sore_until": lerpf(home.state.hour, person.sore_until, 0.5)})
	if kind != "drink":
		_with.erase(name)
	_put(name, Energy.fed(one, kind, home.state.hour))


# Anyone eating a meal on a seat, with a friend near them who's sitting and eating too, gets longer out of it. Once a meal, and it doesn't matter who
# started or sat down first.
func _eat_together() -> void:
	var home := _home()
	var eating := home.connected().filter(func(name: String) -> bool:
		var person: Dictionary = home.state.people[name]
		return _of(name).had in ["meal", "snack"] and not person.get("seat", {}).is_empty() and not person.asleep and home.has_spot(name))
	for name: String in _with.keys():
		if _of(name).left <= 0.0:
			_with.erase(name)
	for name: String in eating:
		if _of(name).had != "meal" or _with.has(name):
			continue
		for other: String in eating:
			if other != name and Homestead.where_of(home.state, other) == Homestead.where_of(home.state, name) and home.spot_of(other).distance_to(home.spot_of(name)) <= Energy.TOGETHER:
				_with[name] = other
				_put(name, _of(name).merged({"left": _of(name).left + Energy.MEAL_WITH_FRIEND - Energy.MEAL_LASTS}, true))
				home.change({"do": "ate_together", "by": name, "with": other})
				break


# How the night left someone who's here, as they get up: how they slept, or "out" or "fresh". Gives what to set on their person.
func wake(name: String, how: String) -> Dictionary:
	var night: Dictionary = Energy.NIGHTS[how]
	_with.erase(name)
	_put(name, Energy.fresh(night.top))
	if not Energy.is_on(_home().state):
		return {"sore_until": Energy.SORE.get(how, 0.0), "groggy": 1.0}
	return {"sore_until": night.until, "groggy": night.groggy}


# How someone in bed as the day ends has slept, for wake.
func slept(name: String) -> String:
	return _slept_in(_home().state.people[name])


# Someone's joined. Back on the same day they've what they had.
func arrive(name: String) -> void:
	if not _now.has(name):
		_put(name, Energy.joining(_home().state.hour))


# Someone's been away all night, so they've had a good one. They start fresh whenever they're back.
func forget(name: String) -> void:
	_with.erase(name)
	if _now.erase(name) or _home().state.energy.has(name):
		_home().change({"do": "energy", "name": name, "energy": {}})


func rename(from: String, to: String) -> void:
	for list: Dictionary in [_now, _with]:
		People.rekey(list, from, to)
	for name: String in _with:
		if _with[name] == from:
			_with[name] = to


func set_on(on: bool) -> void:
	var home := _home()
	if on == Energy.is_on(home.state):
		return
	home.change({"do": "tiring_on", "on": on})
	# Whoever's here gets their water bottle now, and everyone else as they come.
	for name: String in home.state.people:
		var person: Dictionary = home.state.people[name].duplicate(true)
		if on and person.get("here", false) and not person.get("has_bottle", false):
			Homestead.give_bottle(person)
			home.set_person(name, {"bar": person.bar, "pack": person.pack, "has_bottle": person.has_bottle, "sips": person.get("sips", 0)})


# Before a save, so it has everyone's to the last bit.
func tell_all() -> void:
	for name: String in _now:
		if _home().state.energy.get(name) != _now[name]:
			_tell(name, true)
