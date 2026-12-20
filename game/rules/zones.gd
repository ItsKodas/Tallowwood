class_name Zones
extends RefCounted

# Shop zones: areas of tiles. Tills sell from the shop storage in their own zone, and anything in no zone
# is the back store, which never sells. A zone grows round a shop when the shop's finished, and storage or a kitchen
# built beside one joins it.
# state.zones: {id: {name, cells: {cell: true}, by, is_auto, is_painted}}. is_auto is for a zone that made itself, and
# is_painted for one someone has painted in or named. kept_out: {cell: true} are tiles rubbed out by hand, which no zone
# grows over. next_zone is the next id, so ids are never used twice.

# At most this many for new zones (an old save may start with more), and this many tiles a zone, for painting, joining
# and growing. A zone over it can shrink but not grow.
const MOST := 8
const MOST_TILES := 600
const NAME_LETTERS := 12
# The tiles round a new shop build, so there's room round it.
const ROOM := 3

const NEW_NAME := "Shop %d"
const BACK_STORE := "Back store"
const FULL := "%s is full (600 tiles)"
const TOO_MANY := "8 zones at most."
const GONE := "That zone's gone."
const NAME_TAKEN := "Another zone has that name."
# For a till in no zone, which sells nothing. With eight zones already, it can only have one once there's room. One that's
# been rubbed out of its zone stays out, so making room wouldn't help.
const NOT_IN_A_SHOP := "Not in a shop"
const MAKE_ROOM := "Not in a shop. 8 shops is the most."

# See lookup.
static var _lookup := {}
static var _of: Variant = null
static var _is_old := true
# See index.
static var _index := {}
static var _index_of: Array = []
static var _index_is_old := true
# {what: how it can be in the index, "" for never}. See _kind_of.
static var _kinds := {}
# {id: zone} for every build in the index.
static var _zone_ids := {}


# The lookup has to be worked out again, and so does the index.
static func changed() -> void:
	_is_old = true
	_index_is_old = true


# A build's come or gone, moved, changed what it is, or been finished: what's in each zone has to be worked out again.
static func builds_changed() -> void:
	_index_is_old = true


# A counter, bell, honesty box, prep table or menu board by its name, "storage" for any other that holds things, "loose" for
# goods on the ground, "maker" for any other build a dish is made at (Dishes.makers), or "".
static func _kind_of(what: String) -> String:
	if what in ["counter", "bell", "honesty_box", "prep_table", "menu_board"]:
		return what
	if not Things.BUILDS[what].has("slots"):
		return "maker" if what in Dishes.makers() else ""
	return "loose" if Things.is_loose(what) else "storage"


# Whether a build changing from was to now can change what's in a zone. Filling it or building it up doesn't.
static func moves_zones(was: Variant, now: Variant) -> bool:
	if not was is Dictionary or not now is Dictionary:
		return true
	return was.what != now.what or _is_done(was) != _is_done(now) or not Homestead.same_place(was, now)


# {cell: zone}, kept until the zones change, so nothing goes through every zone's tiles to find one. A tile in two zones
# is the lower id's.
static func lookup(state: Dictionary) -> Dictionary:
	var zones: Dictionary = state.get("zones", {})
	if _is_old or not is_same(_of, zones):
		_is_old = false
		_of = zones
		_lookup = {}
		var ids := zones.keys()
		ids.sort()
		for id in ids:
			for cell in zones[id].cells:
				if not _lookup.has(cell):
					_lookup[cell] = id
	return _lookup


# 0 for none.
static func zone_at(state: Dictionary, cell: Vector2i) -> int:
	return lookup(state).get(cell, 0)


# The tile that decides a build's zone: its middle one. A bell on a counter goes with its counter, and a bell on a window
# ledge with the first tile of its queue, on the plot.
static func cell_of(state: Dictionary, build: Dictionary) -> Vector2i:
	if build.what == "bell":
		var counter: Dictionary = state.builds.get(build.get("on", 0), {})
		if counter.get("what", "") == "counter":
			return Vector2i(Plot.middle_of(counter).floor())
		if build.has("ledge"):
			return Vector2i(Dishes.queue_spots(state, build)[0].floor()).clamp(Vector2i.ZERO, Plot.SIZE - Vector2i.ONE)
	return Vector2i(Plot.middle_of(build).floor())


