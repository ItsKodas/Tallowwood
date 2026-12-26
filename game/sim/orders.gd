class_name Orders
extends RefCounted

# What's been ordered from the phone book, and getting it here. The host's only, apart from what's static.
#
# state.orders is {id: {from, goods, paid, by, day, due, is_out}}, day being when it was placed, numbered along with the builds. It stays there until the moment its
# pallet's on the ground, so nothing's lost if the day ends or the game's closed while the truck's on the road. A town order,
# from TownTrade.FROM, also has buyers: everyone who's bought something on it, first to last. Only buying in town makes one,
# and it's never cancelled or counted towards Pages.MOST_ORDERS. One staff placed (SeedOrders) has staff: true and nobody's name. One from
# Pages.WATER has no goods, and water: how much. There's only ever one of those, and it goes in the tank.

const LOOKS_EVERY := 1.0
# How many hours until it tries again if there was nowhere to stop, or nowhere to put it down. After that it's once a morning.
const COMES_BACK := 0.5
const COMES_BACK_LATER := 2.0
# How far from the truck a pallet can go: along the road, and back from it.
const ALONG := 8
const BACK := 5
# Nearly always the first will do. Whoever's standing there is all that could be wrong with it.
const MOST_TRIED := 12
# Off the back of it.
const BEHIND := 2.0

const OUT_OF_SEASON := "They haven't got that in now."
const TOO_DEAR := "That's more than you have."
const TOO_MUCH := "That's %d stacks. A pallet holds %d."
const TOO_MANY := "Only %d orders can be on their way at once. Wait for one, or cancel one."
const TANK_FULL := "The tank hasn't room for a load of water yet."
const WATER_COMING := "There's water on its way already."
const NO_TANK_ROOM := "The tank only has room for %d more."
const ON_ITS_WAY := "The truck's already on its way."
const NO_PARKING := "The delivery truck couldn't find room to stop. It'll come round again soon."
const NO_PARKING_MARKED := "The delivery truck found the roadside marked No parking. Clear a stretch on the phone, or build a bay for it."
const NO_PARKING_PATHS := "The delivery truck couldn't stop without blocking a path or road to the highway. Build a bay for it."
const NO_ROOM_FOR_IT := "There was nowhere by the highway to put a pallet down. Clear two tiles near the mailbox, and it'll try again later."
const NO_ROOM_BY_BAY := "There was nowhere beside the delivery bay to put a pallet down. Clear two tiles beside it, and it'll try again later."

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
			if state.orders[id].from == TownTrade.FROM and not state.orders[id].get("buyers") is Array:
				state.orders[id].buyers = [state.orders[id].by]


# How many orders are on their way from the phone, which is what Pages.MOST_ORDERS counts. The town pallet isn't one, nor is water.
static func counted(in_state: Dictionary) -> int:
	return in_state.orders.values().filter(func(one): return not one.get("from") in [TownTrade.FROM, Pages.WATER]).size()


# What people ask for. Each gives "" if it's done, or why not.

# is_staff is for one staff place themselves, with no name.
func order(name: String, from: String, goods: Dictionary, way: String, is_staff := false) -> String:
	var land := _home()
	if not Pages.is_listed(from) or not way in [Pages.STANDARD, Pages.EXPRESS] or goods.is_empty():
		return Homestead.NONSENSE
	var sells: Dictionary = Pages.BUSINESSES[from].sells
	if not goods.keys().all(func(item): return sells.has(item) and goods[item] is int and goods[item] > 0 and goods[item] <= Things.STACK * Pages.STACKS and goods[item] % Pages.pack_of(item) == 0):
		return Homestead.NONSENSE
	if not goods.keys().all(func(item): return Pages.has_in(land.state, item)):
		return OUT_OF_SEASON
	if not goods.keys().all(func(item): return Unlocks.is_item_open(land.state, item)):
		return Unlocks.NOT_YET
	if Pages.stacks(goods) > Pages.STACKS:
		return TOO_MUCH % [Pages.stacks(goods), Pages.STACKS]
	if counted(land.state) >= Pages.MOST_ORDERS:
		return TOO_MANY % Pages.MOST_ORDERS
	var paid := Pages.price(from, goods) + Pages.fee(from, way)
	if paid > land.state.money:
		return TOO_DEAR
	_pay(-paid, {"spent": Books.split(from, goods, paid)})
	var due := Pages.due(land.state, from, way)
	var order := {"from": from, "goods": goods.duplicate(), "paid": paid, "by": name, "day": land.state.day, "due": due, "is_out": false}
	if is_staff:
		order.staff = true
	land.change({"do": "order", "id": land.state.next_id, "order": order})
	land.change({"do": "ordered", "by": name, "from": from, "paid": paid, "staff": is_staff})
	if from == "seeds":
		land.staff.seed_orders.look_soon()
	return ""


