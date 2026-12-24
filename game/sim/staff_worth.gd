class_name StaffWorth
extends RefCounted

# What each person on staff makes the place a day, on the host: a share of what's paid for the work they did, less their pay.
#
# Serving earns its share as it's paid for, halved between whoever took the order and whoever brought it. Carrying goods into a shop, making food and picking crops only earn once what
# they worked on sells: until then it waits in state.unsold, {item: {step: {many, owed: {name: dollars}}}}, step being
# "carried", "made", or "within" for the work in what a dish or pastry was made from. A sale pays out as many as it sold and
# no more, and never more than was paid, so what the staff claim between them is never more than the stop sold. So carrying
# the same goods back and forth, or making food that's thrown out, earns nobody anything.
#
# On their entry in state.staff: made, what they've made today so far, changed in place as worked is, and days, what they made
# on each finished day, for the last DAYS they worked. Only that goes out to every PC, once a day, as they're paid.

# Shares of an item's price. Together they're the whole of it, and food's MADE is of what making it adds.
const SERVED := 0.25
const CARRIED := 0.2
const MADE := 0.55
const DAYS := 7
# A day with fewer hours than this (hired at bedtime, say) isn't a day of its own: it's counted with the next.
const LEAST_HOURS := 0.5
const STEPS := ["carried", "made", "within"]
const MOST := 1e6

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _state() -> Dictionary:
	return _land.get_ref().state


# What they make a day, over the days they've finished, or null before the first.
static func a_day(one: Dictionary) -> Variant:
	var days: Array = one.get("days", [])
	return null if days.is_empty() else roundi(days.reduce(func(sum, day): return sum + day, 0) / float(days.size()))


# What one of these fetches, or costs to have delivered when drivers don't buy it.
static func price_of(item: String) -> float:
	if Things.ITEMS.get(item, {}).has("price"):
		return float(Things.ITEMS[item].price)
	for business: Dictionary in Pages.BUSINESSES.values():
		if business.sells.has(item):
			return float(business.sells[item]) / Pages.PACKS.get(item, 1)
	return 0.0


# What making one plate of a dish at a prep table adds, over what goes in it, for whoever makes it.
static func made_from(dish: String) -> float:
	var recipe: Dictionary = Dishes.RECIPES.get(dish, {})
	if recipe.is_empty():
		return 0.0
	var cost := 0.0
	for item: String in recipe.takes:
		cost += price_of(item) * recipe.takes[item]
	var sells := price_of(dish)
	# Cut chips have no price of their own. Only one of us can fry them, so nobody else on staff has a share in that.
	for hot: String in Dishes.HOT:
		if Dishes.fried_from(hot) == dish:
			sells = price_of(hot)
	return maxf(sells - cost / recipe.gives, 0.0) * MADE


func picked(name: String, item: String, many: int) -> void:
	_wait(item, "made", many, {name: price_of(item) * MADE * many})


# Never more waiting than there is, so carrying the same ones in again earns nothing more.
func carried(name: String, item: String, many: int) -> void:
	var waiting: int = _state().get("unsold", {}).get(item, {}).get("carried", {}).get("many", 0)
	if waiting > 0:
		many = mini(many, _all_there(_state()).get(item, 0) - waiting)
	_wait(item, "carried", many, {name: price_of(item) * CARRIED * many})


# A lot made at a prep table, by staff or one of us, once what's in it is turned into it.
func made(name: String, dish: String, many: int) -> void:
	_wait(dish, "made", many, {name: made_from(dish) * many})


# Goods made into something else, by anyone: the picking and carrying in them now waits for that to sell. Every kitchen, fryer,
# mill and oven says so here, so it's where crops put into food are counted too.
func turned(takes: Dictionary, item: String, many: int) -> void:
	Planting.use(_land.get_ref().today, takes)
	var owed := {}
	for from: String in takes:
		var out := _take(from, takes[from])
		for name: String in out:
			owed[name] = owed.get(name, 0.0) + out[name]
	_wait(item, "within", many, owed)


# Every "sale" (Homestead.change): whoever served it, and whoever's work was in it.
func sold(sale: Dictionary) -> void:
	var paid := float(sale.paid)
	var by: String = sale.get("by", "")
	for name: String in [by, sale.get("took", by)]:
		_earn(name, paid * SERVED / 2.0)
	var owed := _take(sale.item, sale.many)
	var sum: float = owed.values().reduce(func(all, one): return all + one, 0.0)
	# Someone who put too little in an honesty box, or food that sells for less than what's in it.
	var share := minf(paid * (1.0 - SERVED) / sum, 1.0) if sum > 0.0 else 0.0
	for name: String in owed:
		_earn(name, owed[name] * share)


# Let go: nothing's waiting for them any more.
func forget(name: String) -> void:
	for steps: Dictionary in _state().get("unsold", {}).values():
		for step: Dictionary in steps.values():
			step.owed.erase(name)