# 0 for the back store, a loose build and an id that's gone.
static func zone_of(state: Dictionary, id: int) -> int:
	var build: Variant = state.builds.get(id)
	return 0 if build == null else _zone_of(state, build)


static func _zone_of(state: Dictionary, build: Dictionary) -> int:
	return 0 if Things.is_loose(build.what) else zone_at(state, cell_of(state, build))


# A build that's asked about before it's placed has no left, and counts as finished.
static func _is_done(build: Dictionary) -> bool:
	return build.get("left", 0) <= 0


# Decided by its kind, as a kitchen's fridge only gets slots once something's put in it.
static func _holds(build: Dictionary) -> bool:
	return Things.BUILDS[build.what].has("slots") and not Things.is_loose(build.what)


static func is_storage(build: Dictionary) -> bool:
	return _is_done(build) and _holds(build)


# A finished till: a counter, a bell that isn't on a counter, or an honesty box. The road sign isn't one.
static func is_shop(state: Dictionary, build: Dictionary) -> bool:
	return _is_done(build) and Tills.is_till(state, build)


# What was a shop before honesty boxes: a finished sign or serving spot. Old saves group by it.
static func _was_shop(state: Dictionary, build: Dictionary) -> bool:
	return _is_done(build) and (build.what == "sign" or Dishes.is_serving_spot(state, build))


static func is_kitchen(build: Dictionary) -> bool:
	return build.what in ["fridge", "prep_table", "fryer", "hotbox"]


# Lowest first. 0 is for those in no zone.
static func shops_in(state: Dictionary, zone: int) -> Array:
	return _done(state, zone, "shops")


static func storage_in(state: Dictionary, zone: int) -> Array:
	return _done(state, zone, "storage")


static func prep_tables_in(state: Dictionary, zone: int) -> Array:
	return _done(state, zone, "prep_tables")


# The finished builds dishes are made at (prep tables and the other Dishes.makers), lowest id first.
static func makers_in(state: Dictionary, zone: int) -> Array:
	return _done(state, zone, "makers")


# Counters, and bells that aren't on a counter, finished or not.
static func serving_in(state: Dictionary, zone: int) -> Array:
	return index(state).get(zone, {}).get("shops", []).filter(func(id): return Dishes.is_serving_spot(state, state.builds[id]))


static func _done(state: Dictionary, zone: int, kind: String) -> Array:
	return index(state).get(zone, {}).get(kind, []).filter(func(id): return _is_done(state.builds[id]))


# Every zone's counters, bells that aren't on a counter, honesty boxes, storage, prep tables, makers (prep tables and the
# other builds dishes are made at) and menu boards, finished or not, by id, lowest first:
# {zone: {shops, storage, prep_tables, makers, boards, loose}}, with 0 for those in no zone, where goods on the
# ground (loose) always are. Kept until the zones change or a build
# comes, goes, moves, changes what it is or is finished, so selling and cooking never go through every build to find
# them. Whatever changes where a build is without Homestead.apply calls builds_changed.
static func index(state: Dictionary) -> Dictionary:
	var builds: Dictionary = state.builds
	var zones: Dictionary = state.get("zones", {})
	if not _index_is_old and is_same(_index_of[0], builds) and is_same(_index_of[1], zones) and _index_of[2] == builds.size():
		return _index
	var into := {}
	_zone_ids = {}
	var cells := lookup(state)
	for id: int in builds:
		var build: Dictionary = builds[id]
		var what: String = build.what
		# Walls, fences and the rest are never in it, so they're never looked up.
		var kind: Variant = _kinds.get(what)
		if kind == null:
			kind = _kinds.get_or_add(what, _kind_of(what))
		if kind == "":
			continue
		# Only "storage" holds things (_holds): nothing else _kind_of names has slots.
		var holds: bool = kind == "storage"
		var is_shop: bool = not holds and (kind == "counter" or kind == "honesty_box" or kind == "bell" and Dishes.is_serving_spot(state, build))
		if kind == "bell" and not is_shop:
			continue
		var at: int = 0 if kind == "loose" else cells.get(cell_of(state, build), 0)
		var zone: Variant = into.get(at)
		if zone == null:
			zone = {"shops": [], "storage": [], "prep_tables": [], "makers": [], "boards": [], "loose": []}
			into[at] = zone
		if is_shop:
			zone.shops.append(id)
		if holds:
			zone.storage.append(id)
		if kind == "prep_table" or kind == "maker":
			zone.makers.append(id)
		if kind == "prep_table":
			zone.prep_tables.append(id)
		elif kind == "menu_board":
			zone.boards.append(id)
		elif kind == "loose":
			zone.loose.append(id)
		_zone_ids[id] = at
	for zone in into.values():
		for kind in zone:
			zone[kind].sort()
	_index = into
	_index_of = [builds, zones, builds.size()]
	_index_is_old = false
	return _index


