class_name TownTrade
extends RefCounted

# Buying in Tallowwood, on the host. Lorna's displays always have what they show. Bert's six hold what's in state.town.shown,
# and a find, once bought, is gone for good. Ray's, Col's and Dot's always have what they show too: their own town things, and
# their phone stock at the phone's prices. Small town things go in your bag. Big ones, and any you'd rather not carry, go on
# tomorrow's free town pallet: an order from "town", which the phone never shows, counts or cancels. When one's full, another
# starts, up to MOST_PALLETS a day. Phone stock goes in your bag or not at all: the phone's there to have it delivered.
#
# Bert's moulds have displays of their own and never sell out (see Bronze).
#
# state.town is {shown, since, found, changes_on, trips, told, remembers, moulds, iron_moulds}:
#   shown: what's on each of Bert's displays, by slot, or "" for one sold today. By morning it has an ordinary piece.
#   since: the day each slot's item went on show.
#   found: {item: {by, day}} for each find that's been bought, by whom and on what day.
#   changes_on: the day a couple of Bert's shelves next change.
#   trips: {name: {carried: {item: count}, coming: {item: count}}}: what each of us bought in town today, brought home or on
#     the pallet.
#   told: whether the morning card has said there's a town to go to.
#   remembers: {shop: {by, item, day}} for Ray's, Col's and Dot's: the last order from each, a phone order once it's delivered
#     or a buy in person, who placed it, its dearest thing and the day. Each keeper says so as their hello (TownWords.remembers).
#   moulds: how many pickaxe moulds the stop's bought, ever, which is what Bert goes by for the price of the next.
#   iron_moulds: the same for iron ones.

const NOT_IN_TOWN := "You're not in town."
const SHUT := "%s is shut. Opens at 9."
const SOLD := "Someone's just bought that."
const NOT_IN_YET := "Bert hasn't got that in yet."
const FULL := "No room in your bag. Put it on tomorrow's town pallet?"
const PALLET_FULL := "Tomorrow's town pallets are full. Come back another day."
# Phone stock that won't fit in your bag, with the shop's short name.
const NO_ROOM := "No room in your bag. Ring %s to have it delivered."
# How many town pallets can come the same morning: room for ten friends' big buys, but never endless.
const MOST_PALLETS := 3
# Where town orders are from in Pages.BUSINESSES. Only buying makes them.
const FROM := "town"
# Bert's floor spots' display kind: the only place a big find goes up.
const FLOOR := "town_floor"

var _land: WeakRef
# The host's only, never saved: each of us's last ask and its answer, {name: {ask, why}}.
var _answered := {}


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
	for name in town.trips:
		town.trips[name] = _trip_in_counts(town.trips[name])
	if not town.get("told") is bool:
		town.told = false
	town.remembers = _memories(town.get("remembers"))
	for count: String in Bronze.COUNTED.values():
		if not town.get(count) is int or town[count] < 0:
			town[count] = 0


# The memories kept from a save: only Ray's, Col's and Dot's, each {by, item, day} with a name, a real item and a whole day.
static func _memories(was: Variant) -> Dictionary:
	var out := {}
	if not was is Dictionary:
		return out
	for shop in was:
		var one: Variant = was[shop]
		if shop is String and TownStock.BUSINESSES.has(shop) and one is Dictionary and one.get("by") is String \
				and one.get("item") is String and Things.ITEMS.has(one.item) and one.get("day") is int:
			out[shop] = {"by": one.by, "item": one.item, "day": one.day}
	return out


# A trip as counts, {carried: {item: count}, coming: {item: count}}. A step-1 save's lists, one entry per item, are counted.
static func _trip_in_counts(trip: Variant) -> Dictionary:
	var out := {"carried": {}, "coming": {}}
	if not trip is Dictionary:
		return out
	for key in out:
		var was: Variant = trip.get(key)
		if was is Array:
			for item in was:
				if item is String:
					out[key][item] = out[key].get(item, 0) + 1
		elif was is Dictionary:
			for item in was:
				if item is String and was[item] is int and was[item] > 0:
					out[key][item] = was[item]
	return out


