class_name Harvest
extends RefCounted

# Where a picked crop goes: what Farmhands go by, and the Farming app, which says when there's nowhere.
#
# First to the shops that use it, for an open menu or by name on an open till (Stocking.uses), up to a stack each. A kitchen that
# hasn't enough for its next lots (Stocking.BATCHES) comes before any that sell it raw, then whichever has the least. Then to a
# stockpile or storage set up for it, then to whatever takes anything, with a fridge before any of them when it lasts longer cold
# (Cold.first): the back store's, or a shop's if that shop cooks with it or
# sells it.
# In a shop's storage, the last empty slots are left for whatever else it uses and has none of.


# {shares, rest}, each [[id, many], ...], for this many of a crop as old as like: what the shops that use it get, then what's
# left over, best first from at. They add up to less than many when there isn't room for it all. zones are the ones to look in, 0 for
# the back store. held is as a Stocker's (Stocking.no_holds).
static func places(state: Dictionary, crop: String, many: int, zones: Array, at := Vector2.INF, held := Stocking.no_holds(), like := {}) -> Dictionary:
	# {id: how many more fit}, for the storage looked at so far.
	var rooms := {}
	# {zone: _empties} likewise.
	var empties := {}
	var left := many
	var shares := []
	var goes := _shared(state, crop, many, zones, held, like, rooms, empties)
	for one: Array in goes:
		left -= _fill(shares, one[0], one[1], rooms)
	var ids := []
	for zone: int in zones:
		var is_sold := zone != 0 and Stocking._is_sold_in(state, zone, crop, {})
		var is_used := zone == 0 or is_sold or Stocking.uses(state, zone).has(crop)
		for id: int in Zones.storage_in(state, zone):
			var build: Dictionary = state.builds[id]
			# Nothing's sold out of a fridge.
			if build.what == "fridge" and is_sold or Things.is_loose(build.what) or not _is_open_to(build, crop, is_used, zone == 0) \
					or held.skip.has(id) or Homestead.carried_by(state, id) != "":
				continue
			if not rooms.has(id):
				rooms[id] = _room(state, zone, id, crop, held, like, empties)
			if rooms[id] > 0:
				ids.append(id)
	Farmhands._by_distance(state, ids, at)
	var rest := []
	_fill(rest, Cold.first(state, Storing.wanting_first(state, ids, crop), crop), left, rooms)
	return {"shares": shares, "rest": rest}


# Puts up to this many in these, in order, as [id, many] on the end of out, and gives how many went.
static func _fill(out: Array, ids: Array, many: int, rooms: Dictionary) -> int:
	var left := many
	for id: int in ids:
		var goes := mini(left, rooms[id])
		if goes > 0:
			out.append([id, goes])
			rooms[id] -= goes
			left -= goes
	return many - left


# [[ids, many], ...]: how these are shared between the shops that use the crop, and where in each they'd go, best first.
static func _shared(state: Dictionary, crop: String, many: int, zones: Array, held: Dictionary, like: Dictionary, rooms: Dictionary, empties: Dictionary) -> Array:
	var users := zones.filter(func(zone): return zone != 0 and Stocking.uses(state, zone).has(crop))
	if users.is_empty():
		return []
	var counts: Dictionary = Stocking.survey(state, held).counts
	var menus := Stocking.menus(state)
	var shops := []
	for zone: int in users:
		# What a lot of the dish that takes the most of it takes, or 0 where none's cooked with it.
		var lot: int = menus.get(zone, []).reduce(func(most, dish): return maxi(most, Dishes.takes(dish).get(crop, 0)), 0) if counts.has(zone) else 0
		var is_cooked := lot > 0
		var has: int = counts[zone].get(crop, 0) if is_cooked else Tills.stock_in(state, zone, crop) - state.keeps.get(crop, 0)
		var ids := Stocking.destinations(state, {"zone": zone, "item": crop, "kind": "menu" if is_cooked else "till"}, held)
		var room := 0
		for id: int in ids:
			has += held.into.get(id, {}).get(crop, 0)
			rooms[id] = _room(state, zone, id, crop, held, like, empties)
			room += rooms[id]
		shops.append({"has": has, "needs": lot * Stocking.BATCHES, "room": mini(room, Bag.stack_of(crop) - has), "gets": 0, "ids": ids})
	for i in many:
		var least: Variant = null
		var order := []
		for shop: Dictionary in shops:
			var has: int = shop.has + shop.gets
			var place := [0 if has < shop.needs else 1, has]
			if shop.gets < shop.room and (least == null or place < order):
				least = shop
				order = place
		if least == null:
			break
		least.gets += 1
	return shops.filter(func(shop): return shop.gets > 0).map(func(shop): return [shop.ids, shop.gets])


