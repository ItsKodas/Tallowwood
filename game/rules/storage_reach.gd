class_name StorageReach
extends RefCounted

# What a bench or some storage works with from where it is, or would be, for showing it in build mode: how far it reaches, and
# the builds at the other end. A bench's are the storage it uses, some storage's are the benches that use it and the tills
# that sell from it, and a till's are what it sells from. Plans and half-built things count, as they're laid out together.
# The host works out its own (Homestead.storage_for, Kitchen.cooks_from, Kitchen.stores_for_counter): this follows the same
# rules for one build at a time.

# What makes things out of storage. The first lot use whatever's near, the prep table goes by its zone too.
const BENCHES := ["workbench", "forge", "anvil", "furnace", "hand_mill", "scrap_bay", TABLE]
const TABLE := "prep_table"
const TILLS := ["counter", "bell", Tills.BOX]
# What a counter or bell's staff fetch meals from.
const PLATES := ["fridge", "hotbox"]
const USES := "Uses: %s"
const USED_BY := "Used by: %s"
const SELLS := "Sells from: %s"
const NOTHING_NEAR := "No storage in reach"
# How far, for a bench out in the open, one in a building, and a prep table that goes by its shop.
const BENCH_OUT := "Reaches %d tiles"
const BENCH_IN := "Reaches the whole building, and stockpiles out in the open within %d tiles"
const TABLE_IN_SHOP := "Reaches its shop's storage, and any that's in no shop within %d tiles"
# And for storage: out in the open, in or beside a building, and a stockpile shut in one.
const STORE_OUT := "For benches within %d tiles"
const STORE_IN := "For benches in this building, or in the open within %d tiles"
const STORE_BESIDE := "For benches within %d tiles, or in the building beside it"
const STORE_SHUT_IN := "For benches in this building"
# How many kinds the words name before "and more".
const NAMED := 3


static func shows(what: String) -> bool:
	return is_storage(what) or what in BENCHES or what in TILLS


static func is_storage(what: String) -> bool:
	return Things.BUILDS[what].has("slots") and not Things.is_loose(what)


# {"with": the ids of the builds and plans at the other end, "round": the land it reaches from, a Rect2 with no size
# for a bench, or null, "within": how far from that, "inside": the tiles of the building it works all through, or {}, "words"}.
# besides is its own id, if it's there already.
static func of(state: Dictionary, build: Dictionary, besides := 0) -> Dictionary:
	var what: String = build.what
	var far := Homestead.USES_STORAGE_WITHIN
	var out := {"with": [], "round": null, "within": far, "inside": {}, "words": ""}
	if what in TILLS:
		var is_up := _is_up(state, build, besides)
		out.with = Tills.would_sell_from(state, build, is_up)
		# Staff fetch plates from these.
		if what != Tills.BOX:
			out.with += _plates(state, build, is_up).filter(func(id: int) -> bool: return not id in out.with)
		out.words = _words(state, out.with, SELLS)
		return out
	var all: Dictionary = state.builds.merged(state.get("wanted", {}))
	var home := _building(state, build)
	var how_far := ""
	if is_storage(what):
		var zone := _zone(state, build, besides)
		for id: int in all:
			var other: Dictionary = all[id]
			if id != besides and (other.what in BENCHES and _uses(state, other, _cooks_for(state, other, id), {id: build}, {id: zone}) != [] or other.what in TILLS and _sells(state, other, build, zone)):
				out.with.append(id)
		out.words = _words(state, out.with, USED_BY)
		var is_pile := Things.is_stockpile(what)
		# Only a stockpile shut in a building is kept from benches out in the open, and one that isn't goes with the building beside it.
		out.inside = _beside(state, build) if is_pile and home.is_empty() else home
		if home.is_empty() or not is_pile:
			out.round = Rect2(Plot.area(build))
		how_far = STORE_SHUT_IN if out.round == null else STORE_OUT if out.inside.is_empty() else STORE_BESIDE if is_pile else STORE_IN
	else:
		var stores := {}
		var zones := {}
		var shop := _cooks_for(state, build, besides)
		var is_shops := shop != 0
		for id: int in all:
			# What's come on a pallet, or been put down, counts too.
			if id != besides and Things.BUILDS[all[id].what].has("slots"):
				stores[id] = all[id]
				if is_shops:
					zones[id] = _zone(state, all[id], id)
		out.with = _uses(state, build, shop, stores, zones)
		out.words = _words(state, out.with, USES) if not out.with.is_empty() else NOTHING_NEAR
		out.inside = home
		# In a building, no crate past its walls counts, however near.
		if home.is_empty():
			out.round = Rect2(Plot.middle_of(build), Vector2.ZERO)
		how_far = TABLE_IN_SHOP if is_shops else BENCH_OUT if home.is_empty() else BENCH_IN
	out.words = "\n".join([how_far % int(far) if how_far.contains("%") else how_far, out.words].filter(func(words: String) -> bool: return words != ""))
	return out


