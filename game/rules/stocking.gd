class_name Stocking
extends RefCounted

# What each shop needs stocked, and what the back store has to give it. Staff who stock work from this: the Stocker plans
# trips from the needs and sources, and tidies up when nothing's needed, and helpers at a post fetch for the shop they work
# in. Trips are planned on the host only, but the note runs on every PC, for Y's Counters tab and the
# Storage app, through the same caches: so nothing here changes the state or keeps anything only the host has.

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
const NO_TILL := "Nothing sells here: add a counter, bell or honesty box"
const ONLY_IN_PILE := "%s is only in a stockpile. Stockpiles don't sell: put some in a crate"

# What's kept while the zones, builds and walls stay the same objects, as at _places.
static var _cache := {}
static var _made_from: Array = []
# Storage that held no slots when the cache was made. One getting its slots later doesn't change the zones.
static var _slotless: Array = []
# Tiles a side of the squares storage is sorted into, to find what's near a table quickly.
const CHUNK := 8


# Nothing held yet. from: goods held at sources {id: {item: many}}, into: room held at destinations {id: {item: many}},
# skip: builds not to plan with at all, as source or destination {id: seconds left}, and likes: how old the food held into a
# destination is {id: {item: stamp}}, the oldest when there's more than one (none is fresh today).
static func no_holds() -> Dictionary:
	return {"from": {}, "into": {}, "skip": {}, "likes": {}}


# What's held for trips on their way to this storage, put in a copy of its slots, each as old as it's held as.
static func put_held(slots: Array, held: Dictionary, id: int) -> void:
	var holding: Dictionary = held.into.get(id, {})
	if holding.is_empty():
		return
	var likes: Dictionary = held.get("likes", {}).get(id, {})
	for each in holding:
		Bag.put(slots, each, holding[each], likes.get(each, {}))


# What depends only on where things are, made again when a build comes, goes, moves or is finished, a zone changes or a wall
# changes which building is closed in: {reach: {zone: [id]}, in_reach: {zone: {id: true}}, reached_by: {id: [zone, ...]}
# (lowest first, for storage in any zone's reach), tables: {zone: [the middle of each prep table working for it]}, back: [id],
# at: {back store id: its middle}, back_chunks: {Vector2i(middle / CHUNK): [back store id, ...]}, serving: [[serving
# spot, zone]]}, the finished ones lowest first, and stations: {storage id: [{id: true}, ...]}, what each prep table, fryer and
# the like that cooks from it can cook from, whatever's on its menu and whether or not it's in a shop. All read only.
static func _places(state: Dictionary) -> Dictionary:
	var index := Zones.index(state)
	var buildings := Homestead._buildings_in(state)
	if not _made_from.is_empty() and is_same(_made_from[0], index) and is_same(_made_from[1], buildings) and is_same(_made_from[2], state.builds) \
			and not _slotless.any(func(id): return state.builds.get(id, {}).has("slots")):
		return _cache
	# What's needed below, from the zones' index rather than every build.
	var back := []
	var slotless := []
	# Finished storage, and where each is by its corner: {Vector2i(corner / CHUNK): [the place in slotted, ...]}. And
	# serving spots, lowest first.
	var slotted := []
	var corners := []
	var chunks := {}
	var serving := []
	var at := {}
	# {Vector2i(middle / CHUNK): [id, ...]} of the back store.
	var back_chunks := {}
	# Stockpiles in a zone: sources for that zone's needs, never destinations. {id: its middle}, {id: its zone}.
	var piles := {}
	var pile_zone := {}
	var builds: Dictionary = state.builds
	for zone: int in index:
		var lists: Dictionary = index[zone]
		for id: int in lists.shops:
			var build: Dictionary = builds[id]
			if build.left <= 0 and Dishes.is_serving_spot(state, build):
				serving.append([id, zone])
		for list in [lists.storage, lists.loose]:
			for id: int in list:
				var build: Dictionary = builds[id]
				if build.left > 0:
					continue
				var corner: Vector2i = build.cell
				var chunk := corner / CHUNK
				if chunks.has(chunk):
					chunks[chunk].append(slotted.size())
				else:
					chunks[chunk] = [slotted.size()]
				slotted.append(id)
				corners.append(Vector2(corner))
				if zone == 0:
					back.append(id)
					var middle := Plot.middle_of(build)
					at[id] = middle
					var square := Vector2i((middle / CHUNK).floor())
					if back_chunks.has(square):
						back_chunks[square].append(id)
					else:
						back_chunks[square] = [id]
				if zone != 0 and Things.is_stockpile(build.what):
					piles[id] = Plot.middle_of(build)
					pile_zone[id] = zone
				if not build.has("slots"):
					slotless.append(id)
	serving.sort()
	var reach := {}
	var in_reach := {}
	var reached_by := {}
	var middles := {}
	var stations := {}
	var zones: Array = index.keys()
	zones.sort()
	for zone: int in zones:
		var tables := [] if zone == 0 else Zones.prep_tables_in(state, zone).filter(func(id): return Zones.kitchen_zone(state, state.builds[id]) == zone)
		var union := {}
		for table: int in Zones.makers_in(state, zone):
			var middle := Plot.middle_of(state.builds[table])
			# Storage is used from as far as this (see Homestead.storage_for). Nothing with slots is more than 3 across, so
			# storage whose corner is more than 4.25 further off is out of reach.
			var cell := Vector2i(middle.floor())
			var is_inside := buildings.any(func(building): return building.has(cell))
			var within := (Homestead.USES_INDOORS_WITHIN if is_inside else Homestead.USES_STORAGE_WITHIN) + 4.25
			var places_in := []
			var corner := Vector2i(middle - Vector2.ONE * within) / CHUNK
			var last := Vector2i(middle + Vector2.ONE * within) / CHUNK
			for x in range(corner.x - 1, last.x + 1):
				for y in range(corner.y - 1, last.y + 1):
					for i in chunks.get(Vector2i(x, y), []):
						if corners[i].distance_squared_to(middle) <= within * within:
							places_in.append(i)
			places_in.sort()
			var among := places_in.map(func(i): return slotted[i])
			var from_here := {}
			for id in Kitchen.cooks_from(state, state.builds[table], among):
				from_here[id] = true
				stations.get_or_add(id, []).append(from_here)
			from_here.make_read_only()
			if table in tables:
				union.merge(from_here)
		if tables.is_empty():
			continue
		var ids := union.keys()
		ids.sort()
		ids.make_read_only()
		reach[zone] = ids
		union.make_read_only()
		in_reach[zone] = union
		for id in ids:
			reached_by.get_or_add(id, []).append(zone)
		var spots := tables.map(func(id): return Plot.middle_of(state.builds[id]))
		spots.make_read_only()
		middles[zone] = spots
	back.sort()
	# Handed out as they are, so nobody changes them by mistake.
	for spot in serving:
		spot.make_read_only()
	for zones_of in reached_by.values():
		zones_of.make_read_only()
	for ids in back_chunks.values():
		ids.make_read_only()
	var at_all := at.merged(piles)
	for near_it in stations.values():
		near_it.make_read_only()
	for list in [stations, reach, in_reach, reached_by, middles, back, at, back_chunks, serving, piles, pile_zone, at_all]:
		list.make_read_only()
	_cache = {"stations": stations, "reach": reach, "in_reach": in_reach, "reached_by": reached_by, "tables": middles, "back": back, "at": at,
		"back_chunks": back_chunks, "serving": serving, "piles": piles, "pile_zone": pile_zone, "at_all": at_all}
	_cache.make_read_only()
	_made_from = [index, buildings, state.builds]
	_slotless = slotless
	return _cache


# {zone: [dish, ...]}: the dishes on the menus of open counters and bells, under their zone, in Dishes.ALL order.
static func menus(state: Dictionary) -> Dictionary:
	var out := {}
	for spot in _places(state).serving:
		var menu := Tills.menu(state, spot[0])
		if menu.is_empty():
			continue
		var dishes: Array = out.get_or_add(spot[1], [])
		for dish in menu:
			if not dish in dishes:
				dishes.append(dish)
	for dishes in out.values():
		dishes.sort_custom(func(a, b): return Dishes.ALL.find(a) < Dishes.ALL.find(b))
	return out


# The storage every prep table working for the zone cooks from, lowest id first. Read only.
static func reach(state: Dictionary, zone: int) -> Array:
	return _places(state).reach.get(zone, [])


static func _zones_stocked(state: Dictionary) -> Array:
	var out := []
	for zone: int in Zones.index(state):
		if zone != 0 and not Zones.shops_in(state, zone).is_empty():
			out.append(zone)
	out.sort()
	return out


# The zone's open tills, lowest id first.
static func _tills_in(state: Dictionary, zone: int) -> Array:
	return Tills.in_zone(state, zone).filter(func(id): return Tills.is_open(state, id))


# The goods an open till in the zone lists by name: {item: true}, in the order they're listed. Everything here adds none,
# as _fills already stocks the crates and shelves set up for it.
static func _listed_in(state: Dictionary, zone: int) -> Dictionary:
	var out := {}
	for id in _tills_in(state, zone):
		for item in Tills.list_of(state, id).items:
			if item in Things.GOODS:
				out[item] = true
	return out