# Whether any of a crop goes here at all. A shop with no use for it only takes it where we've set storage up for it.
static func _is_open_to(build: Dictionary, crop: String, is_used: bool, is_back: bool) -> bool:
	return Storing.is_set_for(build, crop) or is_used and (is_back or not Things.is_stockpile(build.what)) and Storing.wants(build, crop)


# How many more fit here. In a shop, a new stack only goes in an empty slot that nothing else the shop uses and has none of would
# need, though the shop's first stack of this always can.
static func _room(state: Dictionary, zone: int, id: int, crop: String, held: Dictionary, like: Dictionary, empties: Dictionary) -> int:
	var slots := _slots(state, id, held)
	var room := Cold.room(state, state.builds[id], slots, crop, like)
	var empty := slots.count(null)
	if state.builds[id].what == "fridge" and zone != 0:
		var coming := {}
		# Something may be on its way to a bin, which holds no goods.
		for other: int in held.into:
			if state.builds.has(other) and Things.BUILDS[state.builds[other].what].has("slots"):
				coming[other] = _slots(state, other, held)
		return Stocking.kitchen_room(state, zone, id, slots, crop, room, Stocking.cooked_in(state, zone), coming)
	if room == 0 or zone == 0 or empty == 0 or state.builds[id].what == "fridge" or Things.is_stockpile(state.builds[id].what):
		return room
	if not empties.has(zone):
		empties[zone] = _empties(state, zone, held)
	var has: Dictionary = empties[zone].has
	var others: Dictionary = empties[zone].empty.duplicate()
	others.erase(id)
	var kept := 0
	for item: String in Stocking.uses(state, zone):
		if item == crop or has.has(item):
			continue
		var beside: Array = others.keys().filter(func(other): return others[other] > 0 and Storing.wants(state.builds[other], item))
		if not beside.is_empty():
			others[beside[0]] -= 1
		elif Storing.wants(state.builds[id], item):
			kept += 1
	var free := maxi(empty - kept, 0 if has.has(crop) else 1)
	return room - (empty - free) * Bag.stack_of(crop)


# {empty: {id: empty slots}, has: {item: true}} for a shop's storage: all but its fridges, stockpiles and goods on the ground.
static func _empties(state: Dictionary, zone: int, held: Dictionary) -> Dictionary:
	var out := {"empty": {}, "has": {}}
	for id: int in Zones.storage_in(state, zone):
		var build: Dictionary = state.builds[id]
		if build.what == "fridge" or Things.is_loose(build.what) or Things.is_stockpile(build.what):
			continue
		var slots := _slots(state, id, held)
		out.empty[id] = slots.count(null)
		for slot: Variant in slots:
			if slot != null:
				out.has[slot.item] = true
	return out


# What's in it, with what's on its way there.
static func _slots(state: Dictionary, id: int, held: Dictionary) -> Array:
	var build: Dictionary = state.builds[id]
	var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots))
	# Read only, so it's only copied to put more in.
	if held.into.get(id, {}).is_empty():
		return slots
	slots = slots.duplicate(true)
	Stocking.put_held(slots, held, id)
	return slots
