class_name RunningLow
extends RefCounted

# What the menus are about to run out of that can't be planted for a while. Staff never order food, so the morning card says so, with one
# order from Kerr's for all of it, and Leave it, which keeps quiet about those dishes till the season's over. A dish nobody orders for comes
# off the menu by itself when it's gone (Tills.is_on), and goes back on when there's more, so nothing here ever changes a menu.
# Wheat's in it for a bakery, which goes by the flour it's been using. Worked out from the state alone, by each PC for its card and by the
# host when a button's pressed.

const FROM := "veg"
# Nearly out is fewer lots left than this, or than go in DAYS_LEFT days if that's more.
const LOW := 2
const DAYS_LEFT := 1.5
# An order's enough for this many days, going by the last few, and never fewer lots than LOTS.
const DAYS := 4
const LOTS := 3
const LOOKS_BACK := 3
# What stands for everything baked, among the dishes.
const BAKING := "flour"
const SORTED := "That's already sorted."
const ORDER := "order"
const LEAVE := "leave"


# {dishes: what's nearly out, BAKING for a bakery, items: what they're short of, are_out: whether there's none left for any of them, goods: {item: how
# many to order}, price, makes: about what's made from it sells for}, or {} with nothing nearly out.
static func find(state: Dictionary) -> Dictionary:
	var lots := {}
	var have := {}
	var a_day := _sold_a_day(state)
	var dishes := listed(state).keys()
	if a_day.has(BAKING):
		dishes.append(BAKING)
	var left := {}
	for dish: String in dishes:
		var short := _waiting(state, dish)
		if short.is_empty() or is_left(state, dish):
			continue
		if have.is_empty():
			have = _have(state)
		var fewest := INF
		for item: String in short:
			fewest = minf(fewest, float(have.get(item, 0)) / short[item])
		var uses: float = a_day.get(dish, 0.0)
		if fewest < maxf(LOW, uses * DAYS_LEFT):
			left[dish] = fewest
			lots[dish] = maxi(LOTS, ceili(uses * DAYS - fewest))
	if lots.is_empty():
		return {}
	while Pages.stacks(_goods(state, lots, left, have)) > Pages.STACKS:
		var most: String = lots.keys().reduce(func(a, b): return b if lots[b] > lots[a] else a)
		lots[most] -= 1
	var items := []
	var makes := 0.0
	for dish: String in lots:
		for item: String in _waiting(state, dish):
			var says := "wheat" if item == BAKING else item
			if not says in items and float(have.get(item, 0)) / _waiting(state, dish)[item] < maxf(LOW, a_day.get(dish, 0.0) * DAYS_LEFT):
				items.append(says)
		makes += lots[dish] * _worth(state, dish)
	var goods := _goods(state, lots, left, have)
	return {"dishes": lots.keys(), "items": items, "are_out": left.values().all(func(many: float) -> bool: return many < 1.0), "goods": goods,
		"price": Pages.price(FROM, goods) + Pages.fee(FROM, Pages.STANDARD), "makes": roundi(makes)}


# {dish: [the open tills that list it by name, or are left with nothing by Every dish]}
static func listed(state: Dictionary) -> Dictionary:
	var out := {}
	var zones := Zones.index(state)
	for zone: int in zones:
		if zone == 0:
			continue
		for id: int in Tills.in_zone(state, zone):
			if not Tills.is_open(state, id):
				continue
			var list := Tills.list_of(state, id)
			var items := Tills.listed_here(state, zone, list)
			# Every dish looks after itself, till there's nothing left that it can sell.
			if Tills.every_dish_applies(state, state.builds[id], zone, list) and Tills.dishes_now(state, zone).is_empty():
				items = items + Tills.dishes_kept(state, zone)
			for item: String in items:
				if Dishes.is_dish(item):
					out.get_or_add(item, []).append(id)
	return out


# Whether we've been told to leave it this season.
static func is_left(state: Dictionary, dish: String) -> bool:
	return state.get("left_out", {}).get(dish, 0) == _season(state)


# On every PC, once someone's said to leave them.
static func leave(state: Dictionary, dishes: Array) -> void:
	var out: Dictionary = state.get_or_add("left_out", {})
	for dish: String in dishes:
		out[dish] = _season(state)


# As a save opens.
static func drop_bad(state: Dictionary) -> void:
	var out: Variant = state.get("left_out")
	state.left_out = {}
	if out is Dictionary:
		for dish: Variant in out:
			if dish is String and (Dishes.is_dish(dish) or dish == BAKING) and out[dish] is int:
				state.left_out[dish] = out[dish]


