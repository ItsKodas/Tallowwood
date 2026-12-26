class_name MealOrders
extends RefCounted

# Orders taken at a till that takes orders only: what each waiting customer ordered, and whether it's Ready (a plate's in
# a fridge or hotbox the till fetches from), Make it (a station that makes it reaches what it takes) or Out of it.
# Nothing here names a station: each dish says where it's made (Dishes.made_at) and what one go takes (Dishes.made_from).
#
# An order is {dish, till, kind, at, zone, n, where, seated, state, by, plate, station, queue_at}: see entry. Its anchor is
# its till while the till stands; or else at, where the till's middle was, and zone, while state.zones still has it (an
# auto zone goes with its last till).
#
# Each answer is worked out by the game's own rules, so it agrees with what we and staff can really do: plates are where
# Kitchen.stores_for_counter fetches them, and a station reaches what Kitchen.cooks_from gives it, from
# Homestead.storage_for's list. Nothing here goes through every build: storage near a spot comes from a grid of every
# storage on the land, built from the Zones index, and each station's list (near_station) is kept while the storage round
# it is the same, in the same places. What a station reaches is counted again whenever one of the builds on its list has
# changed (set_build always makes a new one, slots and all), so a fridge just filled, a wall or a floor counts at once.

const READY := "ready"
const MAKE := "make"
const OUT := "out"
# Seconds a customer waits for food, and the tip for one served at their seat.
const WAITS := 150.0
const TIP := 1
# Lines on the list at most.
const MOST_LINES := 6
# Tiles off a till a plate in our hands no order's claimed still counts for its ticket (use_held): further than a claim's
# Staff.LOOKS_WITHIN, so a plate on its way from a fridge further off counts, as it claims nothing.
const HELD_WITHIN := 30.0

const ORDERS := "Orders"
const MORE := "+%d more"
# For somebody who sees What's wanted (Perks): where those with no order yet are, and the fewest lines of them there's room for.
const IN_LINE := "In line"
const LEAST_IN_LINE := 2
const STATE_WORDS := {READY: "Ready", MAKE: "Make it", OUT: "Out of it"}
const BRINGING := "%s's bringing it"
const INSIDE := "Inside"
const STANDING := "Standing by the %s"
const BY := "%s by the %s"
const OUTSIDE := "%s outside"
const MAKE_TAG := "Make: %s"
const OUT_OF_THAT := "Out of that"
const WRONG_DISH := "Wrong dish."
const NO_WORRIES := "No worries, another time"
const SEAT_WORDS := {"picnic_table": "Table", "bench": "Bench", "log_bench": "Log bench", "stump": "Stump"}
const SEAT := "Seat"
const NEAR_WORDS := {"campfire": "fire", "lantern": "lantern", "string_lights": "lights", "planter": "planter",
	"birdbath": "birdbath", "pond": "pond", "bbq": "barbecue", "flowers": "flowers", "shade": "trees"}

# The grid is of squares this many tiles across.
const SQUARE := 16
# Not in a building.
const NOWHERE := Vector2i(-1, -1)

