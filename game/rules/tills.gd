class_name Tills
extends RefCounted

# What each till sells. A till is a counter, a bell or an honesty box. Its list lives in build.till, never in build.sells.

const BOX := "honesty_box"
# What can be a till, once it's up.
const KINDS := ["counter", "bell", BOX]
const EVERY_DISH := "every_dish"
const EVERYTHING := "everything"
# A list field that old saves lack (read as off): every baked pastry on the zone's shop shelves, for a restaurant counter, which
# Everything here leaves out while there's a prep table.
const EVERY_PASTRY := "every_pastry"
const SELLS_NOTHING := "Sells nothing yet"
# Everything on its list is waiting for its season.
const NOTHING_NOW := "Nothing in season"
# The longest a till's own name can be.
const NAME_LETTERS := 20
const NOT_SOLD_THERE := "That can't be sold there."

# What we had at the last count, when that was and of which land: see _held.
static var _had := {}
static var _held_at := -1
static var _held_from: Variant = null


# A serving spot, or an honesty box.
static func is_till(state: Dictionary, build: Dictionary) -> bool:
	return Dishes.is_serving_spot(state, build) or is_box(build)


static func is_box(build: Dictionary) -> bool:
	return build.get("what", "") == BOX


# One people put money in, an honesty box or a donation box: it's emptied into the wallet every night.
static func has_money(build: Dictionary) -> bool:
	return build.get("what", "") in [BOX, "donation_box"]


# A list of just these, with neither chip on.
static func only(items: Array) -> Dictionary:
	return {"items": items.duplicate(), "every_dish": false, "everything": false, "is_open": true}


# One from before new ones started with nothing on them has no list, and still sells everything.
static func fresh(what: String) -> Dictionary:
	var is_box_kind := what == BOX
	return {"items": [], "every_dish": not is_box_kind, "everything": true, "is_open": true}


static func list_of(state: Dictionary, id: int) -> Dictionary:
	var build: Dictionary = state.builds.get(id, {})
	if build.has("till"):
		return build.till
	return fresh(build.get("what", ""))


# Whether this counter or bell takes orders only. A list with no field takes and serves, so old saves read the same.
static func takes_orders(state: Dictionary, id: int) -> bool:
	var build: Dictionary = state.builds.get(id, {})
	if is_box(build):
		return false
	return list_of(state, id).get("takes_orders", false)


static func can_list(what: String, thing: String) -> bool:
	if thing == EVERYTHING:
		return true
	if thing == EVERY_DISH or thing == EVERY_PASTRY:
		return what != BOX
	# Any item, planks and bricks too, but never waste or a lot of cut chips, which only the fryer takes, and nothing from town.
	if not Things.ITEMS.has(thing) or Ages.is_waste(thing) or thing in Dishes.CUT or TownStock.is_town(thing):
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
			made.erase(EVERY_PASTRY)
	elif thing == EVERY_PASTRY:
		made[EVERY_PASTRY] = is_on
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


# Storage that sells: finished, with slots, and not a stockpile, a fridge, a hotbox or goods on the ground.
static func is_shop_storage(build: Dictionary) -> bool:
	return Zones.is_storage(build) and build.has("slots") and not Things.is_stockpile(build.what) \
		and not build.what in ["fridge", "hotbox"] and not Things.is_loose(build.what)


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


# How many of this the zone has for one more customer: past what's kept, and what drivers are on their way to pay for there
# (carried: {zone: {item: many}}). Homestead.on_offer goes by the same.
static func spare_in(state: Dictionary, zone: int, item: String, carried: Dictionary) -> int:
	return stock_in(state, zone, item) - state.keeps.get(item, 0) - carried.get(zone, {}).get(item, 0)


# Everything the zone's shop storage holds, as {item: many}, for going through many items at once.
static func stock(state: Dictionary, zone: int) -> Dictionary:
	var out := {}
	for id in shop_storage(state, zone):
		for slot in state.builds[id].slots:
			if slot != null and slot.count > 0:
				out[slot.item] = out.get(slot.item, 0) + slot.count
	return out