# Which season this is, counting from the first there was, from 1.
static func _season(state: Dictionary) -> int:
	return floori((int(state.day) - 1) / float(Seasons.LONG)) + 1


# {item: how many a lot takes}, of what goes in it that can't be planted now and Kerr's has.
static func _waiting(state: Dictionary, dish: String) -> Dictionary:
	var out := {}
	if dish == BAKING:
		if Seasons.is_waiting(state, "wheat"):
			out[BAKING] = 1
		return out
	var takes := Dishes.takes(dish)
	for item: String in takes:
		if Seasons.is_waiting(state, item) and Pages.BUSINESSES[FROM].sells.has(item):
			out[item] = takes[item]
	return out


# What it takes to make lots more than are left of each, less what we have, {item: how many}.
static func _goods(state: Dictionary, lots: Dictionary, left: Dictionary, have: Dictionary) -> Dictionary:
	var out := {}
	for dish: String in lots:
		var takes := _waiting(state, dish)
		for item: String in takes:
			out[item] = out.get(item, 0) + takes[item] * (floori(left[dish]) + lots[dish])
	for item: String in out.keys():
		out[item] -= have.get(item, 0)
		if out[item] <= 0:
			out.erase(item)
	return out


# {dish: lots a day}, over the last few days, and BAKING for the bags of flour in what was baked here, if anything was.
static func _sold_a_day(state: Dictionary) -> Dictionary:
	var out := {}
	var pages: Array = Books.pages(state).slice(0, -1).slice(-LOOKS_BACK)
	for page: Dictionary in pages:
		for item: String in page.sold:
			var many: float = page.sold[item][0] / float(pages.size())
			if Dishes.is_dish(item) and not Pastries.is_pastry(item):
				out[item] = out.get(item, 0.0) + many / Dishes.gives(item)
			elif _is_baked(state, item):
				out[BAKING] = out.get(BAKING, 0.0) + many * _flour_in(item)
	return out


# Bread comes from Kerr's too, so it's only ours with an oven about.
static func _is_baked(state: Dictionary, item: String) -> bool:
	return Baking.is_home(item) and state.builds.values().any(func(build: Dictionary) -> bool: return build.what == "oven" and build.left <= 0)


# How much of a bag of flour is in one of them.
static func _flour_in(item: String) -> float:
	if Pastries.is_pastry(item):
		return Pastries.DOUGHS[Pastries.BUTTER].flour / float(Baking.BAKES[Pastries.raw_of(item)].gives)
	if item == Pastries.MINCE:
		return Pastries.DOUGHS[Pastries.BUTTER].flour / float(Pastries.MINCE_TRAY)
	return Baking.BAKES[BAKING].needs / float(Baking.BAKES[BAKING].gives)


# About what a lot sells for. A bag of flour's worth is what the baking's been fetching.
static func _worth(state: Dictionary, dish: String) -> float:
	if dish != BAKING:
		return Dishes.gives(dish) * Dishes.price(dish)
	var bags := 0.0
	var paid := 0.0
	for page: Dictionary in Books.pages(state).slice(0, -1).slice(-LOOKS_BACK):
		for item: String in page.sold:
			if _is_baked(state, item):
				bags += page.sold[item][0] * _flour_in(item)
				paid += page.sold[item][1]
	return paid / bags if bags > 0.0 else 0.0


# {item: how many}: anywhere at the stop or on anyone here, made up, still in the ground, and on its way here.
static func _have(state: Dictionary) -> Dictionary:
	var out := Discovered.held(state, true)
	for soil: Variant in state.get("soil", {}).values():
		if soil is Dictionary and Garden.is_planted(soil) and not Garden.is_dead(soil):
			out[soil.what] = out.get(soil.what, 0) + Things.CROPS[soil.what].gives * maxi(soil.get("left", 1), 1)
	for order: Dictionary in state.get("orders", {}).values():
		for item: String in order.get("goods", {}):
			out[item] = out.get(item, 0) + order.goods[item]
	# What's made already is as good as what it's made from.
	for dish: String in Dishes.ALL + Dishes.CUT:
		if out.get(dish, 0) > 0:
			var takes := Dishes.takes(dish)
			for item: String in takes:
				out[item] = out.get(item, 0) + floori(out[dish] / float(Dishes.gives(dish))) * takes[item]
	out[BAKING] = out.get(BAKING, 0) + floori(out.get("wheat", 0) / float(Baking.MILL_TAKES.wheat))
	return out
