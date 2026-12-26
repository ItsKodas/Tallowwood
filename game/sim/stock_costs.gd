class_name StockCosts
extends RefCounted

# What the goods about the place were bought for, on the host, so the books know what each sale really made (Books).
#
# state.stock_costs is {item: {many, cents}}: how many of an item carry a cost, and what they cost altogether, delivery and all.
# What's grown, gathered or dug carries none. Making something moves the cost of what went in along to what came out. Grown and
# bought ones look the same in a crate, so each one taken is charged the average over all there are, and never more than a
# bought one was.
#
# It needs to know how many there were before some were taken, so each call says whether they're still there to be counted.
# Most are made just after they've gone.

const MOST := 1e9
# Fewer than this left carrying a cost is only what's left over from sharing.
const LEAST := 0.001

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func _all() -> Dictionary:
	return _home().state.get_or_add("stock_costs", {})


# An order's come. What was paid, delivery and all, is shared by price, or by how many there are if the shop's stopped selling
# any of it since, as it may have in an old save. Seeds are paid for on the day, and nothing's owed for them after.
func bought(from: String, goods: Dictionary, paid: int) -> void:
	# What's bought in town is never sold on.
	if from == TownTrade.FROM:
		return
	var shares := {}
	for item: String in goods:
		shares[item] = Pages.price(from, {item: goods[item]})
	if 0 in shares.values():
		shares = goods
	var all: int = shares.values().reduce(func(sum, share): return sum + share, 0)
	for item: String in goods:
		if not item in Things.SEEDS:
			_add(item, goods[item], paid * 100.0 * shares[item] / maxi(all, 1))


# Goods made into something else: what they cost is shared evenly by all that came out.
func turned(takes: Dictionary, item: String, many: int, are_there := false) -> void:
	_add(item, many, _take(takes, are_there))


# What this many cost, in whole cents, as they're sold.
func sold(item: String, many: int, are_there := false) -> int:
	return roundi(_take({item: many}, are_there))


# What one of these that's been eaten cost, in whole cents. Just after it's gone.
func eaten(item: String) -> int:
	return roundi(_take({item: 1}, false))


# Food rotten, burnt or thrown out: {item: many}.
func wasted(food: Dictionary, are_there := false) -> void:
	_waste(_take(food, are_there))


func _waste(cents: float) -> void:
	if roundi(cents) > 0:
		_home().change({"do": "wasted", "cents": roundi(cents)})


# At night, once what's off has gone off and the bins are empty: no more of an item carry a cost than there still are. Food that's
# gone some way nothing else heard of was wasted. Anything else was built with or used, and it was paid for on its day.
func overnight() -> void:
	var all := _all()
	var there := _there()
	var cents := 0.0
	for item: String in all.keys():
		var one: Dictionary = all[item]
		var gone: float = one.many - there.get(item, 0)
		if gone <= LEAST:
			continue
		var part: float = one.cents * minf(gone / one.many, 1.0)
		if Books.is_food(item):
			cents += part
		one.many -= gone
		one.cents -= part
		if one.many <= LEAST:
			all.erase(item)
	_waste(cents)


func _add(item: String, many: int, cents: float) -> void:
	if many <= 0 or cents <= 0.0:
		return
	var one: Dictionary = _all().get_or_add(item, {"many": 0.0, "cents": 0.0})
	one.many += many
	one.cents += cents


# Takes these off, {item: many}, and gives what they cost altogether, in cents.
func _take(goods: Dictionary, are_there: bool) -> float:
	var all := _all()
	var costly := goods.keys().filter(func(item): return all.has(item) and goods[item] > 0)
	if costly.is_empty():
		return 0.0
	var there := _there()
	var cents := 0.0
	for item: String in costly:
		var one: Dictionary = all[item]
		var many: int = goods[item]
		var carrying := minf(many * minf(one.many / maxi(there.get(item, 0) + (0 if are_there else many), 1), 1.0), one.many)
		var part: float = one.cents * carrying / one.many
		one.many -= carrying
		one.cents -= part
		cents += part
		if one.many <= LEAST:
			all.erase(item)
	return cents


# {item: how many} of everything there is, anywhere: stored, on the ground, on anyone, in hands, cooking, on a bench or in a bin.
func _there() -> Dictionary:
	var state := _home().state
	var out := {}
	for build: Dictionary in state.builds.values():
		_add_row(out, build.get("slots", []))
		_add_row(out, build.get("rubbish", []))
		# What's in an oven is counted as what it'll be.
		if build.has("tray"):
			_add_some(out, Baking.BAKES.get(build.tray.get("food", ""), {}).get("makes", ""), build.tray.get("count", 0))
		if build.has("basket"):
			_add_some(out, build.basket.get("food", ""), build.basket.get("count", 0))
		if build.has("hanging"):
			_add_some(out, build.hanging.get("item", ""), build.hanging.get("count", 0))
	for present: Dictionary in Christmas.of(state).get("presents", {}).values():
		_add_row(out, [present.slot])
	for person: Dictionary in state.people.values():
		_add_row(out, person.get("bar", []))
		_add_row(out, person.get("pack", []))
		_add_row(out, [person.get("off_hand")])
		for dish: String in Plates.dishes(person):
			_add_some(out, dish, 1)
	for work: Dictionary in state.work.values():
		for item: String in work.ready:
			_add_some(out, item, work.ready[item])
		for job: Dictionary in work.jobs:
			for item: String in Things.RECIPES[job.item].takes:
				_add_some(out, item, job.many * Things.RECIPES[job.item].takes[item])
	var staff := _home().staff
	for walker: Dictionary in staff.walkers if staff != null else []:
		_add_some(out, walker.get("carries", ""), 1)
		for load: Dictionary in walker.get("loads", []):
			_add_some(out, load.item, load.many)
	return out


static func _add_row(out: Dictionary, row: Array) -> void:
	for slot: Variant in row:
		if slot != null:
			out[slot.item] = out.get(slot.item, 0) + slot.count


static func _add_some(out: Dictionary, item: String, many: int) -> void:
	out[item] = out.get(item, 0) + many


# As a save opens. One from before this has none, so what's on its shelves counts as free.
static func drop_bad(state: Dictionary) -> void:
	var good := {}
	var all: Variant = state.get("stock_costs", {})
	for item: Variant in all if all is Dictionary else {}:
		var one: Variant = all[item]
		if item is String and Things.ITEMS.has(item) and one is Dictionary and _is_some(one.get("many")) and _is_some(one.get("cents")):
			good[item] = {"many": float(one.many), "cents": float(one.cents)}
	state.stock_costs = good


static func _is_some(much: Variant) -> bool:
	return (much is int or much is float) and is_finite(much) and much > 0.0 and much <= MOST
