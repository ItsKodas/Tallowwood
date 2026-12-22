class_name Farmhands
extends RefCounted

# What a Farmhand does, on the host, and a Whatever's needed hand when it's quiet: waters the dry crops in the gardens of their zone (Staff.works_in; Anywhere is every
# garden) and picks what's ripe, as one of us would, then carries the harvest to storage. Nothing's replanted.
#
# On their walker, host only (never saved or sent): farm, {cell, id, leg} for where they're off to (a tile, or a tank, pond or
# storage) and how long they've walked, and store_at, when to look for storage again after none had room; water, what's in
# their can, and tank, the tank it came from (0 for a pond). They fill it only when it's empty, and only with as much as the
# dry crops need, so it's all from one place; when they stop, tank water goes back in its tank (pond water's just tipped
# out), and a save has it back in the tank too. The harvest is in loads, as a Stocker's goods are, so bedtime, a save and going home put it away as they do.

# They pick until their arms hold this many stacks, then take it to storage.
const ARMFUL := 2
# Seconds a tile takes to water, and a crop to pick.
const WATERS_IN := 0.6
const PICKS_IN := 1.0
# With nowhere for the harvest, they hold it and look again after this long.
const TRIES_AGAIN := 20.0
# A tile, tank or storage they couldn't get to is left out for this long.
const SKIPS_FOR := 60.0
# How many places a look tries a way to, at most, so a land of gardens behind a fence is never all walked through at once.
const WAYS_A_LOOK := 4

var _land: WeakRef
var _clock := 0.0
# {cell or id: when it's tried again}, for each walker's name.
var _skips := {}
# {[zone, crop]: when to look again} for what nowhere had room for. A look goes through all the storage there is.
var _full := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func clear() -> void:
	_skips.clear()
	_full.clear()


func step(seconds: float) -> void:
	_clock += seconds


# Counts the time on the way. Too long, and they stop and what they were going to is left out for a while.
func walked(walker: Dictionary, seconds: float) -> void:
	var farm: Dictionary = walker.farm
	if _target(farm) == null:
		return
	farm.leg = farm.get("leg", 0.0) + seconds
	if farm.leg > Staff.LEG_SECONDS:
		walker.way = []
		_skip(walker, _target(farm))
		farm.erase("cell")
		farm.erase("id")


# Off the job, or off home: no more farm work, and what they hold is put away at once (Trips.put_away_now).
func stop(walker: Dictionary) -> void:
	if not walker.has("farm"):
		return
	leave(walker)
	walker.way = []
	_skips.erase(walker.name)


# Something else wants them (a Whatever's needed hand): their harvest and water are put away at once, and the way they're on
# is left alone, as it may be for what's next. Before a trip, not after: put_away_now ends one.
func leave(walker: Dictionary) -> void:
	if not walker.has("farm"):
		return
	_store_now(walker)
	walker.erase("farm")
	_pour_back(walker)
	_home().staff.trips.put_away_now(walker)


# What they've picked goes where they'd have carried it, as far as there's room. What's left is put_away_now's, which only knows
# the back store, then the ground.
func _store_now(walker: Dictionary) -> void:
	var home := _home()
	var one: Variant = home.state.get("staff", {}).get(walker.name)
	if walker.has("trip") or not one is Dictionary:
		return
	var zone := Staff.works_in(home.state, one)
	var items := {}
	for load: Dictionary in walker.get("loads", []):
		items[load.item] = items.get(load.item, 0) + load.many
	for item: String in items:
		var like := Trips.like_of(walker.loads, item)
		var ids := _stores_for(walker, zone, item, like)
		_by_distance(home.state, ids, walker.at)
		for id: int in Storing.wanting_first(home.state, ids, item):
			items[item] -= _put_in(walker, id, item, items[item], like)


# Up to this many off what they hold and into this storage. Gives how many went in.
func _put_in(walker: Dictionary, id: int, item: String, held: int, like: Dictionary) -> int:
	var home := _home()
	var build: Dictionary = home.state.builds[id]
	var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
	var many := mini(held, home.staff.trips.room(home.state, id, item, like))
	var put := many - Bag.put(slots, item, many, like) if many > 0 else 0
	if put > 0:
		home.set_build(id, {"slots": slots})
		_unload(walker, item, put)
	return put