# The zone of a build in the index (a counter, serving bell, honesty box, prep table or storage that isn't loose), as
# zone_of gives it but without working it out again, or -1 for one that isn't in it.
static func indexed_zone(state: Dictionary, id: int) -> int:
	index(state)
	return _zone_ids.get(id, -1)


# Lowest first.
static func _ids(state: Dictionary, is_wanted: Callable) -> Array:
	var out: Array = state.builds.keys().filter(func(id): return is_wanted.call(state.builds[id]))
	out.sort()
	return out


# Whether an open till in it sells this, or anything with no item. The back store never sells.
static func sells(state: Dictionary, zone: int, item := "") -> bool:
	return zone != 0 and Tills.in_zone(state, zone).any(func(id):
		if not Tills.is_open(state, id):
			return false
		var list := Tills.sells(state, id)
		return item in list if item != "" else not list.is_empty())


# What a till in no zone says, or "" for one in a zone. A menu board says it for its counter or bell.
static func not_in_a_shop(state: Dictionary, build: Dictionary) -> String:
	var own := cell_of(state, build)
	if zone_at(state, own) != 0:
		return ""
	return MAKE_ROOM if state.get("zones", {}).size() >= MOST and not state.get("kept_out", {}).has(own) else NOT_IN_A_SHOP


# Whether it has a finished counter or bell.
static func serves(state: Dictionary, zone: int) -> bool:
	return zone != 0 and shops_in(state, zone).any(func(id): return Dishes.is_serving_spot(state, state.builds[id]))


# The zone a fridge or prep table works for: its own if that has somewhere to serve from, or else 0, the back store.
static func kitchen_zone(state: Dictionary, build: Dictionary) -> int:
	var zone := _zone_of(state, build)
	return zone if serves(state, zone) else 0


static func _size(state: Dictionary, zone: int) -> int:
	return state.get("zones", {}).get(zone, {}).get("cells", {}).size()


# Whether this many more tiles fit. Taking tiles away always does.
static func fits(state: Dictionary, zone: int, adding: int) -> bool:
	return adding <= 0 or _size(state, zone) + adding <= MOST_TILES


# The lowest number not in use, whatever its capitals.
static func next_name(state: Dictionary) -> String:
	var names: Array = state.get("zones", {}).values().map(func(zone): return zone.name.to_lower())
	var number := 1
	while (NEW_NAME % number).to_lower() in names:
		number += 1
	return NEW_NAME % number


