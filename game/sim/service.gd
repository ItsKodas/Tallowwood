class_name Service
extends RefCounted

# Orders taken at a till that takes orders only, on the host. state.meal_orders is {customer id: order} (MealOrders.entry
# has its fields): what each waiting customer ordered, where they are, and whether it's Ready, Make it or Out of it.
# Nobody pays at the till: they pay when it's brought. The orders go at the end of the day, and never load: the customers
# don't last past a save. Customers are in Traffic.
#
# An order's by is who's bringing it. One of us claims the oldest order a plate could be for on picking it up (took_plate),
# or, holding a plate no claim backs (picked up before the order was taken, say), the oldest of its dish near us on the next
# pass (_claim_held). The claim follows them to the customer they walk up to. Staff claim theirs (claim) and keep it on their walker as
# order. A claim ends when the plate can't be brought: put back, gone cold, or its carrier gone, asleep or knocked out.

# Seconds after one working out before something that's changed is worked out again, and at most between two anyway (hot
# plates dry by the clock, with nothing changed).
const RECHECK_AFTER := 1.0
const RECHECKS_EVERY := 2.0
# A carrier's claim moves to a customer for the same dish within this many tiles of them, once that one's been the nearer by
# more than TIE tiles for FOLLOW_AFTER seconds. Within TIE of each other counts as a tie, which keeps the claim held.
const FOLLOWS_WITHIN := 4.0
const TIE := 0.05
const FOLLOW_AFTER := 1.0
# Seconds between looks at the claims alone (_check_claims), while any order's claimed: often enough that a claim follows
# within FOLLOW_AFTER and a little, though the orders are worked out less often.
const CLAIMS_EVERY := 0.2

# For tests only: while true, step does nothing.
var rests := false
# For tests: how many times the orders have been worked out.
var passes := 0

var _land: WeakRef
# {till: true} for tills with an order ticket at the front, worked out as if ordered last. Pruned on each pass.
var _ticketed := {}
var _since := 0.0
var _marker := -1
var _is_poked := false
# Seconds stepped, for FOLLOW_AFTER, and since the claims were last looked at.
var _clock := 0.0
var _claims_since := 0.0
# {name: [customer id, since]}: the customer one of us carrying a plate has been nearer than their own claimed one since
# then (on _clock).
var _leaning := {}
# {till: which it was, counting up} for tills with someone at the front after a dish they'll be handed there (a Take and serve
# ticket). Pruned on each pass.
var _plated := {}
var _plated_so_far := 0
# The ones of those with no plate to give them, that a prep table could make: {till: an order as MealOrders.entry gives, Make
# it, with tables, the ones that could}. Worked out each pass, host only. Staff make these (Staff._call_cooks), and nobody stands at the
# till for one in the meantime.
var short := {}
# {customer id: the store or station the plate claimed for it came from}, for moving a claim on (bring).
var _from := {}
# {order: who took it}, for sharing out what it earns (StaffWorth.sold).
var _taker := {}
# Lots made, or stopped, since the orders were last worked out ([{id: table, dish}]), and state.prepping as last seen
# ({name: job}). Until a pass sees a lot's plates its order still says Make it, so make_next counts it as still being made,
# and nobody starts the same dish over in the second before the pass.
var _just_made := []
var _prepping_was := {}


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func _orders() -> Dictionary:
	return _home().state.get("meal_orders", {})


func step(seconds: float) -> void:
	if rests or (_orders().is_empty() and _ticketed.is_empty() and _plated.is_empty()):
		return
	_note_made()
	_clock += seconds
	_since += seconds
	_claims_since += seconds
	var is_changed: bool = _is_poked or _home().plan_marker != _marker
	if _since >= RECHECKS_EVERY or (_since >= RECHECK_AFTER and is_changed):
		work_out_now()
	# A small allowance, so steps that add up to a hair under it still count.
	elif _claims_since >= CLAIMS_EVERY - 0.001 and _orders().values().any(func(order): return order.by != ""):
		_claims_since = 0.0
		_check_claims()


