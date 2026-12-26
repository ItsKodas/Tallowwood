class_name SeedOrders
extends RefCounted

# Staff ringing Dot's when seeds run low, on the host, if we've said they may (state.orders_seeds, a tick in the Farming app).
# Only while somebody here would plant them, there are tiles for them that can be got to, and there's water for them. One order of theirs is out at a time, standard, by the
# same rules as ours (Orders.order), and never for more than half of what's left after tonight's wages. If one of us cancels
# it, they leave it till tomorrow (today.no_seed_orders).
#
# Nor do they order while a pallet of theirs still stands (Deliveries.is_staffs). What's wanted changes from day to day, so there'd
# be another each time a different seed ran low, and they'd pile up by the road. They plant from it as it stands. Once it's all
# that's keeping them from ordering (is_held_up), Farmhands put what's left on it in storage, so the farm looks after itself.

const LOOKS_EVERY := 10.0
# Days' worth of a seed: under LOW they order, up to A_WEEK of each.
const LOW := 2.0
const A_WEEK := 7.0
# With too little money, or room on the pallet, for all of it, they try a little less at a time.
const TRIES := 20

var _land: WeakRef
var _until_look := 0.0
# They'd order today, but for a pallet of theirs that's still there. As of the last look.
var is_held_up := false


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func step(seconds: float) -> void:
	_until_look -= seconds
	var home := _home()
	is_held_up = is_held_up and home.state.orders_seeds
	# One slow look a step, whatever the crew: see Staff._planned.
	if _until_look > 0.0 or not home.state.orders_seeds or home.staff._planned:
		return
	_until_look = LOOKS_EVERY
	is_held_up = false
	if home.today.get("no_seed_orders", false) or home.state.orders.values().any(is_theirs) or Orders.counted(home.state) >= Pages.MOST_ORDERS:
		return
	home.staff._planned = true
	if not _has_water(home.state):
		return
	var rates := seeds_a_day(home.state, _tiles())
	var have := _have()
	if rates.keys().any(func(seed): return have.get(seed, 0) < rates[seed] * LOW):
		var goods := _affords(rates, have)
		is_held_up = not goods.is_empty() and home.state.builds.values().any(Deliveries.is_staffs)
		if not goods.is_empty() and not is_held_up:
			home.orders.order("", "seeds", goods, Pages.STANDARD, true)


static func is_theirs(order: Dictionary) -> bool:
	return order.get("staff", false) == true


# Staff plant nothing with no water, so nothing's ordered with nowhere to fill a can.
static func _has_water(state: Dictionary) -> bool:
	return state.builds.keys().any(func(id: int) -> bool: return Water.fills_cans(state, id))


# {seed: how many a day} staff get through. tiles is _tiles. The fields set to a crop are kept full of it. What's needed on top of
# what they grow (Planting.needed) goes in the rest, the shortest first, as far as those tiles stretch.
static func seeds_a_day(state: Dictionary, tiles: Dictionary) -> Dictionary:
	var out := {}
	var wants := {}
	var needed := Planting.needed(state) if tiles.has("") else {}
	for crop: String in Things.CROPS:
		var kind: Dictionary = Things.CROPS[crop]
		if not Unlocks.is_item_open(state, kind.seed) or not Seasons.can_plant_now(state, crop):
			continue
		var rate := float(tiles.get(crop, 0)) / _days_in(crop)
		if rate > 0.0:
			out[kind.seed] = rate
		var more: float = needed.get(crop, 0.0) / (kind.gives * kind.get("times", 1)) - rate
		if more > 0.0:
			wants[crop] = more
	var free: float = tiles.get("", 0)
	var short := Planting.short(state, Planting.stock(state).crops) if not wants.is_empty() else {}
	while free > 0.0 and not wants.is_empty():
		var among := {}
		for crop: String in wants:
			if short.has(crop):
				among[crop] = short[crop]
		var next := Planting.shortest(among)
		# With none short just now, they're in the order they're listed.
		var crop: String = next if next != "" else wants.keys()[0]
		var takes := minf(wants[crop] * _days_in(crop), free)
		var seed: String = Things.CROPS[crop].seed
		out[seed] = out.get(seed, 0.0) + takes / _days_in(crop)
		free -= takes
		wants.erase(crop)
	return out