# Their entry after a day they were paid this much for.
static func after_day(one: Dictionary, pay: int) -> Dictionary:
	var out := one.duplicate(true)
	var made: float = one.get("made", 0.0) - pay
	if one.get("worked", 0.0) >= LEAST_HOURS:
		out.days = (one.get("days", []) + [roundi(made)]).slice(-DAYS)
		made = 0.0
	out.made = made
	out.worked = 0.0
	return out


# At night, once what's off has gone off: nothing waits for more of an item than there still is, so what was thrown out, eaten
# or built with is never paid for by selling other ones.
func overnight() -> void:
	var state := _state()
	var unsold: Dictionary = state.get("unsold", {})
	if unsold.is_empty():
		return
	var there := _all_there(state)
	for item: String in unsold.keys():
		for step: String in unsold[item].keys():
			var one: Dictionary = unsold[item][step]
			var left: int = mini(one.many, there.get(item, 0))
			for name: String in one.owed:
				one.owed[name] *= float(left) / one.many
			one.many = left
			if left <= 0:
				unsold[item].erase(step)
		if unsold[item].is_empty():
			unsold.erase(item)


# {item: how many}: in storage, on the ground, on anyone, in a fryer, and what's in an oven as what it will be.
static func _all_there(state: Dictionary) -> Dictionary:
	var out := {}
	var rows: Array = state.builds.values().map(func(build): return build.get("slots", []))
	for person: Dictionary in state.people.values():
		rows.append_array([person.get("bar", []), person.get("pack", []), [person.get("off_hand")]])
	for row: Array in rows:
		for slot: Variant in row:
			if slot != null:
				out[slot.item] = out.get(slot.item, 0) + slot.count
	for build: Dictionary in state.builds.values():
		var tray: Dictionary = build.get("tray", {})
		if Baking.BAKES.has(tray.get("food", "")):
			var item: String = Baking.BAKES[tray.food].makes
			out[item] = out.get(item, 0) + tray.count
		var basket: Dictionary = build.get("basket", {})
		if basket.has("food"):
			out[basket.food] = out.get(basket.food, 0) + basket.get("count", 0)
	return out


func _earn(name: String, much: float) -> void:
	var one: Dictionary = _state().get("staff", {}).get(name, {})
	if not one.is_empty():
		one.made = one.get("made", 0.0) + much


# This many of the item, with this much owed to each name (staff only) once they sell.
func _wait(item: String, step: String, many: int, owed: Dictionary) -> void:
	var state := _state()
	var theirs := owed.keys().filter(func(name): return owed[name] > 0.0 and state.get("staff", {}).has(name))
	if many <= 0 or theirs.is_empty():
		return
	var one: Dictionary = state.get_or_add("unsold", {}).get_or_add(item, {}).get_or_add(step, {"many": 0, "owed": {}})
	one.many += many
	for name: String in theirs:
		one.owed[name] = one.owed.get(name, 0.0) + owed[name]


# Takes this many of the item off what's waiting, and gives {name: dollars} for them. Those staff worked on go first.
func _take(item: String, many: int) -> Dictionary:
	var out := {}
	var unsold: Dictionary = _state().get("unsold", {})
	var steps: Dictionary = unsold.get(item, {})
	for step: String in steps.keys():
		var one: Dictionary = steps[step]
		var goes := mini(many, one.many)
		var share: float = float(goes) / one.many
		for name: String in one.owed:
			var much: float = one.owed[name] * share
			out[name] = out.get(name, 0.0) + much
			one.owed[name] -= much
		one.many -= goes
		if one.many <= 0:
			steps.erase(step)
	if steps.is_empty():
		unsold.erase(item)
	return out


# As a save opens: one from before this has none of it, and whatever's not a sum of money in a damaged one goes.
static func drop_bad(state: Dictionary) -> void:
	var staff: Variant = state.get("staff", {})
	if not staff is Dictionary:
		staff = {}
	for one: Variant in staff.values():
		if not one is Dictionary:
			continue
		if one.has("made") and not _is_money(one.made):
			one.erase("made")
		if one.has("days"):
			one.days = one.days.filter(_is_money).map(func(day): return roundi(day)).slice(-DAYS) if one.days is Array else []
	var good := {}
	var unsold: Variant = state.get("unsold", {})
	for item: Variant in unsold if unsold is Dictionary else {}:
		if not item is String or not Things.ITEMS.has(item) or not unsold[item] is Dictionary:
			continue
		for step: String in STEPS:
			var one: Variant = unsold[item].get(step)
			if not one is Dictionary or not one.get("many") is int or one.many <= 0 or not one.get("owed") is Dictionary:
				continue
			var owed := {}
			for name: Variant in one.owed:
				if name is String and staff.has(name) and _is_money(one.owed[name]) and one.owed[name] > 0.0:
					owed[name] = float(one.owed[name])
			if not owed.is_empty():
				good.get_or_add(item, {})[step] = {"many": one.many, "owed": owed}
	state.unsold = good


static func _is_money(much: Variant) -> bool:
	return (much is int or much is float) and is_finite(much) and absf(much) <= MOST
