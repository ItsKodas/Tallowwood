class_name TownTrade
extends RefCounted

# Buying in Tallowwood, on the host. Lorna's displays always have what they show. Bert's six hold what's in state.town.shown,
# and a find, once bought, is gone for good. Small things go in your bag. Big ones, and any you'd rather not carry, go on
# tomorrow's free town pallet: one order from "town" a day, which the phone never shows, counts or cancels.
#
# state.town is {shown, since, found, changes_on, trips, told}:
#   shown: what's on each of Bert's displays, by slot, or "" for one sold until his shelves next change.
#   since: the day each slot's item went on show.
#   found: {item: {by, day}} for each find that's been bought, by whom and on what day.
#   changes_on: the day a couple of Bert's shelves next change.
#   trips: {name: {carried: [items], coming: [items]}}: what each of us bought in town today, brought home or on the pallet.
#   told: whether the morning card has said there's a town to go to.

const NOT_IN_TOWN := "You're not in town."
const SHUT := "%s is shut. Opens at 9."
const SOLD := "Someone's just bought that."
const FULL := "No room in your bag. Put it on tomorrow's town pallet?"
const PALLET_FULL := "That's tomorrow's town pallet full. Come back another day."
# Where town orders are from in Pages.BUSINESSES. Only buying makes them.
const FROM := "town"

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


# Fills in what a new land, or a save from before the town, doesn't have. A town that's there already is kept as it is.
static func fill_in(in_state: Dictionary, luck: RandomNumberGenerator) -> void:
	if not in_state.get("town") is Dictionary:
		in_state.town = {}
	var town: Dictionary = in_state.town
	if not town.get("found") is Dictionary:
		town.found = {}
	var shown: Variant = town.get("shown")
	var since: Variant = town.get("since")
	var is_known: bool = shown is Array and shown.all(func(item): return item is String and (item == "" or item in TownStock.FINDS or item in TownStock.ORDINARY))
	if not (is_known and shown.size() == TownStock.SHOWS and since is Array and since.size() == TownStock.SHOWS):
		town.merge(fresh_shelves(town.found, in_state.day, luck), true)
	if not town.get("changes_on") is int:
		town.changes_on = in_state.day + TownStock.CHANGES_EVERY
	if not town.get("trips") is Dictionary:
		town.trips = {}
	if not town.get("told") is bool:
		town.told = false


# Bert's shelves for a new or old save: up to six finds nobody's found, in a shuffled order, then ordinary pieces in turn.
static func fresh_shelves(found: Dictionary, day: int, luck: RandomNumberGenerator) -> Dictionary:
	var finds := []
	for item in TownStock.FINDS:
		if not found.has(item):
			finds.append(item)
	for i in range(finds.size() - 1, 0, -1):
		var j := luck.randi_range(0, i)
		var swapped: String = finds[i]
		finds[i] = finds[j]
		finds[j] = swapped
	var shown := finds.slice(0, TownStock.SHOWS)
	for i in TownStock.SHOWS - shown.size():
		shown.append(TownStock.ORDINARY[i % TownStock.ORDINARY.size()])
	var since := []
	for i in TownStock.SHOWS:
		since.append(day)
	return {"shown": shown, "since": since}


# What's on a display in town now, or "" for none, or one that's sold.
static func on_display(in_state: Dictionary, display: int) -> String:
	var build: Variant = Town.layout().builds.get(display)
	if not build is Dictionary or build.get("shop", "") == "":
		return ""
	if build.has("shows"):
		return build.shows
	var town: Variant = in_state.get("town")
	var shown: Variant = town.get("shown") if town is Dictionary else null
	var slot: int = build.get("slot", -1)
	if not shown is Array or slot < 0 or slot >= shown.size() or not shown[slot] is String:
		return ""
	return shown[slot]


# Today's town order, the one due on tomorrow's pallet, or -1.
static func todays_order(in_state: Dictionary) -> int:
	var due := Pages.due(in_state, FROM, Pages.STANDARD)
	for id: int in in_state.orders:
		if in_state.orders[id].from == FROM and in_state.orders[id].due == due:
			return id
	return -1