# The till has an order ticket at its front: whether it's Out of it there is worked out at once, as if ordered last, and
# kept by each pass after (work_out_now).
func ticketed(till: int) -> void:
	_ticketed[till] = true
	var home := _home()
	var ticket: Variant = home.state.builds.get(till, {}).get("ticket")
	if not ticket is Dictionary or not ticket.get("order", false):
		return
	var held := _claim_held(_orders())
	var out := MealOrders.work_out(home.state, _orders(), {till: ticket.dish}, held)
	if out.tickets.get(till, "") == MealOrders.OUT:
		home.set_build(till, {"ticket": ticket.merged({"out": true}, true)})


# Someone at the till's front is after a dish they'll be handed there: whether there's a plate for them, or one could be
# made, is worked out at the next chance and on each pass after.
func plated(till: int) -> void:
	if not _plated.has(till):
		_plated_so_far += 1
		_plated[till] = _plated_so_far
		poke()


# What's short (see short), the first to the front first. A plate staff are carrying counts for one of them.
func _work_out_short() -> void:
	var home := _home()
	var state := home.state
	short.clear()
	var wanted := {}
	for till: int in _plated.keys():
		var build: Dictionary = state.builds.get(till, {})
		var ticket: Variant = build.get("ticket")
		if not ticket is Dictionary or ticket.get("order", false) or ticket.get("dish", "") == "":
			_plated.erase(till)
			continue
		wanted[till] = MealOrders.entry(ticket.dish, till, build.what, Plot.middle_of(build), Zones.zone_of(state, till), _plated[till])
	if wanted.is_empty():
		return
	var out: Dictionary = MealOrders.work_out(state, wanted).orders
	# {dish: [where each is]}: the plates staff are bringing to a till.
	var held := {}
	for walker in home.staff.walkers:
		if walker.carries != "" and walker.get("order", 0) == 0 and Staff.is_servable(walker):
			held.get_or_add(walker.carries, []).append(walker.at)
	for till: int in MealOrders.in_order(wanted):
		var one: Dictionary = wanted[till].merged(out[till], true)
		if one.state != MealOrders.MAKE or Dishes.made_at(one.dish) != "prep_table" or MealOrders.use_held(held, one.dish, one.at):
			continue
		# One of us at the till with a plate of it is about to hand it over. Anywhere else, or just standing there, they may never.
		if state.people.keys().any(func(name): return _can_bring(state.people[name]) and home.has_spot(name) and not home.idlers.is_idle(name) and in_hand(state.people[name], one.dish) > 0 \
				and Dishes.can_serve_from(state, state.builds[till], home.spot_of(name))):
			continue
		one.tables = MealOrders.makers_for(state, one, one.dish).filter(func(id): return MealOrders.can_make_at(state, id, one.dish) and _lands_near(id, one))
		if not one.tables.is_empty():
			short[till] = one


# Whether a lot of the order's dish made at this table has room, and goes first into a fridge the order's till fetches from. If
# not, making more of it would never serve them.
func _lands_near(table: int, order: Dictionary) -> bool:
	var state := _home().state
	var fridges: Array = Kitchen.fridges(state, state.builds[table], MealOrders.near_station(state, table)).filter(func(id): return state.builds[id].has("slots"))
	var room := 0
	var first := 0
	for id: int in Storing.wanting_first(state, fridges, order.dish):
		var fits := Bag.room_for(state.builds[id].slots, order.dish)
		if first == 0 and fits > 0:
			first = id
		room += fits
	return room >= Dishes.RECIPES[order.dish].gives and first in MealOrders.stores_of(state, order)


# Something's changed that could change what an order is: it's worked out at the next chance.
func poke() -> void:
	_is_poked = true


