class_name Service
extends RefCounted

# Orders taken at a till that takes orders only, on the host. state.meal_orders is {customer id: order} (MealOrders.entry
# has its fields): what each waiting customer ordered, where they are, and whether it's Ready, Make it or Out of it.
# Nobody pays at the till: they pay when it's brought. The orders go at the end of the day, and never load: the customers
# don't last past a save. Customers are in Traffic.

# Seconds after one working out before something that's changed is worked out again, and at most between two anyway (hot
# plates dry by the clock, with nothing changed).
const RECHECK_AFTER := 1.0
const RECHECKS_EVERY := 2.0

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


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


func _orders() -> Dictionary:
	return _home().state.get("meal_orders", {})


func step(seconds: float) -> void:
	if rests or (_orders().is_empty() and _ticketed.is_empty()):
		return
	_since += seconds
	var is_changed: bool = _is_poked or _home().plan_marker != _marker
	if _since >= RECHECKS_EVERY or (_since >= RECHECK_AFTER and is_changed):
		work_out_now()


# The till has an order ticket at its front.
func ticketed(till: int) -> void:
	_ticketed[till] = true


# Something's changed that could change what an order is: it's worked out at the next chance.
func poke() -> void:
	_is_poked = true


# Every order's state, plate and station worked out again, sending only those that changed. An order whose customer has
# gone comes off. adding is {id: order} for one just taken, worked out with the rest and sent whatever it comes to.
func work_out_now(adding := {}) -> void:
	var home := _home()
	var state := home.state
	passes += 1
	_since = 0.0
	_is_poked = false
	_marker = home.plan_marker
	var orders := _orders()
	for id: int in orders.keys():
		if home.traffic.shopper(id).is_empty():
			home.change({"do": "meal_order", "id": id, "order": {}})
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
	var out := MealOrders.work_out(state, orders, tickets)
	for id: int in out.orders:
		var order: Dictionary = orders[id]
		var now: Dictionary = out.orders[id]
		if adding.has(id) or now.state != order.state or now.plate != order.plate or now.station != order.station:
			home.change({"do": "meal_order", "id": id, "order": order.merged(now, true)})


# Whoever's serving at the till takes the order of the one at the front.
func at_till(name: String, till: int) -> String:
	return take_order(name, till)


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
	work_out_now({ticket.id: order.merged(home.traffic.wait_for_food(ticket.id, till), true)})
	return ""


# They've gone (given up, or gone home), and their order with them.
func drop(id: int) -> void:
	if _orders().has(id):
		_home().change({"do": "meal_order", "id": id, "order": {}})
		poke()


# They've moved: where they wait, and whether they're seated.
func seated(id: int, where: String, is_seated: bool) -> void:
	var order: Dictionary = _orders().get(id, {})
	if not order.is_empty() and (order.where != where or order.seated != is_seated):
		_home().change({"do": "meal_order", "id": id, "order": order.merged({"where": where, "seated": is_seated}, true)})


func end_of_day() -> void:
	_ticketed.clear()
	if not _orders().is_empty():
		_home().change({"do": "meal_orders"})
