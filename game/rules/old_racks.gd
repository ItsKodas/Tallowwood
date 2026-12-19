class_name OldRacks
extends RefCounted

# Wood racks from before the stick stockpile become stick stockpiles where one fits round the rack, turned the same way. Its
# sticks stay in it, and anything else, like wood, goes on piles nearby. A rack with no room, or in a planned move, stays a
# rack, which still works. Plans for racks become plans for stick stockpiles the same way. It's done once for each save, so
# what a land looks like never changes on a later load.

const OLD := "wood_rack"
const NEW := "sticks_stockpile"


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
	var place := _place_for(state, rack, true)
	if place.is_empty():
		_put_back(state, id, rack)
		return
	var kept := _contents(rack.slots)
	var pile := rack.duplicate(true)
	pile.erase("takes")
	pile.merge({"what": NEW, "cell": place.cell, "slots": Bag.empty(Things.BUILDS[NEW].slots)}, true)
	Bag.put(pile.slots, "sticks", kept.get("sticks", 0))
	kept.erase("sticks")
	var left: int = rack.get("left", 0) if rack.get("left", 0) is int else 0
	if left > 0:
		pile.left = ceili(float(left) * Things.BUILDS[NEW].hits / Things.BUILDS[OLD].hits)
	state.builds[id] = pile
	Parking.builds_changed()
	# Everything else goes on piles, all of it or none, so nothing's ever lost.
	var near := Vector2i(Plot.middle_of(rack).floor())
	var used := {}
	var spills := []
	for item in kept:
		var plan := Trips.spill_plan(state, near, item, kept[item], used)
		if plan.reduce(func(sum, spill): return sum + spill.many, 0) < kept[item]:
			_put_back(state, id, rack)
			return
		for spill in plan:
			spills.append(spill.merged({"item": item}))
	for spill in spills:
		if spill.id != 0:
			state.builds[spill.id].slots[0].count += spill.many
		else:
			state.builds[state.next_id] = {"what": "pile", "cell": spill.cell, "turn": 0, "left": 0, "slots": [{"item": spill.item, "count": spill.many}]}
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
	var place := _place_for(state, want, false)
	state.wanted[id] = want if place.is_empty() else want.merged({"what": NEW, "cell": place.cell}, true)


# Where a stick stockpile turned the same way can go over all of the old one's tiles, or {}. Best is one in the same shop zone,
# so what it sells doesn't change.
static func _place_for(state: Dictionary, old: Dictionary, is_built: bool) -> Dictionary:
	var size := Plot.size_of(NEW, old.turn)
	var area := Plot.area(old)
	var zone := Zones.zone_at(state, Zones.cell_of(state, old))
	var blocked: Obstacles = Plot.blocked(state) if is_built else null
	var other := {}
	for y in range(area.end.y - size.y, area.position.y + 1):
		for x in range(area.end.x - size.x, area.position.x + 1):
			var place := {"what": NEW, "cell": Vector2i(x, y), "turn": old.turn}
			if not _fits(state, place, blocked):
				continue
			if Zones.zone_at(state, Zones.cell_of(state, place)) == zone:
				return place
			if other.is_empty():
				other = place
	return other


# As placing it or planning it would allow, and for one that's built, never shutting the only way somewhere.
static func _fits(state: Dictionary, place: Dictionary, blocked: Obstacles) -> bool:
	var why := Homestead.why_not_there(state, place, [])
	if not (why == "" if blocked != null else why in Carpentry.CAN_WAIT):
		return false
	if Carpentry.is_wanted_in(state, place) or Shifts.why_not_put(state, place) != "":
		return false
	return blocked == null or Orders.leaves_a_way(place, blocked)