# A load of water for the tank, in whole BYs that it has room for now.
func order_water(name: String, many: int) -> String:
	var land := _home()
	if many <= 0 or many % Pages.BY != 0:
		return Homestead.NONSENSE
	if Pages.water_order(land.state) != 0:
		return WATER_COMING
	var most := Pages.most_water(land.state)
	if most == 0:
		return TANK_FULL
	if many > most:
		return NO_TANK_ROOM % Water.room_in(land.state)
	var paid := Pages.water_price(many)
	if paid > land.state.money:
		return TOO_DEAR
	_pay(-paid, {"spent": {Books.WATER: paid}})
	land.change({"do": "order", "id": land.state.next_id, "order": {"from": Pages.WATER, "goods": {}, "water": many, "paid": paid, "by": name, "day": land.state.day, "due": Pages.due(land.state, Pages.WATER, Pages.STANDARD), "is_out": false}})
	land.change({"do": "ordered", "by": name, "from": Pages.WATER, "paid": paid, "staff": false})
	return ""


# All of it comes back, until the truck's on the road.
func cancel(name: String, id: int) -> String:
	var land := _home()
	if not land.state.orders.has(id):
		return Homestead.GONE
	var order: Dictionary = land.state.orders[id]
	if order.from == TownTrade.FROM:
		return Homestead.NONSENSE
	if order.is_out:
		return ON_ITS_WAY
	_give_back(order, order.paid)
	# They'd only place it again.
	if SeedOrders.is_theirs(order):
		land.today.no_seed_orders = true
	land.change({"do": "order", "id": id, "order": null})
	if order.from == "seeds":
		land.staff.seed_orders.called_off(order.goods)
	land.change({"do": "called_off", "by": name, "from": order.from, "paid": order.paid})
	return ""


# why says what it was for, for the books: got or spent, by kind.
func _pay(more: int, why: Dictionary) -> void:
	var land := _home()
	land.today.spent = land.today.get("spent", 0) - more
	land.change({"do": "money", "money": land.state.money + more}.merged(why))


# Some or all of what an order cost comes back. On the day it was placed it's as if it was never spent, and after that it's
# money that came in.
func _give_back(order: Dictionary, much: int) -> void:
	var why := {"got": {Books.BACK: much}}
	if order.get("day", 0) == _home().state.day:
		var parts := Books.split(order.from, order.goods, much)
		for kind: String in parts:
			parts[kind] = -parts[kind]
		why = {"spent": parts}
	_pay(much, why)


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
	_home().traffic.send_truck(due[0], state.orders[due[0]].from == Pages.WATER)


# Everything on the road has gone for the night. Whatever hadn't got here comes in the morning.
func call_back() -> void:
	for id in _home().state.orders:
		if _home().state.orders[id].is_out:
			_set_order(id, {"is_out": false})


func put_off(id: int, why: String) -> void:
	var land := _home()
	if not land.state.orders.has(id):
		return
	var tries: int = land.state.orders[id].get("tries", 0)
	var is_full := why == NO_ROOM_FOR_IT or why == NO_ROOM_BY_BAY
	var due := Pages.first_thing(land.state) if is_full and tries > 0 else Pages.soon(land.state, COMES_BACK_LATER if is_full else COMES_BACK)
	_set_order(id, {"is_out": false, "due": due, "tries": tries + int(is_full)})
	land.change({"do": "put_off", "why": why})


func _set_order(id: int, fields: Dictionary) -> void:
	_home().change({"do": "order", "id": id, "order": _home().state.orders[id].merged(fields, true)})


# The tiles by the road with room on them that can be walked to, and whether each is out of the way of everything people use.
# Found once for everywhere the truck could stop, because it means going through every build there is.
func room() -> Dictionary:
	return room_in(_home().state)


# The same, for any state, so a bay being placed can say whether a pallet would fit beside it.
static func room_in(state: Dictionary) -> Dictionary:
	var strip := Rect2i(0, 0, Plot.SIZE.x, BACK)
	var out := {}
	for cell in _walked_to(Plot.blocked(state)):
		if strip.has_point(cell) and not (state.wild.has(cell) or state.soil.has(cell) or state.floors.has(cell) or state.roofs.has(cell) or state.plans.has(Edges.of_cell(cell))):
			out[cell] = true
	for build in state.builds.values() + state.wanted.values():
		# Up on a table or a window ledge, it's not on the ground.
		if Plot.area(build).position.y > BACK + 1 or Tops.rides(build):
			continue
		for cell in Plot.cells_of(build):
			out.erase(cell)
		for cell in Plot.access(build):
			if out.has(cell):
				out[cell] = false
	for edge in state.walls:
		if state.walls[edge].what == "door":
			for cell in Edges.sides(edge):
				if out.has(cell):
					out[cell] = false
	return out


# Everywhere someone could walk to from the side of the road.
static func _walked_to(blocked: Obstacles) -> Dictionary:
	var out := {}
	var next: Array[Vector2i] = []
	for x in Plot.SIZE.x:
		next.append(Vector2i(x, -1))
		out[Vector2i(x, -1)] = true
	while not next.is_empty():
		var cell: Vector2i = next.pop_back()
		for side in Plot.SIDES:
			var beside: Vector2i = cell + side
			if not out.has(beside) and Plot.is_land(beside) and blocked.is_open(cell, beside):
				out[beside] = true
				next.append(beside)
	return out