# The Zones index all of this was worked out from, and {zone: whether it serves} for it.
static var _index_of: Variant = null
static var _serving := {}
# {Vector2i square: [id, its tiles' top left corner, their bottom right corner, the next id, ...]}: every finished storage
# on the land and goods on the ground, by the square its top left tile's in. Built from _grid_ids (Zones.index's storage
# and loose, finished or not), which were these builds, _grid_builds. _grid_made counts how often it's been built.
static var _grid := {}
static var _grid_ids := []
static var _grid_builds := []
static var _grid_made := 0
# The most tiles across any of it is.
static var _widest := 1
# Every finished fridge and hotbox on the land, lowest id first.
static var _plate_stores := []
# {[till, zone, at]: [ids]} for stores_of, and {[till, zone, at, made_at]: [ids]} for makers_for.
static var _stores := {}
static var _makers := {}
# {station: {near, watch: storage round it with no slots yet, build, middle, kitchen: its kitchen zone, inside: the top left
# tile of the building it's in or (-1, -1), around: the storage within its reach, its builds, zone_storage: its kitchen
# zone's, its builds, grid: _grid_made then, buildings: _buildings_made then, index: the Zones index it was last checked
# against}}: see _station.
static var _stations := {}
# Homestead._buildings_in as last seen, and how many times it's changed. _built is [which change, the tiles round a building
# made or broken then] for each change after the _built_from'th: see _is_built_near.
static var _buildings_of: Variant = null
static var _buildings_made := 0
static var _built := []
static var _built_from := 0
# {zone: Zones.index's storage in it}, to find storage that's changed zone.
static var _zone_storage := {}
# {station: the station whose reach it shares}.
static var _shares := {}
# {station: {near: its list then, builds: the builds on it then, serving: _serving then, counts: {item: how many}}}.
static var _reaches := {}
# See _makings.
static var _makings_of := {}


# A new order, waiting, with nothing worked out yet. queue_at is where its till's queue started, which those standing to
# wait stand round, the till gone or not: where the till stood with none given.
static func entry(dish: String, till: int, kind: String, at: Vector2, zone: int, n: int, queue_at: Variant = null) -> Dictionary:
	return {"dish": dish, "till": till, "kind": kind, "at": at, "zone": zone, "n": n, "where": "", "seated": false,
		"state": "", "by": "", "plate": 0, "station": 0, "queue_at": at if queue_at == null else queue_at}


# The customers' ids, oldest order first.
static func in_order(orders: Dictionary) -> Array:
	var out := orders.keys()
	out.sort_custom(func(a, b): return orders[a].n < orders[b].n if orders[a].n != orders[b].n else a < b)
	return out


# Drops what a new Zones index or a building made or broken changes.
static func _fresh(state: Dictionary) -> void:
	var index := Zones.index(state)
	if not is_same(_index_of, index):
		_index_of = index
		_stores = {}
		_makers = {}
		_shares = {}
		_serving = {}
		var zones := index.keys()
		zones.sort()
		var ids := []
		for zone: int in zones:
			ids.append_array(index[zone].storage)
			if zone != 0:
				_serving[zone] = Zones.serves(state, zone)
		ids.append_array(index.get(0, {}).get("loose", []))
		if not _is_grid_same(state, ids):
			_grid_from(state, ids)
		_drop_rezoned(index)
	var buildings := Homestead._buildings_in(state)
	if not is_same(_buildings_of, buildings):
		_note_built(buildings)
		_shares = {}


# Storage painted into a zone or rubbed out of one is counted differently by Kitchen.cooks_from (back store or not), with
# no build changed: the counts of every reach holding any are dropped.
static func _drop_rezoned(index: Dictionary) -> void:
	var moved := {}
	var zones := {}
	for zone: int in index:
		zones[zone] = index[zone].storage
	for zone: int in zones.keys() + _zone_storage.keys():
		var now: Array = zones.get(zone, [])
		var was: Array = _zone_storage.get(zone, [])
		if now == was:
			continue
		# In the zone now and not then, or then and not now.
		var then := {}
		for id in was:
			then[id] = true
		for id in now:
			if not then.erase(id):
				moved[id] = true
		moved.merge(then)
	_zone_storage = zones
	if moved.is_empty():
		return
	for station in _reaches.keys():
		if _reaches[station].near.any(func(id): return moved.has(id)):
			_reaches.erase(station)


# The buildings have changed: notes the tiles round each building made or broken, as {which change, Rect2i}.
static func _note_built(buildings: Array) -> void:
	var was: Array = _buildings_of if _buildings_of is Array else []
	_buildings_of = buildings
	_buildings_made += 1
	for building in buildings:
		if not was.has(building):
			_built.append([_buildings_made, _bounds(building)])
	for building in was:
		if not buildings.has(building):
			_built.append([_buildings_made, _bounds(building)])
	# Kept short: a station last checked before what's noted works its list out again.
	while _built.size() > 64:
		_built_from = _built.pop_front()[0]


