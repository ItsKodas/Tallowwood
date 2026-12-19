class_name OldShops
extends RefCounted

# A save from before tills: the road sign sold goods, and menu boards set what a counter served. Now each counter, bell and
# honesty box has its own list, and the road sign only brings drivers. It's done once for each save (state.has_tills).

const NEED_A_SIGN := "Drivers need a road sign now. Put one up by the road"
const ONE_SIGN_NOW := "There's one road sign now. The others came down. Their wood and sticks are on a pallet by the sign."
const PILES_DONT_SELL := "Stockpiles don't sell now. Put %s in the new crate by the stall to sell it."
const BOXES_NOW := "Each shop that sold from the road sign has an honesty box now."
const NO_ROOM_FOR_A_BOX := "No room for an honesty box in %s. Its wood is on the pallet by the sign."
const ONE_SIGN_OWED := "There's one road sign now. The others came down."
const NO_ROOM_FOR_A_BOX_OWED := "No room for an honesty box in %s."
const SOME_DOWN := "Some of what was owed from the old signs is on a pallet by the road now. The rest goes down once there's space."
const NO_ROOM_FOR_A_PALLET := "No room for a pallet by the road. What's owed goes down once there's space."
const OWED_DOWN := "What was owed from the old signs is on a pallet by the road now."
const NO_ROOM_FOR_A_CRATE := "Put a crate in %s to sell %s"
# How far a menu board's counter's front could be from it, as Dishes used to say.
const MENU_WITHIN := 4.0
const SIGN := "sign"
# Where the pallet goes when there's no sign: along the road's middle.
const ROAD_MIDDLE := 0.5


# Makes the save's tills and gives the morning lines about it.
static func convert(state: Dictionary) -> Array:
	var lines := []
	# What goes on the pallet.
	var goods := {}
	var signs := _ids_of(state, SIGN)
	var old_sells := _sign_lists(state, signs)
	var has_extras := false
	var kept: int = 0 if signs.is_empty() else signs[0]
	var x: float = Plot.SIZE.x * ROAD_MIDDLE
	if kept != 0:
		x = Plot.middle_of(state.builds[kept]).x
		for extra in signs.slice(1):
			_add(goods, Things.BUILDS[SIGN].cost)
			Homestead.apply(state, {"do": "build", "id": extra, "build": null})
		has_extras = signs.size() > 1
	else:
		_add(goods, Things.BUILDS[SIGN].cost)
	# Each zone that sold from a sign.
	var zones := {}
	# {zone: where its first sign was}
	var nears := {}
	for sign in old_sells:
		var zone: int = old_sells[sign].zone
		if zone != 0:
			nears[zone] = nears.get(zone, old_sells[sign].near)
			var sells: Array = zones.get_or_add(zone, [])
			for item in old_sells[sign].sells:
				if not item in sells:
					sells.append(item)
	var zone_ids := zones.keys()
	zone_ids.sort()
	var is_boxed := false
	# Zone names with no room for a box.
	var no_room := []
	for zone in zone_ids:
		state.zones[zone].from_sign = true
		if zones[zone].is_empty():
			continue
		if _box_for(state, zone, nears[zone], zones[zone], goods):
			is_boxed = true
		else:
			no_room.append(state.zones[zone].name)
	if is_boxed:
		lines.append(BOXES_NOW)
	_boards_to_counters(state)
	for zone in zone_ids:
		for item in zones[zone]:
			if _is_stuck_in_a_pile(state, zone, item):
				var crate := {"what": "crate", "turn": 0, "left": 0, "by": "", "slots": Bag.empty(Things.BUILDS.crate.slots), "takes": {"tags": [], "items": [item]}}
				var spot := Homestead.free_spot_near(state, crate, nears[zone], state.zones[zone].cells)
				if spot.is_empty():
					lines.append(NO_ROOM_FOR_A_CRATE % [state.zones[zone].name, Things.ITEMS[item].name.to_lower()])
				else:
					Homestead.apply(state, {"do": "build", "id": state.next_id, "build": spot})
					lines.append(PILES_DONT_SELL % Things.ITEMS[item].name.to_lower())
	if kept != 0:
		state.builds[kept].erase("sells")
		state.builds[kept].erase("rests")
	_drop_planned_signs(state, kept != 0)
	_put_on_a_pallet(state, goods, x, applied(state))
	var is_owed: bool = state.has("owed_goods")
	# What the lines say about a pallet has to be true.
	var first := NEED_A_SIGN if kept == 0 else (ONE_SIGN_OWED if is_owed else ONE_SIGN_NOW) if has_extras else ""
	if first != "":
		lines.push_front(first)
	for name in no_room:
		lines.append((NO_ROOM_FOR_A_BOX_OWED if is_owed else NO_ROOM_FOR_A_BOX) % name)
	if is_owed:
		lines.append(NO_ROOM_FOR_A_PALLET)
	Zones.builds_changed()
	return lines


# {sign id: {zone, sells}} as the signs were, before any goes.
static func _sign_lists(state: Dictionary, signs: Array) -> Dictionary:
	var out := {}
	for id in signs:
		var build: Dictionary = state.builds[id]
		var sells: Array = []
		if build.get("sells") is Array:
			sells = build.sells.filter(func(item): return item is String and Things.ITEMS.has(item) and Tills.can_list(Tills.BOX, item))
		out[id] = {"zone": Zones.zone_of(state, id), "sells": sells, "near": Zones.cell_of(state, build)}
	return out


