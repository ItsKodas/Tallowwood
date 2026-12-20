class_name MealOrders
extends RefCounted

# Orders taken at a till that takes orders only: what each waiting customer ordered, and whether it's Ready (a plate's in
# a fridge or hotbox the till fetches from), Make it (a station that makes it reaches what it takes) or Out of it.
# Nothing here names a station: each dish says where it's made (Dishes.made_at) and what one go takes (Dishes.made_from).
#
# An order is {dish, till, kind, at, zone, n, where, seated, state, by, plate, station}: see entry. Its anchor is its till
# while the till stands; or else at, where the till's middle was, and zone, while state.zones still has it (an auto zone
# goes with its last till).
#
# Where plates are, which stations make a dish and what each station could cook from come from the Zones index, so nothing
# here goes through every build. When the index is built again (any build placed, moved, finished or taken down), where
# plates are and which stations make a dish are worked out again; the back store's grid and each station's short list are
# checked against it and kept while the storage they hold is the same, in the same places (see _fresh and _station), so a
# fence put up costs little. Slots, and what a station reaches from its short list (Kitchen.cooks_from), are read fresh
# on every pass, so a fridge just filled, a wall or a floor counts at once.

const READY := "ready"
const MAKE := "make"
const OUT := "out"
# Seconds a customer waits for food, and the tip for one served at their seat.
const WAITS := 150.0
const TIP := 1
# Lines on the list at most.
const MOST_LINES := 6

const ORDERS := "Orders"
const MORE := "+%d more"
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

# The back store's grid is of squares this many tiles across.
const SQUARE := 16

# The Zones index all of this was worked out from.
static var _index_of: Variant = null
# {Vector2i square: [id, its tiles' top left corner, their bottom right corner, the next id, ...]}: the back store's storage,
# by the square its top left tile's in. Built from _back_ids, which were these builds, _back_builds.
static var _grid := {}
static var _back_ids := []
static var _back_builds := []
# The most tiles across any of it is.
static var _widest := 1
# The back store's fridges and hotboxes, lowest id first.
static var _back_plates := []
# {[till, zone, at]: [ids]} for stores_of, and {[till, zone, at, made_at]: [ids]} for makers_for.
static var _stores := {}
static var _makers := {}
# {station: {near: [ids], build, zone, zone_storage: its zone's storage then, zone_builds: those builds then, inside: the
# building it's in or -1, index: the Zones index it was last checked against}}: see _station. All dropped when the back
# store's storage changes, or a building's made or broken (Homestead._buildings_in).
static var _stations := {}
static var _buildings_of: Variant = null
# {station: the station whose reach it shares}.
static var _shares := {}
# See _makings.
static var _makings_of := {}


# A new order, waiting, with nothing worked out yet.
static func entry(dish: String, till: int, kind: String, at: Vector2, zone: int, n: int) -> Dictionary:
	return {"dish": dish, "till": till, "kind": kind, "at": at, "zone": zone, "n": n, "where": "", "seated": false,
		"state": "", "by": "", "plate": 0, "station": 0}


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
		if not _is_back_same(state, index.get(0, {}).get("storage", [])):
			_grid_from(state, index.get(0, {}).get("storage", []))
			_stations = {}
	var buildings := Homestead._buildings_in(state)
	if not is_same(_buildings_of, buildings):
		_buildings_of = buildings
		_stations = {}
		_shares = {}


# Whether the back store's storage is what the grid was built from, each in the same place, the same thing and as finished.
# Each that's only been filled is kept as it is now.
static func _is_back_same(state: Dictionary, ids: Array) -> bool:
	if ids != _back_ids:
		return false
	var builds: Dictionary = state.builds
	for i in ids.size():
		var build: Dictionary = builds[ids[i]]
		if not is_same(build, _back_builds[i]):
			if not _are_in_place([build], [_back_builds[i]]):
				return false
			_back_builds[i] = build
	return true


# The grid, from the back store's storage (Zones.index's, finished or not).
static func _grid_from(state: Dictionary, ids: Array) -> void:
	_grid = {}
	_widest = 1
	_back_plates = []
	_back_ids = ids.duplicate()
	_back_builds = []
	var builds: Dictionary = state.builds
	# Plot.area's sizes, by what and turned or not.
	var sizes := {}
	for id: int in ids:
		var build: Dictionary = builds[id]
		_back_builds.append(build)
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
			_back_plates.append(id)
		var list: Array = _grid.get_or_add(cell / SQUARE, [])
		list.append(id)
		list.append(Vector2(cell))
		list.append(Vector2(cell + size))


static func _square_of(spot: Vector2) -> Vector2i:
	return Vector2i((spot / SQUARE).floor())


# The back store's storage within this of a spot (Plot.far_from), with or without its slots, lowest id first. Only the
# grid's squares the circle touches are looked at.
static func back_near(state: Dictionary, spot: Vector2, within: float) -> Array:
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


# Every storage id a station could cook from, with or without slots: its zone's within Kitchen.COOKS_WITHIN of its
# middle, and the back store's within storage_for's reach (16 tiles out in the open, 30 inside a building).
static func near_station(state: Dictionary, station: int) -> Array:
	return _station(state, station).near