# Every need of every stocked zone: {zone, kind, tier, first, item, short, have, dish}, by zone, tier, first before the rest,
# then the item's place in Things.STORABLE. "menu" needs are two lots of each ingredient of a dish on the menu, for a zone
# with a prep table; "till" needs a stack above what's kept in shop storage, for each good a till lists. The sources decide the "fill" ones, in plan. given is a survey
# already made, if there is one.
static func needs(state: Dictionary, given := {}) -> Array:
	var out := []
	var menu := menus(state)
	var counts: Dictionary = (given if not given.is_empty() else survey(state, no_holds())).counts
	for zone in _zones_stocked(state):
		if counts.has(zone):
			var in_reach: Dictionary = counts[zone]
			# {item: need}
			var found := {}
			for dish in menu.get(zone, []):
				var takes: Dictionary = Dishes.takes(dish)
				for item in takes:
					var have: int = in_reach.get(item, 0)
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
		var listed := _listed_in(state, zone)
		var held := Tills.stock(state, zone) if not listed.is_empty() else {}
		for item in listed:
			var keep: int = state.keeps.get(item, 0)
			var have: int = held.get(item, 0)
			var short := keep + Bag.stack_of(item) - have
			if short <= 0:
				continue
			var is_sold_out := have <= keep
			out.append({"zone": zone, "kind": "till", "tier": 1 if is_sold_out else 2, "first": is_sold_out, "item": item, "short": short, "have": have, "dish": ""})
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


# {item: true}: every ingredient of the zone's menu dishes (when a prep table works for it) and every good its open tills
# list by name, short or not.
static func uses(state: Dictionary, zone: int) -> Dictionary:
	var out := {}
	if _places(state).reach.has(zone):
		for dish in menus(state).get(zone, []):
			for item in Dishes.takes(dish):
				out[item] = true
	out.merge(_listed_in(state, zone))
	return out


# The back store's goods, never dishes: {item: [[id, many], ...]}, lowest id first. Less what's held at each place and not
# from one in held.skip or one someone's carrying.
static func sources(state: Dictionary, held: Dictionary) -> Dictionary:
	var found: Dictionary = survey(state, held, true).sources
	var out := {}
	for item in found:
		var have: Dictionary = found[item]
		out[item] = have.keys().map(func(id): return [id, have[id]])
	return out


# {id: {item: zone}}: back store in some zone's reach that holds an ingredient of that zone's menus. A kitchen's stash, which
# the Stocker never plans for another zone. The lowest zone has it when two want the same.
static func guarded(state: Dictionary) -> Dictionary:
	return survey(state, no_holds()).guarded


# One look through the back store and what the kitchens reach, for a plan or a note, as it's asked often: {sources: {item:
# {id: many}}, lowest id first, as sources gives them; guarded; counts: {zone: {item: many}} of its menus' ingredients in
# what the zone's tables reach; and in_reach, reached_by, at and back_chunks from the places cache}. Unless with_guarded,
# sources leave out guarded goods: no need can use them (see _can_use), as the kitchen they're guarded for reaches them.
# With only, sources are only from the back store in it {id: true}.
static func survey(state: Dictionary, held: Dictionary, with_guarded := false, only: Variant = null) -> Dictionary:
	var places := _places(state)
	var menu := menus(state)
	# {zone: {item: true}}: the ingredients of the zone's menus, for a zone with a prep table.
	var wanted := {}
	# {item: true} wanted by any of them.
	var any_wants := {}
	var counts := {}
	for zone in places.reach:
		var items := {}
		for dish in menu.get(zone, []):
			for item in Dishes.takes(dish):
				items[item] = true
		wanted[zone] = items
		any_wants.merge(items)
		counts[zone] = {}
	var carried := {}
	var carrying: Dictionary = state.get("carrying", {})
	for name in carrying:
		carried[carrying[name]] = true
	var out := {}
	var stash := {}
	var reached_by: Dictionary = places.reached_by
	# Done for every stack in the back store, so kept to as little as can be.
	var none := []
	var builds: Dictionary = state.builds
	var skip: Dictionary = held.skip
	var recipes: Dictionary = Dishes.MADE
	var sourced: Array = places.back.duplicate()
	sourced.append_array(places.piles.keys())
	var fridges := {}
	for id: int in sourced:
		if builds[id].what == "fridge":
			fridges[id] = true
		var is_pile: bool = places.piles.has(id)
		var slots: Variant = builds[id].get("slots")
		if slots == null:
			continue
		var zones: Array = none if is_pile else reached_by.get(id, none)
		var is_source: bool = not skip.has(id) and not carried.has(id) and (only == null or only.has(id))
		for slot: Variant in slots:
			if slot == null:
				continue
			var item: String = slot.item
			var many: int = slot.count
			var is_guarded := false
			if not zones.is_empty() and any_wants.has(item):
				for zone: int in zones:
					if wanted[zone].has(item):
						var have: Dictionary = counts[zone]
						have[item] = have.get(item, 0) + many
						if not is_guarded:
							is_guarded = true
							var mine: Variant = stash.get(id)
							if mine == null:
								stash[id] = {item: zone}
							elif not mine.has(item):
								mine[item] = zone
			# Never what a kitchen makes (Dishes.MADE), nor rotten or burnt food (only a bin run moves it).
			if is_source and (with_guarded or not is_guarded) and not recipes.has(item) and not Ages.is_waste(item):
				var has: Variant = out.get(item)
				if has == null:
					out[item] = {id: many}
				else:
					has[id] = has.get(id, 0) + many
	# What the tables reach that isn't back store: their own zone's storage.
	for zone in places.reach:
		var have: Dictionary = counts[zone]
		for id in places.reach[zone]:
			if places.at.has(id):
				continue
			for slot in state.builds[id].get("slots", []):
				if slot != null and wanted[zone].has(slot.item):
					have[slot.item] = have.get(slot.item, 0) + slot.count
	for id in held.from:
		for item in held.from[id]:
			var has: Dictionary = out.get(item, {})
			if not has.has(id):
				continue
			var left: int = has[id] - held.from[id][item]
			if left > 0:
				has[id] = left
			else:
				has.erase(id)
				if has.is_empty():
					out.erase(item)
	return {"sources": out, "fridges": fridges, "guarded": stash, "counts": counts, "in_reach": places.in_reach, "reached_by": reached_by, "at": places.at_all,
		"back_chunks": places.back_chunks, "pile_zone": places.pile_zone}


# Planning a trip. A trip is {zone, pickups: [{id, item, many}], drops: [{id, item, many, kind, like}]}, or {} for nothing to
# do. A drop of food has like, how old it's planned to be (see _like), so the room held for it is right; none is fresh today.


# How many stacks these goods take: {item: many}.
static func stacks_of(goods: Dictionary) -> int:
	var out := 0
	for item in goods:
		out += ceili(float(goods[item]) / Bag.stack_of(item))
	return out


# Whether a need can be stocked from this back store: never from goods guarded as a kitchen's stash, unless it's that
# kitchen's own "menu" need (a sign or a fill would starve the kitchen, even its own), and for a "menu" need never from what
# the zone's tables already reach.
static func _can_use(given: Dictionary, need: Dictionary, id: int) -> bool:
	# A stockpile in a zone is for that zone's needs alone.
	if given.pile_zone.get(id, need.zone) != need.zone:
		return false
	# Nor is food taken out of the cold to fill a shelf that doesn't sell it.
	if need.get("stays_cold", false) and given.fridges.has(id):
		return false
	var guard: int = given.guarded.get(id, {}).get(need.item, 0)
	if guard != 0 and (need.kind != "menu" or guard != need.zone):
		return false
	return need.kind != "menu" or not given.in_reach.get(need.zone, {}).has(id)


