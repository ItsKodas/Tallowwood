class_name Digging
extends RefCounted

# The host's side of the mine: getting people there and home again, the light they're lent, and what they do to the slabs. What's
# been dug is in state.mine (see Slabs), and the mine's shape is Mine's.

# What can be asked for in the mine besides Homestead.ANYWHERE. Each is refused from anywhere else.
const ACTIONS: Array[String] = ["mine_home"]
const NOT_IN_MINE := "You're not in the mine."

var _land: WeakRef
# {name: true} for everyone past the mouth, to tell who's just stepped in. Only the host keeps it.
var _is_under := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# What someone in the mine asks for. Gives "" if it's done, or why not.
func request(name: String, action: String, _args: Dictionary) -> String:
	if Homestead.where_of(_home().state, name) != Mine.IN_MINE:
		return NOT_IN_MINE
	match action:
		"mine_home":
			return _go_home(name)
	return Homestead.NONSENSE


func step(_seconds: float) -> void:
	_lend_lights()


# Everyone here who's in the mine.
func people_in() -> Array:
	var home := _home()
	return home.connected().filter(func(name): return Homestead.where_of(home.state, name) == Mine.IN_MINE)


# Where someone is in the mine, in its own cells.
func spot_in(name: String) -> Vector2:
	return Mine.to_local(_home().spot_of(name))


# Into the yard, on a spot of their own.
func send_in(name: String) -> void:
	var home := _home()
	var others := people_in().filter(func(other): return other != name and home.has_spot(other)).map(spot_in)
	home.send_to(name, Mine.IN_MINE, Mine.to_sim(Places.landing(Mine.IN_MINE, others, others.size())))


# Back to the stop, where a cab home would let them out.
func send_home(name: String) -> void:
	_home().send_to(name, Town.STOP, _home().taxi.landing([]))


# From the signpost in the yard.
func _go_home(name: String) -> String:
	if spot_in(name).distance_to(Mine.SIGNPOST) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	send_home(name)
	return ""


# Today's lumps are forgotten and there's a new slab on every face, for the host to try it again. What anyone's owed is still theirs.
func start_afresh() -> void:
	var home := _home()
	home.change({"do": "mine", "field": "took", "value": {}})
	home.change({"do": "mine", "field": "on", "value": {}})
	for face in Mine.FACES.size():
		home.change({"do": "mine", "field": "slabs", "key": face, "value": Slabs.fresh(Slabs.next_n(home.state))})


# Whoever's just stepped past the mouth has their light on, so nobody walks into the black with it off. Out again and back in, it's
# on again. In there it's theirs to put out.
func _lend_lights() -> void:
	var home := _home()
	var under := {}
	for name in people_in():
		if home.has_spot(name) and Mine.is_underground(spot_in(name)):
			under[name] = true
			if not _is_under.has(name) and not home.state.people[name].get("light_on", false):
				home.set_person(name, {"light_on": true})
	_is_under = under


# Someone's leaving the mine, however they go: they let go of the slab they're at, and the light they were lent goes out. One of
# their own stays as it is.
func let_go(name: String) -> void:
	var home := _home()
	_is_under.erase(name)
	if home.state.mine.on.has(name):
		home.change({"do": "mine", "field": "on", "key": name, "value": null})
	var person: Dictionary = home.state.people.get(name, {})
	if person.get("light_on", false) and not Homestead.has_flashlight(person):
		home.set_person(name, {"light_on": false})


# Someone's gone from the game.
func forget(name: String) -> void:
	let_go(name)


# For someone back under a new name. What's in the shared state is People.rename's.
func rename(from: String, to: String) -> void:
	People.rekey(_is_under, from, to)


# The day's over. Everyone's home already (see Taxi.bring_everyone_home).
func end_of_day() -> void:
	_is_under.clear()
	if not _home().state.mine.on.is_empty():
		_home().change({"do": "mine", "field": "on", "value": {}})