# Bert's shelves for a new or old save: finds nobody's found, in a shuffled order, then ordinary pieces in turn. Slot by
# slot, a shelf takes the first small find left, and a floor spot the first big one, or the first of any if no big one's left.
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
	var shown := []
	var ordinary := 0
	for slot in TownStock.SHOWS:
		var at := _pick(finds, slot, false)
		if at >= 0:
			shown.append(finds.pop_at(at))
		else:
			shown.append(TownStock.ORDINARY[ordinary % TownStock.ORDINARY.size()])
			ordinary += 1
	var since := []
	for i in TownStock.SHOWS:
		since.append(day)
	return {"shown": shown, "since": since}


# Whether something can go up on one of Bert's slots: anything can, but a big thing only on a floor spot.
static func fits_slot(item: String, slot: int) -> bool:
	return not TownStock.is_big(item) or _is_floor(slot)


static func _is_floor(slot: int) -> bool:
	var ids := Town.displays("berts")
	return slot >= 0 and slot < ids.size() and Town.layout().builds[ids[slot]].what == FLOOR


# Where in finds the one for this slot is, or -1 if none fits: the first that fits (or, from_end, the last), and on a floor
# spot a big one before any other.
static func _pick(finds: Array, slot: int, from_end: bool) -> int:
	var order := range(finds.size())
	if from_end:
		order.reverse()
	if _is_floor(slot):
		for i: int in order:
			if TownStock.is_big(finds[i]):
				return i
	for i: int in order:
		if fits_slot(finds[i], slot):
			return i
	return -1


# What's on a display in town now, or "" for none, or one that's sold.
static func on_display(in_state: Dictionary, display: int) -> String:
	var build: Variant = Town.layout().builds.get(display)
	if not build is Dictionary or build.get("shop", "") == "":
		return ""
	if build.has("shows"):
		return "" if is_to_come(in_state, display) else build.shows
	var town: Variant = in_state.get("town")
	var shown: Variant = town.get("shown") if town is Dictionary else null
	var slot: int = build.get("slot", -1)
	if not shown is Array or slot < 0 or slot >= shown.size() or not shown[slot] is String:
		return ""
	return shown[slot]


# Whether a display's for something Bert hasn't got in now: a mould that's still to come, or what's only for Christmas.
static func is_to_come(in_state: Dictionary, display: int) -> bool:
	var shows: String = Town.layout().builds.get(display, {}).get("shows", "")
	return shows in Things.MOULDS and not Bronze.is_in(in_state, shows) or shows in TownStock.CHRISTMAS and not Christmas.is_sold(in_state)


# What one costs now. Only a mould's ever changes.
static func price(in_state: Dictionary, item: String) -> int:
	return Bronze.price(in_state, item) if item in Things.MOULDS else TownStock.price(item)


# Today's town orders, due on tomorrow's pallets, first started first.
static func todays_orders(in_state: Dictionary) -> Array:
	var due := Pages.due(in_state, FROM, Pages.STANDARD)
	var out: Array = in_state.orders.keys().filter(func(id): return in_state.orders[id].from == FROM and in_state.orders[id].due == due)
	out.sort()
	return out


# Buying many of what's on a display: deliver puts a small town thing on the pallet too. Phone stock only ever goes in the bag,
# up to a stack at once. ask is the client's id for this buy, or -1 for none: the same ask again gets the first answer back
# and buys nothing more, so a Buy resent after a lost answer is never charged twice.
func buy(name: String, display: int, deliver: bool, many := 1, ask := -1) -> String:
	if ask >= 0 and _answered.has(name) and _answered[name].ask == ask:
		return _answered[name].why
	var why := _buy(name, display, deliver, many)
	if ask >= 0:
		_answered[name] = {"ask": ask, "why": why}
	return why