# How long one has its tile to itself, from planting to its last picking.
static func _days_in(crop: String) -> int:
	var kind: Dictionary = Things.CROPS[crop]
	return kind.days + kind.get("again", 0) * (kind.get("times", 1) - 1)


# {crop: tiles} somebody on staff would plant with it, and under "" those for whatever's needed, whatever's in them now. Not
# those walled off from the road, where staff come from.
func _tiles() -> Dictionary:
	var state := _home().state
	var hands: Array = state.get("staff", {}).values().filter(func(one): return one.job in ["farmhand", "needed"])
	var out := {}
	if hands.is_empty():
		return out
	var fields := Paddocks.lookup(state)
	var zones := Zones.lookup(state)
	var planned := Planting.planned_cells(state)
	var farm := _home().staff.farm
	var part := farm.part_at(Vector2i(Plot.SIZE.x / 2, -1))
	var is_worked := func(cell: Vector2i) -> bool:
		return farm.is_in_part(cell, part) and hands.any(func(one): return Farmhands.works(one, Staff.works_in(state, one), cell, fields, zones))
	for cell: Vector2i in state.soil:
		if not fields.has(cell) and is_worked.call(cell):
			out[""] = out.get("", 0) + 1
	for cell: Vector2i in fields:
		if state.fields[fields[cell]].how != Paddocks.LEAVE and (state.soil.has(cell) or Planting.can_dig(state, cell, planned)) and is_worked.call(cell):
			var crop := Paddocks.crop_for(state, cell)
			out[crop] = out.get(crop, 0) + 1
	return out


# {seed: many} there are, or will be: in storage, on pallets, on staff and any of us here, in storage someone's carrying, and on any
# order that's coming. Whoever's just unpacked a delivery has the seeds on them.
func _have() -> Dictionary:
	var home := _home()
	var out := Planting.seeds_in(home.state)
	for load: Dictionary in home.staff.trips.carried():
		if load.item in Things.SEEDS:
			out[load.item] = out.get(load.item, 0) + load.many
	for name: String in home.connected():
		for seed: String in Things.SEEDS:
			var many := Carry.count(home.state.people[name], seed)
			if many > 0:
				out[seed] = out.get(seed, 0) + many
	# Planting.seeds_in leaves these out, as nobody can take from them for now.
	for id: int in home.state.get("carrying", {}).values():
		for slot: Variant in home.state.builds.get(id, {}).get("slots", []):
			if slot != null and slot.item in Things.SEEDS:
				out[slot.item] = out.get(slot.item, 0) + slot.count
	for order: Dictionary in home.state.orders.values():
		for item: String in order.goods:
			if item in Things.SEEDS:
				out[item] = out.get(item, 0) + order.goods[item]
	return out


# How many more days these can go in, from tomorrow, when they'd come. Up to a week.
func _days_left(seed: String) -> int:
	var state := _home().state
	var out := 0
	while out < int(A_WEEK) and Seasons.can_plant_now(state, Garden.crop_of(seed), int(state.day) + 1 + out):
		out += 1
	return out


# A week's worth of each on top of what there is, or as near to it as half the money and one pallet stretch to. {} for none.
func _affords(rates: Dictionary, have: Dictionary) -> Dictionary:
	var state := _home().state
	var most: int = (state.money - Staff.day_cost(state)) / 2 - Pages.fee("seeds", Pages.STANDARD)
	for i in range(TRIES, 0, -1):
		var goods := {}
		for seed: String in rates:
			var many: int = ceili(rates[seed] * minf(A_WEEK, _days_left(seed)) * i / TRIES) - have.get(seed, 0)
			if many > 0:
				goods[seed] = many
		if Pages.price("seeds", goods) <= most and Pages.stacks(goods) <= Pages.STACKS:
			return goods
	return {}