# The back store a need can be stocked from, [[id, many], ...] of its item from given (a survey), nearest first by the walk
# from `from` to it and on to `to`, a tie to the lower id. With most above 0, only the nearest most.
static func sources_for(given: Dictionary, need: Dictionary, from: Vector2, to: Vector2, most := 0) -> Array:
	var has: Dictionary = given.sources.get(need.item, {})
	var at: Dictionary = given.at
	# [how far, id, many], nearest first.
	var found := []
	if most <= 0 or has.size() <= 4 * CHUNK:
		for id: int in has:
			if _can_use(given, need, id):
				var spot: Vector2 = at[id]
				found.append([from.distance_to(spot) + spot.distance_to(to), id, has[id]])
		found.sort_custom(_is_nearer)
		if most > 0 and found.size() > most:
			found.resize(most)
		return found.map(func(one): return [one[1], one[2]])
	# Stockpiles aren't in the squares: they're weighed first.
	for id: int in has:
		if given.pile_zone.has(id) and _can_use(given, need, id):
			var spot: Vector2 = at[id]
			var entry := [from.distance_to(spot) + spot.distance_to(to), id, has[id]]
			var i := found.size()
			while i > 0 and _is_nearer(entry, found[i - 1]):
				i -= 1
			found.insert(i, entry)
			if found.size() > most:
				found.pop_back()
	# Square by square, those the walk passes nearest first, until none could hold one nearer than the furthest found.
	var squares := []
	for square: Vector2i in given.back_chunks:
		var corner := Vector2(square * CHUNK)
		var end := corner + Vector2.ONE * CHUNK
		squares.append([from.distance_to(from.clamp(corner, end)) + to.distance_to(to.clamp(corner, end)), square])
	squares.sort()
	for one in squares:
		if found.size() >= most and one[0] > found[-1][0]:
			break
		for id: int in given.back_chunks[one[1]]:
			var many: Variant = has.get(id)
			if many == null:
				continue
			var spot: Vector2 = at[id]
			var entry := [from.distance_to(spot) + spot.distance_to(to), id, many]
			if found.size() >= most and not _is_nearer(entry, found[-1]) or not _can_use(given, need, id):
				continue
			var i := found.size()
			while i > 0 and _is_nearer(entry, found[i - 1]):
				i -= 1
			found.insert(i, entry)
			if found.size() > most:
				found.pop_back()
	return found.map(func(one): return [one[1], one[2]])


static func _is_nearer(one: Array, other: Array) -> bool:
	return one[0] < other[0] if one[0] != other[0] else one[1] < other[1]


# Whether a shop's storage takes the item for this kind of need: wanting it, and for a "fill", set up for it (not open to
# Anything). Never a stockpile, which sells nothing. Planning, drops and putting away at once all go by this.
static func is_wanted_for(build: Dictionary, kind: String, item: String) -> bool:
	if Things.is_stockpile(build.what):
		return false
	if kind == "fill":
		return Storing.is_set_for(build, item)
	return Storing.wants(build, item)


# The zone's storage a need's goods can go in, best first: set up for the item, then set to Anything, then the rest, and in
# each band nearest one of the zone's prep tables (for "menu") or its tills. A "menu" need's only in
# what the tables reach, a fridge first for food that lasts longer cold; a "fill" only in storage set up for the item, never a
# stockpile. No other need's go in a fridge, and none in a build in held.skip or one someone's carrying. kept is for what one plan works out once for each zone and kind.
static func destinations(state: Dictionary, need: Dictionary, held: Dictionary, kept := {}) -> Array:
	var places := _places(state)
	var item: String = need.item
	var zone: int = need.zone
	var is_menu: bool = need.kind == "menu"
	# [[id, build, how far from the nearest table, or sign, counter or bell], ...] that could take something.
	var key := "%d %s" % [zone, is_menu]
	var near: Variant = kept.get(key)
	if near == null:
		near = []
		var anchors: Array = places.tables.get(zone, []) if is_menu \
			else Zones.shops_in(state, zone).map(func(id): return Plot.middle_of(state.builds[id]))
		var reached: Dictionary = places.in_reach.get(zone, {})
		var carried: Array = state.get("carrying", {}).values()
		for id in Zones.storage_in(state, zone):
			var build: Dictionary = state.builds[id]
			if build.what == "fridge" and not is_menu or held.skip.has(id) or id in carried or is_menu and not reached.has(id):
				continue
			var middle := Plot.middle_of(build)
			near.append([id, build, anchors.reduce(func(least, spot): return minf(least, middle.distance_to(spot)), INF)])
		kept[key] = near
	var far := {}
	# What's sold there as it is as well has to be on a shelf.
	var goes_cold: bool = is_menu and Cold.gains(item) and not _is_sold_in(state, zone, item, {})
	for one in near:
		var id: int = one[0]
		var build: Dictionary = one[1]
		if is_wanted_for(build, need.kind, item) and (goes_cold or build.what != "fridge"):
			far[id] = one[2]
	var ids := far.keys()
	ids.sort_custom(func(a, b): return far[a] < far[b] if far[a] != far[b] else a < b)
	ids = Storing.wanting_first(state, ids, item)
	return Cold.first(state, ids, item) if goes_cold else ids


# A need's place in what comes first: 0 for an ingredient a kitchen can't make one lot from or a sign sold out, 1 for the
# rest of tier 1, 2 for tier 2 and 3 for filling up.
static func _group(need: Dictionary) -> int:
	if need.tier == 1:
		return 0 if need.first else 1
	return need.tier


# A Stocker's trip from here: for the zone missing the most of what it uses, up to STACKS stacks of THINGS items from STOPS
# pick-ups. Nothing held in held is planned again.
static func plan(state: Dictionary, from: Vector2, held: Dictionary, zones := []) -> Dictionary:
	return _plan(state, from, held, survey(state, held), 0, [STACKS, THINGS, STOPS], null, zones)


# A counter or prep worker's trip in a quiet moment: the same, for their own zone's tiers 1 and 2 only, one stack of one item
# from one pick-up, from back store within HELPS_WITHIN of their post to storage within HELPS_WITHIN of it.
static func help(state: Dictionary, zone: int, post: Vector2, from: Vector2, held: Dictionary) -> Dictionary:
	if zone == 0:
		return {}
	var places := _places(state)
	var at: Dictionary = places.at
	# Nothing in the back store is more than 3 across, so one whose middle is further than this is too far. Only the squares
	# of the back store that could hold one that near are looked through.
	var rough := HELPS_WITHIN + 3.0
	var near := {}
	var corner := Vector2i(((post - Vector2.ONE * rough) / CHUNK).floor())
	var last := Vector2i(((post + Vector2.ONE * rough) / CHUNK).floor())
	for x in range(corner.x, last.x + 1):
		for y in range(corner.y, last.y + 1):
			for id: int in places.back_chunks.get(Vector2i(x, y), []):
				if at[id].distance_squared_to(post) <= rough * rough and Plot.far_from(post, Plot.area(state.builds[id])) <= HELPS_WITHIN:
					near[id] = true
	for id: int in places.piles:
		if places.pile_zone[id] == zone and Plot.far_from(post, Plot.area(state.builds[id])) <= HELPS_WITHIN:
			near[id] = true
	return _plan(state, from, held, survey(state, held, false, near), zone, [HELPER_STACKS, 1, 1], post)


# For one zone only when only isn't 0, which plans tiers 1 and 2 only. limits: [stacks, things, stops]. post is a helper's,
# whose own zone's goods only go to storage within HELPS_WITHIN of it.
static func _plan(state: Dictionary, from: Vector2, held: Dictionary, given: Dictionary, only: int, limits: Array, post: Variant = null, in_zones := []) -> Dictionary:
	# What the plan works with: rooms {id: its slots, with what's held and planned put in}, ways {need key: destinations},
	# near (see destinations), froms {need key: its sources, nearest first}, taken {id: {item: many}} by this plan, likes
	# {need key: how old the goods in its sources are} (see _likes), from and most, for the sources, and days {item: stamp}, how
	# old the food the trip being loaded carries is, and whether it's our own (see _give).
	var p := {"state": state, "held": held, "given": given, "rooms": {}, "ways": {}, "near": {}, "froms": {}, "taken": {}, "only": only,
		"post": post, "likes": {}, "from": from, "most": limits[2], "days": {}}
	# 1. What every zone needs, less what's on its way there.
	var all := []
	for need in needs(state, given):
		_count_held(state, given, need, held)
		if need.short > 0:
			all.append(need)
	if only == 0:
		all.append_array(_fills(p))
	# 2. Only what there's room and goods for. For one zone, another zone's need only matters when it's for something this
	# one can be stocked with (see 3), so the rest aren't looked into.
	var items := {}
	if only != 0:
		for need in all:
			if need.zone == only and _has_source(p, need) and _has_room(p, need):
				items[need.item] = true
	var kept := all.filter(func(need): return (only == 0 or items.has(need.item)) and _has_source(p, need) and _has_room(p, need))
	# 3. The one with fewer first.
	var contested := _contested(kept)
	kept = _fewer_first(p, kept, contested)
	# 4. Which zone.
	var by_zone := {}
	for need in kept:
		if only != 0 and need.zone != only:
			continue
		if not in_zones.is_empty() and not need.zone in in_zones:
			continue
		var group := _group(need)
		var was: Variant = by_zone.get(need.zone)
		if was == null or group < was.group:
			by_zone[need.zone] = {"group": group, "items": {need.item: true}, "short": need.short, "needs": []}
		elif group == was.group:
			was.items[need.item] = true
			was.short += need.short
		by_zone[need.zone].needs.append(need)
	var zones := by_zone.keys()
	zones.sort_custom(func(a, b):
		var one: Dictionary = by_zone[a]
		var other: Dictionary = by_zone[b]
		if one.group != other.group:
			return one.group < other.group
		if one.items.size() != other.items.size():
			return one.items.size() > other.items.size()
		if one.short != other.short:
			return one.short > other.short
		return a < b)
	# 5. The load.
	for zone in zones:
		var trip := _load(p, from, zone, kept.filter(func(need): return need.zone == zone), contested, limits)
		if not trip.is_empty():
			return trip
	return {}