# Someone's gone away: their last ask's forgotten.
func forget(name: String) -> void:
	_answered.erase(name)


func _buy(name: String, display: int, deliver: bool, many: int) -> String:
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
		return NOT_IN_YET if is_to_come(state, display) else SOLD
	# A shelf change, or an edited save, can't put a find that's been bought back on sale.
	if TownStock.is_find(item) and state.town.found.has(item):
		return SOLD
	# Up to a stack at once, which is one of anything that doesn't stack: a radio, a pack, every town thing.
	if many < 1 or many > Bag.stack_of(item):
		return Homestead.NONSENSE
	var is_phone_stock := TownStock.is_phone_stock(item)
	if is_phone_stock and deliver:
		return Homestead.NONSENSE
	var costs := price(state, item) * many
	if costs > state.money:
		return Orders.TOO_DEAR
	var is_coming := not is_phone_stock and (deliver or TownStock.is_big(item))
	if is_coming:
		var why := _on_the_pallet(name, item, many)
		if why != "":
			return why
	else:
		var carried := land.carried(name)
		if is_phone_stock and not Carry.fits(carried, {item: many}):
			return NO_ROOM % Town.SHOPS[build.shop].short
		if Carry.put(carried, item, many) > 0:
			return FULL
		land.set_carried(name, carried)
	land.pay_town(costs, Books.kind_of(item))
	var town: Dictionary = state.town.duplicate(true)
	if TownStock.is_find(item):
		town.found[item] = {"by": name, "day": state.day}
		town.shown[build.slot] = ""
	if Bronze.COUNTED.has(item):
		town[Bronze.COUNTED[item]] = town.get(Bronze.COUNTED[item], 0) + many
	var trip: Dictionary = town.trips.get_or_add(name, {"carried": {}, "coming": {}})
	var counts: Dictionary = trip["coming" if is_coming else "carried"]
	counts[item] = counts.get(item, 0) + many
	if TownStock.BUSINESSES.has(build.shop):
		town.remembers[build.shop] = {"by": name, "item": item, "day": state.day}
	land.change({"do": "town", "town": town})
	land.change({"do": "town_bought", "by": name, "item": item, "many": many, "is_coming": is_coming})
	return ""


# Ray's, Col's or Dot's keeper remembers name's order, with its dearest thing: a phone order, now it's delivered. Buying in
# person is remembered in buy's own town change.
func remember(shop: String, name: String, item: String) -> void:
	var land := _home()
	if not TownStock.BUSINESSES.has(shop) or not Things.ITEMS.has(item):
		return
	var town: Dictionary = land.state.town.duplicate(true)
	town.remembers[shop] = {"by": name, "item": item, "day": land.state.day}
	land.change({"do": "town", "town": town})


# What cost most in an order from a phone business: count times the business's price. A tie goes to the first in what it sells.
static func main_item(business: String, goods: Dictionary) -> String:
	var sells: Dictionary = Pages.BUSINESSES[business].sells
	var out := ""
	var most := -1
	for item: String in sells:
		var cost: int = goods.get(item, 0) * sells[item]
		if goods.has(item) and cost > most:
			out = item
			most = cost
	return out


# Onto the first of today's town orders with room for as many as were paid for, or a new one if they're all full, unless there are MOST_PALLETS.
func _on_the_pallet(name: String, item: String, many: int) -> String:
	var land := _home()
	var state := land.state
	var ids := todays_orders(state)
	var new := {"from": FROM, "goods": {}, "paid": 0, "by": name, "buyers": [], "due": Pages.due(state, FROM, Pages.STANDARD), "is_out": false}
	for id: int in ids + ([state.next_id] if ids.size() < MOST_PALLETS else []):
		var order: Dictionary = state.orders[id].duplicate(true) if state.orders.has(id) else new
		order.goods[item] = order.goods.get(item, 0) + many
		if Pages.stacks(order.goods) > Pages.STACKS:
			continue
		if not name in order.buyers:
			order.buyers.append(name)
		land.change({"do": "order", "id": id, "order": order})
		return ""
	return PALLET_FULL


