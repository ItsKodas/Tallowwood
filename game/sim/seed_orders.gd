class_name SeedOrders
extends RefCounted

# Staff ringing Dot's when seeds run low, on the host, if we've said they may (state.orders_seeds, a tick in the Farming app).
# Only while somebody here would plant them and there are tiles for them. One order of theirs is out at a time, standard, by the
# same rules as ours (Orders.order), and never for more than half of what's left after tonight's wages. If one of us cancels
# it, they leave it till tomorrow (today.no_seed_orders).

const LOOKS_EVERY := 10.0
# Days' worth of a seed: under LOW they order, up to A_WEEK of each.
const LOW := 2.0
const A_WEEK := 7.0
# With too little money, or room on the pallet, for all of it, they try a little less at a time.
const TRIES := 20

var _land: WeakRef
var _until_look := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func step(seconds: float) -> void:
	_until_look -= seconds
	var home := _home()
	# One slow look a step, whatever the crew: see Staff._planned.
	if _until_look > 0.0 or not home.state.orders_seeds or home.staff._planned:
		return
	_until_look = LOOKS_EVERY
	if home.today.get("no_seed_orders", false) or home.state.orders.values().any(is_theirs) or Orders.counted(home.state) >= Pages.MOST_ORDERS:
		return
	home.staff._planned = true
	var rates := seeds_a_day(home.state)
	var have := _have()
	if rates.keys().any(func(seed): return have.get(seed, 0) < rates[seed] * LOW):
		var goods := _affords(rates, have)
		if not goods.is_empty():
			home.orders.order("", "seeds", goods, Pages.STANDARD, true)


static func is_theirs(order: Dictionary) -> bool:
	return order.get("staff", false) == true


# {seed: how many a day} staff get through: for what's needed (Planting.needed), where there are tiles for it, or for keeping the
# fields set to that crop full, whichever's more, as what a field grows is used too.
static func seeds_a_day(state: Dictionary) -> Dictionary:
	var out := {}
	var tiles := _tiles(state)
	var needed := Planting.needed(state) if tiles.has("") else {}
	for crop: String in Things.CROPS:
		var kind: Dictionary = Things.CROPS[crop]
		var times: int = kind.get("times", 1)
		var rate := maxf(needed.get(crop, 0.0) / (kind.gives * times), float(tiles.get(crop, 0)) / (kind.days + kind.get("again", 0) * (times - 1)))
		if rate > 0.0 and Unlocks.is_item_open(state, kind.seed):
			out[kind.seed] = rate
	return out


# {crop: tiles} somebody on staff would plant with it, and under "" those for whatever's needed, whatever's in them now.
static func _tiles(state: Dictionary) -> Dictionary:
	var hands: Array = state.get("staff", {}).values().filter(func(one): return one.job in ["farmhand", "needed"])
	var out := {}
	if hands.is_empty():
		return out
	var fields := Paddocks.lookup(state)
	var zones := Zones.lookup(state)
	var planned := Planting.planned_cells(state)
	var is_worked := func(cell: Vector2i) -> bool: return hands.any(func(one): return Farmhands.works(one, Staff.works_in(state, one), cell, fields, zones))
	for cell: Vector2i in state.soil:
		if not fields.has(cell) and is_worked.call(cell):
			out[""] = out.get("", 0) + 1
	for cell: Vector2i in fields:
		if state.fields[fields[cell]].how != Paddocks.LEAVE and (state.soil.has(cell) or Planting.can_dig(state, cell, planned)) and is_worked.call(cell):
			var crop := Paddocks.crop_for(state, cell)
			out[crop] = out.get(crop, 0) + 1
	return out


# {seed: many} there are, or will be: in storage, on pallets, in staff's hands and on any order that's coming.
func _have() -> Dictionary:
	var home := _home()
	var out := Planting.seeds_in(home.state)
	for walker: Dictionary in home.staff.walkers:
		for load: Dictionary in walker.get("seeds", []):
			out[load.item] = out.get(load.item, 0) + load.many
	for order: Dictionary in home.state.orders.values():
		for item: String in order.goods:
			if item in Things.SEEDS:
				out[item] = out.get(item, 0) + order.goods[item]
	return out


# A week's worth of each on top of what there is, or as near to it as half the money and one pallet stretch to. {} for none.
func _affords(rates: Dictionary, have: Dictionary) -> Dictionary:
	var state := _home().state
	var most: int = (state.money - Staff.day_cost(state)) / 2 - Pages.fee("seeds", Pages.STANDARD)
	for i in range(TRIES, 0, -1):
		var goods := {}
		for seed: String in rates:
			var many: int = ceili(rates[seed] * A_WEEK * i / TRIES) - have.get(seed, 0)
			if many > 0:
				goods[seed] = many
		if Pages.price("seeds", goods) <= most and Pages.stacks(goods) <= Pages.STACKS:
			return goods
	return {}
