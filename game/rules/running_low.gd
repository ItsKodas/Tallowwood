class_name RunningLow
extends RefCounted

# A dish on a menu by its name that we're about to run out of, as something in it is out of season. Staff never order food, so the
# morning card names it, with a button to order from Kerr's and one to take it off the menu. Every dish looks after itself
# (Tills.dishes_now). Worked out from the state alone, by each PC for its card and by the host when a button's pressed.

const FROM := "veg"
# Fewer lots left than this is nearly out, and this many are ordered.
const LOW := 2
const ORDERS := 3
const SORTED := "That's already sorted."
const ORDER := "order"
const OFF := "off"


# {dish, item: what it's short of, has: how many of that we have or have coming, goods: {item: how many to order}}, for the one with the fewest
# lots left, or {} for none.
static func find(state: Dictionary) -> Dictionary:
	var out := {}
	var least := float(LOW)
	var have := {}
	for dish: String in listed(state):
		var takes := Dishes.takes(dish)
		var goods := {}
		var short := ""
		var lots := float(LOW)
		for item: String in takes:
			if Seasons.is_waiting(state, item) and Pages.BUSINESSES[FROM].sells.has(item):
				if have.is_empty():
					have = _have(state)
				goods[item] = takes[item] * ORDERS
				var left: float = float(have.get(item, 0)) / takes[item]
				if left < lots:
					lots = left
					short = item
		if short != "" and lots < least:
			least = lots
			out = {"dish": dish, "item": short, "has": have.get(short, 0), "goods": goods}
	return out


static func price(goods: Dictionary) -> int:
	return Pages.price(FROM, goods) + Pages.fee(FROM, Pages.STANDARD)


# {dish: [the open tills that list it by name]}
static func listed(state: Dictionary) -> Dictionary:
	var out := {}
	var zones := Zones.index(state)
	for zone: int in zones:
		if zone == 0:
			continue
		for id: int in Tills.in_zone(state, zone):
			if not Tills.is_open(state, id):
				continue
			for item: String in Tills.listed_here(state, zone, Tills.list_of(state, id)):
				if Dishes.is_dish(item):
					out.get_or_add(item, []).append(id)
	return out


# {crop: how many}: in storage, still in the ground, and on its way here.
static func _have(state: Dictionary) -> Dictionary:
	var out: Dictionary = Planting.stock(state).crops
	for soil: Variant in state.get("soil", {}).values():
		if soil is Dictionary and Garden.is_planted(soil) and not Garden.is_dead(soil):
			out[soil.what] = out.get(soil.what, 0) + Things.CROPS[soil.what].gives * maxi(soil.get("left", 1), 1)
	for order: Dictionary in state.get("orders", {}).values():
		for item: String in order.get("goods", {}):
			out[item] = out.get(item, 0) + order.goods[item]
	return out