# What a till sells now: the items it lists, with, for Everything here, every good in the zone's shop storage (a box
# always, a counter or bell only with no prep table), and for Every dish every dish the zone keeps (dishes_kept). Nothing
# for a till in no zone.
static func sells(state: Dictionary, id: int) -> Array:
	var build: Dictionary = state.builds.get(id, {})
	var zone := Zones.zone_of(state, id) if not build.is_empty() else 0
	if zone == 0:
		return []
	var list := list_of(state, id)
	var is_box_here := is_box(build)
	var added := []
	if everything_applies(state, build, zone, list):
		for storage in shop_storage(state, zone):
			for slot in state.builds[storage].slots:
				if slot != null and slot.count > 0 and Things.IS_GOOD.has(slot.item) and not slot.item in added:
					added.append(slot.item)
	elif every_pastry_applies(state, build, list):
		for storage in shop_storage(state, zone):
			for slot in state.builds[storage].slots:
				if slot != null and slot.count > 0 and Pastries.is_a_bake(slot.item) and not slot.item in added:
					added.append(slot.item)
	if every_dish_applies(state, build, zone, list):
		added.append_array(dishes_now(state, zone))
	var out: Array = still_on(state, listed_here(state, zone, list)).filter(func(item): return not item in added)
	out.append_array(added)
	return out


# What a till lists by name that its zone can sell: a hot dish only with a hotbox there (dishes_kept), so a counter with none
# is never staffed, stocked or shown open for one nobody can fetch. The list itself keeps what the player ticked.
static func listed_here(state: Dictionary, zone: int, list: Dictionary) -> Array:
	if not list.items.any(Dishes.is_hot):
		return list.items.duplicate()
	var kept := dishes_kept(state, zone)
	return list.items.filter(func(item): return not Dishes.is_hot(item) or item in kept)


# Whether a till's Everything here chip counts: always for a box, for a counter or bell only with no prep table in the zone.
static func everything_applies(state: Dictionary, build: Dictionary, zone: int, list: Dictionary) -> bool:
	return list.everything and (is_box(build) or Zones.prep_tables_in(state, zone).is_empty())


# Whether a till's Every pastry chip counts: on, and not a box (which has Everything here).
static func every_pastry_applies(_state: Dictionary, build: Dictionary, list: Dictionary) -> bool:
	return list.get(EVERY_PASTRY, false) and not is_box(build)


# Whether a till's Every dish chip counts: a counter or bell in a zone that keeps a dish.
static func every_dish_applies(state: Dictionary, build: Dictionary, zone: int, list: Dictionary) -> bool:
	return list.every_dish and not is_box(build) and not dishes_kept(state, zone).is_empty()


# The dishes Every dish sells in a zone, in Dishes.ALL order: the cold ones with a fridge or prep table there, and a hot one
# only with somewhere its plates are kept (Dishes.plates_in, a hotbox) there, so a counter with no hotbox never takes a hot
# order. An empty hotbox counts, as an empty fridge does, so staff still cut chips and the Stocker still brings potatoes.
# Never a dish nobody here's come across what goes in it for (Discovered).
static func dishes_kept(state: Dictionary, zone: int) -> Array:
	var has_kitchen := _has_kitchen(state, zone)
	var kinds := {}
	for id in Zones.storage_in(state, zone):
		kinds[state.builds[id].what] = true
	return Dishes.ALL.filter(func(dish):
		if not Discovered.knows(state, dish):
			return false
		if not Dishes.is_hot(dish):
			return has_kitchen
		return Dishes.plates_in(dish).any(func(kind): return kinds.has(kind)))