# What's already on its way to the need's storage counts as there.
static func _count_held(state: Dictionary, given: Dictionary, need: Dictionary, held: Dictionary) -> void:
	var reached: Dictionary = given.in_reach.get(need.zone, {})
	for id in held.into:
		var many: int = held.into[id].get(need.item, 0)
		if many > 0 and (reached.has(id) if need.kind == "menu" else Zones.zone_of(state, id) == need.zone):
			need.have += many
			need.short -= many


# Tier 3: for each stocked zone with storage set up for something, each item in the back store that isn't in another zone's
# uses, as much as the storage set up for it has room for.
static func _fills(p: Dictionary) -> Array:
	var state: Dictionary = p.state
	var out := []
	var zones := _zones_stocked(state)
	var used := {}
	var sold := {}
	for zone in zones:
		used[zone] = uses(state, zone)
	for zone in zones:
		if not Zones.storage_in(state, zone).any(func(id): return state.builds[id].get("takes") != null):
			continue
		for item in p.given.sources:
			if zones.any(func(other): return other != zone and used[other].has(item)):
				continue
			var need := {"zone": zone, "kind": "fill", "tier": 3, "first": false, "item": item, "short": 0, "have": 0, "dish": "",
				"stays_cold": Cold.gains(item) and not _is_sold_in(state, zone, item, sold)}
			for like in _likes(p, need):
				need.short = maxi(need.short, _ways(p, need).reduce(func(sum, id): return sum + _room(p, id, item, true, like), 0))
			if need.short > 0:
				out.append(need)
	return out


static func _ways(p: Dictionary, need: Dictionary) -> Array:
	var key := "%d %s %s" % [need.zone, need.kind, need.item]
	if not p.ways.has(key):
		var ids := destinations(p.state, need, p.held, p.near)
		# A helper's own zone's only within HELPS_WITHIN of their post. Another zone's needs are only weighed against it (see
		# _plan), wherever their storage is.
		if p.post != null and need.zone == p.only:
			var post: Vector2 = p.post
			var builds: Dictionary = p.state.builds
			ids = ids.filter(func(id): return Plot.far_from(post, Plot.area(builds[id])) <= HELPS_WITHIN)
		p.ways[key] = ids
	return p.ways[key]


# Room for the item going in as old as like, in this storage, less what's held for it and what this plan puts in. With
# may_start false, only on stacks of the item already started. A shop's fridge leaves slots for the rest of its kitchen's
# ingredients too (kitchen_room).
static func _room(p: Dictionary, id: int, item: String, may_start: bool, like: Dictionary) -> int:
	var slots: Variant = p.rooms.get(id)
	if slots == null:
		var build: Dictionary = p.state.builds[id]
		slots = build.get("slots", Bag.empty(Things.BUILDS[build.what].slots)).duplicate(true)
		put_held(slots, p.held, id)
		p.rooms[id] = slots
	if may_start:
		var room := Cold.room(p.state, p.state.builds[id], slots, item, like)
		if room <= 0 or p.state.builds[id].what != "fridge":
			return room
		var zone := Zones.indexed_zone(p.state, id)
		return kitchen_room(p.state, zone, id, slots, item, room, _cooks(p).get(zone, {}), p.rooms) if zone > 0 else room
	var out := 0
	for slot in slots:
		if Bag.same_stack(slot, item, like):
			out += Bag.stack_of(item) - slot.count
	return out


# How old the goods a need could be stocked with are: the oldest stamp (source_like) of the first of its sources with bought
# food, and of the first with our own, nearest first. The two never stack, so a trip only takes from sources of one of them
# (see _give). [{}] for what isn't food, or with no sources.
static func _likes(p: Dictionary, need: Dictionary) -> Array:
	var item: String = need.item
	if not Ages.is_food(item):
		return [{}]
	var key := "%d %s %s" % [need.zone, need.kind, item]
	var out: Variant = p.likes.get(key)
	if out == null:
		out = []
		var kinds := {}
		if not _ways(p, need).is_empty():
			for entry in _froms(p, p.from, need, p.most):
				var like := source_like(p.state, entry[0], item)
				var is_home := Ages.is_home(like)
				if not kinds.has(is_home):
					kinds[is_home] = true
					out.append(like)
		if out.is_empty():
			out.append({})
		p.likes[key] = out
	return out


# The stamp of the first of the item in this storage to go off, or {} for none: a pick-up takes only what stacks with that.
static func source_like(state: Dictionary, id: int, item: String) -> Dictionary:
	if not Ages.is_food(item):
		return {}
	var slots: Array = state.builds[id].get("slots", [])
	var first := Bag.soonest(slots, item)
	return Bag.oldest([slots[first]]) if first >= 0 else {}


static func _has_room(p: Dictionary, need: Dictionary) -> bool:
	var ways := _ways(p, need)
	if ways.is_empty():
		return false
	# An empty slot takes any goods, so how old they are is only worked out when there's none.
	for id in ways:
		if _room(p, id, need.item, true, {}) > 0 and p.rooms[id].has(null):
			return true
	for like in _likes(p, need):
		if ways.any(func(id): return _room(p, id, need.item, true, like) > 0):
			return true
	return false


static func _has_source(p: Dictionary, need: Dictionary) -> bool:
	for id: int in p.given.sources.get(need.item, {}):
		if _can_use(p.given, need, id):
			return true
	return false


# {item: true}: items needed in tiers 1 and 2 by two zones or more.
static func _contested(needs: Array) -> Dictionary:
	var zones := {}
	for need in needs:
		if need.tier <= 2:
			zones.get_or_add(need.item, {})[need.zone] = true
	var out := {}
	for item in zones:
		if zones[item].size() >= 2:
			out[item] = true
	return out


# An item wanted in tiers 1 and 2 by more than one zone, more than the back store has for them, is left to the zone with
# the least of it (a tie to the lower zone).
static func _fewer_first(p: Dictionary, needs: Array, contested: Dictionary) -> Array:
	var given: Dictionary = p.given
	var out := needs
	for item in contested:
		var wanting := out.filter(func(need): return need.tier <= 2 and need.item == item)
		var wants := 0
		# {zone: the least it has}
		var has := {}
		for need in wanting:
			wants += need.short
			has[need.zone] = mini(has.get(need.zone, need.have), need.have)
		# Zones with a "menu" need for it, the only ones that may take from their own stash (see _can_use).
		var cooking := {}
		for need in wanting:
			if need.kind == "menu":
				cooking[need.zone] = true
		var there := 0
		var stock: Dictionary = given.sources.get(item, {})
		for id: int in stock:
			var guard: int = given.guarded.get(id, {}).get(item, 0)
			var is_usable: bool
			if guard != 0:
				is_usable = cooking.has(guard) and not given.in_reach.get(guard, {}).has(id)
			else:
				is_usable = not (given.reached_by.has(id) or given.pile_zone.has(id)) or wanting.any(func(need): return _can_use(given, need, id))
			if is_usable:
				there += stock[id]
				if there >= wants:
					break
		if wants <= there:
			continue
		var zones := has.keys()
		zones.sort_custom(func(a, b): return has[a] < has[b] if has[a] != has[b] else a < b)
		out = out.filter(func(need): return need.tier > 2 or need.item != item or need.zone == zones[0])
	return out


# The trip for one zone, from its needs: each its short first, then a top-up with the stacks left. {} if nothing fits.
static func _load(p: Dictionary, from: Vector2, zone: int, needs: Array, contested: Dictionary, limits: Array) -> Dictionary:
	needs.sort_custom(func(a, b):
		var one := _group(a)
		var other := _group(b)
		if one != other:
			return one < other
		if a.short != b.short:
			return a.short > b.short
		var first := Things.STORABLE.find(a.item)
		var second := Things.STORABLE.find(b.item)
		if first != second:
			return first < second
		return a.kind < b.kind)
	var trip := {"zone": zone, "pickups": [], "drops": []}
	p.days = {}
	# {item: many} in this trip.
	var load := {}
	var given := []
	var is_left_out := false
	for need in needs:
		var got := _give(p, from, trip, load, need, need.short, true, limits)
		given.append(maxi(got, 0))
		if got < 0 and need.tier <= 2:
			is_left_out = true
	for i in needs.size():
		var need: Dictionary = needs[i]
		var want := 1 << 30
		if need.tier <= 2 and contested.has(need.item):
			want = need.short - given[i]
		if want > 0:
			given[i] += maxi(_give(p, from, trip, load, need, want, not is_left_out, limits), 0)
	return trip if not trip.pickups.is_empty() else {}