static func _bounds(building: Dictionary) -> Rect2i:
	var cells := building.keys()
	var out := Rect2i(cells[0], Vector2i.ONE)
	for cell in cells:
		out = out.expand(cell).expand(cell + Vector2i.ONE)
	return out


# Whether a building made or broken since the since'th change could change what Homestead.storage_for gives from this
# spot: one round the spot, round storage within its reach (out in the open, whether that's shut in), or for a spot inside,
# round storage within 30 and the stockpiles a building beside them goes with.
static func _is_built_near(spot: Vector2, is_inside: bool, since: int) -> bool:
	if since < _built_from:
		return true
	var within := (Homestead.USES_INDOORS_WITHIN + Homestead.BESIDE if is_inside else Homestead.USES_STORAGE_WITHIN) + _widest
	for one in _built:
		if one[0] > since and Plot.far_from(spot, one[1]) <= within:
			return true
	return false


# Whether the land's storage is what the grid was built from, each in the same place, the same thing and as finished.
# Each that's only been filled is kept as it is now.
static func _is_grid_same(state: Dictionary, ids: Array) -> bool:
	if ids != _grid_ids:
		return false
	var builds: Dictionary = state.builds
	for i in ids.size():
		var build: Dictionary = builds[ids[i]]
		if not is_same(build, _grid_builds[i]):
			if not _are_in_place([build], [_grid_builds[i]]):
				return false
			_grid_builds[i] = build
	return true


static func _grid_from(state: Dictionary, ids: Array) -> void:
	_grid = {}
	_widest = 1
	_plate_stores = []
	_grid_ids = ids
	_grid_builds = []
	_grid_made += 1
	var builds: Dictionary = state.builds
	# Plot.area's sizes, by what and turned or not.
	var sizes := {}
	for id: int in ids:
		var build: Dictionary = builds[id]
		_grid_builds.append(build)
		if build.get("left", 0) > 0:
			continue
		var what: String = build.what
		var cell: Vector2i = build.cell
		var size := Vector2i.ONE
		if not build.has("at"):
			var key := what if build.turn % 2 == 0 else what + "/"
			if not sizes.has(key):
				sizes[key] = Plot.size_of(what, build.turn)
			size = sizes[key]
		if size.x > _widest or size.y > _widest:
			_widest = maxi(size.x, size.y)
		if what in Kitchen.PLATES_FROM:
			_plate_stores.append(id)
		var list: Array = _grid.get_or_add(cell / SQUARE, [])
		list.append(id)
		list.append(Vector2(cell))
		list.append(Vector2(cell + size))
	_plate_stores.sort()


static func _square_of(spot: Vector2) -> Vector2i:
	return Vector2i((spot / SQUARE).floor())


# Every finished storage, and goods on the ground, within this of a spot (Plot.far_from), with or without slots, lowest id
# first. Only the grid's squares the circle touches are looked at.
static func _storage_near(state: Dictionary, spot: Vector2, within: float) -> Array:
	_fresh(state)
	# A build's top left tile is at most its width further off than its nearest.
	var from := _square_of(spot - Vector2.ONE * (within + _widest))
	var to := _square_of(spot + Vector2.ONE * within)
	var out := []
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var list: Array = _grid.get(Vector2i(x, y), [])
			for i in range(0, list.size(), 3):
				if spot.distance_to(spot.clamp(list[i + 1], list[i + 2])) <= within:
					out.append(list[i])
	out.sort()
	return out


# What counts as the back store within this of a spot, by Kitchen's rule: storage in no zone, and a fridge or hotbox in a
# zone with nowhere to serve from. Lowest id first.
static func back_near(state: Dictionary, spot: Vector2, within: float) -> Array:
	return Kitchen._back_store(state, _storage_near(state, spot, within))


