class_name Gifts
extends RefCounted

# The host's part of Christmas: wrapping presents, opening them, and calling a late one. What it all means is in Christmas.

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Why someone can't get at the presents from this build, or "".
func _why_not_at(name: String, at: int) -> String:
	var build: Variant = _home().state.builds.get(at)
	return _home().why_not_reach(name, build) if Christmas.is_place(build) else Homestead.GONE


# All of what's in one hotbar slot, with a friend's name on it, at a tree. item is what they thought was in it.
func wrap(name: String, at: int, slot: int, item: String, to: String) -> String:
	var home := _home()
	var state := home.state
	if not Christmas.is_on(state):
		return Christmas.NOT_ON
	if state.builds.get(at, {}).get("what", "") != Christmas.TREE:
		return Homestead.GONE
	var why := _why_not_at(name, at)
	if why != "":
		return why
	var carry := home.carried(name)
	if slot < 0 or slot >= carry.bar.size() or carry.bar[slot] == null or carry.bar[slot].item != item:
		return Christmas.NOTHING_HELD
	if Ages.is_waste(item) or not to in Christmas.names_for(state, name):
		return Homestead.NONSENSE
	var all: Dictionary = state.christmas.presents
	if Christmas.from(state, name).filter(func(id: int) -> bool: return Christmas.is_for(state, all[id], to)).size() >= Christmas.MOST_FROM_ONE:
		return Christmas.ENOUGH % [to, Christmas.MOST_FROM_ONE]
	var held: Dictionary = carry.bar[slot].duplicate(true)
	carry.bar[slot] = null
	home.set_carried(name, carry)
	home.change({"do": "present", "id": state.christmas.next, "present": {"to": to, "by": name, "slot": held, "on": Christmas.opens(state), "day": int(state.day), "at": Pages.now(state)}, "did": "wrap", "who": name})
	return ""


# One with their name on it, once it's time, or one they wrapped that they want back. All of it into their hands, or none.
func open(name: String, at: int, id: int) -> String:
	var home := _home()
	var state := home.state
	var one: Dictionary = state.christmas.presents.get(id, {})
	if one.is_empty():
		return Homestead.GONE
	var why := _why_not_at(name, at)
	if why != "":
		return why
	var is_theirs := Christmas.is_for(state, one, name)
	if not is_theirs and not Christmas.is_from(state, one, name):
		return Christmas.NOT_YOURS
	if is_theirs and not Christmas.can_open(state, one):
		return Christmas.NOT_YET
	# Only a friend finds it as fresh as it went in. Taken back, it's as old as it would have been, or a tree would be a pantry.
	var slot: Dictionary = Christmas.unwrapped(one, state) if is_theirs else one.slot.duplicate(true)
	var carry := home.carried(name)
	if Carry.put(carry, slot.item, slot.count, Bag.stamp_of(slot)) > 0:
		return home.no_room()
	home.set_carried(name, carry)
	home.change({"do": "present", "id": id, "present": {}, "did": "open" if is_theirs else "take_back", "who": name, "by": one.by, "item": slot.item, "many": slot.count})
	return ""


# A late Christmas on that day, or none with 0. Anyone can, for everyone, from wherever they are.
func call_late(name: String, day: int) -> String:
	var why := Christmas.why_not_late(_home().state, day)
	if why == "":
		_home().change({"do": "late_christmas", "day": day, "by": name})
	return why