# Adds up to want of the need's item to the trip, as far as room, goods and the limits go, and says how many. -1 when it was
# left out for the trip's limit of things or pick-ups. With may_start false, only onto stacks of the item already started.
# Food is all bought or all our own a trip: what the trip carries already, or else the first in the sources there's room for,
# so it goes in where the room was planned for.
static func _give(p: Dictionary, from: Vector2, trip: Dictionary, load: Dictionary, need: Dictionary, want: int, may_start: bool, limits: Array) -> int:
	var item: String = need.item
	var all := _ways(p, need)
	if all.is_empty():
		return 0
	var is_food := Ages.is_food(item)
	var like := {}
	var ways := []
	for one: Dictionary in ([p.days[item]] if p.days.has(item) else _likes(p, need)):
		ways = all.filter(func(id): return _room(p, id, item, may_start, one) > 0)
		if not ways.is_empty():
			like = one
			break
	if ways.is_empty():
		return 0
	if not load.has(item) and load.size() >= limits[1]:
		return -1
	var size := Bag.stack_of(item)
	var mine: int = load.get(item, 0)
	var others := stacks_of(load) - ceili(float(mine) / size)
	var room := 0
	for id in ways:
		room += _room(p, id, item, may_start, like)
	want = mini(want, mini(room, (limits[0] - others) * size - mine))
	if want <= 0:
		return 0
	var stops: int = limits[2] - trip.pickups.size()
	var got := 0
	var is_stopped := false
	for entry in _froms(p, from, need, limits[2]):
		if got >= want:
			break
		var id: int = entry[0]
		var taken: Dictionary = p.taken.get_or_add(id, {})
		var left: int = entry[1] - taken.get(item, 0)
		if left <= 0:
			continue
		if is_food and Ages.is_home(source_like(p.state, id, item)) != Ages.is_home(like):
			continue
		var pick := _entry(trip.pickups, id, item, "")
		if pick.is_empty():
			if stops <= 0:
				is_stopped = true
				continue
			stops -= 1
			pick = {"id": id, "item": item, "many": 0}
			trip.pickups.append(pick)
		var many := mini(left, want - got)
		pick.many += many
		taken[item] = taken.get(item, 0) + many
		got += many
	if got == 0:
		return -1 if is_stopped else 0
	load[item] = mine + got
	if is_food:
		p.days[item] = like
	var left := got
	for id in ways:
		var many := mini(left, _room(p, id, item, may_start, like))
		if many <= 0:
			continue
		Bag.put(p.rooms[id], item, many, like)
		var drop := _entry(trip.drops, id, item, need.kind)
		if drop.is_empty():
			drop = {"id": id, "item": item, "many": 0, "kind": need.kind}
			trip.drops.append(drop)
		_add_like(drop, like)
		drop.many += many
		left -= many
		if left <= 0:
			break
	return got


# The nearest sources a need can use, worked out once a plan: as far as the walk to the first of its destinations. most is the
# trip's limit of pick-ups: a need never takes from more new ones than that, and each that's used up has a pick-up of its own.
static func _froms(p: Dictionary, from: Vector2, need: Dictionary, most: int) -> Array:
	var key := "%d %s %s" % [need.zone, need.kind, need.item]
	if not p.froms.has(key):
		var to := Plot.middle_of(p.state.builds[_ways(p, need)[0]])
		p.froms[key] = sources_for(p.given, need, from, to, most)
	return p.froms[key]


# A drop's like, the older of what it has and this.
static func _add_like(drop: Dictionary, like: Dictionary) -> void:
	if not like.is_empty():
		drop.like = Ages.older(drop.like, like) if drop.has("like") else like


# The pick-up (kind "") or drop of this item at this build, or {}.
static func _entry(list: Array, id: int, item: String, kind: String) -> Dictionary:
	for one in list:
		if one.id == id and one.item == item and one.get("kind", "") == kind:
			return one
	return {}


# Tidying, when no shop needs anything: marked goods, then piles, put away in the back store.

enum {STORAGE, PILE, LEFT_ALONE}


# A Stocker's trip putting things away, with zone 0 and drops of kind "tidy", or {}. First marked goods (Storing.strays,
# never dishes) in finished storage, a zone's or the back store's; only when none of them can go anywhere, piles (never
# pallets, which are left for shops to use); then food that would last longer in a fridge (Cold), unless a shop sells it from
# there; and last, what's in storage set to Anything but has a stockpile of its own with
# room, unless a shop sells it from there. Nearest from first, up to STOPS pick-ups, STACKS stacks and THINGS items, each
# into back-store storage that wants it with room (not goods on the ground): its own stockpile first, then a fridge for food that
# lasts longer cold (_cold_into), then set up for it, then nearest where it's picked up. An ingredient a kitchen reaches where it is, and cooks with, only goes where that kitchen reaches
# (see kept_in_reach). What has nowhere to go stays where it is. Nothing held in held, skipped or carried is planned with.
# A zone's storage is read fresh each time, as the places cache doesn't hold it.
static func tidy(state: Dictionary, from: Vector2, held: Dictionary, zone := 0) -> Dictionary:
	var places := _places(state)
	var builds: Dictionary = state.builds
	var skip: Dictionary = held.skip
	var carried := {}
	var carrying: Dictionary = state.get("carrying", {})
	for name in carrying:
		carried[carrying[name]] = true
	# [how far from `from`, id, item, many], of marked goods first.
	var marked := []
	var piles := []
	var warm := []
	var mixed := []
	var ids := []
	for each: int in Zones.index(state):
		if each != 0:
			ids.append_array(Zones.storage_in(state, each))
	ids.append_array(places.back)
	# {item: [id, ...]} of the finished stockpiles, a shop's too.
	var own_piles := {}
	for id: int in ids:
		var build: Dictionary = builds[id]
		if Things.is_stockpile(build.what) and build.left <= 0 and not skip.has(id) and not carried.has(id):
			# A blank one isn't for anything yet.
			var piled := Things.piled_in(build.what)
			if piled != "":
				own_piles.get_or_add(piled, []).append(id)
	var fridges := ids.filter(func(id: int) -> bool: return builds[id].what == "fridge" and builds[id].left <= 0 and not skip.has(id) and not carried.has(id))
	# {[zone, item]: whether a shop there sells it}, as it's asked (see _is_sold_in).
	var sold := {}
	# Back-store storage set up for something, for where things go (see _tidy_into).
	var set_up := []
	# Done for every stack in storage, so kept to as little as can be: for storage set to Anything, Storing.wants is what the
	# kind holds, and Dishes.is_dish is looked up here.
	var kinds := {}
	var dishes: Dictionary = Dishes.MADE
	var middles: Dictionary = places.at
	var p := {"state": state, "held": held, "rooms": {}, "places": places, "cooks": _cooks_with(state, places), "carried": carried,
		"kinds": kinds, "set_up": set_up, "own_piles": own_piles, "fridges": fridges, "cold": {}, "sold": sold}
	for id: int in ids:
		var build: Dictionary = builds[id]
		var slots: Variant = build.get("slots")
		if slots == null:
			continue
		var kind: Variant = kinds.get(build.what)
		if kind == null:
			kind = _tidy_kind(kinds, build.what)
		var does: int = kind[0]
		var takes: Variant = build.get("takes")
		# A set-up fridge in the back store is tidied like a crate.
		var is_cold: bool = build.what == "fridge" and takes != null and middles.has(id)
		if is_cold:
			does = STORAGE
		if does == LEFT_ALONE or skip.has(id) or carried.has(id):
			continue
		if does == STORAGE and takes != null and middles.has(id) and not is_cold:
			set_up.append(id)
		if zone != 0 and Zones.indexed_zone(state, id) != zone:
			continue
		var holds: Dictionary = kind[1]
		# {item: many} of what can be taken here, and of what it holds that has a stockpile.
		var goods: Variant = null
		var is_open: bool = does == STORAGE and takes == null and not own_piles.is_empty() and not Things.is_stockpile(build.what)
		var for_piles := {}
		# What a shop's own storage is set up for is what it's for, and a Stocker would only bring it back.
		var is_warm: bool = does == STORAGE and not fridges.is_empty() and build.what != "fridge" and (takes == null or middles.has(id))
		var for_fridges := {}
		for slot: Variant in slots:
			if slot == null:
				continue
			var item: String = slot.item
			if is_open and own_piles.has(item):
				for_piles[item] = for_piles.get(item, 0) + slot.count
			elif is_warm and Cold.gains(item) and not _cold_spots(p, item, Zones.indexed_zone(state, id)).is_empty() and Storing.wants(build, item) and not Cold.is_named(build, item):
				for_fridges[item] = for_fridges.get(item, 0) + slot.count
			if does == STORAGE and (holds.has(item) if takes == null else Storing.wants(build, item)) or dishes.has(item) or Ages.is_waste(item):
				continue
			if goods == null:
				goods = {item: slot.count}
			else:
				goods[item] = goods.get(item, 0) + slot.count
		if goods == null and for_piles.is_empty() and for_fridges.is_empty():
			continue
		var far := from.distance_to(middles[id] if middles.has(id) else Plot.middle_of(build))
		var holding: Dictionary = held.from.get(id, {})
		for item: String in for_piles:
			var many: int = for_piles[item] - holding.get(item, 0)
			if many > 0 and (middles.has(id) or stays_out(state, Zones.indexed_zone(state, id), item, sold)):
				mixed.append([far, id, item, many])
		for item: String in for_fridges:
			var many: int = for_fridges[item] - holding.get(item, 0)
			if many > 0 and (middles.has(id) or stays_out(state, Zones.indexed_zone(state, id), item, sold)):
				warm.append([far, id, item, many])
		if goods == null:
			continue
		for item: String in goods:
			var many: int = goods[item] - holding.get(item, 0)
			if many > 0:
				(marked if does == STORAGE else piles).append([far, id, item, many])
	for sources in [marked, piles, warm, mixed]:
		# Nearest first, a tie to the lower id, then by the item's name.
		sources.sort()
		p.only_piles = is_same(sources, mixed)
		p.only_fridges = is_same(sources, warm)
		var trip := _tidy_load(p, sources)
		if not trip.is_empty():
			return trip
	return {}


