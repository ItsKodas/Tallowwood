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


# An order's come. The delivery's shared by price. Seeds are paid for on the day, and nothing's owed for them after.
func bought(from: String, goods: Dictionary, paid: int) -> void:
	# What's bought in town is never sold on.
	if from == TownTrade.FROM:
		return
	var worth := Pages.price(from, goods)
	for item: String in goods:
		if worth > 0 and not item in Things.SEEDS:
			_add(item, goods[item], paid * 100.0 * Pages.price(from, {item: goods[item]}) / worth)


# Goods made into something else: what they cost is shared evenly by all that came out.
func turned(takes: Dictionary, item: String, many: int, are_there := false) -> void:
	var cents := 0.0
	for from: String in takes:
		cents += _take(from, takes[from], are_there)
	_add(item, many, cents)


# What this many cost, in whole cents, as they're sold.
func sold(item: String, many: int, are_there := false) -> int:
	return roundi(_take(item, many, are_there))


# Food rotten, burnt or thrown out: {item: many}.
func wasted(food: Dictionary, are_there := false) -> void:
	var cents := 0.0
	for item: String in food:
		cents += _take(item, food[item], are_there)
	_waste(cents)


func _waste(cents: float) -> void:
	if roundi(cents) > 0:
		_home().change({"do": "wasted", "cents": roundi(cents)})


# At night, once what's off has gone off and the bins are empty: no more of an item carry a cost than there still are. Food that's
# gone some way nothing else heard of was wasted. Anything else was built with or used, and it was paid for on its day.
func overnight() -> void:
	var all := _all()
	var cents := 0.0
	for item: String in all.keys():
		var one: Dictionary = all[item]
		var gone: float = one.many - _count(item)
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


# Takes this many off, and gives what they cost, in cents.
func _take(item: String, many: int, are_there: bool) -> float:
	var one: Dictionary = _all().get(item, {})
	if one.is_empty() or many <= 0:
		return 0.0
	var there := maxi(_count(item) + (0 if are_there else many), 1)
	var carrying := minf(many * minf(one.many / there, 1.0), one.many)
	var cents: float = one.cents * carrying / one.many
	one.many -= carrying
	one.cents -= cents
	if one.many <= LEAST:
		_all().erase(item)
	return cents


# How many of an item there are, anywhere: stored, on the ground, on anyone, in hands, cooking, on a bench or in a bin.
func _count(item: String) -> int:
	var state := _home().state
	var out := 0
	for build: Dictionary in state.builds.values():
		out += _in_row(build.get("slots", []), item) + _in_row(build.get("rubbish", []), item)
		var tray: Dictionary = build.get("tray", {})
		# What's in an oven is counted as what it'll be.
		if Baking.BAKES.get(tray.get("food", ""), {}).get("makes", "") == item:
			out += tray.get("count", 0)
		if build.get("basket", {}).get("food", "") == item:
			out += build.basket.get("count", 0)
		if build.get("hanging", {}).get("item", "") == item:
			out += build.hanging.get("count", 0)
	for person: Dictionary in state.people.values():
		out += _in_row(person.get("bar", []), item) + _in_row(person.get("pack", []), item) + _in_row([person.get("off_hand")], item)
		out += Plates.dishes(person).count(item)
	for work: Dictionary in state.work.values():
		out += work.ready.get(item, 0)
		for job: Dictionary in work.jobs:
			out += job.many * Things.RECIPES[job.item].takes.get(item, 0)
	var staff := _home().staff
	for walker: Dictionary in staff.walkers if staff != null else []:
		out += int(walker.get("carries", "") == item)
		for load: Dictionary in walker.get("loads", []):
			if load.item == item:
				out += load.many
	return out


static func _in_row(row: Array, item: String) -> int:
	var out := 0
	for slot: Variant in row:
		if slot != null and slot.item == item:
			out += slot.count
	return out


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