# The tiles a shop build wants, in order: its own; a counter's or bell's fridges and prep tables within 14; the room round
# it, nearest first, without any fridge's or prep table's middle tile unless it serves; and storage within 10.
static func wants(state: Dictionary, build: Dictionary) -> Array[Vector2i]:
	var middle := Plot.middle_of(build)
	var is_serving := Dishes.is_serving_spot(state, build)
	var kitchen := {}
	# [how far, id], to be put nearest first.
	var cooks := []
	var storage := []
	for id in state.builds:
		var other: Dictionary = state.builds[id]
		if is_kitchen(other):
			kitchen[cell_of(state, other)] = true
			var far := Plot.middle_of(other).distance_to(middle)
			if is_serving and _is_done(other) and far < Staff.LOOKS_WITHIN:
				cooks.append([far, id])
		elif is_storage(other):
			var far := Plot.far_from(middle, Plot.area(other))
			if far <= Homestead.SELLS_WITHIN:
				storage.append([far, id])
	var room := Plot.cells(Plot.area(build).grow(ROOM).intersection(Rect2i(Vector2i.ZERO, Plot.SIZE)))
	room = room.filter(func(cell): return is_serving or not kitchen.has(cell))
	room.sort_custom(func(a, b):
		var near_a := _tile_from(a, middle)
		var near_b := _tile_from(b, middle)
		return near_a < near_b if near_a != near_b else a.y < b.y if a.y != b.y else a.x < b.x)
	var out: Array[Vector2i] = []
	var seen := {}
	for cell in [cell_of(state, build)] + _cells_of(state, cooks) + room + _cells_of(state, storage):
		if not seen.has(cell):
			seen[cell] = true
			out.append(cell)
	return out


# The middle tiles of [how far, id]s, nearest first, the lower id on a tie.
static func _cells_of(state: Dictionary, builds: Array) -> Array:
	builds.sort_custom(func(a, b): return a[0] < b[0] if a[0] != b[0] else a[1] < b[1])
	return builds.map(func(one): return cell_of(state, state.builds[one[1]]))


static func _tile_from(cell: Vector2i, spot: Vector2) -> float:
	return (Vector2(cell) + Vector2.ONE * 0.5).distance_to(spot)


# For a shop build just finished or moved: {zone, cells}. zone is the zone that grows, 0 to make a new one, or -1 when
# no more can be made. It grows the zone its own tile's in; or else, for one that's moved, was, the zone it came from,
# if it's still there, has room and is near (see _takes_back); or else the zone with a shop whose room it's within 10 of
# (the nearest, or the lower id). Never over kept-out tiles or another zone's.
static func growth(state: Dictionary, build: Dictionary, was := {}) -> Dictionary:
	var own := cell_of(state, build)
	var middle := Plot.middle_of(build)
	var zone := zone_at(state, own)
	if zone == 0 and not was.is_empty():
		zone = _takes_back(state, build, was)
	if zone == 0:
		zone = _nearest(state, func(_id, shop):
			var far := Plot.far_from(middle, Plot.area(shop).grow(ROOM))
			return far if far <= 10.0 else INF)
	if zone != 0 and zone_at(state, own) != zone and not fits(state, zone, 1):
		zone = 0
	var cells: Array[Vector2i] = []
	if zone == 0 and state.get("zones", {}).size() >= MOST:
		return {"zone": -1, "cells": cells}
	var room := MOST_TILES - _size(state, zone)
	var kept: Dictionary = state.get("kept_out", {})
	for cell in wants(state, build):
		if cells.size() >= room:
			break
		if (cell == own or not kept.has(cell)) and zone_at(state, cell) == 0:
			cells.append(cell)
	return {"zone": zone, "cells": cells}


# The zone a shop build moved from was goes on having it, so nudging a named or painted shop's till doesn't end the shop:
# when the zone's still there with room, and the build's within 10 of the room round where it was or round another of
# the zone's shops, or touching one of its tiles. Or else 0.
static func _takes_back(state: Dictionary, build: Dictionary, was: Dictionary) -> int:
	var zone := zone_at(state, cell_of(state, was))
	if zone == 0 or not fits(state, zone, 1):
		return 0
	var middle := Plot.middle_of(build)
	var rooms: Array = [Plot.area(was)] + shops_in(state, zone).map(func(id): return Plot.area(state.builds[id]))
	if rooms.any(func(area): return Plot.far_from(middle, area.grow(ROOM)) <= 10.0):
		return zone
	var cells := lookup(state)
	return zone if Plot.cells(Plot.area(build).grow(1)).any(func(cell): return cells.get(cell, 0) == zone) else 0


