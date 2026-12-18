class_name Stocking
extends RefCounted

# What each shop needs stocked, and what the back store has to give it. Staff who stock work from this: the Stocker plans
# trips from the needs and sources, and helpers at a post fetch for the shop they work in. Host only, and nothing here
# changes the state.

# Goods a Stocker carries in a trip (stacks), and a helper at a post (stacks).
const STACKS := 6
const HELPER_STACKS := 1
# Different items a trip, and pick-ups a trip.
const THINGS := 3
const STOPS := 3
# Lots of a recipe a prep table should have on hand to cook from.
const BATCHES := 2
# A helper at a post fetches for need within this many tiles of the post.
const HELPS_WITHIN := 20.0
# A build that didn't work out is left out of plans for this long.
const SKIPS_FOR := 60.0

const SHORT := "%s is short: %s. %s"
const NONE_HERE := "%s: no %s here. %s"
const ALL_IT_NEEDS := "%s has all it needs."
const IN_BY := "%d in the %s by the %s."
const ON_BY := "%d on the %s by the %s."
const IN_BACK := "%d in the %s out back."
const ON_BACK := "%d on the %s out back."
const ON_PALLET := "%d on the pallet."
const ON_PILE := "%d on a pile."
const IN_SHOP := "None spare. %d in %s."
const NONE_SPARE := "None in the back store."

# What's kept while the zones, builds and walls stay the same objects, as at _places.
static var _cache := {}
static var _made_from: Array = []
# Storage that held no slots when the cache was made. One getting its slots later doesn't change the zones.
static var _slotless: Array = []


# Nothing held yet. from: goods held at sources {id: {item: many}}, into: room held at destinations {id: {item: many}},
# skip: builds not to plan with at all, as source or destination {id: seconds left}.
static func no_holds() -> Dictionary:
	return {"from": {}, "into": {}, "skip": {}}


# What depends only on where things are, made again when a build comes, goes, moves or is finished, a zone changes or a wall
# changes which building is closed in: {reach: {zone: [id]}, back: [id], boards: [[id, serving spot, zone]]}.
static func _places(state: Dictionary) -> Dictionary:
	var index := Zones.index(state)
	var buildings := Homestead._buildings_in(state)
	if not _made_from.is_empty() and is_same(_made_from[0], index) and is_same(_made_from[1], buildings) and is_same(_made_from[2], state.builds) \
			and not _slotless.any(func(id): return state.builds.get(id, {}).has("slots")):
		return _cache
	var reach := {}
	for zone: int in index:
		if zone == 0:
			continue
		var tables := Zones.prep_tables_in(state, zone).filter(func(id): return Zones.kitchen_zone(state, state.builds[id]) == zone)
		if tables.is_empty():
			continue
		var union := {}
		for table in tables:
			for id in Kitchen.cooks_from(state, state.builds[table]):
				union[id] = true
		var ids := union.keys()
		ids.sort()
		ids.make_read_only()
		reach[zone] = ids
	var back := []
	var boards := []
	var slotless := []
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.left > 0:
			continue
		if build.what == "menu_board":
			var spot := Dishes.counter_for(state, build)
			if spot != 0:
				boards.append([id, spot, Zones.zone_of(state, spot)])
		elif Things.BUILDS[build.what].has("slots") and build.what != "fridge" and Zones.zone_of(state, id) == 0:
			back.append(id)
		if Things.BUILDS[build.what].has("slots") and not build.has("slots"):
			slotless.append(id)
	back.sort()
	boards.sort()
	# Handed out as they are, so nobody changes them by mistake.
	for board in boards:
		board.make_read_only()
	for list in [reach, back, boards]:
		list.make_read_only()
	_cache = {"reach": reach, "back": back, "boards": boards}
	_cache.make_read_only()
	_made_from = [index, buildings, state.builds]
	_slotless = slotless
	return _cache


# {zone: [dish, ...]}: the dishes on open boards, under the zone of the serving spot each board is for, in Dishes.ALL order.
static func menus(state: Dictionary) -> Dictionary:
	var out := {}
	for board in _places(state).boards:
		var build: Dictionary = state.builds[board[0]]
		if not build.get("is_open", false):
			continue
		var dishes: Array = out.get_or_add(board[2], [])
		for dish in build.get("menu", []):
			if not dish in dishes:
				dishes.append(dish)
	for dishes in out.values():
		dishes.sort_custom(func(a, b): return Dishes.ALL.find(a) < Dishes.ALL.find(b))
	return out


# The storage every prep table working for the zone cooks from, lowest id first. Read only.
static func reach(state: Dictionary, zone: int) -> Array:
	return _places(state).reach.get(zone, [])


# How many of the item are in this storage.
static func _in(state: Dictionary, ids: Array, item: String) -> int:
	var total := 0
	for id in ids:
		total += Bag.count(state.builds[id].get("slots", []), item)
	return total