# As the day ends, before the card: today's trips are forgotten, and every slot sold today gets an ordinary piece, so Bert's
# is never bare. When tomorrow is the day, a couple of finds nobody's bought and that aren't on show go up: onto the slots
# sold today first, then the oldest ordinary pieces, and only then in place of the oldest finds on show. A slot no find left
# fits is passed over: a shelf takes a small find, and a floor spot a big one while there are any. When there are too few finds
# for a couple, the oldest ordinary pieces change for ones that aren't on show. And if all of that was on the floor spots, the
# oldest ordinary piece on a shelf changes too, even if it's the third, so his shelves don't sit still while only big finds are
# left. Gives the finds newly on show: a changed ordinary piece is no news.
func morning() -> Array:
	var land := _home()
	var state := land.state
	var town: Dictionary = state.town.duplicate(true)
	town.trips = {}
	var tomorrow: int = state.day + 1
	var sold := []
	for slot in TownStock.SHOWS:
		if town.shown[slot] == "":
			sold.append(slot)
			town.shown[slot] = ordinary_for(town.shown)
			town.since[slot] = tomorrow
	var put_up := []
	if tomorrow >= town.changes_on:
		var before: Array = town.shown.duplicate()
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
		var key := func(slot: int) -> Array:
			return [0 if slot in sold else 2 if TownStock.is_find(town.shown[slot]) else 1, town.since[slot], slot]
		order.sort_custom(func(a: int, b: int) -> bool: return key.call(a) < key.call(b))
		for slot: int in order:
			if put_up.size() == TownStock.CHANGES:
				break
			var at := _pick(pool, slot, true)
			if at < 0:
				continue
			town.shown[slot] = pool.pop_at(at)
			town.since[slot] = tomorrow
			put_up.append(town.shown[slot])
		var slots := range(TownStock.SHOWS)
		_change_ordinary(town, slots, state.town.shown, TownStock.CHANGES - put_up.size(), tomorrow)
		var shelves := slots.filter(func(slot: int) -> bool: return not _is_floor(slot))
		if shelves.all(func(slot: int) -> bool: return town.shown[slot] == before[slot]):
			_change_ordinary(town, shelves, state.town.shown, 1, tomorrow)
		town.changes_on += TownStock.CHANGES_EVERY
	land.change({"do": "town", "town": town})
	return put_up


# Changes up to many of the ordinary pieces on these slots, the longest there first, for ones that weren't on show today: each
# for the next along in ORDINARY, so they all come round. One that only went up for tomorrow stays.
static func _change_ordinary(town: Dictionary, slots: Array, today: Array, many: int, tomorrow: int) -> void:
	var old := slots.filter(func(slot: int) -> bool: return town.shown[slot] in TownStock.ORDINARY and town.since[slot] != tomorrow)
	old.sort_custom(func(a: int, b: int) -> bool: return [town.since[a], a] < [town.since[b], b])
	for slot: int in old.slice(0, many):
		town.shown[slot] = ordinary_for(town.shown, today, TownStock.ORDINARY.find(town.shown[slot]) + 1)
		town.since[slot] = tomorrow


# The ordinary piece for a slot that's emptied or changed: the first in ORDINARY that isn't on show or in leave_out, or, if
# there's none, the first that isn't on show. It looks from place start on and round again. Left out, start is how many
# ordinary pieces are on show, as fresh_shelves has it.
static func ordinary_for(shown: Array, leave_out := [], start := -1) -> String:
	if start < 0:
		start = shown.filter(func(item): return item in TownStock.ORDINARY).size()
	for skip: Array in [shown + leave_out, shown]:
		for i in TownStock.ORDINARY.size():
			var item: String = TownStock.ORDINARY[(start + i) % TownStock.ORDINARY.size()]
			if not skip.has(item):
				return item
	return TownStock.ORDINARY[start % TownStock.ORDINARY.size()]