# The zone of the nearest shop build that's in a zone. how_far(id, shop) is INF for one that's too far or doesn't count.
# A tie goes to the lower zone id.
static func _nearest(state: Dictionary, how_far: Callable) -> int:
	var best := 0
	var least := INF
	for id in state.builds:
		var shop: Dictionary = state.builds[id]
		if not is_shop(state, shop):
			continue
		var zone := _zone_of(state, shop)
		var far: float = how_far.call(id, shop)
		if zone == 0 or far == INF:
			continue
		if far < least - 0.001 or absf(far - least) <= 0.001 and zone < best:
			best = zone
			least = far
	return best


# The zone storage or a fridge or prep table joins when it's finished or moved, or 0. It can be asked of a build that's
# still being placed, with no id. Storage joins the zone of the nearest till within 10; a fridge or prep
# table only the nearest counter or bell within 14. Never when its tile's in a zone or kept out, or the zone's full.
static func joins(state: Dictionary, build: Dictionary, id := 0) -> int:
	var own := cell_of(state, build)
	if Things.is_loose(build.what) or zone_at(state, own) != 0 or state.get("kept_out", {}).has(own):
		return 0
	var middle := Plot.middle_of(build)
	var zone := 0
	if is_kitchen(build):
		zone = _nearest(state, func(shop_id, spot):
			var far := Plot.middle_of(spot).distance_to(middle)
			return far if shop_id != id and Dishes.is_serving_spot(state, spot) and far < Staff.LOOKS_WITHIN else INF)
	elif _holds(build):
		zone = _nearest(state, func(shop_id, shop):
			var far := Plot.far_from(Plot.middle_of(shop), Plot.area(build))
			return far if shop_id != id and far <= Homestead.SELLS_WITHIN else INF)
	return zone if zone != 0 and fits(state, zone, 1) else 0


# For "Put in": the zone with a tile nearest the build's, within 10, the lower id on a tie, or 0.
static func beside(state: Dictionary, build: Dictionary) -> int:
	var own := cell_of(state, build)
	var reach := int(Homestead.SELLS_WITHIN)
	var best := 0
	var least := reach * reach + 1
	for x in range(-reach, reach + 1):
		for y in range(-reach, reach + 1):
			var zone := zone_at(state, own + Vector2i(x, y))
			var far := x * x + y * y
			if zone != 0 and (far < least or far == least and zone < best):
				best = zone
				least = far
	return best


