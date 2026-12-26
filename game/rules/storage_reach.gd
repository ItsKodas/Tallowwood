class_name StorageReach
extends RefCounted

# What a bench or some storage works with from where it is, or would be, for showing it in build mode: how far it reaches, and
# the builds at the other end. A bench's are the storage it uses, some storage's are the benches that use it and the tills
# that sell from it, and a till's are what it sells from. Plans and half-built things count, as they're laid out together.
# The host works out its own (Homestead.storage_for, Kitchen.cooks_from): this follows the same rules for one build at a time.

# What makes things out of storage. The first lot use whatever's near, the prep table goes by its zone too.
const BENCHES := ["workbench", "forge", "anvil", "furnace", "hand_mill", "scrap_bay", TABLE]
const TABLE := "prep_table"
const TILLS := ["counter", "bell", Tills.BOX]
const USES := "Uses: %s"
const USED_BY := "Used by: %s"
const SELLS := "Sells from: %s"
const NOTHING_NEAR := "No storage in reach"
const AS_FAR := "Reaches %d tiles"
const AND_BUILDING := "Reaches %d tiles, and the whole building"
const ONLY_BUILDING := "Reaches the whole building"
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
	var out := {"with": [], "round": null, "within": Homestead.USES_STORAGE_WITHIN, "inside": {}, "words": ""}
	if what in TILLS:
		out.with = Tills.would_sell_from(state, build)
		out.words = _words(state, out.with, SELLS)
		return out
	var all: Dictionary = state.builds.merged(state.get("wanted", {}))
	var home := _building(state, build)
	if is_storage(what):
		for id: int in all:
			var other: Dictionary = all[id]
			if id != besides and (other.what in BENCHES and _uses(state, other, {id: build}) != [] or other.what in TILLS and _sells(state, other, build)):
				out.with.append(id)
		out.words = _words(state, out.with, USED_BY)
		# Only a stockpile shut in a building is kept from benches out in the open.
		if home.is_empty() or not Things.is_stockpile(what):
			out.round = Rect2(Plot.area(build))
	else:
		var stores := {}
		for id: int in all:
			if id != besides and is_storage(all[id].what):
				stores[id] = all[id]
		out.with = _uses(state, build, stores)
		out.words = _words(state, out.with, USES) if not out.with.is_empty() else NOTHING_NEAR
		# In a building, it's only stockpiles out in the open that count this far, but it's still as far as they do.
		out.round = Rect2(Plot.middle_of(build), Vector2.ZERO)
	# A stockpile out in the open goes with the building beside it as well.
	out.inside = home if not home.is_empty() or not Things.is_stockpile(what) else _beside(state, build)
	out.words = "\n".join([_how_far(out), out.words].filter(func(words: String) -> bool: return words != ""))
	return out


static func _how_far(reach: Dictionary) -> String:
	if reach.round == null:
		return ONLY_BUILDING
	return (AS_FAR if reach.inside.is_empty() else AND_BUILDING) % int(reach.within)


static func _beside(state: Dictionary, build: Dictionary) -> Dictionary:
	var out := {}
	for one: Dictionary in Homestead.buildings_beside(state, Plot.area(build)):
		out.merge(one)
	return out


# Which of these ({id: build}) a bench uses, built or not.
static func _uses(state: Dictionary, bench: Dictionary, stores: Dictionary) -> Array:
	var middle := Plot.middle_of(bench)
	var there := {}
	for id: int in stores:
		if Plot.far_from(middle, Plot.area(stores[id])) <= FURTHEST:
			there[id] = stores[id].merged({"left": 0, "slots": []}, true)
	if there.is_empty():
		return []
	var near := Homestead.storage_for(state.merged({"builds": there}, true), middle, true, there.keys())
	var zone := Zones.kitchen_zone(state, bench) if bench.what == TABLE else 0
	if zone == 0:
		return near
	return there.keys().filter(func(id: int) -> bool:
		var own := Zones.zone_at(state, Zones.cell_of(state, there[id]))
		if own == zone:
			return Plot.middle_of(there[id]).distance_to(middle) <= Kitchen.COOKS_WITHIN
		return id in near and (own == 0 or Zones.is_kitchen(there[id]) and not Zones.serves(state, own)))


# Past this, no bench uses it, whatever building or zone it's in.
const FURTHEST := maxf(Homestead.USES_INDOORS_WITHIN, Kitchen.COOKS_WITHIN)


static func _sells(state: Dictionary, till: Dictionary, store: Dictionary) -> bool:
	var zone := Zones.zone_at(state, Zones.cell_of(state, till))
	return zone != 0 and zone == Zones.zone_at(state, Zones.cell_of(state, store)) and Tills.is_shop_storage(store.merged({"left": 0, "slots": []}, true))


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