# Every order's state, plate and station worked out again, sending only those that changed. An order whose customer has
# gone comes off. adding is {id: order} for one just taken, worked out with the rest and sent whatever it comes to.
func work_out_now(adding := {}) -> void:
	var home := _home()
	var state := home.state
	passes += 1
	# What's finished by now, this pass sees the plates of.
	_note_made()
	_just_made.clear()
	_since = 0.0
	_claims_since = 0.0
	_marker = home.plan_marker
	_work_out_short()
	var orders := _orders()
	for id: int in orders.keys():
		if home.traffic.shopper(id).is_empty():
			_off(id)
	_check_claims()
	_is_poked = false
	var tickets := {}
	for till: int in _ticketed.keys():
		var ticket: Variant = state.builds.get(till, {}).get("ticket")
		if ticket is Dictionary and ticket.get("order", false):
			tickets[till] = ticket.dish
		else:
			_ticketed.erase(till)
	orders = _orders() if adding.is_empty() else _orders().merged(adding, true)
	if orders.is_empty() and tickets.is_empty():
		return
	var held := _claim_held(orders)
	var out := MealOrders.work_out(state, orders, tickets, held)
	for id: int in out.orders:
		var order: Dictionary = orders[id]
		var now: Dictionary = out.orders[id]
		if adding.has(id) or now.state != order.state or now.plate != order.plate or now.station != order.station:
			home.change({"do": "meal_order", "id": id, "order": order.merged(now, true)})
	# One just taken that a plate in hand claimed: Ready, as the plate's to hand.
	for id: int in adding:
		if not out.orders.has(id):
			home.change({"do": "meal_order", "id": id, "order": orders[id].merged({"state": MealOrders.READY}, true)})
	# Each order ticket says whether it's Out of it, sent only when that changes.
	for till: int in out.tickets:
		var ticket: Dictionary = state.builds[till].ticket
		var is_out: bool = out.tickets[till] == MealOrders.OUT
		if ticket.get("out", false) != is_out:
			home.set_build(till, {"ticket": ticket.merged({"out": is_out}, true)})


# Whoever's serving at the till takes the order of the one at the front. With their dish Out of it there, they're told
# instead, and choose again (Traffic.choose_again): their ticket's for the new dish, to be taken with F again, or they've
# gone and it's cleared.
func at_till(name: String, till: int) -> String:
	var home := _home()
	var state := home.state
	if state.builds[till].ticket.get("out", false):
		_fresh_enough()
	var build: Dictionary = state.builds[till]
	var ticket: Dictionary = build.ticket
	if not ticket.get("out", false):
		return take_order(name, till)
	var here := MealOrders.entry(ticket.dish, till, build.what, Plot.middle_of(build), Zones.zone_of(state, till), 0)
	var dish := home.traffic.choose_again(ticket.id, till, _out_like(here, 0))
	if dish != "":
		# Not out for them: choose_again only gives a dish that isn't, worked out as the ticket is.
		home.set_build(till, {"ticket": {"id": ticket.id, "dish": dish, "order": true}})
	elif state.builds[till].get("ticket") != null and state.builds[till].ticket.id == ticket.id:
		home.set_build(till, {"ticket": null, "served_by": ""})
	return ""