static func _ids_of(state: Dictionary, what: String) -> Array:
	var out: Array = state.builds.keys().filter(func(id): return id is int and state.builds[id].get("what") == what)
	out.sort()
	return out


static func _add(goods: Dictionary, more: Dictionary) -> void:
	for item in more:
		goods[item] = goods.get(item, 0) + more[item]


# An honesty box in the zone selling these, or else its cost on the pallet. Whether one was made.
static func _box_for(state: Dictionary, zone: int, near: Vector2i, sells: Array, goods: Dictionary) -> bool:
	var box := {"what": Tills.BOX, "turn": 0, "left": 0, "by": "", "coins": 0, "notes": [], "till": {"items": sells.duplicate(), "every_dish": false, "everything": false, "is_open": true}}
	var spot := Homestead.free_spot_near(state, box, near, state.zones[zone].cells)
	if spot.is_empty():
		_add(goods, Things.BUILDS[Tills.BOX].cost)
		return false
	Homestead.apply(state, {"do": "build", "id": state.next_id, "build": spot})
	return true


# Each counter and bell sells the dishes of the boards that were for it.
static func _boards_to_counters(state: Dictionary) -> void:
	var lists := {}
	for id in state.builds.keys():
		var counter: Dictionary = state.builds[id]
		if id is int and Dishes.is_serving_spot(state, counter):
			lists[id] = {"items": [], "every_dish": false, "everything": false, "is_open": false}
	var boards := _ids_of(state, "menu_board")
	for id in boards:
		var board: Dictionary = state.builds[id]
		# An unfinished board never set a menu.
		if board.get("left", 0) > 0:
			continue
		var counter := _counter_for(state, board)
		if counter == 0:
			continue
		var list: Dictionary = lists[counter]
		for dish in board.get("menu", []):
			if dish is String and Things.ITEMS.has(dish) and Dishes.is_dish(dish) and not dish in list.items:
				list.items.append(dish)
		# Only a finished board that was switched on counted as open.
		list.is_open = list.is_open or board.get("is_open", false) == true
	for id in lists:
		state.builds[id].till = lists[id]


# The serving spot a menu board was for: the nearest whose front was close enough, or 0.
static func _counter_for(state: Dictionary, board: Dictionary) -> int:
	var best := 0
	var least := MENU_WITHIN
	for id in state.builds:
		var build: Dictionary = state.builds[id]
		if build.left <= 0 and Dishes.is_serving_spot(state, build):
			var far: float = Dishes.queue_spots(state, build)[0].distance_to(Plot.middle_of(board))
			if far <= least:
				best = id
				least = far
	return best


# Whether the zone has this in a stockpile and nowhere set up for it that sells.
static func _is_stuck_in_a_pile(state: Dictionary, zone: int, item: String) -> bool:
	var in_pile := false
	for id in Zones.storage_in(state, zone):
		var build: Dictionary = state.builds[id]
		if Things.is_stockpile(build.what):
			in_pile = in_pile or Bag.count(build.get("slots", []), item) > 0
		elif Storing.is_set_for(build, item):
			return false
	return in_pile


static func _drop_planned_signs(state: Dictionary, has_built: bool) -> void:
	var plans: Array = state.wanted.keys().filter(func(id): return id is int and state.wanted[id].get("what") == SIGN)
	plans.sort()
	for id in plans.slice(0 if has_built else 1):
		state.wanted.erase(id)


# What was made of the signs that came down, on pallets by the road: as many as it takes, each as full as it goes. What
# can't be put down for want of room stays in state.owed_goods and goes down on a later load, so nothing is ever lost.
static func _put_on_a_pallet(state: Dictionary, goods: Dictionary, x: float, put: Callable) -> void:
	var owed: Dictionary = state.get_or_add("owed_goods", {})
	_add(owed, goods)
	var left := owed.duplicate()
	while not left.is_empty():
		var slots := Bag.empty(Pages.STACKS)
		var over := {}
		for item in left:
			var spilled := Bag.put(slots, item, left[item])
			if spilled > 0:
				over[item] = spilled
		var place := Orders.place_in(state, x, Orders.room_in(state), [])
		if place.is_empty():
			place = Homestead.free_spot_near(state, {"what": "pallet", "turn": 0}, Vector2i(int(x), 1))
		if place.is_empty():
			break
		put.call(state.next_id, place.merged({"left": 0, "by": "", "slots": slots}))
		left = over
	owed.clear()
	owed.merge(left)
	if owed.is_empty():
		state.erase("owed_goods")


# On a later load or morning: whatever couldn't be put down at the conversion, for want of room, goes down if there's room now.
# put is how a build goes down: Homestead.apply on a load, a change from the host in the morning. Whether any went down.
static func put_owed(state: Dictionary, put: Callable) -> bool:
	if not state.get("owed_goods") is Dictionary or state.owed_goods.is_empty():
		return false
	var before: Dictionary = state.owed_goods.duplicate()
	_put_on_a_pallet(state, {}, Plot.SIZE.x * ROAD_MIDDLE, put)
	if state.get("owed_goods", {}) == before:
		return false
	Zones.builds_changed()
	return true


# What to say after put_owed went down: all of it, or some.
static func down_line(state: Dictionary) -> String:
	return SOME_DOWN if state.has("owed_goods") else OWED_DOWN


# Puts a build straight into the state, as a load does.
static func applied(state: Dictionary) -> Callable:
	return func(id: int, build: Dictionary) -> void: Homestead.apply(state, {"do": "build", "id": id, "build": build})