# Whether the truck bringing this could be unloaded from here. Water only needs somewhere to stop.
func can_unload(id: int, x: float, among: Dictionary) -> bool:
	return is_water(id) or not place_by(x, among).is_empty()


func is_water(id: int) -> bool:
	return _home().state.orders.get(id, {}).get("from", "") == Pages.WATER


# Where a pallet could go if the truck stopped here, as a build, or {}. It only goes in somebody's way if there's nowhere else.
func place_by(x: float, among := room()) -> Dictionary:
	var land := _home()
	return place_in(land.state, x, among, land.spots_here(), land.in_the_way())


# Whether a truck in this bay would have somewhere to put its pallet, nobody standing anywhere.
static func has_pallet_room(state: Dictionary, bay: Dictionary) -> bool:
	return not place_in(state, Parking.spot_of(bay), room_in(state), []).is_empty()


# The same, for any state, with whoever's standing where. blocked is what nobody can walk through, if it's known already.
static func place_in(state: Dictionary, x: float, among: Dictionary, spots: Array, blocked: Obstacles = null) -> Dictionary:
	var from := Vector2(x + BEHIND, 0.5)
	var places := []
	for cell in Plot.cells(Rect2i(floori(from.x) - ALONG, 0, ALONG * 2 + 1, BACK)):
		if not among.has(cell):
			continue
		for turn in 2:
			var other: Vector2i = cell + [Vector2i.RIGHT, Vector2i.DOWN][turn]
			if among.has(other) and not state.walls.has(Edges.between(cell, other)):
				var place := {"what": "pallet", "cell": cell, "turn": turn}
				places.append([not (among[cell] and among[other]), Plot.middle_of(place).distance_squared_to(from), place])
	places.sort_custom(func(a, b): return a[1] < b[1] if a[0] == b[0] else b[0])
	if blocked == null:
		blocked = Plot.blocked(state)
	for one in places.slice(0, MOST_TRIED):
		if not _is_planned(state, one[2]) and Homestead.why_not_there(state, one[2], spots) == "" and leaves_a_way(one[2], blocked):
			return one[2]
	return {}


# Whether everywhere beside a pallet here can still be walked to. It could be put in the only gap in a fence.
static func leaves_a_way(place: Dictionary, blocked: Obstacles) -> bool:
	var taken := Plot.cells_of(place)
	var beside := {}
	for cell in taken:
		for side in Plot.SIDES:
			if not cell + side in taken and Plot.can_walk_on(cell + side) and blocked.is_open(cell, cell + side):
				beside[cell + side] = true
	if beside.size() < 2:
		return true
	var can := func(from, to): return not to in taken and Plot.can_walk_on(to) and blocked.is_open(from, to)
	# Nearly always there's a way right round it, so that's looked for first.
	var close := Plot.area(place).grow(2)
	for reaches in [Roofs.spread(beside.keys()[0], func(from, to): return close.has_point(to) and can.call(from, to)), null]:
		if reaches == null:
			reaches = Roofs.spread(beside.keys()[0], can)
		if beside.keys().all(func(cell): return reaches.has(cell)):
			return true
	return false


static func _is_planned(state: Dictionary, place: Dictionary) -> bool:
	return Carpentry.is_wanted_in(state, place) or Plot.cells_of(place).any(func(cell): return state.plans.has(Edges.of_cell(cell)))


# The truck's here, so down it goes.
func unload(id: int, x: float) -> void:
	var land := _home()
	if not land.state.orders.has(id):
		return
	if is_water(id):
		_pour(id)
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
	var build := place.merged({"left": 0, "slots": slots})
	# Who sent it, for the card that says to collect it (Deliveries).
	if order.from != TownTrade.FROM:
		build.from_shop = order.from
	if SeedOrders.is_theirs(order):
		build.for_staff = true
	var news := {"do": "delivered", "from": order.from, "by": order.by, "id": pallet}
	# A town pallet says who it's from.
	if order.from == TownTrade.FROM:
		build.from_town = order.buyers.duplicate()
		news.buyers = order.buyers.duplicate()
	land.change({"do": "build", "id": pallet, "build": build})
	land.costs.bought(order.from, order.goods, order.paid)
	land.change(news)
	# Ray, Col and Dot remember a phone order of ours once it's here.
	var shop := Town.shop_for(order.from)
	if shop != "" and not SeedOrders.is_theirs(order):
		land.town_trade.remember(shop, order.by, TownTrade.main_item(order.from, order.goods))


# The water goes in the tank, wherever that is. It may have rained since, so what there's no room for goes back, and so does what
# it cost.
func _pour(id: int) -> void:
	var land := _home()
	var order: Dictionary = land.state.orders[id]
	var goes := mini(order.water, Water.room_in(land.state))
	land.change({"do": "order", "id": id, "order": null})
	if goes > 0:
		land.watering.pour_in(goes)
	var back: int = clampi(order.paid - Pages.water_price(goes), 0, order.paid)
	if back > 0:
		_give_back(order, back)
	land.change({"do": "water_came", "id": Water.tank_in(land.state), "many": goes, "back": back})