# Whether any shop in the zone sells this good, open or closed, by name or as Everything here. kept is for what's been asked.
static func _is_sold_in(state: Dictionary, zone: int, item: String, kept: Dictionary) -> bool:
	var key := [zone, item]
	if not kept.has(key):
		kept[key] = Tills.in_zone(state, zone).any(func(id):
			var list := Tills.list_of(state, id)
			return item in list.items or Things.IS_GOOD.has(item) and Tills.everything_applies(state, state.builds[id], zone, list))
	return kept[key]


# Whether a zone has no use for this good, so it can go to a stockpile: no shop there sells it, and none is still waiting to
# be told what it sells.
static func stays_out(state: Dictionary, zone: int, item: String, kept := {}) -> bool:
	return not _is_sold_in(state, zone, item, kept) and not Tills.in_zone(state, zone).any(func(id): return Tills.is_blank(state, id))


# Whether goods from one zone (0 for the back store) can go in a stockpile in another. Only a shop is stocked from a
# stockpile in its own zone, so goods from anywhere else only go in one if that shop sells them, or is the only shop, and
# no other sells them.
static func _suits_pile(state: Dictionary, from_zone: int, pile_zone: int, item: String, kept: Dictionary) -> bool:
	if pile_zone == 0 or pile_zone == from_zone:
		return true
	var others := _zones_stocked(state).filter(func(zone): return zone != pile_zone)
	return (others.is_empty() or _is_sold_in(state, pile_zone, item, kept)) \
		and not others.any(func(zone): return _is_sold_in(state, zone, item, kept))


# The item's finished stockpiles anywhere that goods from this zone can go in, for when a trip's own had no room left.
static func piles_for(state: Dictionary, item: String, from_zone: int, held: Dictionary) -> Array:
	var kept := {}
	return state.builds.keys().filter(func(id):
		var build: Dictionary = state.builds[id]
		return Things.is_stockpile(build.what) and build.left <= 0 and Storing.is_own_pile(build, item) and not held.skip.has(id) \
			and Homestead.carried_by(state, id) == "" and _suits_pile(state, from_zone, Zones.zone_of(state, id), item, kept))


# What tidying does with a kind: [STORAGE, PILE or LEFT_ALONE (a pallet, or a fridge unless it's set up out the back), Storing.holds(what)], kept in kinds.
static func _tidy_kind(kinds: Dictionary, what: String) -> Array:
	var kind: Variant = kinds.get(what)
	if kind == null:
		var does := PILE if Things.is_pile(what) else LEFT_ALONE if what == "fridge" or Things.is_loose(what) else STORAGE
		kind = [does, Storing.holds(what)]
		kinds[what] = kind
	return kind


# The trip from these sources, nearest first, as far as the limits and room go. {} if nothing can go anywhere.
static func _tidy_load(p: Dictionary, sources: Array) -> Dictionary:
	var state: Dictionary = p.state
	var trip := {"zone": 0, "pickups": [], "drops": []}
	# {item: many} in this trip, and {item: whether it's our own} of its food: it only carries bought or our own of each.
	var load := {}
	var homes := {}
	for source in sources:
		if trip.pickups.size() >= STOPS:
			break
		var id: int = source[1]
		var item: String = source[2]
		if not load.has(item) and load.size() >= THINGS:
			continue
		var size := Bag.stack_of(item)
		var mine: int = load.get(item, 0)
		var others := stacks_of(load) - ceili(float(mine) / size)
		var left := mini(source[3], (STACKS - others) * size - mine)
		if left <= 0:
			continue
		var want := left
		var keep := _kept_in_reach(p.places, p.cooks, [id], item)
		var at: Vector2 = p.places.at[id] if p.places.at.has(id) else Plot.middle_of(state.builds[id])
		# What's picked up is the oldest there first.
		var like := source_like(state, id, item)
		if Ages.is_food(item) and homes.get(item, Ages.is_home(like)) != Ages.is_home(like):
			continue
		var drops := []
		# The back store's squares, nearest the source first, made the first time they're wanted (see _tidy_into).
		var squares := []
		while left > 0:
			var into := _tidy_into(p, id, item, at, keep, squares, like)
			if into == 0:
				break
			var many := mini(left, _room(p, into, item, true, like))
			Bag.put(p.rooms[into], item, many, like)
			drops.append([into, many])
			left -= many
		if drops.is_empty():
			continue
		var pickup := {"id": id, "item": item, "many": want - left}
		# Nothing's wrong with where it is, so it's only taken while that's so (see Trips._pick_up).
		if p.only_piles:
			pickup.to_pile = true
		if p.only_fridges:
			pickup.to_fridge = true
		trip.pickups.append(pickup)
		for one in drops:
			var drop := _entry(trip.drops, one[0], item, "tidy")
			if drop.is_empty():
				drop = {"id": one[0], "item": item, "many": 0, "kind": "tidy"}
				trip.drops.append(drop)
			_add_like(drop, like)
			drop.many += one[1]
		load[item] = mine + want - left
		if Ages.is_food(item):
			homes[item] = Ages.is_home(like)
	return trip if not trip.pickups.is_empty() else {}


# Where the item tidied from this source goes next, or 0: its nearest stockpile with room, the back store's before a shop's,
# and a shop's only when _suits_pile says so. Then, unless only_piles,
# back-store storage that wants it with room, set up for it first, then nearest the source (a tie to the lower id), in every reach in keep. squares is kept from one call to the next for the
# same source. like is how old the goods are.
static func _tidy_into(p: Dictionary, source: int, item: String, at: Vector2, keep: Array, squares: Array, like: Dictionary) -> int:
	var state: Dictionary = p.state
	var places: Dictionary = p.places
	var middles: Dictionary = places.at
	var best := 0
	var least := INF
	for is_back: bool in [true, false]:
		for id: int in p.own_piles.get(item, []):
			if middles.has(id) != is_back or not is_kept(keep, id):
				continue
			var far: float = at.distance_to(Plot.middle_of(state.builds[id]))
			if far > least or far == least and id > best or _room(p, id, item, true, like) <= 0:
				continue
			if not is_back and not _suits_pile(state, Zones.indexed_zone(state, source), Zones.indexed_zone(state, id), item, p.sold):
				continue
			best = id
			least = far
		if best != 0:
			return best
	if p.only_piles:
		return 0
	best = _cold_into(p, source, item, at, keep, like)
	if best != 0 or p.only_fridges:
		return best
	for id: int in p.set_up:
		var far: float = at.distance_to(middles[id])
		if far > least or far == least and id > best or id == source:
			continue
		if Storing.wants(state.builds[id], item) and is_kept(keep, id) and _room(p, id, item, true, like) > 0:
			best = id
			least = far
	if best != 0:
		return best
	# Then set to Anything: square by square, nearest the source first, until none could hold one nearer than the best.
	if squares.is_empty():
		for square: Vector2i in places.back_chunks:
			var corner := Vector2(square * CHUNK)
			squares.append([at.distance_to(at.clamp(corner, corner + Vector2.ONE * CHUNK)), square])
		squares.sort()
	var skip: Dictionary = p.held.skip
	for one: Array in squares:
		if one[0] > least:
			break
		for id: int in places.back_chunks[one[1]]:
			var far: float = at.distance_to(middles[id])
			if far > least or far == least and id > best or id == source or skip.has(id) or p.carried.has(id):
				continue
			var build: Dictionary = state.builds[id]
			var kind: Variant = p.kinds.get(build.what)
			if kind == null:
				kind = _tidy_kind(p.kinds, build.what)
			if kind[0] != STORAGE or build.get("takes") != null or not kind[1].has(item):
				continue
			if is_kept(keep, id) and _room(p, id, item, true, like) > 0:
				best = id
				least = far
	return best


# The nearest fridge with room for food that lasts longer cold, in every reach in keep, or 0: the back store's, one in the zone
# it's tidied from, or from the back store, the only kitchen's that cooks with it. Whatever cooks from where it is now can cook
# from there too.
static func _cold_into(p: Dictionary, source: int, item: String, at: Vector2, keep: Array, like: Dictionary) -> int:
	if not Cold.gains(item):
		return 0
	var state: Dictionary = p.state
	var best := 0
	var least := INF
	var cooked_near: Array = p.places.stations.get(source, [])
	for id: int in _cold_spots(p, item, Zones.indexed_zone(state, source)):
		var far: float = at.distance_to(Plot.middle_of(state.builds[id]))
		if far > least or far == least and id > best or id == source or not is_kept(keep, id) or not is_kept(cooked_near, id):
			continue
		if _room(p, id, item, true, like) > 0:
			best = id
			least = far
	return best


