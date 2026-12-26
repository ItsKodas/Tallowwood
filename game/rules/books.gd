class_name Books
extends RefCounted

# What came in and went out each day, and what each thing sold made, for the Money page in Y. Every PC adds it up from the
# same changes (Homestead.apply), and anyone joining gets it with the land.
#
# state.books is {today, days}: the day going on, and the last KEEPS finished ones, oldest first. A day is
# {day, sold: {item: [many, taken, cost]}, got: {kind: dollars}, spent: {kind: dollars}, wasted, eaten: [many, cost]}. taken is in
# dollars, and every cost and wasted in cents, as a share of an order rarely comes to whole dollars. cost is what the ones sold were bought for
# (StockCosts), and nothing for what was grown or gathered.
#
# Food is stock: its spending is on the day it was bought, and its cost on the day it's sold or wasted. One line, "stock",
# joins the two, so everything on a day's page adds up to the cash the day made, as on the morning card.

# With today, as many as the graph has room for.
const SHOWN := 14
const KEEPS := SHOWN - 1
# A finished day keeps the things that took the most, and the rest are put together as this.
const BEST := 60
const OTHER := "other"

const STOCK := "stock"
const SEEDS := "seeds"
const SUPPLIES := "supplies"
const WATER := "water"
const FARES := "fares"
const CARE := "care"
const WAGES := "wages"
# Only on the day an old save's opened, as it only knows what they came to.
const ORDERS := "orders"
const TOWN := "town"
const DONATIONS := "donations"
const BACK := "back"

# What each is called, in the order they're listed.
const GOT := {DONATIONS: "Donations", BACK: "Money back from orders"}
const SPENT := {WAGES: "Wages", ORDERS: "Orders", TOWN: "Town and cab fares", SEEDS: "Seeds", SUPPLIES: "Building and supplies", WATER: "Water",
	FARES: "Cab fares", CARE: "Ambulance"}
const WASTED := "Food gone to waste"
const EATEN := "Food we ate"
const ATE := "%d in all"
const NOT_USED := "Stock not used yet"
const PAID_BEFORE := "Stock already paid for"
const BOUGHT_USED := "Bought $%d, used $%d"
const MOST := 1e9


static func blank(day: int) -> Dictionary:
	return {"day": day, "sold": {}, "got": {}, "spent": {}, "wasted": 0, "eaten": [0, 0]}


# What buying some of this counts as.
static func kind_of(item: String) -> String:
	return SEEDS if item in Things.SEEDS else STOCK if is_food(item) else SUPPLIES


# Food, and what's only on its way to being it, which never goes off so Ages leaves it out.
static func is_food(item: String) -> bool:
	return Ages.is_food(item) or Pastries.is_raw(item) or item in ["wheat", "flour", Pastries.FRUIT, Pastries.RAW_MINCE]


# What an order comes to of each kind, {kind: dollars}. The delivery's shared by price, and it always adds up to what was paid.
static func split(from: String, goods: Dictionary, paid: int) -> Dictionary:
	if from == Pages.WATER:
		return {WATER: paid}
	var worth := {}
	var all := 0
	for item: String in goods:
		var price := Pages.price(from, {item: goods[item]})
		worth[kind_of(item)] = worth.get(kind_of(item), 0) + price
		all += price
	var out := {}
	var left := paid
	for kind: String in worth:
		out[kind] = left if kind == worth.keys()[-1] else roundi(paid * worth[kind] / float(maxi(all, 1)))
		left -= out[kind]
	return out


# As things happen. Each does nothing without books, as before a save's been opened.

static func _today(state: Dictionary) -> Dictionary:
	return state.get("books", {}).get("today", {})


static func sold(state: Dictionary, sale: Dictionary) -> void:
	var page := _today(state)
	if page.is_empty():
		return
	var line: Array = page.sold.get_or_add(sale.item, [0, 0, 0])
	line[0] += sale.get("many", 1)
	line[1] += sale.get("paid", 0)
	line[2] += sale.get("cost", 0)


