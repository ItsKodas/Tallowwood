class_name Trips
extends RefCounted

# Staff walking the trips Stocking plans, on the host: to each pick-up in the back store, then each drop in the shop, and
# what's held for them meanwhile so two never plan the same goods.
#
# A walker on a trip has trip: the plan ({zone, pickups, drops}) plus stage (which stop they're at: the pick-ups, then the
# drops), job (theirs when it started), help (a helper at a post), back (going back to the post), tried {id: true} (storage
# that didn't take the goods), and waited, leg and too_long for the stop they're on. loads is the goods in their arms:
# [{item, many, from, cell}], cell being the middle tile of where they came from, in case it's gone.

# How far from the walker goods with nowhere else to go are put down, before looking further.
const SPILLS_WITHIN := 12

# What's held for the trips being walked (see Stocking.no_holds). Every plan is given it.
var held := Stocking.no_holds()
# Planning rounds, for tests.
var plans_made := 0
var _land: WeakRef
# How long the step being worked is.
var _seconds := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func clear() -> void:
	held = Stocking.no_holds()


func step(seconds: float) -> void:
	_seconds = seconds
	var skip: Dictionary = held.skip
	for id in skip.keys():
		skip[id] -= seconds
		if skip[id] <= 0.0:
			skip.erase(id)


# Left out of plans for a while: it didn't work out.
func skip(id: int) -> void:
	held.skip[id] = Stocking.SKIPS_FOR


# Off on a trip, holding its goods and room, if the first pick-up can be walked to.
func start(walker: Dictionary, trip: Dictionary, is_help := false) -> void:
	var state := _home().state
	var first: int = trip.pickups[0].id
	var way: Variant = _way_to(walker, state.builds.get(first, {}))
	if way == null:
		skip(first)
		return
	var one: Dictionary = trip.duplicate(true)
	one.merge({"stage": 0, "job": state.get("staff", {}).get(walker.name, {}).get("job", ""), "help": is_help, "back": false, "tried": {}})
	_new_stop(one)
	for pick in one.pickups:
		_hold(held.from, pick.id, pick.item, pick.many)
	for drop in one.drops:
		_hold(held.into, drop.id, drop.item, drop.many)
	walker.trip = one
	if not walker.has("loads"):
		walker.loads = []
	walker.doing = "stocking"
	walker.way = way


# Counts the time on the way to a stop. Too long, and they stop walking and the stop is left out of plans for a while.
func walked(walker: Dictionary, seconds: float) -> void:
	var trip: Dictionary = walker.trip
	trip.leg += seconds
	if trip.leg <= Staff.LEG_SECONDS or trip.too_long:
		return
	walker.way = []
	trip.too_long = true
	var stop := _stop(trip)
	if not stop.is_empty():
		skip(stop.id)


# Whoever's on their way to this build looks for it again.
func has_moved(id: int) -> void:
	for walker in _home().staff.walkers:
		if walker.has("trip") and _stop(walker.trip).get("id", 0) == id:
			walker.way = []