# The fridges the item can go in from storage in this zone (0 for the back store), that take it and had room for it, however old
# it is, when this plan first asked. They only fill up as it's made, so with none there's nothing to look for.
static func _cold_spots(p: Dictionary, item: String, zone: int) -> Array:
	var spots: Dictionary = p.cold.get_or_add(zone, {})
	if not spots.has(item):
		spots[item] = p.fridges.filter(func(id: int) -> bool:
			if not Cold.takes(p.state.builds[id], item):
				return false
			var own := 0 if p.places.at.has(id) else Zones.indexed_zone(p.state, id)
			if own != 0 and own != zone and not (zone == 0 and _only_kitchen(p, item) == own and p.places.in_reach[own].has(id)):
				return false
			return _room(p, id, item, true, {}) > 0 or _room(p, id, item, true, {Ages.HOME: true}) > 0)
	return spots[item]


# What each zone's kitchen cooks with (_cooks_with), worked out once for a plan.
static func _cooks(p: Dictionary) -> Dictionary:
	if not p.has("cooks"):
		p.cooks = _cooks_with(p.state, _places(p.state))
	return p.cooks


# Of the room there is in a shop's fridge, what this item can have: a new stack only goes in an empty slot that nothing else its
# kitchen cooks with, and has none of, would need. Its first stack always can. cooks is cooked_in, and rooms is
# {id: slots} for other storage that's got something on its way there.
static func kitchen_room(state: Dictionary, zone: int, id: int, slots: Array, item: String, room: int, cooks: Dictionary, rooms := {}) -> int:
	var empty := slots.count(null) - Cold.for_meals(state, state.builds[id], slots)
	if room <= 0 or empty <= 0:
		return room
	var has := {}
	var beside := {}
	for other: int in Zones.storage_in(state, zone):
		for slot: Variant in slots if other == id else rooms.get(other, state.builds[other].get("slots", [])):
			if slot != null:
				has[slot.item] = true
			elif other != id:
				beside[other] = beside.get(other, 0) + 1
	var kept := 0
	for need: String in cooks:
		if need == item or has.has(need) or not Storing.wants(state.builds[id], need):
			continue
		var others := beside.keys().filter(func(other: int) -> bool: return beside[other] > 0 and Storing.wants(state.builds[other], need))
		if others.is_empty():
			kept += 1
		else:
			beside[others[0]] -= 1
	var free := maxi(empty - kept, 0 if has.has(item) else 1)
	return room - (empty - free) * Bag.stack_of(item)


# The one zone whose kitchen cooks with the item, open or closed, when no shop anywhere sells it as it is, or 0. One with
# nothing to cook at isn't a kitchen yet.
static func _only_kitchen(p: Dictionary, item: String) -> int:
	var kept: Dictionary = p.get_or_add("kitchens", {})
	if not kept.has(item):
		var found: Array = p.cooks.keys().filter(func(zone: int) -> bool: return p.cooks[zone].has(item) and p.places.in_reach.has(zone))
		var is_sold := _zones_stocked(p.state).any(func(zone: int) -> bool: return not stays_out(p.state, zone, item, p.sold))
		kept[item] = found[0] if found.size() == 1 and not is_sold else 0
	return kept[item]


# Whether this storage is in every reach in keep (see kept_in_reach).
static func is_kept(keep: Array, id: int) -> bool:
	for reach: Dictionary in keep:
		if not reach.has(id):
			return false
	return true


# Tidying never takes an ingredient out of a kitchen's reach: the reach ({id: true}) of each zone whose prep tables reach
# one of these places and whose menus take the item, open or closed (a kitchen closed tonight cooks tomorrow). Wherever the
# item goes from there has to be in all of them. [] when it can go anywhere. Worked out while the places are still there:
# a pile picked up is gone. With to_fridge, for food that's fine where it is, whatever's on the menus: what every prep table
# and the like that cooks from there reaches.
static func kept_in_reach(state: Dictionary, ids: Array, item: String, to_fridge := false) -> Array:
	var places := _places(state)
	var out := _kept_in_reach(places, _cooks_with(state, places), ids, item)
	if to_fridge:
		for id: int in ids:
			out.append_array(places.stations.get(id, []))
	return out


# {item: true}: what a zone's kitchen cooks with, open or closed.
static func cooked_in(state: Dictionary, zone: int) -> Dictionary:
	return _cooks_with(state, _places(state)).get(zone, {})


static func _kept_in_reach(places: Dictionary, cooks: Dictionary, ids: Array, item: String) -> Array:
	var out := []
	var seen := {}
	for id in ids:
		for zone: int in places.reached_by.get(id, []):
			if not seen.has(zone):
				seen[zone] = true
				if cooks.get(zone, {}).has(item):
					out.append(places.in_reach[zone])
	return out


# {zone: {item: true}}: the ingredients of every dish the zone's counters and bells sell, open or closed.
static func _cooks_with(state: Dictionary, places: Dictionary) -> Dictionary:
	var out := {}
	for spot in places.serving:
		var items: Dictionary = out.get_or_add(spot[1], {})
		for dish in Tills.sells(state, spot[0]).filter(func(item): return Dishes.is_dish(item)):
			for item in Dishes.takes(dish):
				items[item] = true
	return out


# Binning: rotten food out of storage and off the ground, into a wheelie bin. Only a bin run moves rotten food.

# The finished wheelie bins, kept while the zones' index stays the same object (a build coming, going, moving or being
# finished makes it again).
static var _bins: Array = []
static var _bins_from: Array = []


# The finished wheelie bins, lowest id first. Read only.
static func bins(state: Dictionary) -> Array:
	var index := Zones.index(state)
	if not _bins_from.is_empty() and is_same(_bins_from[0], index) and is_same(_bins_from[1], state.builds):
		return _bins
	var out := []
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.what == "bin" and build.get("left", 0) <= 0:
			out.append(id)
	out.sort()
	out.make_read_only()
	_bins = out
	_bins_from = [index, state.builds]
	return out


# {id: true}: the storage of every zone with a shop, which a Stocker clears of rotten food before anything else.
static func shop_storage(state: Dictionary) -> Dictionary:
	var out := {}
	for zone in _zones_stocked(state):
		for id in Zones.storage_in(state, zone):
			out[id] = true
	return out


# A trip taking rotten and burnt food to a bin, with zone 0 and a drop of kind "bin" for each of the two, or {}. From waste stacks in any finished
# storage (fridges and stockpiles too), piles and pallets, less what's held at each, nearest from first, up to limits'
# [stacks, _, stops] (the middle one, things, isn't read here); never from one skipped or someone's carrying, and with only ({id: true}, as survey's),
# only from those. Into the bin nearest the last pick-up (a tie to the lower id), never one skipped or carried. With within
# above 0, the sources and the bin are all within that many tiles of post. No bin, no run: rotten food stays where it is.
static func bin_run(state: Dictionary, from: Vector2, held: Dictionary, only: Variant = null,
		limits := [STACKS, THINGS, STOPS], post := Vector2.INF, within := 0.0) -> Dictionary:
	var builds: Dictionary = state.builds
	var skip: Dictionary = held.skip
	var carried := {}
	var carrying: Dictionary = state.get("carrying", {})
	for name in carrying:
		carried[carrying[name]] = true
	var is_near := func(build: Dictionary) -> bool: return within <= 0.0 or Plot.far_from(post, Plot.area(build)) <= within
	var open := bins(state).filter(func(id): return not skip.has(id) and not carried.has(id) and is_near.call(builds[id]))
	if open.is_empty():
		return {}
	# Lists of ids that are all on the land.
	var lists_of := []
	if only != null:
		lists_of.append(only.keys().filter(func(id): return builds.has(id)))
	else:
		for lists: Dictionary in Zones.index(state).values():
			lists_of.append(lists.storage)
			lists_of.append(lists.loose)
	# [how far from `from`, id, which waste (0 rotten, 1 burnt), many, its item], nearest first, a tie to the lower id. Done for
	# every storage on the land, so the waste is counted first and the rest only looked at where there's some.
	var found := []
	var wastes := [Ages.ROTTEN, Ages.BURNT]
	var holds: Dictionary = held.from
	for list: Array in lists_of:
		for id: int in list:
			var build: Dictionary = builds[id]
			# A helper's: only what's in range is counted.
			if within > 0.0 and (build.get("left", 0) > 0 or skip.has(id) or carried.has(id) or not is_near.call(build)):
				continue
			var slots: Variant = build.get("slots")
			if slots == null:
				continue
			var counts := [0, 0]
			for slot: Variant in slots:
				if slot != null and Ages.is_waste(slot.item):
					counts[wastes.find(slot.item)] += slot.count
			if counts[0] + counts[1] <= 0 or build.left > 0 or skip.has(id) or carried.has(id):
				continue
			var holding: Variant = holds.get(id)
			for which in 2:
				var many: int = counts[which]
				if holding != null:
					many -= holding.get(wastes[which], 0)
				if many > 0:
					found.append([from.distance_to(Plot.middle_of(build)), id, which, many, wastes[which]])
	found.sort()
	var most: int = limits[0] * Bag.stack_of(Ages.ROTTEN)
	var trip := {"zone": 0, "pickups": [], "drops": []}
	var total := 0
	var sums := {}
	var last := from
	for one: Array in found:
		if trip.pickups.size() >= limits[2] or total >= most:
			break
		var many := mini(one[3], most - total)
		trip.pickups.append({"id": one[1], "item": one[4], "many": many})
		sums[one[4]] = sums.get(one[4], 0) + many
		total += many
		last = Plot.middle_of(builds[one[1]])
	if total <= 0:
		return {}
	var best := 0
	var least := INF
	for id: int in open:
		var far := last.distance_to(Plot.middle_of(builds[id]))
		if far < least:
			best = id
			least = far
	for item: String in sums:
		trip.drops.append({"id": best, "item": item, "many": sums[item], "kind": "bin"})
	return trip