# A station's list is kept while the back store's storage and the buildings are the same, the station's in the same place
# and its zone holds the same storage.
static func _station(state: Dictionary, station: int) -> Dictionary:
	_fresh(state)
	var kept: Dictionary = _stations.get(station, {})
	if not kept.is_empty() and is_same(kept.index, _index_of):
		return kept
	var build: Dictionary = state.builds[station]
	var zone := Zones.zone_of(state, station)
	if not kept.is_empty() and kept.zone == zone and _are_in_place([build], [kept.build]):
		var zone_storage := [] if zone == 0 else Zones.storage_in(state, zone)
		var zone_builds := zone_storage.map(func(id): return state.builds[id])
		if zone_storage == kept.zone_storage and _are_in_place(zone_builds, kept.zone_builds):
			kept.merge({"build": build, "zone_builds": zone_builds, "index": _index_of}, true)
			return kept
	var middle := Plot.middle_of(build)
	var inside := _building_at(state, Vector2i(middle.floor()))
	var reach := Homestead.USES_STORAGE_WITHIN if inside == -1 else Homestead.USES_INDOORS_WITHIN
	var zone_storage := [] if zone == 0 else Zones.storage_in(state, zone)
	var near := zone_storage.filter(func(id): return Plot.middle_of(state.builds[id]).distance_to(middle) <= Kitchen.COOKS_WITHIN)
	near.append_array(back_near(state, middle, reach))
	_stations[station] = {"near": near, "build": build, "zone": zone, "zone_storage": zone_storage, "inside": inside,
		"zone_builds": zone_storage.map(func(id): return state.builds[id]), "index": _index_of}
	return _stations[station]


# Whether each of these builds is where it was, what it was and as finished.
static func _are_in_place(builds: Array, were: Array) -> bool:
	for i in builds.size():
		var build: Dictionary = builds[i]
		var was: Dictionary = were[i]
		if not is_same(build, was) and (build.what != was.what or build.get("left", 0) != was.get("left", 0) or not Homestead.same_place(build, was)):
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
		var inside: int = _station(state, station).inside
		for other: int in Zones.makers_in(state, kitchen):
			if other < shares and state.builds[other].what == build.what and _station(state, other).inside == inside:
				shares = other
	_shares[station] = shares
	return shares


# Which of Homestead's closed-in buildings the tile is in, or -1 for none.
static func _building_at(state: Dictionary, cell: Vector2i) -> int:
	var buildings := Homestead._buildings_in(state)
	for i in buildings.size():
		if buildings[i].has(cell):
			return i
	return -1


# Whether what the station cooks from holds what one go at it takes, or the raw makings for a whole batch. memo keeps each
# reach's counts for one work_out.
static func can_make_at(state: Dictionary, station: int, dish: String, memo := {}) -> bool:
	var shares := _shared_by(state, station)
	var counts: Variant = memo.get(shares)
	if counts == null:
		counts = _counts(state, Kitchen.cooks_from(state, state.builds[shares], null, near_station(state, shares)))
		memo[shares] = counts
	return [Dishes.made_from(dish), Dishes.takes(dish)].any(func(needs: Dictionary):
		return not needs.is_empty() and needs.keys().all(func(item): return counts.get(item, 0) >= needs[item]))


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
# and the back store's within Staff.LOOKS_WITHIN. With or without their slots: plates_of counts them.
static func stores_of(state: Dictionary, order: Dictionary) -> Array:
	_fresh(state)
	var key := [order.till, order.zone, order.at]
	if _stores.has(key):
		return _stores[key]
	var anchor := _anchor(state, order)
	var spot: Vector2 = anchor[0]
	var zone: int = anchor[1]
	var ids := _back_plates.filter(func(id): return Plot.middle_of(state.builds[id]).distance_to(spot) < Staff.LOOKS_WITHIN)
	if zone != 0 and (not anchor[2] or Zones.serves(state, zone)):
		ids.append_array(Zones.storage_in(state, zone).filter(func(id): return state.builds[id].what in Kitchen.PLATES_FROM))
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
static func work_out(state: Dictionary, orders: Dictionary, tickets := {}) -> Dictionary:
	# {dish: {store: plates left}}, {station whose reach it is: {item: how many}}, {[station, dish]: whether}.
	var left := {}
	var reaches := {}
	var can := {}
	var out := {}
	for id in in_order(orders):
		var order: Dictionary = orders[id]
		if order.by == "":
			out[id] = _work_out_one(state, order, left, reaches, can)
	var tills := tickets.keys()
	tills.sort()
	var told := {}
	for till: int in tills:
		var build: Dictionary = state.builds.get(till, {})
		if not build.is_empty():
			var one := entry(tickets[till], till, build.what, Plot.middle_of(build), Zones.zone_of(state, till), 0)
			told[till] = _work_out_one(state, one, left, reaches, can).state
	return {"orders": out, "tickets": told}


static func _work_out_one(state: Dictionary, order: Dictionary, left: Dictionary, reaches: Dictionary, can: Dictionary) -> Dictionary:
	var dish: String = order.dish
	var plates: Dictionary = left.get_or_add(dish, {})
	for store: int in stores_of(state, order):
		if not plates.has(store):
			plates[store] = plates_of(state, store, dish)
		if plates[store] > 0:
			plates[store] -= 1
			return {"state": READY, "plate": store, "station": 0}
	for station: int in makers_for(state, order, dish):
		var key := [station, dish]
		if not can.has(key):
			can[key] = can_make_at(state, station, dish, reaches)
		if can[key]:
			return {"state": MAKE, "plate": 0, "station": station}
	return {"state": OUT, "plate": 0, "station": 0}


# "Garden salad", "Bag of hot chips".
static func dish_words(dish: String) -> String:
	var one: String = Things.ITEMS[dish].one
	return one.left(1).to_upper() + one.substr(1)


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
	var around := Rest.around(state, seat.at, state.get("hour", 12.0))
	if around.is_empty() or not NEAR_WORDS.has(around[0].kind):
		return OUTSIDE % word
	return BY % [word, NEAR_WORDS[around[0].kind]]