# Every storage id a station could cook from, as Kitchen.cooks_from gets it from Homestead.storage_for(its middle, true): out
# in the open what's within 16 tiles, inside a building that building's. In a zone with a till, its zone's storage within
# Kitchen.COOKS_WITHIN as well. With or without slots: storage there with none yet goes on once it has them.
static func near_station(state: Dictionary, station: int) -> Array:
	return _station(state, station).near


# A station's list is kept while it's in the same place, works for the same zone, the storage in its reach and its zone's
# is the same in the same places, no building's been made or broken near enough to change it (_is_built_near), and none
# of that storage with no slots yet has been given them. A list worked out again that comes out the same is kept as it was, and so are its counts.
static func _station(state: Dictionary, station: int) -> Dictionary:
	_fresh(state)
	var builds: Dictionary = state.builds
	var was: Dictionary = _stations.get(station, {})
	var kept := was
	if not kept.is_empty() and kept.buildings != _buildings_made:
		if _is_built_near(kept.middle, kept.inside != NOWHERE, kept.buildings):
			kept = {}
		else:
			kept.buildings = _buildings_made
	if not kept.is_empty() and not _are_same(state, kept.watch, kept.watch_builds):
		kept = {}
	if not kept.is_empty() and is_same(kept.index, _index_of):
		return kept
	var build: Dictionary = builds[station]
	var kitchen := Zones.kitchen_zone(state, build)
	var middle := Plot.middle_of(build)
	var zone_storage := [] if kitchen == 0 else Zones.storage_in(state, kitchen)
	var zone_builds := zone_storage.map(func(id): return builds[id])
	var is_kept: bool = not kept.is_empty() and kept.kitchen == kitchen and _are_in_place([build], [kept.build]) \
		and zone_storage == kept.zone_storage and _are_in_place(zone_builds, kept.zone_builds)
	var inside := _building_at(state, Vector2i(middle.floor()))
	var reach := Homestead.USES_STORAGE_WITHIN if inside == NOWHERE else Homestead.USES_INDOORS_WITHIN
	var around: Array = kept.around if is_kept and kept.grid == _grid_made else _storage_near(state, middle, reach)
	var around_builds := around.map(func(id): return builds[id])
	if is_kept and around == kept.around and _are_in_place(around_builds, kept.around_builds):
		kept.merge({"build": build, "zone_builds": zone_builds, "around_builds": around_builds, "grid": _grid_made, "index": _index_of}, true)
		return kept
	var near := zone_storage.filter(func(id): return Plot.middle_of(builds[id]).distance_to(middle) <= Kitchen.COOKS_WITHIN)
	var on := {}
	for id in near:
		on[id] = true
	for id in Homestead.storage_for(state, middle, true, around):
		if not on.has(id):
			near.append(id)
	if not was.is_empty() and near == was.near:
		near = was.near
	var watch := around.filter(func(id): return not builds[id].has("slots"))
	_stations[station] = {"near": near, "watch": watch, "watch_builds": watch.map(func(id): return builds[id]), "build": build,
		"middle": middle, "kitchen": kitchen, "inside": inside, "around": around, "around_builds": around_builds, "zone_storage": zone_storage,
		"zone_builds": zone_builds, "grid": _grid_made, "buildings": _buildings_made, "index": _index_of}
	return _stations[station]


# Whether each of these builds is where it was, what it was and as finished.
static func _are_in_place(builds: Array, were: Array) -> bool:
	for i in builds.size():
		var build: Dictionary = builds[i]
		var was: Dictionary = were[i]
		if not is_same(build, was) and (build.what != was.what or (build.get("left", 0) > 0) != (was.get("left", 0) > 0) or not Homestead.same_place(build, was)):
			return false
	return true


# Whether these ids are still these very builds.
static func _are_same(state: Dictionary, ids: Array, were: Array) -> bool:
	var builds: Dictionary = state.builds
	for i in ids.size():
		if not is_same(builds.get(ids[i]), were[i]):
			return false
	return true