# Money that says what it was: got or spent, {kind: dollars}. Money that says neither was counted some other way, or isn't
# part of the day.
static func moved(state: Dictionary, change: Dictionary) -> void:
	var page := _today(state)
	if page.is_empty():
		return
	for way: String in ["got", "spent"]:
		var much: Dictionary = change.get(way, {})
		for kind: String in much:
			page[way][kind] = page[way].get(kind, 0) + much[kind]
			if page[way][kind] == 0:
				page[way].erase(kind)


static func wasted(state: Dictionary, cents: int) -> void:
	var page := _today(state)
	if not page.is_empty():
		page.wasted += cents


# Something one of us ate. What was grown or found cost nothing, and it's counted all the same.
static func eaten(state: Dictionary, cents: int) -> void:
	var page := _today(state)
	if not page.is_empty():
		page.eaten = [page.eaten[0] + 1, page.eaten[1] + cents]


# The day's over: it's put with the others, and the next one starts.
static func close(state: Dictionary, report: Dictionary) -> void:
	var page := _today(state)
	if page.is_empty():
		return
	moved(state, {"spent": {WAGES: report.get("wages", 0)}})
	page.day = report.day
	page.sold = _best_of(page.sold)
	state.books.days = (state.books.days + [page]).slice(-KEEPS)
	state.books.today = blank(report.day + 1)


static func _best_of(all: Dictionary) -> Dictionary:
	if all.size() <= BEST:
		return all
	var items := all.keys().filter(func(item): return item != OTHER)
	items.sort_custom(func(a, b): return all[a][1] > all[b][1] if all[a][1] != all[b][1] else a < b)
	var out := {}
	# There may be some already (_add_line).
	var rest: Array = all.get(OTHER, [0, 0, 0]).duplicate()
	for i in items.size():
		if i < BEST - 1:
			out[items[i]] = all[items[i]]
		else:
			for n in 3:
				rest[n] += all[items[i]][n]
	out[OTHER] = rest
	return out


# For the page.

# Every day there is, oldest first, with today last.
static func pages(state: Dictionary) -> Array:
	var page := _today(state)
	return [] if page.is_empty() else state.books.days + [page]


static func came_in(page: Dictionary) -> int:
	return page.sold.values().reduce(func(sum, line): return sum + line[1], 0) + _sum(page.got)


# wages is what today's staff have cost so far, which isn't paid till the day ends.
static func went_out(page: Dictionary, wages := 0) -> int:
	return _sum(page.spent) + wages


static func profit(page: Dictionary, wages := 0) -> int:
	return came_in(page) - went_out(page, wages)


static func _sum(much: Dictionary) -> int:
	return much.values().reduce(func(sum, one): return sum + one, 0)


# [item, many, taken, cost], in dollars, for each thing sold, best profit first. The costs are rounded so they add up to what
# all of it cost, to the dollar.
static func lines(page: Dictionary) -> Array:
	var out := []
	var cents := 0
	var whole := 0
	for item: String in page.sold:
		var line: Array = page.sold[item]
		out.append([item, line[0], line[1], line[2] / 100])
		cents += line[2]
		whole += line[2] / 100
	# Whoever lost the most to rounding down gets a dollar back first.
	var by_part := out.duplicate()
	by_part.sort_custom(func(a, b): return _part(page, a) > _part(page, b) if _part(page, a) != _part(page, b) else a[0] < b[0])
	for i in roundi(cents / 100.0) - whole:
		by_part[i][3] += 1
	out.sort_custom(func(a, b): return a[2] - a[3] > b[2] - b[3] if a[2] - a[3] != b[2] - b[3] else a[2] > b[2] if a[2] != b[2] else a[0] < b[0])
	return out


static func _part(page: Dictionary, line: Array) -> int:
	return page.sold[line[0]][2] % 100


static func sales_profit(page: Dictionary) -> int:
	return lines(page).reduce(func(sum, line): return sum + line[2] - line[3], 0)


