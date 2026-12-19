class_name Tills
extends RefCounted

# What each till sells. A till is a counter, a bell or an honesty box. Its list lives in build.till, never in build.sells.

const BOX := "honesty_box"
const EVERY_DISH := "every_dish"
const EVERYTHING := "everything"
const SELLS_NOTHING := "Sells nothing yet"
const NOT_SOLD_THERE := "That can't be sold there."


# A serving spot, or an honesty box.
static func is_till(state: Dictionary, build: Dictionary) -> bool:
	return Dishes.is_serving_spot(state, build) or is_box(build)


static func is_box(build: Dictionary) -> bool:
	return build.get("what", "") == BOX


static func fresh(what: String) -> Dictionary:
	var is_box_kind := what == BOX
	return {"items": [], "every_dish": not is_box_kind, "everything": true, "is_open": true}


static func list_of(state: Dictionary, id: int) -> Dictionary:
	var build: Dictionary = state.builds.get(id, {})
	if build.has("till"):
		return build.till
	return fresh(build.get("what", ""))


static func can_list(what: String, thing: String) -> bool:
	if thing == EVERYTHING:
		return true
	if thing == EVERY_DISH:
		return what != BOX
	if not Things.ITEMS.has(thing):
		return false
	return what != BOX or not Dishes.is_dish(thing)


# A new list with one chip set. Picking a single good turns Everything off; a single dish turns Every dish off.
static func set_on(list: Dictionary, thing: String, is_on: bool) -> Dictionary:
	var made: Dictionary = list.duplicate(true)
	var items: Array = made.items
	if thing == EVERYTHING:
		made.everything = is_on
		if is_on:
			made.items = items.filter(func(item): return Dishes.is_dish(item))
	elif thing == EVERY_DISH:
		made.every_dish = is_on
		if is_on:
			made.items = items.filter(func(item): return not Dishes.is_dish(item))
	elif is_on:
		if not items.has(thing):
			items.append(thing)
		if Dishes.is_dish(thing):
			made.every_dish = false
		else:
			made.everything = false
	else:
		items.erase(thing)
	return made