# Stations of one kind in one zone with a till, all in one building or all out in the open, share the lowest id's reach.
# Elsewhere each has its own.
static func _shared_by(state: Dictionary, station: int) -> int:
	_fresh(state)
	if _shares.has(station):
		return _shares[station]
	var build: Dictionary = state.builds[station]
	var kitchen := Zones.kitchen_zone(state, build)
	var shares := station
	if kitchen != 0:
		var inside: Vector2i = _station(state, station).inside
		for other: int in Zones.makers_in(state, kitchen):
			if other < shares and state.builds[other].what == build.what and _station(state, other).inside == inside:
				shares = other
	_shares[station] = shares
	return shares


# The top left tile of the closed-in building (Homestead._buildings_in) the tile is in, or NOWHERE.
static func _building_at(state: Dictionary, cell: Vector2i) -> Vector2i:
	for building: Dictionary in Homestead._buildings_in(state):
		if building.has(cell):
			return _bounds(building).position
	return NOWHERE


# Whether what the station cooks from holds what one go at it takes, or the raw makings for a whole batch. memo keeps each
# reach's counts for one work_out.
static func can_make_at(state: Dictionary, station: int, dish: String, memo := {}) -> bool:
	var shares := _shared_by(state, station)
	var counts: Variant = memo.get(shares)
	if counts == null:
		counts = _reach_counts(state, shares)
		memo[shares] = counts
	return [Dishes.made_from(dish), Dishes.takes(dish)].any(func(needs: Dictionary):
		return not needs.is_empty() and needs.keys().all(func(item): return counts.get(item, 0) >= needs[item]))


# {item: how many} in what the station reaches (Kitchen.cooks_from over its list), counted again only when its list, a
# build on it or which zones serve has changed.
static func _reach_counts(state: Dictionary, station: int) -> Dictionary:
	var at := _station(state, station)
	var kept: Dictionary = _reaches.get(station, {})
	if not kept.is_empty() and is_same(kept.near, at.near) and kept.serving == _serving and _are_same(state, at.near, kept.builds):
		return kept.counts
	var counts := _counts(state, Kitchen.cooks_from(state, state.builds[station], null, at.near))
	_reaches[station] = {"near": at.near, "builds": at.near.map(func(id): return state.builds[id]), "serving": _serving, "counts": counts}
	return counts


# {item: how many} in these builds' slots, of what any dish is made from.
static func _counts(state: Dictionary, ids: Array) -> Dictionary:
	var makings := _makings()
	var out := {}
	var builds: Dictionary = state.builds
	for id: int in ids:
		var slots: Variant = builds[id].get("slots")
		if slots == null:
			continue
		for slot: Variant in slots:
			if slot == null:
				continue
			var item: String = slot.item
			if makings.has(item):
				out[item] = out.get(item, 0) + slot.count
	return out


# {item: true} for everything a dish in Dishes.ORDERS is made from, at its station or for a batch.
static func _makings() -> Dictionary:
	if _makings_of.is_empty():
		for dish in Dishes.ORDERS:
			for item in Dishes.made_from(dish).keys() + Dishes.takes(dish).keys():
				_makings_of[item] = true
	return _makings_of


# The till's middle and zone while it stands, or else where it stood and the zone it was in, while that zone's still there
# (0 once it's gone).
static func _anchor(state: Dictionary, order: Dictionary) -> Array:
	var till: Dictionary = state.builds.get(order.till, {})
	if not till.is_empty():
		return [Plot.middle_of(till), Zones.zone_of(state, order.till), true]
	return [order.at, order.zone if state.get("zones", {}).has(order.zone) else 0, false]


# These, nearest the spot first, the lower id on a tie.
static func _nearest_first(state: Dictionary, spot: Vector2, ids: Array) -> Array:
	var pairs := []
	for id: int in ids:
		pairs.append([Plot.far_from(spot, Plot.area(state.builds[id])), id])
	pairs.sort()
	return pairs.map(func(pair): return pair[1])


