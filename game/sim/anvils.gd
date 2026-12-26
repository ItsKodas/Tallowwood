class_name Anvils
extends RefCounted

# Anvils, on the host (see Sharpening). One person works at one at a time (state.hands_on), on a rough tool that stays in their
# own bag. How far they've got is theirs too, so stopping loses nothing and leaves nothing behind.

var _land: WeakRef
# {name: {at, room}}: how many taps of theirs could still land when some last did, by the cook clock. It fills back up as time goes by,
# so ones held up on the way all count, and nobody's tool is done at once. Only the host's, so it isn't saved or sent.
var _tapped := {}
# {name: cook clock} of the last heat each took. The same.
var _heated := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Why someone can't work on this tool at this anvil, or "".
func _why_not(name: String, id: int, item: String) -> String:
	var home := _home()
	var build: Variant = home.state.builds.get(id)
	if not Sharpening.is_anvil(build):
		return Homestead.NONSENSE
	var why := home.why_not_reach(name, build)
	if why != "":
		return why
	var by := Homestead.hands_on_by(home.state, id)
	var makes := Benches.working_at(home.state, id).filter(func(one): return one != name)
	if not makes.is_empty():
		return Sharpening.ON_IT % makes[0]
	return Sharpening.ON_IT % by if by not in ["", name] else Sharpening.why_not(home.state.people[name], item)


func start(name: String, id: int, item: String) -> String:
	var home := _home()
	var why := _why_not(name, id, item)
	if why != "":
		return why
	if home.is_seated(name):
		return Homestead.GET_UP_FIRST
	home.take_in_hand(name, id, -1, item)
	return ""


# A rough iron one goes in the fire of the forge beside this anvil, and comes out good for Forging.A_HEAT taps more. The coals last a few heats, whoever's
# they are, and then it takes another lump of something to burn.
func heat(name: String, id: int, item: String) -> String:
	var home := _home()
	var why := _why_not(name, id, item)
	if why != "":
		return why
	var person: Dictionary = home.state.people[name]
	if Homestead.hands_on_by(home.state, id) != name or Bronze.metal_of(item) != "iron":
		return Homestead.NONSENSE
	var now: float = home.state.get("cook_clock", 0.0)
	# Asked for twice, as a slow answer has it: it's as hot as it gets.
	if Forging.left(person, item) >= Forging.A_HEAT or now - _heated.get(name, -INF) < Forging.LEAST:
		return ""
	var pockets := Pockets.new(home, name, 0, Plot.middle_of(home.state.builds[id]))
	why = Forging.why_not(home.state, id, pockets.count)
	if why != "":
		return why
	var forge := Forging.by(home.state, id)
	var fire := Forging.fire(home.state.builds[forge])
	if fire <= 0:
		var burns := Forging.fuel(pockets.count)
		pockets.take({burns: 1})
		pockets.keep()
		fire = Forging.FUEL[burns]
	home.set_build(forge, {"fire": fire - 1})
	_heated[name] = now
	var heated: Dictionary = person.get("heated", {}).duplicate()
	heated[item] = Sharpening.taps(person, item) + Forging.A_HEAT
	home.set_person(name, {"heated": heated})
	home.still_at_it(name)
	home.change({"do": "heated", "id": forge, "by": name, "at": Plot.middle_of(home.state.builds[forge])})
	return ""


# The coals are out by morning.
func end_of_day() -> void:
	var home := _home()
	for id in home.state.builds.keys():
		if Forging.fire(home.state.builds[id]) > 0:
			home.set_build(id, {"fire": 0})


# This many good taps have landed on it in all. If that's more than could have by now, as many as could count, and AnvilStrip says
# it again until I've caught up. The last swaps it for their copper one, wherever that is.
func tap(name: String, id: int, item: String, taps: int) -> String:
	var home := _home()
	# Told again after the last one landed, as a slow answer has them: it's done, so there's nothing to say.
	if Sharpening.why_not(home.state.people[name], item) != "":
		return ""
	var why := _why_not(name, id, item)
	if why != "":
		return why
	if Homestead.hands_on_by(home.state, id) != name:
		return Homestead.NONSENSE
	var person: Dictionary = home.state.people[name]
	var had := Sharpening.taps(person, item)
	# The same ones told twice, as a slow answer has them told again.
	if taps <= had:
		return ""
	if taps > Sharpening.TAPS:
		return Homestead.NONSENSE
	home.still_at_it(name)
	var now: float = home.state.get("cook_clock", 0.0)
	var last: Dictionary = _tapped.get(name, {"at": now, "room": Sharpening.MOST_AT_ONCE})
	var room := minf(last.room + maxf(now - last.at, 0.0) * Sharpening.A_SECOND, Sharpening.MOST_AT_ONCE)
	var lands := mini(taps - had, floori(room))
	if Bronze.metal_of(item) == "iron":
		lands = mini(lands, Forging.left(person, item))
	_tapped[name] = {"at": now, "room": room - lands}
	if lands <= 0:
		return ""
	taps = had + lands
	home.resting.worked(name, Energy.MEDIUM, lands)
	var sharpened: Dictionary = person.get("sharpened", {}).duplicate()
	if taps < Sharpening.TAPS:
		sharpened[item] = taps
		home.set_person(name, {"sharpened": sharpened})
		return ""
	sharpened.erase(item)
	var heated: Dictionary = person.get("heated", {}).duplicate()
	heated.erase(item)
	home.set_person(name, {"sharpened": sharpened, "heated": heated})
	_swap(name, item)
	home.put_out_of_hand(name)
	home.change({"do": "sharpened", "id": id, "by": name, "item": Bronze.made_into(item), "at": Plot.middle_of(home.state.builds[id])})
	if Bronze.made_into(item) == Metals.PICKAXE and not Metals.has(home.state, Metals.PICKAXE):
		home.change({"do": "mine", "field": "metals", "key": Metals.PICKAXE, "value": true, "did": "metal", "by": name})
	return ""


# The rough one goes, and the finished one goes in the slot of the one it's better than. That's the end of a copper one, but a bronze one goes
# where the rough one was, for a friend (see CrewHook). With nothing to take the place of, it goes there itself.
func _swap(name: String, item: String) -> void:
	var home := _home()
	var made := Bronze.made_into(item)
	var bag := home.carried(name)
	var from := _slot_of(bag, item)
	from[0][from[1]] = null
	var into := from
	for old: String in Things.of_kind(Bronze.kind_of(item)):
		var at := _slot_of(bag, old)
		if old == made:
			break
		if at.is_empty():
			continue
		into = at
		if Things.BRONZE.has(old):
			from[0][from[1]] = at[0][at[1]]
	into[0][into[1]] = {"item": made, "count": 1}
	home.set_carried(name, bag)


# [the row, which slot] of the first of these someone carries, the hotbar first, or [].
static func _slot_of(bag: Dictionary, item: String) -> Array:
	for row: Array in [bag.bar, bag.pack]:
		for i in row.size():
			if row[i] != null and row[i].item == item:
				return [row, i]
	return []