# {words, much, more, kind} for everything else that moved the money, in dollars, so with the sales it all comes to the day's profit.
# more is a few words beside it, or "". Wages aren't here for a day that isn't over.
static func others(page: Dictionary) -> Array:
	var out := []
	for kind: String in GOT:
		if page.got.get(kind, 0) != 0:
			out.append(_other(kind, GOT[kind], page.got[kind]))
	var waste := roundi(page.wasted / 100.0)
	if waste > 0:
		out.append(_other("wasted", WASTED, -waste))
	var ate := roundi(page.eaten[1] / 100.0)
	if page.eaten[0] > 0:
		out.append(_other("eaten", EATEN, -ate, ATE % page.eaten[0]))
	var bought: int = page.spent.get(STOCK, 0)
	var used: int = lines(page).reduce(func(sum, line): return sum + line[3], 0) + waste + ate
	if used != bought:
		out.append(_other(STOCK, NOT_USED if bought > used else PAID_BEFORE, used - bought, BOUGHT_USED % [bought, used]))
	for kind: String in SPENT:
		if page.spent.get(kind, 0) != 0:
			out.append(_other(kind, SPENT[kind], -page.spent[kind]))
	return out


static func _other(kind: String, words: String, much: int, more := "") -> Dictionary:
	return {"kind": kind, "words": words, "much": much, "more": more}


# Opening a save.

# One from before this starts from the day it's opened on, with what the host's counted of it so far. Nothing says what its
# goods cost.
static func fill_in(state: Dictionary, so_far: Dictionary) -> void:
	var books: Variant = state.get("books")
	var days := []
	if books is Dictionary and books.get("days") is Array:
		days = books.days.map(_mended).filter(func(page): return not page.is_empty() and page.day < state.day).slice(-KEEPS)
	var today := _mended(books.get("today")) if books is Dictionary else {}
	if today.is_empty() or today.day != state.day:
		today = _from_old(int(state.day), so_far)
	state.books = {"today": today, "days": days}


static func _from_old(day: int, so_far: Dictionary) -> Dictionary:
	var out := blank(day)
	for item: String in so_far.get("sold", {}):
		_add_line(out, item, [so_far.sold[item].many, so_far.sold[item].paid, 0])
	# More given back than spent is money that came in.
	var spent: int = so_far.get("spent", 0)
	moved({"books": {"today": out}}, {"got": {DONATIONS: so_far.get("donated", 0), BACK: maxi(-spent, 0)},
		"spent": {ORDERS: maxi(spent, 0), TOWN: so_far.get("town", 0), SUPPLIES: so_far.get("tank", 0) + so_far.get("lease", 0), CARE: so_far.get("care", 0)}})
	return out


# A day as it should be, without whatever in it isn't, or {} for one that isn't a day at all.
static func _mended(page: Variant) -> Dictionary:
	if not page is Dictionary or not page.get("day") is int:
		return {}
	var out := blank(page.day)
	if page.get("sold") is Dictionary:
		for item: Variant in page.sold:
			var line: Variant = page.sold[item]
			if item is String and line is Array and line.size() == 3 and line.all(_is_much):
				_add_line(out, item, line)
	for way: String in ["got", "spent"]:
		if page.get(way) is Dictionary:
			for kind: String in (GOT if way == "got" else SPENT.merged({STOCK: ""})):
				if _is_much(page[way].get(kind)):
					out[way][kind] = page[way][kind]
	if _is_much(page.get("wasted")):
		out.wasted = page.wasted
	if page.get("eaten") is Array and page.eaten.size() == 2 and page.eaten.all(_is_much):
		out.eaten = page.eaten.duplicate()
	return out


# What's no longer in the game goes in with the other things, so the day still comes to what it did.
static func _add_line(page: Dictionary, item: String, line: Array) -> void:
	var as_what := item if Things.ITEMS.has(item) else OTHER
	var had: Array = page.sold.get(as_what, [0, 0, 0])
	page.sold[as_what] = range(3).map(func(i): return had[i] + line[i])


static func _is_much(much: Variant) -> bool:
	return much is int and absi(much) <= MOST