# At the stop they're on, or on the way to it.
func work(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	var stop := _stop(trip)
	if stop.is_empty():
		_fall_back(walker)
		return
	var home := _home()
	var state := home.state
	var is_pickup: bool = trip.stage < trip.pickups.size()
	if not is_pickup and _loaded(walker, stop.item) == 0:
		_next(walker)
		return
	var build: Dictionary = state.builds.get(stop.id, {})
	if trip.too_long or build.is_empty() or build.get("left", 0) > 0 or Homestead.carried_by(state, stop.id) != "":
		_give_up(walker)
		return
	var cell := Vector2i(walker.at.floor())
	var blocked := home.in_the_way()
	var goals := _beside(build, blocked)
	if not goals.has(cell):
		var way: Variant = Plot.way(cell, goals, blocked)
		if way == null:
			skip(stop.id)
			_give_up(walker)
		else:
			walker.way = way
		return
	walker.facing = (Plot.middle_of(build) - walker.at).angle()
	# Players come first, for a moment, counted step by step: a walker's wait would add a step each time it ran out.
	if trip.waited < Staff.WAITS_FOR_US and _is_player_at(build):
		trip.waited += _seconds
		return
	if is_pickup:
		_pick_up(walker, stop, build)
		_next(walker)
	elif _drop(walker, stop, build):
		_next(walker)
	else:
		_give_up(walker)


func _stop(trip: Dictionary) -> Dictionary:
	var stage: int = trip.stage
	if stage < trip.pickups.size():
		return trip.pickups[stage]
	stage -= trip.pickups.size()
	return trip.drops[stage] if stage < trip.drops.size() else {}


# Done with this stop: its hold goes, and on to the next. Nothing in their arms once the pick-ups are done, and it's over.
func _next(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	_release(trip, trip.stage)
	trip.stage += 1
	_new_stop(trip)
	if trip.stage >= trip.pickups.size() and walker.loads.is_empty():
		_finish(walker)


# The stop was no use: storage there isn't tried again this trip.
func _give_up(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	if trip.stage >= trip.pickups.size():
		trip.tried[_stop(trip).id] = true
	_next(walker)


func _new_stop(trip: Dictionary) -> void:
	trip.waited = 0.0
	trip.leg = 0.0
	trip.too_long = false


# Every hold left goes, and they're idle where they are.
func _finish(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	for stage in range(trip.stage, trip.pickups.size() + trip.drops.size()):
		_release(trip, stage)
	walker.erase("trip")
	walker.way = []
	walker.doing = "idle"


func _hold(into: Dictionary, id: int, item: String, many: int) -> void:
	var at: Dictionary = into.get_or_add(id, {})
	at[item] = at.get(item, 0) + many


func _release(trip: Dictionary, stage: int) -> void:
	var is_pickup: bool = stage < trip.pickups.size()
	var list: Array = trip.pickups if is_pickup else trip.drops
	var i: int = stage if is_pickup else stage - trip.pickups.size()
	if i >= list.size():
		return
	var stop: Dictionary = list[i]
	var into: Dictionary = held.from if is_pickup else held.into
	var at: Dictionary = into.get(stop.id, {})
	var left: int = at.get(stop.item, 0) - stop.many
	if left > 0:
		at[stop.item] = left
	else:
		at.erase(stop.item)
		if at.is_empty():
			into.erase(stop.id)


# Where they stand to use it. Goods on the ground can be got at from any side.
static func _beside(build: Dictionary, blocked: Obstacles) -> Dictionary:
	if not Things.sides_of(build).is_empty():
		return Plot.beside(build, blocked)
	var out := {}
	for cell in Staff.round_about(build, blocked):
		if not blocked.edges.has(Edges.between(cell, Plot.next_to(build, cell))):
			out[cell] = true
	return out


# The way there, [] when they're there already, or null.
func _way_to(walker: Dictionary, build: Dictionary) -> Variant:
	if build.is_empty():
		return null
	var blocked := _home().in_the_way()
	return Plot.way(Vector2i(walker.at.floor()), _beside(build, blocked), blocked)


func _is_player_at(build: Dictionary) -> bool:
	var home := _home()
	var area := Plot.area(build)
	for name in home.state.people:
		if home.state.people[name].get("here", false) and home.has_spot(name) and Plot.far_from(home.spot_of(name), area) <= Staff.AT_STORAGE:
			return true
	return false


# As many as are there, up to what was planned. Never from a shop's storage, and never dishes.
func _pick_up(walker: Dictionary, stop: Dictionary, build: Dictionary) -> void:
	var state := _home().state
	if Zones.zone_of(state, stop.id) != 0 or Dishes.is_dish(stop.item) or not build.has("slots"):
		return
	var slots: Array = build.slots.duplicate(true)
	var got := Bag.take(slots, stop.item, stop.many)
	if got <= 0:
		return
	walker.loads.append({"item": stop.item, "many": got, "from": stop.id, "cell": Vector2i(Plot.middle_of(build).floor())})
	_home().set_build(stop.id, {"slots": slots})


# Puts in what fits, if it's still somewhere these goods should go. Gives whether anything went in.
func _drop(walker: Dictionary, stop: Dictionary, build: Dictionary) -> bool:
	var trip: Dictionary = walker.trip
	var state := _home().state
	if stop.kind != "back" and not _is_for(state, trip.zone, stop.kind, stop.id, build, stop.item):
		return false
	var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
	var want := mini(stop.many, _loaded(walker, stop.item))
	var put := want - Bag.put(slots, stop.item, want)
	if put <= 0:
		return false
	_unload(walker, stop.item, put, stop.id if stop.kind == "back" else 0)
	_home().set_build(stop.id, {"slots": slots})
	return true


# Still in the trip's zone, in reach of its tables for a "menu" drop, and wanting the item.
static func _is_for(state: Dictionary, zone: int, kind: String, id: int, build: Dictionary, item: String) -> bool:
	if Zones.zone_of(state, id) != zone or not Storing.wants(build, item):
		return false
	return kind != "menu" or Stocking.reach(state, zone).has(id)


# What's left after the planned drops: into the zone's other storage, nearest first, then back where it came from, then on
# piles beside them. One stop at a time.
func _fall_back(walker: Dictionary) -> void:
	var trip: Dictionary = walker.trip
	if walker.loads.is_empty():
		_finish(walker)
		return
	var state := _home().state
	var item: String = walker.loads[0].item
	var many := _loaded(walker, item)
	var kind := _kind_of(trip, item)
	var ids := Stocking.destinations(state, {"zone": trip.zone, "kind": kind, "item": item}, held) \
		.filter(func(id): return not trip.tried.has(id) and _room(state, id, item) > 0)
	if not ids.is_empty():
		var near := {}
		for id in ids:
			near[id] = Plot.middle_of(state.builds[id]).distance_to(walker.at)
		ids.sort_custom(func(a, b): return near[a] < near[b] if near[a] != near[b] else a < b)
		_add_stop(trip, ids[0], item, mini(many, _room(state, ids[0], item)), kind)
		return
	for load in walker.loads:
		var from: Dictionary = state.builds.get(load.from, {})
		if load.item == item and not trip.tried.has(load.from) and not from.is_empty() and from.get("left", 0) <= 0 \
				and Homestead.carried_by(state, load.from) == "" and _room(state, load.from, item) > 0:
			var back := _loaded_from(walker, item, load.from)
			_add_stop(trip, load.from, item, mini(back, _room(state, load.from, item)), "back")
			return
	_spill(walker, item, many)


func _add_stop(trip: Dictionary, id: int, item: String, many: int, kind: String) -> void:
	trip.drops.append({"id": id, "item": item, "many": many, "kind": kind})
	_hold(held.into, id, item, many)


# The kind of need the item was carried for.
static func _kind_of(trip: Dictionary, item: String) -> String:
	for drop in trip.drops:
		if drop.item == item and drop.kind != "back":
			return drop.kind
	return "sign"


# Room for the item, less what's held for other trips.
func _room(state: Dictionary, id: int, item: String) -> int:
	var build: Dictionary = state.builds[id]
	var slots: Array = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
	var holding: Dictionary = held.into.get(id, {})
	for each in holding:
		Bag.put(slots, each, holding[each])
	return Bag.room_for(slots, item)


# On piles beside them. Whatever there's no ground for is kept for another try.
func _spill(walker: Dictionary, item: String, many: int) -> void:
	var home := _home()
	var state := home.state
	for spot in spill_plan(state, Vector2i(walker.at.floor()), item, many, {}):
		_unload(walker, item, spot.many, 0)
		if spot.id != 0:
			var slots: Array = state.builds[spot.id].slots.duplicate(true)
			Bag.put(slots, item, spot.many)
			home.set_build(spot.id, {"slots": slots})
		else:
			home.change({"do": "build", "id": state.next_id, "build": {"what": "pile", "cell": spot.cell, "turn": 0, "left": 0, "slots": [{"item": item, "count": spot.many}]}})
	if _loaded(walker, item) > 0:
		walker.wait = Staff.PLANS_EVERY
	elif walker.loads.is_empty():
		_finish(walker)


func _loaded(walker: Dictionary, item: String) -> int:
	var out := 0
	for load in walker.get("loads", []):
		if load.item == item:
			out += load.many
	return out


func _loaded_from(walker: Dictionary, item: String, from: int) -> int:
	var out := 0
	for load in walker.loads:
		if load.item == item and load.from == from:
			out += load.many
	return out


# Takes this many of the item out of their arms, from what came from `from` first.
func _unload(walker: Dictionary, item: String, many: int, from: int) -> void:
	var loads: Array = walker.loads
	for is_from in [true, false]:
		for load: Dictionary in loads:
			if many > 0 and load.item == item and (load.from == from) == is_from:
				var off := mini(many, load.many)
				load.many -= off
				many -= off
	walker.loads = loads.filter(func(load): return load.many > 0)


# Where goods with nowhere else to go are put down: [{id, cell, many}], a stack at most each, onto a pile of the item with room
# (id) or a new pile (id 0), nearest near first, out to SPILLS_WITHIN tiles, then anywhere on the plot. Bare ground comes
# before long grass and flowers. rooms is {pile id: its room} when what's in the piles isn't the state's. Cells in used are
# passed over, and those picked are added to it.
static func spill_plan(state: Dictionary, near: Vector2i, item: String, many: int, used: Dictionary, rooms := {}) -> Array:
	var out := []
	var known := {"on": Parking.index_of(state)}
	var middle := Vector2(near) + Vector2.ONE * 0.5
	var wild: Dictionary = state.wild
	var off := func(cell: Vector2i) -> float: return middle.distance_squared_to(Vector2(cell) + Vector2.ONE * 0.5) + (100.0 if wild.has(cell) else 0.0)
	var close := Plot.cells(Rect2i(near, Vector2i.ONE).grow(SPILLS_WITHIN)).filter(func(cell): return Plot.is_land(cell) \
		and middle.distance_to(Vector2(cell) + Vector2.ONE * 0.5) <= SPILLS_WITHIN)
	close.sort_custom(func(a, b): return off.call(a) < off.call(b))
	var left := _spill_onto(state, close, item, many, used, rooms, known, out)
	if left > 0:
		var looked := {}
		for cell in close:
			looked[cell] = true
		var rest := Plot.cells(Rect2i(Vector2i.ZERO, Plot.SIZE)).filter(func(cell): return not looked.has(cell))
		rest.sort_custom(func(a, b): return off.call(a) < off.call(b))
		_spill_onto(state, rest, item, left, used, rooms, known, out)
	return out


# Gives how many there was no room for.
static func _spill_onto(state: Dictionary, cells: Array, item: String, many: int, used: Dictionary, rooms: Dictionary, known: Dictionary, out: Array) -> int:
	var stack := Bag.stack_of(item)
	for cell: Vector2i in cells:
		if many <= 0:
			break
		if used.has(cell):
			continue
		var pile := 0
		var is_free := true
		for id: int in known.on.get(cell, []):
			if Things.is_pile(state.builds[id].what):
				pile = id
			else:
				is_free = false
		var room := 0
		if pile != 0:
			if not is_free or Homestead.carried_by(state, pile) != "":
				continue
			var slot: Variant = state.builds[pile].slots[0]
			if slot == null or slot.item != item:
				continue
			room = rooms[pile] if rooms.has(pile) else stack - slot.count
		else:
			var build := {"what": "pile", "cell": cell, "turn": 0}
			if Homestead.why_not_there(state, build, [], 0, known) != "" or Carpentry.is_wanted_in(state, build):
				continue
			room = stack
		var put := mini(room, many)
		if put <= 0:
			continue
		out.append({"id": pile, "cell": cell, "many": put})
		used[cell] = true
		many -= put
	return many
