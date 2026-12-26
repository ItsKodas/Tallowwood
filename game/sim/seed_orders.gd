class_name SeedOrders
extends RefCounted

# Which seeds are running low, on the host, and staff ringing Dot's for them if we've said they may (state.orders_seeds, a tick in
# the Farming app). Otherwise what's low is said in state.seeds_low, {seed: {have, soon, week}}, and the phone tells everyone: see
# PhoneAlerts and SeedList. soon is how many are wanted by the end of tomorrow, and week over the week. For what staff plant that's from
# how many they get through a day. For fields with crops of their own that nobody on staff looks after, which we plant ourselves, it's
# from when each tile's next empty. Once one of us orders from the list, nothing that was on it comes back till morning
# (today.seeds_left), or till that order's cancelled.
#
# Staff order only while somebody here would plant them, there are tiles for them that can be got to, and there's water for them. One order of theirs is out at a time, standard, by the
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
# With too little money, or room on the pallet, for all of it, a little less is tried at a time.
const TRIES := 20
const ORDERED := "Somebody's just ordered seeds. Ring Dot's from Delivery for more."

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
	if _until_look > 0.0 or home.staff._planned:
		return
	_until_look = LOOKS_EVERY
	is_held_up = false
	home.staff._planned = _look(true) or home.staff._planned


# Works out what's low, and has staff order it if they may. Whether it was a slow look.
func _look(can_order: bool) -> bool:
	var home := _home()
	var hands := _hands(home.state)
	if hands.is_empty() and home.state.get("fields", {}).is_empty():
		_say({})
		return false
	var tiles := _tiles(hands)
	var rates := seeds_a_day(home.state, tiles.theirs) if _has_water(home.state) else {}
	var have := _have()
	var wants: Dictionary = tiles.ours
	if home.state.orders_seeds and not hands.is_empty() and not home.today.get("no_seed_orders", false):
		if can_order:
			_order_theirs(rates, have)
			# With what they've just ordered.
			have = _have()
	else:
		for seed: String in rates:
			var one: Dictionary = wants.get_or_add(seed, {"soon": 0.0, "week": 0.0})
			one.soon += rates[seed] * LOW
			one.week += rates[seed] * minf(A_WEEK, _days_left(seed))
	_say(_low(wants, have))
	return true


# A new day: said with the morning, so nobody's told about yesterday's.
func morning() -> void:
	_look(false)


# Looks again straight away.
func look_soon() -> void:
	_until_look = 0.0


func _say(low: Dictionary) -> void:
	if low != _home().state.get("seeds_low", {}):
		_home().change({"do": "seeds_low", "low": low})


# Those there aren't enough of till the end of tomorrow, that there's still time to plant.
func _low(wants: Dictionary, have: Dictionary) -> Dictionary:
	var left: Dictionary = _home().today.get("seeds_left", {})
	var out := {}
	for seed: String in wants:
		var one := {"have": have.get(seed, 0), "soon": ceili(wants[seed].soon), "week": wants[seed].week}
		if not left.has(seed) and one.have < one.soon and week_of(one) > 0:
			out[seed] = one
	return out


# One of us ordering from the list: goods is {seed: many}. What was left off it is left for the day too.
func order_list(name: String, goods: Dictionary, way: String) -> String:
	var home := _home()
	if goods.is_empty() or not way in [Pages.STANDARD, Pages.EXPRESS] or not goods.keys().all(func(seed): return seed in Things.SEEDS):
		return Homestead.NONSENSE
	# What's on its way may have changed since it last looked.
	_look(false)
	var low: Dictionary = home.state.get("seeds_low", {})
	# A friend got in first.
	if not goods.keys().any(func(seed): return low.has(seed)):
		return ORDERED
	var why := home.orders.order(name, "seeds", goods, way)
	if why == "":
		home.today.seeds_left = home.today.get("seeds_left", {}).merged(_named(low))
		_say({})
	return why


static func _named(low: Dictionary) -> Dictionary:
	var out := {}
	for seed: String in low:
		out[seed] = true
	return out


# An order of seeds has been cancelled, so they may be low again.
func called_off(goods: Dictionary) -> void:
	if goods.keys().any(func(seed): return _home().today.get("seeds_left", {}).has(seed)):
		_home().today.erase("seeds_left")
	look_soon()


# As a save opens.
static func drop_bad_today(today: Dictionary) -> void:
	if not today.get("seeds_left", {}) is Dictionary:
		today.erase("seeds_left")


static func drop_bad(state: Dictionary) -> void:
	var low: Variant = state.get("seeds_low")
	state.seeds_low = {}
	for seed: Variant in low if low is Dictionary else {}:
		var one: Variant = low[seed]
		if seed is String and seed in Things.SEEDS and one is Dictionary and one.get("have") is int and one.get("soon") is int and one.get("week") is float and is_finite(one.week):
			state.seeds_low[seed] = {"have": one.have, "soon": one.soon, "week": one.week}