# What's left in their can back in the tank it came from, as far as it fits, if it's still there. Pond water's tipped out.
func _pour_back(walker: Dictionary) -> void:
	var home := _home()
	var id: int = walker.get("tank", 0)
	var water: int = walker.get("water", 0)
	walker.erase("water")
	walker.erase("tank")
	var build: Dictionary = home.state.builds.get(id, {})
	if water <= 0 or build.get("what", "") != "tank":
		return
	var level: int = build.get("water", 0)
	var goes := mini(water, Water.TANK_HOLDS - level)
	if goes > 0:
		home.set_build(id, {"water": level + goes})


# A save never has water in anyone's can: tank water's put back in its tank in the copy only, and they carry on with it here.
func water_back_in(copy: Dictionary) -> void:
	for walker: Dictionary in _home().staff.walkers:
		var build: Variant = copy.builds.get(walker.get("tank", 0))
		if walker.get("water", 0) > 0 and build is Dictionary and build.what == "tank":
			build.water = mini(build.get("water", 0) + walker.water, Water.TANK_HOLDS)


# Gives whether they found something to do. In order: a full armful to storage; a dry crop watered, or their can filled
# first; a ripe crop picked; what they hold to storage.
func work(walker: Dictionary, one: Dictionary) -> bool:
	var state := _home().state
	var farm: Dictionary = walker.get_or_add("farm", {})
	if not walker.has("loads"):
		walker.loads = []
	var zone := Staff.works_in(state, one)
	var is_full := _stacks(walker.loads) >= ARMFUL
	var can_store: bool = not walker.loads.is_empty() and _clock >= farm.get("store_at", 0.0)
	walker.doing = "farming"
	if is_full and can_store and _to_storage(walker, zone):
		return true
	# A Farmhand with nowhere to put a harvest holds it and stops. A Whatever's needed hand is called away all day, and puts down what
	# they hold each time, so they leave a crop on the plant, where it keeps, unless there's somewhere for it.
	var crops := _crops(walker, zone, not is_full, one.job == "needed")
	var dry: Array = crops[0]
	if not dry.is_empty():
		if walker.get("water", 0) > 0:
			if _water(walker, dry):
				return true
		elif _fill(walker, dry.size()):
			return true
	if not is_full and _pick(walker, crops[1]):
		return true
	if can_store and _to_storage(walker, zone):
		return true
	farm.erase("cell")
	farm.erase("id")
	walker.doing = "idle"
	return false


# The tiles in their zone that want water, and (with picks) those ripe to pick, nearest first: [dry, ripe], in one look
# through the soil. Those another farmhand's going to and those left out for a while are left out.
# With only_room, a ripe one nowhere has room for is left out too.
func _crops(walker: Dictionary, zone: int, picks: bool, only_room := false) -> Array:
	var home := _home()
	var state := home.state
	var taken := {}
	for other in home.staff.walkers:
		if other != walker and other.get("farm", {}).has("cell"):
			taken[other.farm.cell] = true
	var dry := []
	var ripe := []
	var has_room := {}
	for cell: Vector2i in state.soil:
		if taken.has(cell) or _is_skipped(walker, cell) or zone != Staff.ANYWHERE and Zones.zone_at(state, cell) != zone:
			continue
		if picks and Garden.is_ripe(state.soil[cell], state.day):
			var what: String = state.soil[cell].what
			if only_room and not has_room.has(what):
				has_room[what] = _has_room(walker, zone, what)
			if has_room.get(what, true):
				ripe.append(cell)
		elif Water.needs_water(state, cell):
			dry.append(cell)
	var at: Vector2 = walker.at
	var nearer := func(a: Vector2i, b: Vector2i) -> bool:
		var far_a := at.distance_squared_to(Vector2(a) + Vector2.ONE * 0.5)
		var far_b := at.distance_squared_to(Vector2(b) + Vector2.ONE * 0.5)
		return far_a < far_b if far_a != far_b else (a.y < b.y if a.y != b.y else a.x < b.x)
	dry.sort_custom(nearer)
	ripe.sort_custom(nearer)
	return [dry, ripe]


# The nearest dry tile they can reach from here gets watered, as a can does (Watering.water_row): else they walk to one.
func _water(walker: Dictionary, cells: Array) -> bool:
	var home := _home()
	var state := home.state
	var blocked := home.in_the_way()
	for cell: Vector2i in cells:
		if Watering.reaches(walker.at, cell, blocked):
			var wet: Dictionary = state.soil[cell].duplicate()
			wet.watered = state.day
			home.change({"do": "garden", "soil": {cell: wet}, "tanks": {}})
			walker.water -= 1
			home.change({"do": "watered", "by": walker.name, "cells": [cell]})
			_face(walker, Vector2(cell) + Vector2.ONE * 0.5)
			walker.farm.erase("cell")
			walker.farm.did = "watering"
			walker.wait = WATERS_IN
			return true
	return _walk_to_tile(walker, cells)