# For a save from before zones, once: shops round its signs, counters and bells, with the storage that sold going on
# selling, and private storage kept out. Zones made here made themselves, with no limit on their size, and there may be
# more than MOST. Only finished builds count, and every tie goes to the lower id, so the order builds are found in
# doesn't matter.
static func from_old(state: Dictionary) -> void:
	var zones: Dictionary = state.zones
	var kept: Dictionary = state.kept_out
	# Private storage is kept out, but not stockpiles of what drivers never buy, which were private by default, nor a
	# fridge, which only ever held dishes and has to stay with its counter.
	for build in state.builds.values():
		if is_storage(build) and build.get("is_private", false) and not is_kitchen(build) and (Things.sells_from(build.what) or not Things.is_stockpile(build.what)):
			for cell in Plot.cells_of(build):
				if Plot.is_land(cell):
					kept[cell] = true
	# Signs, counters and bells grouped as growing groups them: chained, each within 10 of another's room. A zone for
	# each group, in order of its lowest id.
	var shops := _ids(state, func(build): return _was_shop(state, build))
	var zone_for := {}
	var id: int = state.next_zone
	for first in shops:
		if zone_for.has(first):
			continue
		zone_for[first] = id
		var group := [first]
		while not group.is_empty():
			var one: Dictionary = state.builds[group.pop_back()]
			for other in shops:
				if not zone_for.has(other) and _are_linked(one, state.builds[other]):
					zone_for[other] = id
					group.append(other)
		zones[id] = {"name": next_name(state), "cells": {}, "by": "", "is_auto": true, "is_painted": false}
		id += 1
	state.next_zone = id
	# {cell: zone}
	var taken := {}
	# Storage that sells today goes to the zone of the nearest sign that lists something in it, or else the nearest
	# sign, as long as it's within 10 of one.
	var signs: Array = shops.filter(func(shop): return state.builds[shop].what == "sign")
	for storage in _ids(state, func(build): return is_storage(build) and not is_kitchen(build) and not build.get("is_private", false)):
		var build: Dictionary = state.builds[storage]
		var nearest := 0
		var lists := 0
		var least := INF
		var least_listing := INF
		for sign in signs:
			var far := Plot.far_from(Plot.middle_of(state.builds[sign]), Plot.area(build))
			if far > Homestead.SELLS_WITHIN:
				continue
			if far < least - 0.001:
				nearest = sign
				least = far
			var goods: Array = state.builds[sign].get("sells", [])
			if far < least_listing - 0.001 and goods.any(func(item): return Bag.count(build.get("slots", []), item) > 0):
				lists = sign
				least_listing = far
		var sells_at := lists if lists != 0 else nearest
		if sells_at != 0 and Plot.is_land(cell_of(state, build)):
			taken[cell_of(state, build)] = zone_for[sells_at]
	# Then the tiles shop builds want, all worked out before any are given out, go to the zone of the nearest build that
	# wants them. Kept-out tiles don't, but a build's own tile always counts.
	# {cell: [how far, id]}
	var nearest_to := {}
	for shop in shops:
		var build: Dictionary = state.builds[shop]
		var own := cell_of(state, build)
		var middle := Plot.middle_of(build)
		for cell in wants(state, build):
			if taken.has(cell) or (cell != own and kept.has(cell)) or not Plot.is_land(cell):
				continue
			var far := _tile_from(cell, middle)
			if not nearest_to.has(cell) or far < nearest_to[cell][0] - 0.001:
				nearest_to[cell] = [far, shop]
	for cell in nearest_to:
		taken[cell] = zone_for[nearest_to[cell][1]]
	for cell in taken:
		zones[taken[cell]].cells[cell] = true
		kept.erase(cell)
	changed()


# Whether either's middle is within 10 of the room round the other.
static func _are_linked(one: Dictionary, other: Dictionary) -> bool:
	return (Plot.far_from(Plot.middle_of(one), Plot.area(other).grow(ROOM)) <= 10.0
		or Plot.far_from(Plot.middle_of(other), Plot.area(one).grow(ROOM)) <= 10.0)


# On load: drops whatever isn't sound. A long name is cut, a cell that isn't a tile on the plot goes, a cell in two zones
# stays in the lower id, and a kept-out cell that's in a zone stays in the zone. Who made it and its flags are mended.
# next_zone ends up above every id.
static func drop_bad(state: Dictionary) -> void:
	if not state.get("zones") is Dictionary:
		state.zones = {}
	if not state.get("kept_out") is Dictionary:
		state.kept_out = {}
	var zones: Dictionary = state.zones
	for id in zones.keys():
		var zone: Variant = zones[id]
		if not id is int or id < 1 or not zone is Dictionary or not zone.get("name") is String or not zone.get("cells") is Dictionary:
			zones.erase(id)
	var ids := zones.keys()
	ids.sort()
	var taken := {}
	for id in ids:
		var zone: Dictionary = zones[id]
		zone.name = zone.name.left(NAME_LETTERS)
		if not zone.get("by") is String:
			zone.by = ""
		for flag in ["is_auto", "is_painted"]:
			if not zone.get(flag) is bool:
				zone[flag] = false
		for cell in zone.cells.keys():
			if not cell is Vector2i or not Plot.is_land(cell) or taken.has(cell):
				zone.cells.erase(cell)
			else:
				taken[cell] = true
	for cell in state.kept_out.keys():
		if not cell is Vector2i or not Plot.is_land(cell) or taken.has(cell):
			state.kept_out.erase(cell)
	var highest: int = ids.max() if not ids.is_empty() else 0
	var next: int = state.next_zone if state.get("next_zone") is int else 0
	state.next_zone = maxi(next, highest + 1)
	changed()
