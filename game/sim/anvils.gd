class_name Anvils
extends RefCounted

# Anvils, on the host (see Sharpening). One person works at one at a time (state.hands_on), on a rough tool that stays in their
# own bag. How far they've got is theirs too, so stopping loses nothing and leaves nothing behind.

var _land: WeakRef
# {name: cook clock} of when taps of theirs last landed. Only the host's, so it isn't saved or sent.
var _tapped := {}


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


# This many good taps have landed on it in all. The last swaps it for their copper one, wherever that is.
func tap(name: String, id: int, item: String, taps: int) -> String:
	var home := _home()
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
	var now: float = home.state.get("cook_clock", 0.0)
	if taps > Sharpening.TAPS or taps - had > Sharpening.MOST_AT_ONCE or now - _tapped.get(name, -INF) < Sharpening.TAP_LEAST:
		return Homestead.NONSENSE
	_tapped[name] = now
	home.still_at_it(name)
	var sharpened: Dictionary = person.get("sharpened", {}).duplicate()
	if taps < Sharpening.TAPS:
		sharpened[item] = taps
		home.set_person(name, {"sharpened": sharpened})
		return ""
	sharpened.erase(item)
	home.set_person(name, {"sharpened": sharpened})
	_swap(name, item)
	home.put_out_of_hand(name)
	home.change({"do": "sharpened", "id": id, "by": name, "item": Bronze.done(Bronze.kind_of(item)), "at": Plot.middle_of(home.state.builds[id])})
	return ""


# The rough one goes, and the bronze one goes in the copper one's own slot. Without a copper one, it goes where the rough one was.
func _swap(name: String, item: String) -> void:
	var home := _home()
	var kind := Bronze.kind_of(item)
	var bag := home.carried(name)
	var into := _slot_of(bag, kind)
	var from := _slot_of(bag, item)
	from[0][from[1]] = null
	if into.is_empty():
		into = from
	into[0][into[1]] = {"item": Bronze.done(kind), "count": 1}
	home.set_carried(name, bag)


# [the row, which slot] of the first of these someone carries, the hotbar first, or [].
static func _slot_of(bag: Dictionary, item: String) -> Array:
	for row: Array in [bag.bar, bag.pack]:
		for i in row.size():
			if row[i] != null and row[i].item == item:
				return [row, i]
	return []