# Those of them worth asking for today, which is what Every dish sells: what's in them is all in season, or there's some of it here, or some made.
# So Every dish follows the seasons by itself.
static func dishes_now(state: Dictionary, zone: int) -> Array:
	var out := still_on(state, dishes_kept(state, zone))
	var cold := out.filter(func(dish: String) -> bool: return not Dishes.is_hot(dish))
	var fridges := Zones.storage_in(state, zone).filter(func(id: int) -> bool: return state.builds[id].what == "fridge").size()
	var most := Cold.FOR_MEALS * maxi(fridges, 1)
	if cold.size() <= most:
		return out
	# More than its fridges have room to keep, and drivers would wait for ones nobody can put anywhere. So it's the ones that are made or can be
	# made from what's here first, then the ones that can be had for the least of the year, and always anything that's made.
	var has := _held(state)
	var can := {}
	for dish: String in cold:
		var takes := Dishes.takes(dish)
		can[dish] = has.has(dish) or takes.keys().all(func(item: String) -> bool: return has.get(item, 0) >= takes[item])
	var kept := cold.duplicate()
	kept.sort_custom(func(a: String, b: String) -> bool:
		if can[a] != can[b]:
			return can[a]
		var by := _seasons_of(a) - _seasons_of(b)
		return by < 0 if by != 0 else Dishes.ALL.find(a) < Dishes.ALL.find(b))
	kept = kept.slice(0, most)
	return out.filter(func(dish: String) -> bool: return Dishes.is_hot(dish) or dish in kept or has.has(dish))


# What's left of a list without the dishes that can't be made: something in them can't be planted now, and we've none of it, nor any of the
# dish made. They're on again by themselves once we have. A dish picked by name goes the same way.
static func still_on(state: Dictionary, items: Array) -> Array:
	if not items.any(func(item: String) -> bool: return Dishes.is_dish(item) and not _in_season(state, item)):
		return items
	var has := _held(state)
	return items.filter(func(dish: String) -> bool:
		if not Dishes.is_dish(dish):
			return true
		var waits: Array = Dishes.takes(dish).keys().filter(func(item: String) -> bool: return Seasons.is_waiting(state, item))
		if waits.is_empty():
			return true
		return has.has(dish) or has.has(Dishes.fried_from(dish)) or waits.all(func(item: String) -> bool: return has.get(item, 0) >= Dishes.takes(dish)[item]))


# Everything we've got here, worked out again only once something's changed, as a big stop asks for every till.
static func _held(state: Dictionary) -> Dictionary:
	if _held_at != Homestead.changes or not is_same(_held_from, state):
		_held_at = Homestead.changes
		_held_from = state
		_had = Discovered.held(state, true)
	return _had


# How many seasons everything in it can be grown for, going by whatever's shortest.
static func _seasons_of(dish: String) -> int:
	return Dishes.takes(dish).keys().reduce(func(least: int, item: String) -> int: return mini(least, Things.CROPS[item].in.size()) if Things.CROPS.has(item) else least, Seasons.ALL.size())


static func _in_season(state: Dictionary, dish: String) -> bool:
	return not Dishes.takes(dish).keys().any(func(item: String) -> bool: return Seasons.is_waiting(state, item))


static func _has_kitchen(state: Dictionary, zone: int) -> bool:
	return not Zones.prep_tables_in(state, zone).is_empty() \
		or Zones.storage_in(state, zone).any(func(id): return state.builds[id].what == "fridge")


# Whether nothing at all is on its list.
static func is_blank(state: Dictionary, id: int) -> bool:
	var list := list_of(state, id)
	return list.items.is_empty() and not list.every_dish and not list.everything and not list.get(EVERY_PASTRY, false)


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


# sells and is_open, each worked out once a till for whoever asks many times at one moment. The answers are kept in seen: start
# with {}, hand the same one to every question, then drop it, as it's wrong once anything changes. Don't change what sells_once
# gives.
static func sells_once(state: Dictionary, id: int, seen: Dictionary) -> Array:
	var kept: Dictionary = seen.get_or_add("sells", {})
	if not kept.has(id):
		kept[id] = sells(state, id)
	return kept[id]


static func is_open_once(state: Dictionary, id: int, seen: Dictionary) -> bool:
	var kept: Dictionary = seen.get_or_add("open", {})
	if not kept.has(id):
		kept[id] = is_open(state, id)
	return kept[id]