# Buying what's on a display. deliver puts something small on the pallet too.
func buy(name: String, display: int, deliver: bool) -> String:
	var land := _home()
	var state := land.state
	if Homestead.where_of(state, name) != Town.IN_TOWN:
		return NOT_IN_TOWN
	var build: Variant = Town.layout().builds.get(display)
	if not build is Dictionary or build.get("shop", "") == "":
		return Homestead.NONSENSE
	if Plot.far_from(Town.to_local(land.spot_of(name)), Town.area_of(build)) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	if not Town.is_open(state.hour):
		return SHUT % Town.SHOPS[build.shop].short
	var item := on_display(state, display)
	if item == "":
		return SOLD
	# A shelf change, or an edited save, can't put a find that's been bought back on sale.
	if TownStock.is_find(item) and state.town.found.has(item):
		return SOLD
	var price := TownStock.price(item)
	if price > state.money:
		return Orders.TOO_DEAR
	var is_coming := deliver or TownStock.is_big(item)
	if is_coming:
		var why := _on_the_pallet(name, item)
		if why != "":
			return why
	else:
		var carried := land.carried(name)
		if Carry.put(carried, item, 1) > 0:
			return FULL
		land.set_carried(name, carried)
	land.pay_town(price)
	var town: Dictionary = state.town.duplicate(true)
	if TownStock.is_find(item):
		town.found[item] = {"by": name, "day": state.day}
		town.shown[build.slot] = ""
	var trip: Dictionary = town.trips.get_or_add(name, {"carried": [], "coming": []})
	trip["coming" if is_coming else "carried"].append(item)
	land.change({"do": "town", "town": town})
	land.change({"do": "town_bought", "by": name, "item": item, "is_coming": is_coming})
	return ""


# Onto today's town order, made if there's none yet, unless it's full.
func _on_the_pallet(name: String, item: String) -> String:
	var land := _home()
	var state := land.state
	var id := todays_order(state)
	var order: Dictionary = state.orders[id].duplicate(true) if id != -1 else {
		"from": FROM, "goods": {}, "paid": 0, "by": name, "buyers": [], "due": Pages.due(state, FROM, Pages.STANDARD), "is_out": false}
	order.goods[item] = order.goods.get(item, 0) + 1
	if Pages.stacks(order.goods) > Pages.STACKS:
		return PALLET_FULL
	if not name in order.buyers:
		order.buyers.append(name)
	land.change({"do": "order", "id": id if id != -1 else state.next_id, "order": order})
	return ""


# As the day ends, before the card: today's trips are forgotten, and when tomorrow is the day, a couple of Bert's shelves change.
# Sold slots go first, then the oldest on show. Each gets a find nobody's bought and that isn't on show, or an ordinary piece if
# there's none (a find that's on show is only taken off when there's another to put up). Gives the finds newly on show.
func morning() -> Array:
	var land := _home()
	var state := land.state
	var town: Dictionary = state.town.duplicate(true)
	town.trips = {}
	var tomorrow: int = state.day + 1
	var put_up := []
	if tomorrow >= town.changes_on:
		var pool := []
		for item in TownStock.FINDS:
			if not town.found.has(item) and not town.shown.has(item):
				pool.append(item)
		for i in range(pool.size() - 1, 0, -1):
			var j := land._luck.randi_range(0, i)
			var swapped: String = pool[i]
			pool[i] = pool[j]
			pool[j] = swapped
		var order := range(TownStock.SHOWS)
		order.sort_custom(func(a: int, b: int) -> bool:
			var a_key := [0 if town.shown[a] == "" else 1, town.since[a], a]
			var b_key := [0 if town.shown[b] == "" else 1, town.since[b], b]
			return a_key < b_key)
		var swapped_in := 0
		for slot: int in order:
			if swapped_in == TownStock.CHANGES:
				break
			var is_unsold := TownStock.is_find(town.shown[slot])
			if is_unsold and pool.is_empty():
				continue
			if not pool.is_empty():
				town.shown[slot] = pool.pop_back()
				put_up.append(town.shown[slot])
			else:
				var ordinary: int = town.shown.filter(func(item): return item in TownStock.ORDINARY).size()
				town.shown[slot] = TownStock.ORDINARY[ordinary % TownStock.ORDINARY.size()]
			town.since[slot] = tomorrow
			swapped_in += 1
		town.changes_on += TownStock.CHANGES_EVERY
	land.change({"do": "town", "town": town})
	return put_up