# The zone some storage is in, or would join once it's up or moved there.
static func _zone(state: Dictionary, build: Dictionary, id: int) -> int:
	# Goods on the ground are in no zone, wherever they lie.
	if Things.is_loose(build.what):
		return 0
	var own := Zones.zone_at(state, Zones.cell_of(state, build))
	return own if own != 0 or _is_up(state, build, id) else Zones.joins(state, build, id)


# Whether it's there already, finished and not being moved.
static func _is_up(state: Dictionary, build: Dictionary, id: int) -> bool:
	return state.builds.has(id) and state.builds[id].get("left", 0) <= 0 and state.builds[id].cell == build.cell


static func _beside(state: Dictionary, build: Dictionary) -> Dictionary:
	var out := {}
	for one: Dictionary in Homestead.buildings_beside(state, Plot.area(build)):
		out.merge(one)
	return out


# The zone a prep table works for, or would (Zones.kitchen_zone). 0 for any other bench.
static func _cooks_for(state: Dictionary, bench: Dictionary, id: int) -> int:
	if bench.what != TABLE:
		return 0
	var zone := _zone(state, bench, id)
	return zone if Zones.serves(state, zone) else 0


# The fridges and hotboxes a counter's or bell's staff fetch from (Kitchen.stores_for_counter), or would, with the tiles its
# zone takes in as it's finished.
static func _plates(state: Dictionary, build: Dictionary, is_up: bool) -> Array:
	if is_up and Zones.zone_at(state, Zones.cell_of(state, build)) != 0:
		return Kitchen.stores_for_counter(state, build, PLATES)
	var grows := Zones.growth(state, build)
	var joins := {}
	for cell: Vector2i in grows.cells:
		joins[cell] = true
	var middle := Plot.middle_of(build)
	return state.builds.keys().filter(func(id: int) -> bool:
		var store: Dictionary = state.builds[id]
		if not store.what in PLATES or not store.has("slots"):
			return false
		var own := Zones.zone_at(state, Zones.cell_of(state, store))
		if grows.zone >= 0 and (own != 0 and own == grows.zone or joins.has(Zones.cell_of(state, store))):
			return true
		return Plot.middle_of(store).distance_to(middle) < Staff.LOOKS_WITHIN and (grows.zone < 0 or own == 0 or Zones.is_kitchen(store) and not Zones.serves(state, own)))


# Which of these ({id: build}) a bench uses, built or not. zone is _cooks_for it, and zones is {id: _zone}, for a prep table.
static func _uses(state: Dictionary, bench: Dictionary, zone: int, stores: Dictionary, zones: Dictionary) -> Array:
	var middle := Plot.middle_of(bench)
	var there := {}
	for id: int in stores:
		if Plot.far_from(middle, Plot.area(stores[id])) <= FURTHEST:
			there[id] = stores[id].merged({"left": 0, "slots": []}, true)
	if there.is_empty():
		return []
	var near := Homestead.storage_for(state.merged({"builds": there}, true), middle, true, there.keys())
	if zone == 0:
		return near
	return there.keys().filter(func(id: int) -> bool:
		var own: int = zones[id]
		if own == zone:
			return Plot.middle_of(there[id]).distance_to(middle) <= Kitchen.COOKS_WITHIN
		return id in near and (own == 0 or Zones.is_kitchen(there[id]) and not Zones.serves(state, own)))


# Past this, no bench uses it, whatever building or zone it's in.
const FURTHEST := maxf(Homestead.USES_INDOORS_WITHIN, Kitchen.COOKS_WITHIN)


# Whether a till sells from this storage, or its staff fetch plates from it. zone is the storage's.
static func _sells(state: Dictionary, till: Dictionary, store: Dictionary, zone: int) -> bool:
	var own := Zones.zone_at(state, Zones.cell_of(state, till))
	if store.what in PLATES:
		if till.what == Tills.BOX:
			return false
		if own != 0 and own == zone:
			return Zones.serves(state, own)
		return Plot.middle_of(store).distance_to(Plot.middle_of(till)) < Staff.LOOKS_WITHIN and (own == 0 or zone == 0 or not Zones.serves(state, zone))
	return own != 0 and own == zone and Tills.is_shop_storage(store.merged({"left": 0, "slots": []}, true))


# The closed-in building its middle's in, or {}.
static func _building(state: Dictionary, build: Dictionary) -> Dictionary:
	var cell := Vector2i(Plot.middle_of(build).floor())
	for one: Dictionary in Homestead._buildings_in(state):
		if one.has(cell):
			return one
	return {}


# "Uses: Crate x2, Fridge", or "" for none.
static func _words(state: Dictionary, ids: Array, says: String) -> String:
	var many := {}
	for id in ids:
		var name: String = Things.BUILDS[state.builds.get(id, state.get("wanted", {}).get(id)).what].name
		many[name] = many.get(name, 0) + 1
	if many.is_empty():
		return ""
	var names: Array = many.keys().slice(0, NAMED).map(func(name: String) -> String: return name if many[name] == 1 else "%s x%d" % [name, many[name]])
	return says % (", ".join(names) + (" and more" if many.size() > NAMED else ""))
