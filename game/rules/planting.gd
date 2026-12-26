class_name Planting
extends RefCounted

# What's worth planting: how much of each crop the place gets through a day, how much there is, and what's short. Only what's in
# state is read, so the Farming app says the same on every PC. Farmhands does the planting and SeedOrders the ordering.
# state.used_up is how much of each crop went out on each of the last DAYS days, oldest first, sold as it was or put into food:
# [{crop: many}]. Only the host counts today's, in today.used_up.

const DAYS := 3
# Enough is wanted for the days a crop takes to grow, and this many more.
const SPARE_DAYS := 2
# What a till that names a crop is taken to sell of it a day, at the least.
const RAW_LOT := 5

# The tiles something's built on, kept while the zones' index stays the same object, as Staff's _sign is.
static var _built := {}
static var _built_from: Variant = null


# Counts what's gone out today: sold as it was, or put into food. Only crops are.
static func use(today: Dictionary, goods: Dictionary) -> void:
	for item: String in goods:
		if Things.CROPS.has(item) and goods[item] > 0:
			var used: Dictionary = today.get_or_add("used_up", {})
			used[item] = used.get(item, 0) + goods[item]


# In the morning, on every PC: yesterday's goes on the end, and the oldest goes.
static func day_over(state: Dictionary, used: Dictionary) -> void:
	state.used_up = (state.get("used_up", []) + [used]).slice(-DAYS)


# As a save opens: whatever isn't a count of a crop goes.
static func drop_bad(state: Dictionary, today: Dictionary) -> void:
	var days: Variant = state.get("used_up")
	state.used_up = days.slice(-DAYS).map(_only_counts) if days is Array else []
	today.used_up = _only_counts(today.get("used_up"))


static func _only_counts(used: Variant) -> Dictionary:
	var out := {}
	for crop: Variant in used if used is Dictionary else {}:
		if crop is String and Things.CROPS.has(crop) and used[crop] is int and used[crop] > 0:
			out[crop] = used[crop]
	return out


# {crop: how many a day are wanted}, for each that's wanted at all: the average of the last few days, and never less than what
# the open tills ask for (least). They're not whole numbers. Only crops whose seeds we can get, and that can go in now.
static func needed(state: Dictionary) -> Dictionary:
	var out := {}
	var days: Array = state.get("used_up", [])
	for used: Dictionary in days:
		for crop: String in used:
			out[crop] = out.get(crop, 0.0) + float(used[crop]) / days.size()
	var at_least := least(state)
	for crop: String in at_least:
		out[crop] = maxf(out.get(crop, 0.0), at_least[crop])
	for crop: String in out.keys():
		if not Unlocks.is_item_open(state, Things.CROPS[crop].seed) or not Seasons.can_plant_now(state, crop):
			out.erase(crop)
	return out


# {crop: many}: what a lot a day of everything on an open menu, or named on an open till's list, takes. So running out never
# makes staff give up on it. Everything here and Every pastry name nothing, so they only go by what's really used: planting more
# of whatever happens to be on a shelf would waste seeds on what nobody buys.
static func least(state: Dictionary) -> Dictionary:
	var named := {}
	for zone: int in Zones.index(state):
		if zone == 0:
			continue
		for id: int in Tills.in_zone(state, zone):
			if not Tills.is_open(state, id):
				continue
			var list := Tills.list_of(state, id)
			# Nor for a dish we've been told to let run out, once it has.
			var items := Tills.listed_here(state, zone, list)
			if items.any(func(item: String) -> bool: return RunningLow.is_left(state, item)):
				var on := Tills.still_on(state, items)
				items = items.filter(func(item: String) -> bool: return item in on or not RunningLow.is_left(state, item))
			if Tills.every_dish_applies(state, state.builds[id], zone, list):
				items = items + Tills.dishes_now(state, zone)
			for item: String in items:
				named[item] = true
	var out := {}
	for item: String in named:
		var lot := _lot(state, item)
		for crop: String in lot:
			out[crop] = out.get(crop, 0) + lot[crop]
	return out


# {crop: many} for one lot of something: a dish's, with cut chips followed back to potatoes, or RAW_LOT of a crop. What's baked
# or milled counts only where there's an oven and a mill, back to the wheat, as otherwise it isn't made here.
static func _lot(state: Dictionary, item: String) -> Dictionary:
	if Things.CROPS.has(item):
		return {item: RAW_LOT}
	var takes := {}
	if Dishes.is_dish(item):
		takes = Dishes.takes(item)
	elif not _has(state, "hand_mill"):
		return {}
	elif item == "flour":
		takes = Baking.MILL_TAKES
	elif not _has(state, "oven"):
		return {}
	elif item == "loaves":
		takes = _with_wheat(Baking.BAKES.flour.needs)
	elif item == Pastries.MINCE:
		takes = _with_wheat(Pastries.DOUGHS[Pastries.BUTTER].flour)
	elif Pastries.is_baked(item):
		var parts := Pastries.parts_of(item)
		var dough := "plain_dough" if parts.plain else Pastries.BUTTER
		takes = _with_wheat(Pastries.DOUGHS[dough].flour).merged(Pastries.takes(parts.shape, parts.fillings, dough))
	var out := {}
	for one: String in takes:
		if Things.CROPS.has(one):
			out[one] = takes[one]
	return out


static func _with_wheat(flour: int) -> Dictionary:
	return {"wheat": flour * Baking.MILL_TAKES.wheat / Baking.MILL_GIVES.flour}