# The nearest ripe crop they can reach from here is picked, as Farming.tend picks it: else they walk to one.
func _pick(walker: Dictionary, cells: Array) -> bool:
	var home := _home()
	var state := home.state
	var blocked := home.in_the_way()
	for cell: Vector2i in cells:
		var rect := Rect2i(cell, Vector2i.ONE)
		if Plot.far_from(walker.at, rect) <= Homestead.REACH + Homestead.REACH_SLACK and Homestead.is_clear_to(walker.at, rect, blocked):
			var soil: Dictionary = state.soil[cell]
			var what: String = soil.what
			var gives := {what: Things.CROPS[what].gives}
			home.today.gathered[what] = home.today.gathered.get(what, 0) + gives[what]
			home.change({"do": "soil", "cell": cell, "soil": Garden.picked(soil, state.day)})
			_take(walker, what, gives[what], cell)
			home.staff.worth.picked(walker.name, what, gives[what])
			home.change({"do": "tended", "by": walker.name, "cell": cell, "does": "pick", "what": what, "gives": gives})
			_face(walker, Vector2(cell) + Vector2.ONE * 0.5)
			walker.farm.erase("cell")
			walker.farm.did = "picking"
			walker.wait = PICKS_IN
			return true
	return _walk_to_tile(walker, cells)


# Into their arms, with what they've picked already.
static func _take(walker: Dictionary, item: String, many: int, cell: Vector2i) -> void:
	for load: Dictionary in walker.loads:
		if load.item == item and load.from == 0 and load.get("like", {}).is_empty():
			load.many += many
			return
	walker.loads.append({"item": item, "many": many, "from": 0, "cell": cell})


# Off to the first of these tiles there's a way to, to stand on it or beside it.
func _walk_to_tile(walker: Dictionary, cells: Array) -> bool:
	var blocked := _home().in_the_way()
	var from := Vector2i(walker.at.floor())
	for cell: Vector2i in cells.slice(0, WAYS_A_LOOK):
		var goals := {}
		for off: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var next: Vector2i = cell + off
			if Plot.can_walk_on(next) and not blocked.is_taken(next):
				goals[next] = true
		var way: Variant = Plot.way(from, goals, blocked)
		if way == null or way.is_empty():
			_skip(walker, cell)
			continue
		_set_off(walker, way, {"cell": cell})
		return true
	return false


# Their can filled at the nearest tank with water in it, or a pond, as Watering.fill does, with only as much as this many dry
# tiles need; else they walk to it.
func _fill(walker: Dictionary, needed: int) -> bool:
	var home := _home()
	var state := home.state
	var ids := []
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what in ["tank", "pond"] and build.get("left", 0) <= 0 and not _is_skipped(walker, id) \
				and (build.what == "pond" or build.get("water", 0) > 0):
			ids.append(id)
	_by_distance(state, ids, walker.at)
	for id: int in ids:
		var build: Dictionary = state.builds[id]
		if _is_at(walker, build):
			var has: int = walker.get("water", 0)
			var gets := mini(Water.CAN_HOLDS - has, needed)
			if build.what == "tank":
				gets = mini(gets, build.water)
				home.set_build(id, {"water": build.water - gets})
			walker.water = has + gets
			walker.tank = id if build.what == "tank" else 0
			home.change({"do": "poured", "by": walker.name, "id": id})
			_face(walker, Plot.middle_of(build))
			walker.farm.erase("id")
			walker.wait = WATERS_IN
			return true
	return _walk_to_build(walker, ids)


# Where the harvest goes: its own stockpile or storage set up for it first (Storing.wanting_first), then the nearest that takes it, with room.
# A shop's storage only when it's set up for it: their zone's, or any zone's for Anywhere. Otherwise the back store's. Never
# a fridge or goods on the ground. With none, they hold it and look again in TRIES_AGAIN.
func _to_storage(walker: Dictionary, zone: int) -> bool:
	var home := _home()
	var state := home.state
	var item: String = walker.loads[0].item
	var like := Trips.like_of(walker.loads, item)
	var ids := _stores_for(walker, zone, item, like)
	if ids.is_empty():
		walker.farm.store_at = _clock + TRIES_AGAIN
		return false
	_by_distance(state, ids, walker.at)
	ids = Storing.wanting_first(state, ids, item)
	var first: Dictionary = state.builds[ids[0]]
	if not _is_at(walker, first):
		return _walk_to_build(walker, ids.slice(0, 1))
	var held: int = walker.loads.reduce(func(sum, load): return sum + (load.many if load.item == item else 0), 0)
	_put_in(walker, ids[0], item, held, like)
	_face(walker, Plot.middle_of(first))
	walker.farm.erase("id")
	walker.wait = 0.5
	return true


