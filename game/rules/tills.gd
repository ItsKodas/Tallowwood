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


# A list of just these, with neither chip on.
static func only(items: Array) -> Dictionary:
	return {"items": items.duplicate(), "every_dish": false, "everything": false, "is_open": true}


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


# The finished tills in a zone, lowest id first.
static func in_zone(state: Dictionary, zone: int) -> Array:
	return Zones.shops_in(state, zone).filter(func(id): return is_till(state, state.builds[id]))


# Storage that sells: finished, with slots, and not a stockpile, a fridge or goods on the ground.
static func is_shop_storage(build: Dictionary) -> bool:
	return Zones.is_storage(build) and build.has("slots") and not Things.is_stockpile(build.what) and build.what != "fridge" \
		and not Things.is_loose(build.what)


# The zone's shop storage, nearest from first (the lower id on a tie), or lowest id first without from.
static func shop_storage(state: Dictionary, zone: int, from := Vector2.INF) -> Array:
	if zone == 0:
		return []
	var out: Array = Zones.storage_in(state, zone).filter(func(id): return is_shop_storage(state.builds[id]))
	if from != Vector2.INF:
		out.sort_custom(func(a, b):
			var near_a := Plot.middle_of(state.builds[a]).distance_to(from)
			var near_b := Plot.middle_of(state.builds[b]).distance_to(from)
			return near_a < near_b if near_a != near_b else a < b)
	return out


# How many of this the zone's shop storage holds, all told.
static func stock_in(state: Dictionary, zone: int, item: String) -> int:
	return shop_storage(state, zone).reduce(func(sum, id): return sum + Bag.count(state.builds[id].slots, item), 0)


# Everything the zone's shop storage holds, as {item: many}, for going through many items at once.
static func stock(state: Dictionary, zone: int) -> Dictionary:
	var out := {}
	for id in shop_storage(state, zone):
		for slot in state.builds[id].slots:
			if slot != null and slot.count > 0:
				out[slot.item] = out.get(slot.item, 0) + slot.count
	return out


# What a till sells now: the items it lists, with, for Everything here, every good in the zone's shop storage (a box
# always, a counter or bell only with no prep table), and for Every dish every dish (a counter or bell with a fridge or
# prep table). Nothing for a till in no zone.
static func sells(state: Dictionary, id: int) -> Array:
	var build: Dictionary = state.builds.get(id, {})
	var zone := Zones.zone_of(state, id) if not build.is_empty() else 0
	if zone == 0:
		return []
	var list := list_of(state, id)
	var is_box_here := is_box(build)
	var added := []
	if list.everything and (is_box_here or Zones.prep_tables_in(state, zone).is_empty()):
		for storage in shop_storage(state, zone):
			for slot in state.builds[storage].slots:
				if slot != null and slot.count > 0 and slot.item in Things.GOODS and not slot.item in added:
					added.append(slot.item)
	if list.every_dish and not is_box_here and _has_kitchen(state, zone):
		added.append_array(Dishes.ALL)
	var out: Array = list.items.filter(func(item): return not item in added)
	out.append_array(added)
	return out


static func _has_kitchen(state: Dictionary, zone: int) -> bool:
	return not Zones.prep_tables_in(state, zone).is_empty() \
		or Zones.storage_in(state, zone).any(func(id): return state.builds[id].what == "fridge")


# The dishes a till sells, or nothing while it's shut.
static func menu(state: Dictionary, id: int) -> Array:
	if not is_open(state, id):
		return []
	return sells(state, id).filter(func(item): return Dishes.is_dish(item))


static func is_open(state: Dictionary, id: int) -> bool:
	var build: Dictionary = state.builds.get(id, {})
	if build.is_empty():
		return false
	if is_box(build):
		return build.left <= 0
	return Dishes.why_counter_closed(state, id) == ""