static func _has(state: Dictionary, what: String) -> bool:
	return state.builds.values().any(func(build): return build.what == what and build.get("left", 0) <= 0)


# {seed item: how many}, in every finished storage and on pallets and piles, wherever staff can take them from.
static func seeds_in(state: Dictionary) -> Dictionary:
	var out := {}
	var stores: Dictionary = stock(state).seeds
	for id: int in stores:
		for seed: String in stores[id]:
			out[seed] = out.get(seed, 0) + stores[id][seed]
	return out


# {crops: {crop: many}, seeds: {id: {seed: many}}}: what's in all the finished storage, and on the ground, in one look. Storage
# someone's carrying is left out of seeds, as nothing can be taken from it.
static func stock(state: Dictionary) -> Dictionary:
	var crops := {}
	var seeds := {}
	for zone: Dictionary in Zones.index(state).values():
		for id: int in zone.storage + zone.loose:
			var build: Dictionary = state.builds[id]
			if build.get("left", 0) > 0:
				continue
			for slot: Variant in build.get("slots", []):
				if slot == null:
					continue
				var item: String = slot.item
				if Things.CROPS.has(item):
					crops[item] = crops.get(item, 0) + slot.count
				elif item in Things.SEEDS and Homestead.carried_by(state, id) == "":
					var here: Dictionary = seeds.get_or_add(id, {})
					here[item] = here.get(item, 0) + slot.count
	return {"crops": crops, "seeds": seeds}


# How many days ahead a crop's planted for: as long as it takes to grow and a little over, but never more than gets used before
# it goes off, wherever it keeps longest.
static func days_ahead(crop: String) -> int:
	var ahead: int = Things.CROPS[crop].days + SPARE_DAYS
	var lives: Dictionary = Ages.LIVES.get(crop, {})
	return mini(ahead, int(lives.values().max() / 24.0)) if not lives.is_empty() else ahead


# How many a plant that's ready on this day, with this many pickings left, gives up to and on the day until.
static func gives_by(crop: String, ready: int, left: int, until: int) -> int:
	if ready > until:
		return 0
	var kind: Dictionary = Things.CROPS[crop]
	var pickings := 1 if left <= 1 else mini(left, 1 + (until - ready) / int(kind.again))
	return pickings * int(kind.gives)


# The same, for one planted today.
static func gives_in_time(crop: String, day: int) -> int:
	var kind: Dictionary = Things.CROPS[crop]
	return maxi(gives_by(crop, day + kind.days, kind.get("times", 1), day + days_ahead(crop)), kind.gives)


# {crop: {need, lacks}} for each that's short: how many it takes till one planted now is ready, and how many of those there won't
# be, with crops ({crop: many}) in storage and what's growing.
static func short(state: Dictionary, crops: Dictionary) -> Dictionary:
	var day: int = state.day
	var need := {}
	var wants := needed(state)
	for crop: String in wants:
		need[crop] = wants[crop] * days_ahead(crop)
	var lacks := need.duplicate()
	for crop: String in crops:
		if lacks.has(crop):
			lacks[crop] -= crops[crop]
	for soil: Dictionary in state.soil.values():
		if lacks.has(soil.what) and not Garden.is_dead(soil):
			lacks[soil.what] -= gives_by(soil.what, maxi(soil.ready, day), soil.left, day + days_ahead(soil.what))
	var out := {}
	for crop: String in need:
		if lacks[crop] > 0.001:
			out[crop] = {"need": need[crop], "lacks": lacks[crop]}
	return out


# The one that's shortest for its need of these, {crop: {need, lacks}}, or "" with nothing short.
static func shortest(among: Dictionary) -> String:
	var out := ""
	var most := 0.0
	for crop: String in among:
		var share: float = among[crop].lacks / among[crop].need
		if share > most:
			out = crop
			most = share
	return out


# Whether staff could dig this tile, for a field: untouched land, or soil that's gone back to it. It's Farming.why_not_till, but
# quick enough for hundreds of tiles, and long grass is fine, as they cut it: a fifth of the land's under it, and it grows back
# on whatever isn't dug. Nothing else wild is. planned is planned_cells.
static func can_dig(state: Dictionary, cell: Vector2i, planned: Dictionary) -> bool:
	return Plot.is_land(cell) and state.wild.get(cell, "grass") == "grass" and not state.floors.has(cell) and not planned.has(cell) and not _built_cells(state).has(cell)


# {cell: true} for everywhere a piece or a build is planned, or a planned move is or lands.
static func planned_cells(state: Dictionary) -> Dictionary:
	var out := {}
	for at: Vector2i in state.plans:
		if Edges.is_cell(at):
			out[Edges.cell_of(at)] = true
	for want: Dictionary in state.wanted.values():
		if not Tops.rides(want):
			for cell: Vector2i in Plot.cells_of(want):
				out[cell] = true
	var held := Shifts.holds(state)
	if not held.is_empty():
		out.merge(held.busy.cells)
		out.merge(held.landed.cells)
	return out


static func _built_cells(state: Dictionary) -> Dictionary:
	var index := Zones.index(state)
	if not is_same(_built_from, index):
		_built_from = index
		_built = {}
		for build: Dictionary in state.builds.values():
			if not Tops.rides(build):
				for cell: Vector2i in Plot.cells_of(build):
					_built[cell] = true
	return _built