static func _zones_stocked(state: Dictionary) -> Array:
	var out := []
	for zone: int in Zones.index(state):
		if zone != 0 and not Zones.shops_in(state, zone).is_empty():
			out.append(zone)
	out.sort()
	return out


static func _signs_in(state: Dictionary, zone: int) -> Array:
	return Zones.shops_in(state, zone).filter(func(id): return state.builds[id].what == "sign")


# Every need of every stocked zone: {zone, kind, tier, first, item, short, have, dish}, by zone, tier, first before the rest,
# then the item's place in Things.STORABLE. "menu" needs are two lots of each ingredient of a dish on the menu, for a zone
# with a prep table; "sign" needs a stack above what's kept. The sources decide the "fill" ones, in plan.
static func needs(state: Dictionary) -> Array:
	var out := []
	var menu := menus(state)
	for zone in _zones_stocked(state):
		if _places(state).reach.has(zone):
			var table: Array = reach(state, zone)
			# {item: need}
			var found := {}
			for dish in menu.get(zone, []):
				var takes: Dictionary = Dishes.RECIPES[dish].takes
				for item in takes:
					var have := _in(state, table, item)
					var short: int = BATCHES * takes[item] - have
					if short <= 0:
						continue
					var is_first: bool = have < takes[item]
					if not found.has(item):
						found[item] = {"zone": zone, "kind": "menu", "tier": 1, "first": is_first, "item": item, "short": short, "have": have, "dish": dish}
					else:
						found[item].first = found[item].first or is_first
						if short > found[item].short:
							found[item].short = short
							found[item].dish = dish
			out.append_array(found.values())
		var wanted := {}
		for id in _signs_in(state, zone):
			var sign: Dictionary = state.builds[id]
			for item in sign.get("sells", []):
				var keep: int = state.keeps.get(item, 0)
				var have := Homestead.stock_near(state, sign, item)
				var short := keep + Bag.stack_of(item) - have
				if short <= 0:
					continue
				var is_sold_out := have <= keep
				if not wanted.has(item):
					wanted[item] = {"zone": zone, "kind": "sign", "tier": 1 if is_sold_out else 2, "first": is_sold_out, "item": item, "short": short, "have": have, "dish": ""}
				else:
					var was: Dictionary = wanted[item]
					if is_sold_out:
						was.tier = 1
						was.first = true
					if short > was.short:
						was.short = short
						was.have = have
		out.append_array(wanted.values())
	out.sort_custom(_is_before)
	return out


static func _is_before(a: Dictionary, b: Dictionary) -> bool:
	if a.zone != b.zone:
		return a.zone < b.zone
	if a.tier != b.tier:
		return a.tier < b.tier
	if a.first != b.first:
		return a.first
	var one := Things.STORABLE.find(a.item)
	var other := Things.STORABLE.find(b.item)
	if one != other:
		return one < other
	return a.kind < b.kind


# {item: true}: every ingredient of the zone's menu dishes (when a prep table works for it) and every item on its signs, short
# or not.
static func uses(state: Dictionary, zone: int) -> Dictionary:
	var out := {}
	if _places(state).reach.has(zone):
		for dish in menus(state).get(zone, []):
			for item in Dishes.RECIPES[dish].takes:
				out[item] = true
	for id in _signs_in(state, zone):
		for item in state.builds[id].get("sells", []):
			out[item] = true
	return out


# The back store's goods, never dishes: {item: [[id, many], ...]}, lowest id first. Less what's held at each place and not
# from one in held.skip or one someone's carrying.
static func sources(state: Dictionary, held: Dictionary) -> Dictionary:
	var out := {}
	var taken: Dictionary = held.from
	for id in _places(state).back:
		if held.skip.has(id) or Homestead.carried_by(state, id) != "":
			continue
		var counts := {}
		for slot in state.builds[id].get("slots", []):
			if slot != null and not Dishes.is_dish(slot.item):
				counts[slot.item] = counts.get(slot.item, 0) + slot.count
		for item in counts:
			var many: int = counts[item] - taken.get(id, {}).get(item, 0)
			if many > 0:
				out.get_or_add(item, []).append([id, many])
	return out


# {id: {item: zone}}: back store in some zone's reach that holds an ingredient of that zone's menus. A kitchen's stash, which
# the Stocker never plans for another zone. The lowest zone has it when two want the same.
static func guarded(state: Dictionary) -> Dictionary:
	var out := {}
	var places := _places(state)
	var zones: Array = places.reach.keys()
	zones.sort()
	for zone: int in zones:
		var wanted := {}
		for dish in menus(state).get(zone, []):
			for item in Dishes.RECIPES[dish].takes:
				wanted[item] = true
		for id in places.reach[zone]:
			if not id in places.back:
				continue
			for slot in state.builds[id].get("slots", []):
				if slot != null and wanted.has(slot.item):
					var mine: Dictionary = out.get_or_add(id, {})
					if not mine.has(slot.item):
						mine[slot.item] = zone
	return out
