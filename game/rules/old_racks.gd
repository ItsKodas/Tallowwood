class_name OldRacks
extends RefCounted

# Wood racks from before the stick stockpile become stockpiles where one fits round the rack, turned the same way and in the
# same shop zone: a log stockpile if it holds more wood than sticks, or else a stick stockpile. What the stockpile holds stays
# in it, and anything else goes on piles nearby. A rack with no room, or in a planned move, stays a rack, which still works.
# Plans for racks become plans for stick stockpiles the same way. It's done once for each save, so what a land looks like
# never changes on a later load.

const OLD := "wood_rack"
const NEW := "sticks_stockpile"
const FOR_WOOD := "wood_stockpile"
# How far off its spilled goods can go before the rack stays a rack instead.
const SPILLS_NEAR := 6.0


static func convert(state: Dictionary) -> void:
	if state.get("racks_to_piles") == true:
		return
	state.racks_to_piles = true
	var ids: Array = state.builds.keys().filter(func(id): return id is int and _is_old(state.builds[id]))
	ids.sort()
	for id: int in ids:
		_convert_built(state, id)
	var wants: Array = state.wanted.keys().filter(func(id): return id is int and _is_old(state.wanted[id]))
	wants.sort()
	for id: int in wants:
		_convert_wanted(state, id)
	if not ids.is_empty() or not wants.is_empty():
		Parking.builds_changed()
		Zones.builds_changed()


static func _is_old(build: Variant) -> bool:
	return build is Dictionary and build.get("what") == OLD and build.get("cell") is Vector2i and build.get("turn") is int and not build.has("at")


static func _convert_built(state: Dictionary, id: int) -> void:
	var rack: Dictionary = state.builds[id]
	if Shifts.is_moving(state, id) or not rack.get("slots") is Array:
		return
	# Out of the way while looking for room, so it isn't in its own way.
	state.builds.erase(id)
	Parking.builds_changed()
	var kept := _contents(rack.slots)
	var what := FOR_WOOD if kept.get("wood", 0) > kept.get("sticks", 0) else NEW
	var place := _place_for(state, rack, what, true)
	if place.is_empty():
		_put_back(state, id, rack)
		return
	var item := Things.piled_in(what)
	var pile := rack.duplicate(true)
	pile.erase("takes")
	pile.merge({"what": what, "cell": place.cell, "slots": Bag.empty(Things.BUILDS[what].slots)}, true)
	var over := Bag.put(pile.slots, item, kept.get(item, 0))
	kept.erase(item)
	if over > 0:
		kept[item] = over
	var left: int = rack.get("left", 0) if rack.get("left", 0) is int else 0
	if left > 0:
		pile.left = ceili(float(left) * Things.BUILDS[what].hits / Things.BUILDS[OLD].hits)
	state.builds[id] = pile
	Parking.builds_changed()
	# Everything else goes on piles, all of it or none, so nothing's ever lost.
	var near := Vector2i(Plot.middle_of(rack).floor())
	var used := {}
	var spills := []
	for other in kept:
		var plan := Trips.spill_plan(state, near, other, kept[other], used)
		var far := plan.any(func(spill): return Vector2(spill.cell).distance_to(Vector2(near)) > SPILLS_NEAR)
		if far or plan.reduce(func(sum, spill): return sum + spill.many, 0) < kept[other]:
			_put_back(state, id, rack)
			return
		for spill in plan:
			spills.append(spill.merged({"item": other}))
	for other in kept:
		put_on_piles(state, other, spills.filter(func(spill): return spill.item == other))
	Parking.builds_changed()


# Puts an item down where a Trips.spill_plan says.
static func put_on_piles(state: Dictionary, item: String, spills: Array) -> void:
	for spill in spills:
		if spill.id != 0:
			state.builds[spill.id].slots[0].count += spill.many
		else:
			state.builds[state.next_id] = {"what": "pile", "cell": spill.cell, "turn": 0, "left": 0, "slots": [{"item": item, "count": spill.many}]}
			state.next_id += 1
	Parking.builds_changed()


static func _put_back(state: Dictionary, id: int, rack: Dictionary) -> void:
	state.builds[id] = rack
	Parking.builds_changed()


# {item: how many}, of what's sound in its slots.
static func _contents(slots: Array) -> Dictionary:
	var out := {}
	for slot in slots:
		if slot is Dictionary and slot.get("item") is String and Things.ITEMS.has(slot.item) and slot.get("count") is int and slot.count > 0:
			out[slot.item] = out.get(slot.item, 0) + slot.count
	return out