# How many to get, for a week's worth in all, or so many TRIES of it.
static func week_of(one: Dictionary, share := TRIES) -> int:
	return ceili(one.week * share / TRIES) - one.have


# {seed: many} to order for what's low: a week's worth of each on top of what there is, or as near to it as most dollars and one
# pallet stretch to. {} for none.
static func suggest(low: Dictionary, most: int) -> Dictionary:
	for i in range(TRIES, 0, -1):
		var goods := {}
		for seed: String in low:
			var many := week_of(low[seed], i)
			if many > 0:
				goods[seed] = many
		if Pages.price("seeds", goods) <= most and Pages.stacks(goods) <= Pages.STACKS:
			return goods
	return {}


func _order_theirs(rates: Dictionary, have: Dictionary) -> void:
	var home := _home()
	if home.state.orders.values().any(is_theirs) or Orders.counted(home.state) >= Pages.MOST_ORDERS:
		return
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


# Whoever on staff plants.
static func _hands(state: Dictionary) -> Array:
	return state.get("staff", {}).values().filter(func(one): return one.job in ["farmhand", "needed"])


# {theirs, ours}. theirs is {crop: tiles} somebody on staff would plant with it, and under "" those for whatever's needed, whatever's
# in them now. Not those walled off from the road, where staff come from. ours is {seed: {soon, week}} for the fields with crops of
# their own that staff don't work: see _wanted.
func _tiles(hands: Array) -> Dictionary:
	var state := _home().state
	var out := {}
	var ours := {}
	var fields := Paddocks.lookup(state)
	var zones := Zones.lookup(state)
	var planned := Planting.planned_cells(state)
	var farm := _home().staff.farm
	var part := farm.part_at(Vector2i(Plot.SIZE.x / 2, -1))
	var is_worked := func(cell: Vector2i) -> bool:
		return not hands.is_empty() and farm.is_in_part(cell, part) and hands.any(func(one): return Farmhands.works(one, Staff.works_in(state, one), cell, fields, zones))
	for cell: Vector2i in state.soil if not hands.is_empty() else {}:
		if not fields.has(cell) and is_worked.call(cell):
			out[""] = out.get("", 0) + 1
	for cell: Vector2i in fields:
		if state.fields[fields[cell]].how != Paddocks.LEAVE and (state.soil.has(cell) or Planting.can_dig(state, cell, planned)):
			var crop := Paddocks.crop_for(state, cell)
			if is_worked.call(cell):
				out[crop] = out.get(crop, 0) + 1
			elif crop != "":
				var on := _next_empty(state, state.soil.get(cell, {}))
				var days: Dictionary = ours.get_or_add(crop, {})
				days[on] = days.get(on, 0) + 1
	return {"theirs": out, "ours": _wanted(state, ours)}


# The day a tile's next empty: today, or once what's in it has had its last picking.
static func _next_empty(state: Dictionary, soil: Dictionary) -> int:
	if soil.get("what", "") == "" or Garden.is_dead(soil):
		return int(state.day)
	return maxi(soil.ready, int(state.day)) + Things.CROPS[soil.what].get("again", 0) * maxi(soil.left - 1, 0)


# {seed: {soon, week}} for tiles as {crop: {the day they're next empty: how many}}. Each wants one that day, and again each time that
# one's done, while they can still go in. An order can't be here before tomorrow.
static func _wanted(state: Dictionary, tiles: Dictionary) -> Dictionary:
	var today := int(state.day)
	var out := {}
	for crop: String in tiles:
		var seed: String = Things.CROPS[crop].seed
		if not Unlocks.is_item_open(state, seed):
			continue
		var one: Dictionary = out.get_or_add(seed, {"soon": 0.0, "week": 0.0})
		for empty: int in tiles[crop]:
			var many: int = tiles[crop][empty]
			if empty < today + LOW and Seasons.can_plant_now(state, crop, empty):
				one.soon += many
			var next := maxi(empty, today + 1)
			while next < today + A_WEEK:
				if Seasons.can_plant_now(state, crop, next):
					one.week += many
				next += _days_in(crop)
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


# A week's worth, for no more than half of what's left after tonight's wages.
func _affords(rates: Dictionary, have: Dictionary) -> Dictionary:
	var state := _home().state
	var wants := {}
	for seed: String in rates:
		wants[seed] = {"have": have.get(seed, 0), "week": rates[seed] * minf(A_WEEK, _days_left(seed))}
	return suggest(wants, (state.money - Staff.day_cost(state)) / 2 - Pages.fee("seeds", Pages.STANDARD))