# Everywhere this item can go now, with room for some, in no order. See _to_storage.
func _stores_for(walker: Dictionary, zone: int, item: String, like: Dictionary) -> Array:
	var home := _home()
	var state := home.state
	var zones: Array = Zones.index(state).keys() if zone == Staff.ANYWHERE else [zone, 0]
	var ids := []
	for in_zone: int in zones:
		for id: int in Zones.storage_in(state, in_zone):
			var build: Dictionary = state.builds[id]
			var is_wanted := Storing.wants(build, item) if in_zone == 0 else Storing.is_set_for(build, item)
			if build.what == "fridge" or Things.is_loose(build.what) or not is_wanted or _is_skipped(walker, id) \
					or home.staff.trips.held.skip.has(id) or Homestead.carried_by(state, id) != "" or home.staff.trips.room(state, id, item, like) <= 0:
				continue
			ids.append(id)
	return ids


# Whether there's room somewhere for another picking of this, on top of what they hold.
func _has_room(walker: Dictionary, zone: int, item: String) -> bool:
	if _clock < _full.get([zone, item], 0.0):
		return false
	var like := Trips.like_of(walker.loads, item)
	var needs: int = Things.CROPS[item].gives + walker.loads.reduce(func(sum, load): return sum + (load.many if load.item == item else 0), 0)
	for id: int in _stores_for(walker, zone, item, like):
		needs -= _home().staff.trips.room(_home().state, id, item, like)
		if needs <= 0:
			return true
	_full[[zone, item]] = _clock + TRIES_AGAIN
	return false


static func _unload(walker: Dictionary, item: String, many: int) -> void:
	for load: Dictionary in walker.loads:
		if many > 0 and load.item == item:
			var off := mini(many, load.many)
			load.many -= off
			many -= off
	walker.loads = walker.loads.filter(func(load): return load.many > 0)


# Within reach of it, and not through a wall.
func _is_at(walker: Dictionary, build: Dictionary) -> bool:
	return Plot.far_from(walker.at, Plot.area(build)) <= Homestead.REACH + Homestead.REACH_SLACK \
		and Homestead.is_clear_to_build(walker.at, build, _home().in_the_way())


func _walk_to_build(walker: Dictionary, ids: Array) -> bool:
	var home := _home()
	var blocked := home.in_the_way()
	var from := Vector2i(walker.at.floor())
	for id: int in ids.slice(0, WAYS_A_LOOK):
		var way: Variant = Plot.way(from, Trips.beside(home.state.builds[id], blocked), blocked)
		if way == null or way.is_empty():
			_skip(walker, id)
			continue
		_set_off(walker, way, {"id": id})
		return true
	return false


func _set_off(walker: Dictionary, way: Array, to: Dictionary) -> void:
	var farm: Dictionary = walker.farm
	farm.erase("cell")
	farm.erase("id")
	farm.merge(to, true)
	farm.leg = 0.0
	walker.way = way


static func _by_distance(state: Dictionary, ids: Array, at: Vector2) -> void:
	var far := {}
	for id: int in ids:
		far[id] = Plot.far_from(at, Plot.area(state.builds[id]))
	ids.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b] if far[a] != far[b] else a < b)


# How many stacks their arms hold.
static func _stacks(loads: Array) -> int:
	var many := {}
	for load: Dictionary in loads:
		many[load.item] = many.get(load.item, 0) + load.many
	var out := 0
	for item: String in many:
		out += ceili(float(many[item]) / Bag.stack_of(item))
	return out


static func _target(farm: Dictionary) -> Variant:
	return farm.get("cell", farm.get("id"))


static func _face(walker: Dictionary, to: Vector2) -> void:
	if walker.at.distance_to(to) > 0.02:
		walker.facing = (to - walker.at).angle()


func _skip(walker: Dictionary, what: Variant) -> void:
	if what != null:
		_skips.get_or_add(walker.name, {})[what] = _clock + SKIPS_FOR


func _is_skipped(walker: Dictionary, what: Variant) -> bool:
	return _skips.get(walker.name, {}).get(what, -1.0) > _clock