static func _convert_wanted(state: Dictionary, id: int) -> void:
	var want: Dictionary = state.wanted[id]
	state.wanted.erase(id)
	var place := _place_for(state, want, NEW, false)
	state.wanted[id] = want if place.is_empty() else want.merged({"what": NEW, "cell": place.cell}, true)


# Where a stockpile turned the same way can go over all of the old one's tiles, in the same shop zone or the back store as the
# old one, and kept out of zones if it was, so nothing crosses into or out of a shop. {} if there's nowhere.
static func _place_for(state: Dictionary, old: Dictionary, what: String, is_built: bool) -> Dictionary:
	var size := Plot.size_of(what, old.turn)
	var area := Plot.area(old)
	var own := Zones.cell_of(state, old)
	var zone := [Zones.zone_at(state, own), state.kept_out.has(own)]
	var blocked: Obstacles = Plot.blocked(state) if is_built else null
	for y in range(area.end.y - size.y, area.position.y + 1):
		for x in range(area.end.x - size.x, area.position.x + 1):
			var place := {"what": what, "cell": Vector2i(x, y), "turn": old.turn}
			var middle := Zones.cell_of(state, place)
			if [Zones.zone_at(state, middle), state.kept_out.has(middle)] == zone and _fits(state, place, area, blocked):
				return place
	return {}


# As placing it or planning it would allow, never across a planned wall, and for one that's built, never shutting the only
# way somewhere or the way to use anything built beside it. Plans are left to whoever made them, as they can be changed.
static func _fits(state: Dictionary, place: Dictionary, old: Rect2i, blocked: Obstacles) -> bool:
	var why := Homestead.why_not_there(state, place, [])
	if not (why == "" if blocked != null else why in Carpentry.CAN_WAIT):
		return false
	if Carpentry.is_wanted_in(state, place) or Shifts.why_not_put(state, place) != "":
		return false
	var cells := Plot.cells_of(place)
	for cell in cells:
		for side in [Vector2i.RIGHT, Vector2i.DOWN]:
			if cells.has(cell + side) and state.plans.has(Edges.between(cell, cell + side)):
				return false
	if blocked == null:
		return true
	var taken := {}
	var new := {}
	for cell in cells:
		taken[cell] = true
		if not old.has_point(cell):
			new[cell] = true
	if new.is_empty():
		return true
	return Orders.leaves_a_way(place, blocked) and state.builds.values().all(func(other): return _still_usable(state, other, new, taken, blocked))


# Whether something beside the new tiles can still be used: from a tile on a side it's used from, by whoever could before, that
# the stockpile doesn't cover and no wall cuts off. A serving spot's queue and where its server stands are never covered.
static func _still_usable(state: Dictionary, other: Dictionary, new: Dictionary, taken: Dictionary, blocked: Obstacles) -> bool:
	if Things.is_loose(other.what) or Tops.rides(other) and other.what != "bell" or Things.BUILDS[other.what].in in ["Ground", "Parking"]:
		return true
	if Dishes.is_serving_spot(state, other):
		var spots: Array = Dishes.queue_spots(state, other) + [Dishes.behind(state, other)]
		if spots.any(func(spot): return new.has(Vector2i(spot.floor()))):
			return false
	if not Plot.area(other).grow(1).intersects(_bounds(new)):
		return true
	var around := Plot.access(other)
	if not around.keys().any(func(cell): return new.has(cell)):
		return true
	for who in [Things.ANYONE, Things.US]:
		var had := around.keys().filter(func(cell): return around[cell] == who)
		if had.is_empty() or not had.any(func(cell): return new.has(cell)):
			continue
		if not had.any(func(cell): return _can_stand(other, cell, taken, blocked)):
			return false
	return true


static func _can_stand(other: Dictionary, cell: Vector2i, taken: Dictionary, blocked: Obstacles) -> bool:
	return not taken.has(cell) and Plot.can_walk_on(cell) and not blocked.is_taken(cell) and not blocked.edges.has(Edges.between(cell, Plot.next_to(other, cell)))


static func _bounds(cells: Dictionary) -> Rect2i:
	var out := Rect2i(cells.keys()[0], Vector2i.ONE)
	for cell in cells:
		out = out.expand(cell).expand(cell + Vector2i.ONE)
	return out