# Why a counter or bell says CLOSED over it and on hover, or "" for OPEN: shut by itself, the whole place closed at the
# road sign, or nothing on its list. Only what it says: whoever's already queueing is still served.
static func why_shown_closed(state: Dictionary, id: int) -> String:
	var shut := Dishes.why_counter_closed(state, id)
	if shut != "":
		return shut
	if state.get("is_closed", false):
		return Dishes.SWITCHED_OFF
	var list := list_of(state, id)
	var build: Dictionary = state.builds.get(id, {})
	var zone := Zones.zone_of(state, id)
	if listed_here(state, zone, list).is_empty() and not everything_applies(state, build, zone, list) \
			and not every_dish_applies(state, build, zone, list) and not every_pastry_applies(state, build, list):
		return SELLS_NOTHING
	if (not list.items.is_empty() or every_dish_applies(state, build, zone, list)) and sells(state, id).is_empty():
		return NOTHING_NOW
	return ""


const ALL_CLOSED := "The whole stop is closed"
const NEEDS_HOTBOX := "Hot food needs a hotbox"


# Why it's closed, in the few words that fit on the sign over it, and where what's in the way is: {"says", "at"}, with no at when
# nothing's in the way, and the wall's edge as wall if it's a wall. {} for one that's open.
static func closed_sign(state: Dictionary, id: int) -> Dictionary:
	var why := why_shown_closed(state, id)
	if why == "":
		return {}
	if why in [Dishes.FRONT_SHUT, Dishes.BELL_FRONT_SHUT, Dishes.BELL_BACK_SHUT]:
		return Dishes.in_the_way(state, id)
	if not list_of(state, id).is_open:
		return {"says": "Switched off in Business"}
	if state.get("is_closed", false):
		return {"says": ALL_CLOSED}
	var away := Zones.not_in_a_shop(state, state.builds[id])
	if away != "":
		return {"says": away}
	# What's ticked is all hot, with nowhere to keep it hot (listed_here).
	var ticked: Array = list_of(state, id).items
	return {"says": NEEDS_HOTBOX if not ticked.is_empty() and ticked.all(func(item): return Dishes.is_hot(item)) else why}


# What a finished till's called: the name someone gave it, or its number.
static func name_of(state: Dictionary, id: int) -> String:
	var given := given_name(state.builds.get(id, {}))
	return given if given != "" else numbered(state, id)


# The name someone's given a till, or "". It's in build.called, which old saves lack.
static func given_name(build: Dictionary) -> String:
	return Looks.tidy(build.get("called"), NAME_LETTERS)


# What one with no name's called: "Counter 1", "Bell 1", "Honesty box 2", counting the finished ones of its kind in its zone,
# lowest id first.
static func numbered(state: Dictionary, id: int) -> String:
	var build: Dictionary = state.builds.get(id, {})
	if build.is_empty():
		return ""
	var zone := Zones.zone_of(state, id)
	var ids: Array = state.builds.keys().filter(func(other): return state.builds[other].what == build.what \
		and Zones.is_shop(state, state.builds[other]) and Zones.zone_of(state, other) == zone)
	ids.sort()
	var word := kind_word(build.what)
	return "%s %d" % [word.left(1).to_upper() + word.substr(1), ids.find(id) + 1]


static func kind_word(what: String) -> String:
	return {"counter": "counter", "bell": "bell", BOX: "honesty box"}.get(what, Things.BUILDS.get(what, {}).get("name", what).to_lower())


# The storage a till being placed would sell from, lowest id first: its zone's shop storage, or for one in no zone, what
# would join the zone it grows (as Zones.growth has it: storage in no zone and not kept out within Homestead.SELLS_WITHIN,
# or a nearby zone's), that is_shop_storage allows. One put down in a zone takes in more round it too, unless is_up, for one
# that's there already.
static func would_sell_from(state: Dictionary, build: Dictionary, is_up := false) -> Array:
	var zone := Zones.zone_at(state, Zones.cell_of(state, build))
	if zone != 0 and is_up:
		return shop_storage(state, zone)
	var grows: Dictionary = Zones.growth(state, build)
	if grows.zone == -1:
		return []
	var cells := {}
	for cell in grows.cells:
		cells[cell] = true
	var out: Array = shop_storage(state, grows.zone)
	for id in state.builds:
		var other: Dictionary = state.builds[id]
		if is_shop_storage(other) and Zones.zone_of(state, id) == 0 and cells.has(Zones.cell_of(state, other)):
			out.append(id)
	out.sort()
	return out
