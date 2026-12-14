class_name Orders
extends RefCounted

# What's been ordered from the phone book, and getting it here. The host's only, apart from what's static.
#
# state.orders is {id: {from, goods, paid, by, due, is_out}}, numbered along with the builds. It stays there until the moment its
# pallet's on the ground, so nothing's lost if the day ends or the game's closed while the truck's on the road.

const LOOKS_EVERY := 1.0
# How many hours until it tries again.
const COMES_BACK := 0.5
# How far from the truck a pallet can go: along the road, and back from it.
const ALONG := 8
const BACK := 5
# Off the back of it.
const BEHIND := 2.0

const TOO_DEAR := "That's more than you have."
const TOO_MUCH := "That's more than fits on one pallet."
const TOO_MANY := "Wait for some of those to arrive first."
const ON_ITS_WAY := "The truck's already on its way."
const NO_PARKING := "The delivery truck couldn't find room to stop. It'll be back soon."
const NO_ROOM_FOR_IT := "There was nowhere by the road to put a pallet down. Clear some space, and it'll be back soon."

var _land: WeakRef
var _until_look := 0.0


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


static func drop_bad_orders(state: Dictionary) -> void:
	if not state.orders is Dictionary:
		state.orders = {}
	for id in state.orders.keys():
		if not id is int or not Pages.is_an_order(state.orders[id]):
			state.orders.erase(id)
		else:
			state.orders[id].is_out = false


# What people ask for. Each gives "" if it's done, or why not.

func order(name: String, from: String, goods: Dictionary, way: String) -> String:
	var land := _home()
	if not Pages.BUSINESSES.has(from) or not way in [Pages.STANDARD, Pages.EXPRESS] or goods.is_empty():
		return Homestead.NONSENSE
	var sells: Dictionary = Pages.BUSINESSES[from].sells
	if not goods.keys().all(func(item): return sells.has(item) and goods[item] is int and goods[item] > 0 and goods[item] <= Things.STACK * Pages.STACKS):
		return Homestead.NONSENSE
	if Pages.stacks(goods) > Pages.STACKS:
		return TOO_MUCH
	if land.state.orders.size() >= Pages.MOST_ORDERS:
		return TOO_MANY
	var paid := Pages.price(from, goods) + Pages.fee(from, way)
	if paid > land.state.money:
		return TOO_DEAR
	_pay(-paid)
	var due := Pages.due(land.state, from, way)
	land.change({"do": "order", "id": land.state.next_id, "order": {"from": from, "goods": goods.duplicate(), "paid": paid, "by": name, "due": due, "is_out": false}})
	land.change({"do": "ordered", "by": name, "from": from, "paid": paid})
	return ""


# All of it comes back, until the truck's on the road.
func cancel(name: String, id: int) -> String:
	var land := _home()
	if not land.state.orders.has(id):
		return Homestead.GONE
	var order: Dictionary = land.state.orders[id]
	if order.is_out:
		return ON_ITS_WAY
	_pay(order.paid)
	land.change({"do": "order", "id": id, "order": null})
	land.change({"do": "called_off", "by": name, "from": order.from, "paid": order.paid})
	return ""


func _pay(more: int) -> void:
	var land := _home()
	land.today.spent = land.today.get("spent", 0) - more
	land.change({"do": "money", "money": land.state.money + more})


# Getting it here.

func step(seconds: float) -> void:
	_until_look -= seconds
	if _until_look > 0.0:
		return
	_until_look = LOOKS_EVERY
	var state := _home().state
	if not Pages.is_delivering(state) or state.orders.values().any(func(one): return one.is_out):
		return
	var due: Array = state.orders.keys().filter(func(id): return Pages.now(state) >= state.orders[id].due)
	if due.is_empty():
		return
	due.sort_custom(func(a, b): return state.orders[a].due < state.orders[b].due)
	_set_order(due[0], {"is_out": true})
	_home().traffic.send_truck(due[0])


# Everything on the road has gone for the night. Whatever hadn't got here comes in the morning.
func call_back() -> void:
	for id in _home().state.orders:
		if _home().state.orders[id].is_out:
			_set_order(id, {"is_out": false})


func put_off(id: int, why: String) -> void:
	var land := _home()
	if land.state.orders.has(id):
		_set_order(id, {"is_out": false, "due": Pages.soon(land.state, COMES_BACK)})
		land.change({"do": "put_off", "why": why})


func _set_order(id: int, fields: Dictionary) -> void:
	_home().change({"do": "order", "id": id, "order": _home().state.orders[id].merged(fields, true)})


# Where a pallet could go if the truck stopped here, as a build, or {}.
func place_by(x: float) -> Dictionary:
	var land := _home()
	var from := Vector2(x + BEHIND, 0.5)
	var places := []
	for cell in Plot.cells(Rect2i(floori(from.x) - ALONG, 0, ALONG * 2 + 1, BACK)):
		for turn in 2:
			places.append({"what": "pallet", "cell": cell, "turn": turn})
	places.sort_custom(func(a, b): return Plot.middle_of(a).distance_squared_to(from) < Plot.middle_of(b).distance_squared_to(from))
	for place in places:
		if not _is_planned(place) and Homestead.why_not_there(land.state, place, land.spots_here()) == "":
			return place
	return {}


func _is_planned(place: Dictionary) -> bool:
	var state := _home().state
	return Carpentry.is_wanted_in(state, place) or Plot.cells_of(place).any(func(cell): return state.plans.has(Edges.of_cell(cell)))


# The truck's here, so down it goes.
func unload(id: int, x: float) -> void:
	var land := _home()
	if not land.state.orders.has(id):
		return
	var place := place_by(x)
	if place.is_empty():
		put_off(id, NO_ROOM_FOR_IT)
		return
	var order: Dictionary = land.state.orders[id]
	var slots := Bag.empty(Pages.STACKS)
	for item in order.goods:
		Bag.put(slots, item, order.goods[item])
	var pallet: int = land.state.next_id
	land.change({"do": "order", "id": id, "order": null})
	land.change({"do": "build", "id": pallet, "build": place.merged({"left": 0, "slots": slots})})
	land.change({"do": "delivered", "from": order.from, "by": order.by, "id": pallet})