# One of us, or staff, telling a waiting customer their dish is Out of it: they choose again (Traffic.choose_again), and
# what they choose goes on the end of the list, their wait going on as it was. Or they've gone, their order with them. Not
# while someone's bringing it: a plate in hand means it isn't out. Staff come here from wherever their walker is.
func tell(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	var order: Dictionary = _orders().get(id, {})
	var one := home.traffic.shopper(id)
	if order.is_empty() or one.is_empty():
		return Dishes.NOBODY_ORDERED
	_fresh_enough()
	_claim_held(_orders())
	order = _orders().get(id, {})
	if order.is_empty() or order.state != MealOrders.OUT or order.by != "" or _holds(name, order.dish):
		return Homestead.NONSENSE
	if not state.get("staff", {}).has(name) and home.spot_of(name).distance_to(one.at) > Homestead.REACH + Homestead.REACH_SLACK:
		return Homestead.TOO_FAR
	var dish := home.traffic.choose_again(id, order.till, _out_like(order, id))
	# "": they've gone (Traffic._head_back), and their order with them.
	if dish == "":
		return ""
	var n := 1
	for other: Dictionary in _orders().values():
		n = maxi(n, other.n + 1)
	var again := MealOrders.entry(dish, order.till, order.kind, order.at, order.zone, n, order.queue_at)
	again.merge({"where": order.where, "seated": order.seated}, true)
	_from.erase(id)
	work_out_now({id: again})
	return ""


# Something's changed since the orders were last worked out (a fridge just filled, say): they're worked out now, so
# nobody's told a dish is out the moment it can be had.
func _fresh_enough() -> void:
	if _is_poked or _home().plan_marker != _marker:
		work_out_now()


# Every dish Out of it for this customer, for an order like this one: each worked out as if ordered last, after every order
# but their own (without; 0 for none), so a plate an older order has spoken for doesn't count, though a spare plate in our
# hands near them does (_claim_held). The dish it's for is counted out whatever: it's what they were told.
func _out_like(like: Dictionary, without: int) -> Array:
	var held := _claim_held(_orders())
	var orders := _orders().duplicate()
	orders.erase(without)
	var last := 1
	for order: Dictionary in orders.values():
		last = maxi(last, order.n + 1)
	for i in Dishes.ALL.size():
		orders[-1 - i] = like.merged({"dish": Dishes.ALL[i], "n": last, "by": ""}, true)
	var state := _home().state
	var worked: Dictionary = MealOrders.work_out(state, orders).orders
	var spot: Vector2 = MealOrders._anchor(state, like)[0]
	var out := [like.dish]
	for i in Dishes.ALL.size():
		var dish: String = Dishes.ALL[i]
		if worked[-1 - i].state == MealOrders.OUT and not dish in out and not MealOrders.use_held(held, dish, spot):
			out.append(dish)
	return out


# The front's order goes on the list, and they go off to wait for it. Nothing's paid yet, and no plate's needed. It's worked
# out before it's sent, so it never shows with no state.
func take_order(name: String, till: int) -> String:
	var home := _home()
	var state := home.state
	var build: Dictionary = state.builds[till]
	var ticket: Dictionary = build.ticket
	var n := 1
	for order: Dictionary in _orders().values():
		n = maxi(n, order.n + 1)
	var first: Vector2 = Dishes.queue_spots(state, build)[0]
	var order := MealOrders.entry(ticket.dish, till, build.what, Plot.middle_of(build), Zones.zone_of(state, till), n, first)
	home.set_build(till, {"ticket": null, "served_by": name})
	_taker[ticket.id] = name
	work_out_now({ticket.id: order.merged(home.traffic.wait_for_food(ticket.id, till), true)})
	return ""


# They've gone (given up, or gone home), and their order with them.
func drop(id: int) -> void:
	if _orders().has(id):
		_off(id)
		poke()


# An order comes off with nobody served. Whichever of us was bringing it takes the plate to the next order it could be
# for, as when someone else serves their customer (bring).
func _off(id: int) -> void:
	var order: Dictionary = _orders()[id]
	var from: int = _from.get(id, 0)
	_home().change({"do": "meal_order", "id": id, "order": {}})
	_from.erase(id)
	_taker.erase(id)
	if order.by != "" and _home().state.people.has(order.by):
		_claim_next(order.by, order.dish, from)


# They've moved: where they wait, and whether they're seated.
func seated(id: int, where: String, is_seated: bool) -> void:
	var order: Dictionary = _orders().get(id, {})
	if not order.is_empty() and (order.where != where or order.seated != is_seated):
		_home().change({"do": "meal_order", "id": id, "order": order.merged({"where": where, "seated": is_seated}, true)})


func end_of_day() -> void:
	_ticketed.clear()
	_plated.clear()
	short.clear()
	_leaning.clear()
	_from.clear()
	_taker.clear()
	if not _orders().is_empty():
		_home().change({"do": "meal_orders"})


# One of us took a plate of the dish from this fridge, hotbox or fryer: it's for the oldest order of that dish nobody's
# bringing that the till fetches plates from there for (MealOrders.stores_of), or makes it there (makers_for). None that
# staff are on. With none, it's for nobody: a plate for a Take and serve ticket claims no order across the land. (Held near
# an order, the next pass gives it one: _claim_held.)
func took_plate(name: String, from: int, dish: String) -> void:
	var state := _home().state
	var orders := _orders()
	var walking := _staff_orders()
	for id: int in MealOrders.in_order(orders):
		var order: Dictionary = orders[id]
		if order.dish == dish and order.by == "" and not walking.has(id) and _is_fed_from(state, order, from):
			_set_by(id, name, from)
			return


# Whether a plate from this store or station could be for this order.
static func _is_fed_from(state: Dictionary, order: Dictionary, from: int) -> bool:
	return from in MealOrders.stores_of(state, order) or from in MealOrders.makers_for(state, order, order.dish)


# {customer id: true} for the orders staff walkers are on.
func _staff_orders() -> Dictionary:
	var out := {}
	for walker: Dictionary in _home().staff.walkers:
		if walker.get("order", 0) != 0:
			out[walker.order] = true
	return out


# Who's bringing an order, and where the plate came from ("" and 0: nobody). Sent only when it changes.
func _set_by(id: int, name: String, from: int) -> void:
	var order: Dictionary = _orders().get(id, {})
	if order.is_empty():
		return
	if name == "":
		_from.erase(id)
	else:
		_from[id] = from
	if order.by != name:
		_home().change({"do": "meal_order", "id": id, "order": order.merged({"by": name}, true)})


# Claims one of us can no longer back with a plate in hand go, the newest first: all of them when they're not here, asleep or
# knocked out, else those over the plates of each dish they hold (only hot ones count for a hot dish). It never claims.
func drop_claims(name: String) -> void:
	if _orders().is_empty():
		return
	var person: Dictionary = _home().state.people.get(name, {})
	var can_bring := _can_bring(person)
	var orders := _orders()
	# {dish: [ids, oldest first]}.
	var mine := {}
	for id: int in MealOrders.in_order(orders):
		if orders[id].by == name:
			mine.get_or_add(orders[id].dish, []).append(id)
	var dropped := false
	for dish: String in mine:
		var ids: Array = mine[dish]
		for i in range(in_hand(person, dish) if can_bring else 0, ids.size()):
			_set_by(ids[i], "", 0)
			dropped = true
	if dropped:
		poke()


# Whether one of us could bring anything: here, awake and not knocked out.
static func _can_bring(person: Dictionary) -> bool:
	return not person.is_empty() and person.get("here", false) and not person.get("asleep", false) and not Rescue.is_out(person)


# How many plates of the dish one of us could bring: those in hand, of a hot dish only the hot ones.
static func in_hand(person: Dictionary, dish: String) -> int:
	var many: int = person.get("plates", []).count(dish)
	if Dishes.is_hot(dish):
		many = mini(many, person.get("warm", []).filter(func(plate): return plate.get("dish", "") == dish and Hot.plate_is_hot(plate)).size())
	return many


# F on a customer waiting for food, with their dish in my hands: handed over, paid for, and they eat it. Staff come here too,
# from wherever their walker is, with the plate they carry.
func bring(name: String, id: int) -> String:
	var home := _home()
	var state := home.state
	var order: Dictionary = _orders().get(id, {})
	var one := home.traffic.shopper(id)
	if order.is_empty() or one.is_empty():
		return Dishes.NOBODY_ORDERED
	var dish: String = order.dish
	var is_staff: bool = state.get("staff", {}).has(name)
	var change := {}
	var is_home := false
	if is_staff:
		var walker := home.staff.walker_of(name)
		if walker.is_empty() or walker.carries != dish:
			return MealOrders.WRONG_DISH
		if not Staff.is_servable(walker):
			return Kitchen.COLD_PLATE
		is_home = walker.get("is_home", false)
		walker.carries = ""
		walker.erase("warm")
	else:
		if home.spot_of(name).distance_to(one.at) > Homestead.REACH + Homestead.REACH_SLACK:
			return Homestead.TOO_FAR
		var person: Dictionary = state.people[name]
		var plates: Array = person.get("plates", []).duplicate()
		if not dish in plates:
			return MealOrders.WRONG_DISH
		if Dishes.is_hot(dish):
			# Only a hot one, the one going cold first.
			var warm: Array = person.get("warm", []).duplicate()
			var which := Kitchen.soonest_cold(warm, dish)
			if which == -1:
				return Kitchen.COLD_PLATE
			warm.remove_at(which)
			change["warm"] = warm
		plates.erase(dish)
		# Yesterday's goes first.
		var old: Array = person.get("old_plates", []).duplicate()
		old.erase(dish)
		var home_made: Array = person.get("home_plates", []).duplicate()
		is_home = home_made.has(dish)
		home_made.erase(dish)
		change.merge({"plates": plates, "old_plates": old, "home_plates": home_made})
	var paid := Dishes.price(dish) + (MealOrders.TIP if order.seated else 0) + (Ages.HOME_TIP if is_home else 0)
	if order.seated:
		home.today.tips = home.today.get("tips", 0) + MealOrders.TIP
	var line: Dictionary = home.today.sold.get_or_add(dish, {"many": 0, "paid": 0})
	line.many += 1
	line.paid += paid
	var other: String = order.by
	var from: int = _from.get(id, 0)
	var took: String = _taker.get(id, name)
	home.change({"do": "meal_order", "id": id, "order": {}})
	_from.erase(id)
	_taker.erase(id)
	home.change({"do": "money", "money": state.money + paid})
	var sale := {"do": "sale", "item": dish, "many": 1, "paid": paid, "at": one.at, "by": name}
	if took != name:
		sale.took = took
	# They paid for goods first, so they're counted already.
	if home.traffic.has_bought(id):
		sale.extra = true
	home.change(sale)
	home.traffic.fed(id)
	# My plate's gone: a claim of mine on another order of the dish stays only while I hold another (set_person drops it).
	if not is_staff:
		home.set_person(name, change)
	# Whoever else was bringing it takes theirs to the next order their plate could be for.
	if other != "" and other != name and state.people.has(other):
		_claim_next(other, dish, from)
	poke()
	return ""


# One of us whose customer someone else served: their plate's for the oldest order of the dish nobody's bringing that it
# could be for, from where it came (any, not known), or for nobody.
func _claim_next(name: String, dish: String, from: int) -> void:
	var state := _home().state
	var orders := _orders()
	var walking := _staff_orders()
	for id: int in MealOrders.in_order(orders):
		var order: Dictionary = orders[id]
		if order.dish == dish and order.by == "" and not walking.has(id) and (from == 0 or _is_fed_from(state, order, from)):
			_set_by(id, name, from)
			break
	drop_claims(name)


# Staff: the plate they carry is for this order. false when someone else is bringing it.
func claim(name: String, id: int) -> bool:
	var order: Dictionary = _orders().get(id, {})
	if order.is_empty() or (order.by != "" and order.by != name):
		return false
	_set_by(id, name, _home().staff.walker_of(name).get("from", 0))
	return true


# Someone back under a new name brings what they were bringing.
func rename(old: String, new: String) -> void:
	var orders := _orders()
	for id: int in orders.keys():
		if orders[id].by == old:
			_home().change({"do": "meal_order", "id": id, "order": orders[id].merged({"by": new}, true)})
	if _leaning.has(old):
		_leaning[new] = _leaning[old]
		_leaning.erase(old)


# Each pass: staff claims whose walker has gone or is no longer on it with the dish in hand (a hot one still hot) end, as do
# ours that a plate in hand no longer backs (drop_claims) or while we're just standing there, and ours follow us to the customer we're walking up to.
func _check_claims() -> void:
	var home := _home()
	var state := home.state
	var orders := _orders()
	var names := {}
	for id: int in orders.keys():
		var order: Dictionary = orders[id]
		var by: String = order.by
		if by == "":
			continue
		if state.get("staff", {}).has(by):
			var walker := home.staff.walker_of(by)
			if walker.is_empty() or walker.get("order", 0) != id or walker.get("carries", "") != order.dish or not Staff.is_servable(walker):
				_set_by(id, "", 0)
				poke()
		elif not state.people.has(by) or home.idlers.is_idle(by):
			_set_by(id, "", 0)
			poke()
		else:
			names[by] = true
	for name: String in names:
		drop_claims(name)
	for name: String in _leaning.keys():
		if not names.has(name):
			_leaning.erase(name)
	if names.is_empty():
		return
	var at := {}
	for one: Dictionary in home.traffic.shoppers:
		if orders.has(one.id):
			at[one.id] = one.at
	var walking := _staff_orders()
	for name: String in names:
		_follow(name, at, walking)


# One of us carrying a plate: the claim moves to a customer for the same dish nobody's bringing, within FOLLOWS_WITHIN,
# once they've been nearer than the furthest customer we're bringing that dish to, by more than TIE, for FOLLOW_AFTER.
func _follow(name: String, at: Dictionary, walking: Dictionary) -> void:
	var home := _home()
	if not home.has_spot(name):
		_leaning.erase(name)
		return
	var spot := home.spot_of(name)
	var orders := _orders()
	# {dish: [our furthest claim of it, how far]}.
	var furthest := {}
	for id: int in orders:
		if orders[id].by == name and at.has(id):
			var far := spot.distance_to(at[id])
			var was: Array = furthest.get(orders[id].dish, [])
			if was.is_empty() or far > was[1]:
				furthest[orders[id].dish] = [id, far]
	# [our claim, the nearer customer, how far].
	var best := []
	for id: int in MealOrders.in_order(orders):
		var order: Dictionary = orders[id]
		if order.by != "" or walking.has(id) or not at.has(id) or not furthest.has(order.dish):
			continue
		var far := spot.distance_to(at[id])
		if far <= FOLLOWS_WITHIN and far < furthest[order.dish][1] - TIE and (best.is_empty() or far < best[2]):
			best = [furthest[order.dish][0], id, far]
	if best.is_empty():
		_leaning.erase(name)
		return
	var leaning: Array = _leaning.get(name, [])
	if leaning.is_empty() or leaning[0] != best[1]:
		_leaning[name] = [best[1], _clock]
		return
	if _clock - leaning[1] < FOLLOW_AFTER - 0.001:
		return
	_leaning.erase(name)
	var from: int = _from.get(best[0], 0)
	_set_by(best[0], "", 0)
	_set_by(best[1], name, from)
	# The one left is worked out again.
	poke()


# The dish of the oldest Make it order this table could make: one made at what the table is (Dishes.made_at), for this
# table or a table in its Zones.kitchen_zone (a table in no zone, only its own), that nobody's making at a table of that
# zone (or at this one) already, nor has just made (_just_made), nor is in skip ({dish: true}, those found unmakeable
# there). With none, the dish of whoever's been at a till's front longest that there's no plate for (short), by the same
# rules. "" for none. Reads state.meal_orders, short and state.prepping only, besides where the tables are.
func make_next(table: int, skip := {}) -> String:
	var orders := _orders()
	if orders.is_empty() and short.is_empty():
		return ""
	var state := _home().state
	var build: Dictionary = state.builds.get(table, {})
	if build.is_empty():
		return ""
	_note_made()
	var zone := Zones.kitchen_zone(state, build)
	# {table: whether it's this one or in this zone}, worked out once a table.
	var ours := {table: true}
	var is_ours := func(id: int) -> bool:
		if not ours.has(id):
			ours[id] = zone != 0 and state.builds.has(id) and Zones.kitchen_zone(state, state.builds[id]) == zone
		return ours[id]
	var making := skip.duplicate()
	for job: Dictionary in state.get("prepping", {}).values():
		if is_ours.call(job.get("id", 0)):
			making[job.get("dish", "")] = true
	for job: Dictionary in _just_made:
		if is_ours.call(job.id):
			making[job.dish] = true
	var best := 0
	for id: int in orders:
		var order: Dictionary = orders[id]
		if order.state != MealOrders.MAKE or order.by != "" or making.has(order.dish) or Dishes.made_at(order.dish) != build.what:
			continue
		if best != 0 and (order.n > orders[best].n or order.n == orders[best].n and id > best):
			continue
		if is_ours.call(order.station):
			best = id
	if best != 0:
		return orders[best].dish
	for till: int in MealOrders.in_order(short):
		var one: Dictionary = short[till]
		# Its tables may be in more than one zone, or none: one lot among them all is enough.
		var is_made := func(job: Dictionary) -> bool: return job.get("dish", "") == one.dish and job.get("id", 0) in one.tables
		if not making.has(one.dish) and table in one.tables and not state.get("prepping", {}).values().any(is_made) and not _just_made.any(is_made):
			return one.dish
	return ""


# Lots that have gone from state.prepping since it was last seen (made, or stopped: either way they're counted until the
# next pass), or started over as another lot.
func _note_made() -> void:
	var now: Dictionary = _home().state.get("prepping", {})
	for name: String in _prepping_was:
		var job: Dictionary = _prepping_was[name]
		var is_now: Dictionary = now.get(name, {})
		if is_now.get("id", 0) != job.get("id", 0) or is_now.get("dish", "") != job.get("dish", "") or is_now.get("lot", 0) != job.get("lot", 0):
			_just_made.append({"id": job.get("id", 0), "dish": job.get("dish", "")})
	_prepping_was = now.duplicate()


# Plates in our hands that no claim of ours backs (picked up before the order was taken, say, or handed across): each
# claims the oldest order of its dish nobody's bringing and no staff hand is on, as took_plate's do, if we're within
# Staff.LOOKS_WITHIN of its till (or where it stood) or of the customer. Not while we couldn't bring it: away, asleep,
# knocked out, just standing there (Idlers), or a hot plate gone cold (in_hand). orders is what's being worked out, one just taken included, changed to
# match. Staff hands with a plate and no order are fetching for a Take and serve ticket, so theirs claim nothing. Gives
# {dish: [where each plate still spare is held]}, for the order tickets (MealOrders.work_out) and choosing again, which
# count one up to MealOrders.HELD_WITHIN off.
func _claim_held(orders: Dictionary) -> Dictionary:
	var home := _home()
	var state := home.state
	var spare := {}
	var ids: Array = []
	var walking := {}
	# {customer id: where they are}, for the orders, found once a call; and {customer id: where their order's till is (or
	# stood)}, found as needed.
	var at := {}
	var anchors := {}
	for name: String in state.people:
		var person: Dictionary = state.people[name]
		if person.get("plates", []).is_empty() or not _can_bring(person) or not home.has_spot(name) or home.idlers.is_idle(name):
			continue
		if ids.is_empty() and not orders.is_empty():
			ids = MealOrders.in_order(orders)
			walking = _staff_orders()
			for one: Dictionary in home.traffic.shoppers:
				if orders.has(one.id):
					at[one.id] = one.at
		var spot := home.spot_of(name)
		var dishes := {}
		for dish: String in person.plates:
			dishes[dish] = true
		for dish: String in dishes:
			var many := in_hand(person, dish)
			for id: int in ids:
				if orders[id].by == name and orders[id].dish == dish:
					many -= 1
			for id: int in ids:
				if many <= 0:
					break
				var order: Dictionary = orders[id]
				if order.dish != dish or order.by != "" or walking.has(id):
					continue
				if not anchors.has(id):
					anchors[id] = MealOrders._anchor(state, order)[0]
				# Near enough: its till (or where it stood), or the customer.
				var far := spot.distance_to(at[id]) if at.has(id) else INF
				if minf(spot.distance_to(anchors[id]), far) >= Staff.LOOKS_WITHIN:
					continue
				if _orders().has(id):
					_set_by(id, name, 0)
					orders[id] = _orders()[id]
				else:
					orders[id] = order.merged({"by": name}, true)
				many -= 1
			for i in many:
				spare.get_or_add(dish, []).append(spot)
	return spare


# Whether one of us, or a staff hand, has a plate of the dish in hand they could bring.
func _holds(name: String, dish: String) -> bool:
	var home := _home()
	if home.state.get("staff", {}).has(name):
		var walker := home.staff.walker_of(name)
		return not walker.is_empty() and walker.get("carries", "") == dish and Staff.is_servable(walker)
	return in_hand(home.state.people.get(name, {}), dish) > 0