# Where an order's plates are fetched from, as Kitchen.stores_for_counter picks them for its till, nearest it first: the
# fridges and hotboxes of its zone (one that serves, or with the till gone, the zone it was in while that's still there),
# and those within Staff.LOOKS_WITHIN that count as back store; with no zone, any within Staff.LOOKS_WITHIN. With or
# without their slots: plates_of counts them.
static func stores_of(state: Dictionary, order: Dictionary) -> Array:
	_fresh(state)
	var key := [order.till, order.zone, order.at]
	if _stores.has(key):
		return _stores[key]
	var anchor := _anchor(state, order)
	var spot: Vector2 = anchor[0]
	var zone: int = anchor[1]
	var ids := _plate_stores.filter(func(id): return Plot.middle_of(state.builds[id]).distance_to(spot) < Staff.LOOKS_WITHIN)
	if zone != 0:
		var own := []
		if not anchor[2] or Zones.serves(state, zone):
			own = Zones.storage_in(state, zone).filter(func(id): return state.builds[id].what in Kitchen.PLATES_FROM)
		ids = own + Kitchen._back_store(state, ids).filter(func(id): return not id in own)
	_stores[key] = _nearest_first(state, spot, ids)
	return _stores[key]


# The finished builds a dish is made at that an order's till uses, nearest it first: those in its zone (while there is
# one), then those in no zone within Staff.LOOKS_WITHIN. [] for a dish made nowhere.
static func makers_for(state: Dictionary, order: Dictionary, dish: String) -> Array:
	var what := Dishes.made_at(dish)
	if what == "":
		return []
	_fresh(state)
	var key := [order.till, order.zone, order.at, what]
	if _makers.has(key):
		return _makers[key]
	var anchor := _anchor(state, order)
	var spot: Vector2 = anchor[0]
	var zone: int = anchor[1]
	var own := [] if zone == 0 else Zones.makers_in(state, zone).filter(func(id): return state.builds[id].what == what)
	var back := Zones.makers_in(state, 0).filter(func(id):
		return state.builds[id].what == what and Plot.middle_of(state.builds[id]).distance_to(spot) < Staff.LOOKS_WITHIN)
	_makers[key] = _nearest_first(state, spot, own) + _nearest_first(state, spot, back)
	return _makers[key]


# How many plates of the dish could be taken from this store now: only from a finished fridge or hotbox (whichever the dish
# is kept in) with its slots, and from a hotbox only hot ones.
static func plates_of(state: Dictionary, store: int, dish: String) -> int:
	var build: Dictionary = state.builds.get(store, {})
	if build.is_empty() or build.get("left", 0) > 0 or not build.has("slots") or not build.what in Dishes.plates_in(dish):
		return 0
	return Hot.hot_count(build.slots, dish) if build.what == "hotbox" else Bag.count(build.slots, dish)


# Every order's state, oldest first across every till, then the order tickets at the fronts ({till: dish}) as if they
# were ordered last: {"orders": {id: {state, plate, station}}, "tickets": {till: state}}. An order someone's bringing is
# left out, and its plate's in their hands. Each store's plates are counted once a call, so two orders never get one plate.
# held is {dish: [where each is]} for plates in our hands no order's claimed (Service._claim_held): a ticket otherwise Out
# of it is Ready with one of those within HELD_WITHIN of its till (use_held), each counted once.
static func work_out(state: Dictionary, orders: Dictionary, tickets := {}, held := {}) -> Dictionary:
	var so_far := work_out_waiting(state, orders)
	var tills := tickets.keys()
	tills.sort()
	var told := {}
	for till: int in tills:
		var build: Dictionary = state.builds.get(till, {})
		if not build.is_empty():
			var one := entry(tickets[till], till, build.what, Plot.middle_of(build), Zones.zone_of(state, till), 0)
			told[till] = _work_out_one(state, one, so_far).state
			if told[till] == OUT and use_held(held, one.dish, one.at):
				told[till] = READY
	return {"orders": so_far.orders, "tickets": told}