# The short note: what a shop's short of first, and where some is.

# Builds the where part names a storage by, as the nearest finished one near it.
const LANDMARKS := ["workbench", "tank", "campfire", "bbq", "pond", "bed", "swag", "help_wanted", "sign", "counter", "honesty_box", "prep_table"]
# By the garden with soil this near its middle, by a landmark this near (middle to middle), and by the road with its middle
# this far down or less.
const GARDEN_WITHIN := 4.0
const LANDMARK_WITHIN := 6.0
const ROAD_UNTIL := 4.0

# The finished landmarks, kept while the zones' index stays the same object (a build coming, going, moving or being finished
# makes it again): {Vector2i(middle / CHUNK): [[middle, id], ...]}.
static var _landmarks := {}
static var _landmarks_from: Array = []


# What a stocked zone is short of first, and where some is, or "" for the back store or a zone with no finished shop.
static func note(state: Dictionary, zone: int) -> String:
	if zone == 0:
		return ""
	if not state.zones.has(zone):
		return ""
	if Tills.in_zone(state, zone).is_empty():
		return NO_TILL
	var shops := Zones.shops_in(state, zone)
	var name: String = state.zones[zone].name
	var stuck := _only_in_a_pile(state, zone)
	if stuck != "":
		return only_in_pile(stuck)
	var given := survey(state, no_holds())
	var first := {}
	for need in needs(state, given):
		if need.zone == zone and need.tier <= 2 and (first.is_empty() or _is_noted_before(need, first)):
			first = need
	if first.is_empty():
		return ALL_IT_NEEDS % name
	var item: String = first.item
	var middle := Plot.middle_of(state.builds[shops.min()])
	var nearest := sources_for(given, first, middle, middle, 1)
	var where := where_words(state, nearest[0][0], item) if not nearest.is_empty() else _in_another_zone(state, zone, item)
	if first.kind == "menu" and first.have == 0:
		var words: Dictionary = Things.ITEMS[item]
		return NONE_HERE % [Things.ITEMS[first.dish].name, words.get("many", words.name.to_lower()), where]
	return SHORT % [name, Things.some(item, first.short), where]


# The ONLY_IN_PILE note for this item.
static func only_in_pile(item: String) -> String:
	return ONLY_IN_PILE % Things.ITEMS[item].name


# The first good (in Things.GOODS order) an open till in the zone sells that a stockpile in it holds and none of its shop
# storage does, or "".
static func _only_in_a_pile(state: Dictionary, zone: int) -> String:
	var listed := {}
	var is_all := false
	for id in _tills_in(state, zone):
		var list := Tills.list_of(state, id)
		is_all = is_all or Tills.everything_applies(state, state.builds[id], zone, list)
		for item in list.items:
			listed[item] = true
	var heaps := Zones.storage_in(state, zone).filter(func(id): return Things.is_stockpile(state.builds[id].what))
	if heaps.is_empty():
		return ""
	# Only what's in a pile is looked at, as there are hundreds of goods with the pastries.
	var piled := {}
	for id in heaps:
		for slot in state.builds[id].get("slots", []):
			if slot != null and slot.count > 0:
				piled[slot.item] = true
	for item in Things.GOODS:
		if piled.has(item) and (is_all or listed.has(item)) and Tills.stock_in(state, zone, item) == 0:
			return item
	return ""


# The colour for a note: a warning, unless the shop has all it needs.
static func ink_for(words: String) -> Color:
	return Chunky.FAINT if words.ends_with(ALL_IT_NEEDS.trim_prefix("%s")) else News.COLORS[News.WARNING]


# How many of the item are in this storage, and where it is.
static func where_words(state: Dictionary, id: int, item: String) -> String:
	var build: Dictionary = state.builds[id]
	var many := Bag.count(build.get("slots", []), item)
	match build.what:
		"pile":
			return ON_PILE % many
		"pallet":
			return ON_PALLET % many
	var name: String = Things.BUILDS[build.what].name.to_lower()
	var is_on: bool = build.what in ["shelves", "tall_shelves"] or Things.is_stockpile(build.what)
	var near := landmark(state, build)
	if near == "":
		return (ON_BACK if is_on else IN_BACK) % [many, name]
	return (ON_BY if is_on else IN_BY) % [many, name, near]


# What a build is by: "garden", the nearest finished landmark's name (a tie to the lower id), "highway", or "".
static func landmark(state: Dictionary, build: Dictionary) -> String:
	var middle := Plot.middle_of(build)
	var soil: Dictionary = state.get("soil", {})
	if not soil.is_empty():
		# A tile touching the circle has its corner no further than one tile past it.
		var low := Vector2i((middle - Vector2.ONE * (GARDEN_WITHIN + 1.0)).floor())
		var high := Vector2i((middle + Vector2.ONE * GARDEN_WITHIN).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				var cell := Vector2i(x, y)
				if soil.has(cell) and Plot.far_from(middle, Rect2i(cell, Vector2i.ONE)) <= GARDEN_WITHIN:
					return "garden"
	var chunks := _landmarks_of(state)
	var best := 0
	var least := INF
	var corner := Vector2i(((middle - Vector2.ONE * LANDMARK_WITHIN) / CHUNK).floor())
	var last := Vector2i(((middle + Vector2.ONE * LANDMARK_WITHIN) / CHUNK).floor())
	for x in range(corner.x, last.x + 1):
		for y in range(corner.y, last.y + 1):
			for one in chunks.get(Vector2i(x, y), []):
				var far: float = middle.distance_to(one[0])
				if far <= LANDMARK_WITHIN and (far < least or far == least and one[1] < best):
					least = far
					best = one[1]
	if best != 0:
		return Things.BUILDS[state.builds[best].what].name.to_lower()
	return "highway" if middle.y <= ROAD_UNTIL else ""


static func _landmarks_of(state: Dictionary) -> Dictionary:
	var index := Zones.index(state)
	if not _landmarks_from.is_empty() and is_same(_landmarks_from[0], index) and is_same(_landmarks_from[1], state.builds):
		return _landmarks
	var out := {}
	for id: int in state.builds:
		var build: Dictionary = state.builds[id]
		if build.get("left", 0) <= 0 and LANDMARKS.has(build.what):
			var middle := Plot.middle_of(build)
			out.get_or_add(Vector2i((middle / CHUNK).floor()), []).append([middle, id])
	_landmarks = out
	_landmarks_from = [index, state.builds]
	return out


# Which of a zone's needs its note names first: a menu ingredient there's none of (by dish, then item), then the rest of what
# comes first in tier 1, then tier 1's top-ups, then tier 2, each most short first.
static func _is_noted_before(a: Dictionary, b: Dictionary) -> bool:
	var one := _noted_group(a)
	var other := _noted_group(b)
	if one != other:
		return one < other
	if one == 0:
		var dish := Dishes.ALL.find(a.dish)
		var other_dish := Dishes.ALL.find(b.dish)
		if dish != other_dish:
			return dish < other_dish
	elif a.short != b.short:
		return a.short > b.short
	var first := Things.STORABLE.find(a.item)
	var second := Things.STORABLE.find(b.item)
	if first != second:
		return first < second
	return a.kind < b.kind


static func _noted_group(need: Dictionary) -> int:
	if need.kind == "menu" and need.have == 0:
		return 0
	return _group(need) + 1


# With none in the back store: how many the other zone holding the most of the item has in its storage (a tie to the lower
# id), or that there's none.
static func _in_another_zone(state: Dictionary, zone: int, item: String) -> String:
	var zones: Array = state.get("zones", {}).keys()
	zones.sort()
	var best := 0
	var most := 0
	for other: int in zones:
		if other == zone:
			continue
		var many := 0
		for id in Zones.storage_in(state, other):
			many += Bag.count(state.builds[id].get("slots", []), item)
		if many > most:
			most = many
			best = other
	return IN_SHOP % [most, state.zones[best].name] if best != 0 else NONE_SPARE