# The first part of work_out, everyone who's waiting, kept so more can be asked of what's left (one_more): {orders: {id: {state,
# plate, station}}, next: the number the next order would have, left: {dish: {store: plates left}}, reaches: {station whose
# reach it is: {item: how many}}, can: {[station, dish]: whether}}. Only good until anything changes.
static func work_out_waiting(state: Dictionary, orders: Dictionary) -> Dictionary:
	var so_far := {"orders": {}, "next": 1, "left": {}, "reaches": {}, "can": {}}
	for id in in_order(orders):
		var order: Dictionary = orders[id]
		so_far.next = maxi(so_far.next, order.n + 1)
		if order.by == "":
			so_far.orders[id] = _work_out_one(state, order, so_far)
	return so_far


# What one more order would be after those work_out_waiting did. It takes no plate, so any number can be asked, each as if it
# were the only one.
static func one_more(state: Dictionary, order: Dictionary, so_far: Dictionary) -> Dictionary:
	return _work_out_one(state, order, so_far, false)


# One of held's plates of the dish within HELD_WITHIN of the spot, taken off held so it's counted once. Gives whether
# there was one.
static func use_held(held: Dictionary, dish: String, spot: Vector2) -> bool:
	var spots: Array = held.get(dish, [])
	for i in spots.size():
		if spots[i].distance_to(spot) < HELD_WITHIN:
			spots.remove_at(i)
			return true
	return false


# is_taking is whether its plate is spoken for from now on.
static func _work_out_one(state: Dictionary, order: Dictionary, so_far: Dictionary, is_taking := true) -> Dictionary:
	var dish: String = order.dish
	var plates: Dictionary = so_far.left.get_or_add(dish, {})
	var can: Dictionary = so_far.can
	for store: int in stores_of(state, order):
		if not plates.has(store):
			plates[store] = plates_of(state, store, dish)
		if plates[store] > 0:
			if is_taking:
				plates[store] -= 1
			return {"state": READY, "plate": store, "station": 0}
	for station: int in makers_for(state, order, dish):
		var key := [station, dish]
		if not can.has(key):
			can[key] = can_make_at(state, station, dish, so_far.reaches)
		if can[key]:
			return {"state": MAKE, "plate": 0, "station": station}
	return {"state": OUT, "plate": 0, "station": 0}


# "Garden salad", "Bag of hot chips".
static func dish_words(dish: String) -> String:
	var one: String = Things.ITEMS[dish].one
	return one.left(1).to_upper() + one.substr(1)


# What everyone in line at any till is after who hasn't an order yet, as {dish: how many}. rings is what every PC's sent of those waiting
# (Highway.rings), {id: [item, left, of]}.
static func in_line(state: Dictionary, rings: Dictionary) -> Dictionary:
	var orders: Dictionary = state.get("meal_orders", {})
	var out := {}
	for id in rings:
		var item: String = rings[id][0]
		if Dishes.is_dish(item) and not orders.has(id):
			out[item] = out.get(item, 0) + 1
	return out


# Where a waiting customer is, for the list: standing by the till of this kind with no seat, inside on a floor, or the seat
# and the best thing near it outside.
static func where_words(state: Dictionary, seat: Dictionary, kind: String) -> String:
	if seat.is_empty():
		return STANDING % Tills.kind_word(kind)
	var build: Dictionary = state.builds.get(seat.get("id", 0), {})
	var cell: Vector2i = build.cell if not build.is_empty() else Vector2i(seat.at.floor())
	if not Rest.is_outdoors(state, cell):
		return INSIDE
	var word: String = SEAT_WORDS.get(build.get("what", ""), SEAT)
	var around := Rest.around(state, seat.at, state.get("hour", 12.0), Rest.comforts_near(state, seat.at))
	if around.is_empty() or not NEAR_WORDS.has(around[0].kind):
		return OUTSIDE % word
	return BY % [word, NEAR_WORDS[around[0].kind]]
