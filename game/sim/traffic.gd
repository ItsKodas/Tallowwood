class_name Traffic
extends RefCounted

# The highway: who drives past, who pulls over for what's on the sign, and what they buy. The host's only. Everyone else
# gets packed(), a few times a second.

const KINDS := ["car", "car", "car", "ute", "ute", "caravan", "semi"]
# In cells, as Highway draws them. A truck only comes with something that's been ordered.
const LENGTHS := {"car": 3.0, "ute": 3.2, "caravan": 6.4, "semi": 8.0, "truck": 4.8, "ambulance": 4.0}
# Vehicles come and go well past the edge of what anyone can see.
const BEYOND := 34.0
const CRUISE := 8.5
const BRAKES := 3.2
const PICKS_UP := 2.6
# How far off a sign can be read.
const READS_FROM := 32.0
const GAP := 2.5
const SPOTS := [0.0, 8.0, -8.0, 4.0, -4.0, 2.0, -2.0, 6.0, -6.0, 12.0, -12.0, 10.0, -10.0, 14.0, -14.0, 16.0, -16.0, 20.0, -20.0]
# How far each takes to change lanes on the way in and out, and how far it rolls on straight before it stops. Long ones need
# longer.
const TURNS_IN := {"car": 6.5, "ute": 6.5, "caravan": 10.0, "semi": 12.0, "truck": 8.5, "ambulance": 7.0}
const ROLLS_ON := {"car": 1.5, "ute": 1.5, "caravan": 3.0, "semi": 4.0, "truck": 2.2, "ambulance": 1.6}
const TURNS_OUT := {"car": 6.0, "ute": 6.0, "caravan": 9.5, "semi": 12.0, "truck": 8.0, "ambulance": 6.5}
const STRAIGHT_OUT := 0.5
# Nobody pulls out with someone this close behind, or this close in front, from bumper to bumper.
const LOOKS_BACK := 18.5
const LOOKS_AHEAD := 6.5
# An ambulance goes as soon as there's half that, and everyone lets it in.
const PUSHES_IN := 0.5
# This far through changing lanes, it's clear of whoever's parked.
const CLEAR_AFTER := 0.62
const IN_A_HURRY := 0.6
const HALF_WIDE := 0.75
const ROOM_TO_STAND := 0.4
const ONTO_THE_GRASS := 0.6
# How many things they might stop for, out of what's gathered and again out of what's grown. Each only buys one of them, so selling
# both means more of them stop, not that they spend more.
const WANTS := 2
# How long a truck stands there before and after its pallet's down, and how far off it picks where to stop.
const UNLOADS := Vector2(1.6, 1.4)
const PICKS_FROM := 26.0
const WALK := 2.1
const SHOP_SECONDS := 1.4
const DOOR := -0.5
# How far the driver's door is in front of the middle.
const DOORS := {"car": 0.0, "ute": 0.2, "caravan": 1.8, "semi": 2.4, "truck": 1.2, "ambulance": 1.0}

# Nobody gets out of these to buy anything.
const AT_WORK := ["truck", "ambulance"]

const DRIVING := 0
const PULLING_IN := 1
const PARKED := 2
const LEAVING := 3

# {id, kind, x, y, way, speed, cruise, doing, spot, wants, many}
var vehicles: Array[Dictionary] = []
# {id, at, facing, way, doing, item, many, from, wait, carries}, with the same id as their vehicle. doing is "in",
# "shopping", "back" or "gone". is_stuck means there's no way back, so they go straight through.
var shoppers: Array[Dictionary] = []

var _land: WeakRef
var _next_id := 1
var _until_next := [1.0, 2.5]
var _luck := RandomNumberGenerator.new()


func _init(land: Homestead) -> void:
	_land = weakref(land)
	_luck.randomize()


func clear() -> void:
	vehicles.clear()
	shoppers.clear()


func step(seconds: float) -> void:
	for side in 2:
		_until_next[side] -= seconds
		if _until_next[side] <= 0.0:
			_until_next[side] = _luck.randf_range(0.5, 1.5) * Day.SECONDS_AN_HOUR / Day.traffic(_home().state.hour)
			add(side == 0)
	for vehicle in vehicles:
		_drive(vehicle, seconds)
	vehicles = vehicles.filter(func(one): return one.x > -BEYOND - 1.0 and one.x < Plot.SIZE.x + BEYOND + 1.0)
	for shopper in shoppers:
		_shop(shopper, seconds)
	shoppers = shoppers.filter(func(one): return one.doing != "gone")


func _home() -> Homestead:
	return _land.get_ref()


# near is this side of the road, the only one that can pull over.
func add(near: bool, kind := "", wants := []) -> Dictionary:
	var wanted := wants.duplicate()
	if wants.is_empty() and near and _luck.randf() > IN_A_HURRY:
		for goods: Array in [Things.GATHERED.duplicate(), Things.PRODUCE.duplicate()]:
			for i in WANTS:
				wanted.insert(_luck.randi() % (wanted.size() + 1), goods.pop_at(_luck.randi() % goods.size()))
	var vehicle := {
		"id": _next_id, "kind": kind if kind != "" else KINDS[_luck.randi() % KINDS.size()], "x": Plot.SIZE.x + BEYOND if near else -BEYOND,
		"y": Plot.NEAR_LANE if near else Plot.FAR_LANE, "way": -1 if near else 1, "speed": CRUISE, "cruise": CRUISE * _luck.randf_range(0.85, 1.1),
		"doing": DRIVING, "spot": 0.0, "wants": wanted, "many": roundi(_luck.randi_range(2, 6) * _home().more_hands()),
	}
	_next_id += 1
	vehicles.append(vehicle)
	return vehicle


# With something that was ordered.
func send_truck(order: int) -> void:
	add(true, "truck").merge({"wants": [], "order": order}, true)


# It stops by the sign, or where everyone first came in, if there's room for it there and for a pallet beside it.
func _think_about_unloading(vehicle: Dictionary) -> void:
	var sign: Variant = _sign_ahead(vehicle, false)
	var by: float = Plot.START.x if sign == null else sign
	if vehicle.x - by > PICKS_FROM:
		return
	var orders := _home().orders
	var spots := spots_for(vehicle, by)
	var room := orders.room()
	for spot in spots:
		if not orders.place_by(spot, room).is_empty():
			vehicle.merge({"doing": PULLING_IN, "spot": spot, "wait": UNLOADS.x}, true)
			return
	orders.put_off(vehicle.order, Orders.NO_PARKING if spots.is_empty() else Orders.NO_ROOM_FOR_IT)
	vehicle.erase("order")


func _unload(vehicle: Dictionary, seconds: float) -> void:
	vehicle.wait = vehicle.get("wait", 0.0) - seconds
	if vehicle.wait > 0.0:
		return
	if vehicle.has("order"):
		_home().orders.unload(vehicle.order, vehicle.spot)
		vehicle.erase("order")
		vehicle.wait = UNLOADS.y
	else:
		vehicle.doing = LEAVING


func _drive(vehicle: Dictionary, seconds: float) -> void:
	match vehicle.doing:
		DRIVING:
			if vehicle.has("order"):
				_think_about_unloading(vehicle)
			if not vehicle.wants.is_empty():
				_think_about_stopping(vehicle)
			vehicle.speed = move_toward(vehicle.speed, minf(vehicle.cruise, _room_ahead(vehicle)), BRAKES * 2.0 * seconds)
		PULLING_IN:
			var left: float = vehicle.x - vehicle.spot
			var most := minf(minf(sqrt(2.0 * BRAKES * maxf(left, 0.0)) + 0.25, vehicle.cruise), _room_ahead(vehicle))
			vehicle.speed = move_toward(vehicle.speed, most, (PICKS_UP if most > vehicle.speed else BRAKES * 2.0) * seconds)
			if left <= 0.05:
				vehicle.doing = PARKED
				vehicle.speed = 0.0
				if not vehicle.kind in AT_WORK:
					_send_in(vehicle)
				return
		PARKED:
			if vehicle.kind == "truck":
				_unload(vehicle, seconds)
			return
		LEAVING:
			if vehicle.speed == 0.0 and not _can_pull_out(vehicle):
				return
			vehicle.speed = move_toward(vehicle.speed, minf(vehicle.cruise, _room_ahead(vehicle)), PICKS_UP * seconds)
			if vehicle.spot - vehicle.x > STRAIGHT_OUT + TURNS_OUT[vehicle.kind]:
				vehicle.doing = DRIVING
	vehicle.x += vehicle.way * vehicle.speed * seconds
	vehicle.y = across(vehicle.kind, vehicle.way, vehicle.doing, vehicle.spot, vehicle.x)


# How far across the road something is, from how far along it's got. The same sum on every PC, so it's smooth however often
# there's news.
static func across(kind: String, way: float, doing: int, spot: float, x: float) -> float:
	if way > 0.0:
		return Plot.FAR_LANE
	match doing:
		PULLING_IN:
			return lerpf(Plot.LAYBY, Plot.NEAR_LANE, smoothstep(ROLLS_ON[kind], ROLLS_ON[kind] + TURNS_IN[kind], x - spot))
		PARKED:
			return Plot.LAYBY
		LEAVING:
			return lerpf(Plot.LAYBY, Plot.NEAR_LANE, smoothstep(STRAIGHT_OUT, STRAIGHT_OUT + TURNS_OUT[kind], spot - x))
	return Plot.NEAR_LANE


# As fast as it can go without running into whoever's in front. Spots are only
# picked where there's room to get in and out round anyone parked, so those don't count.
func _room_ahead(vehicle: Dictionary) -> float:
	var room := 99.0
	for other in vehicles:
		var is_let_in: bool = other.kind == "ambulance" and other.doing == LEAVING and other.speed > 0.0 and vehicle.way < 0
		if other.id != vehicle.id and (absf(other.y - vehicle.y) < 1.2 or is_let_in) and not (vehicle.doing in [PULLING_IN, LEAVING] and _is_waiting(other) and other.doing != DRIVING):
			var ahead: float = (other.x - vehicle.x) * vehicle.way
			if ahead > 0.0:
				room = minf(room, ahead - (LENGTHS[other.kind] + LENGTHS[vehicle.kind]) / 2.0)
	return maxf(room - GAP, 0.0) * 1.2


static func _is_waiting(vehicle: Dictionary) -> bool:
	return vehicle.doing == PARKED or vehicle.doing == LEAVING and vehicle.speed == 0.0


# Anyone else who's waiting to pull out lets the first one go.
func _can_pull_out(vehicle: Dictionary) -> bool:
	var share := PUSHES_IN if vehicle.kind == "ambulance" else 1.0
	return vehicles.all(func(other):
		var halves: float = (LENGTHS[other.kind] + LENGTHS[vehicle.kind]) / 2.0
		return other.id == vehicle.id or other.way == 1 or _is_waiting(other) or other.x < vehicle.x - LOOKS_AHEAD * share - halves or other.x > vehicle.x + LOOKS_BACK * share + halves)


static func _door_of(vehicle: Dictionary) -> Vector2:
	return Vector2(vehicle.spot - DOORS[vehicle.kind], DOOR)


func _think_about_stopping(vehicle: Dictionary) -> void:
	var sign: Variant = _sign_ahead(vehicle)
	if sign == null:
		return
	var offer := Homestead.on_offer(_home().state)
	var wanted: Array = vehicle.wants.filter(func(item): return offer.has(item))
	# They've made up their mind, one way or the other.
	vehicle.wants = []
	if wanted.is_empty():
		return
	var spots := spots_for(vehicle, sign)
	if not spots.is_empty():
		vehicle.merge({"doing": PULLING_IN, "spot": spots[0], "wants": wanted}, true)
		return
	_home().today.no_space += 1
	_home().change({"do": "drove_on", "id": vehicle.id})


# Where it could pull over near here, best first. Anywhere that someone's standing comes last, and they get nudged along.
func spots_for(vehicle: Dictionary, by: float) -> Array:
	var out := []
	var last := []
	for aside in SPOTS:
		var spot := clampf(by + aside, 4.0, Plot.SIZE.x - 4.0)
		if not (spot in out or spot in last) and vehicle.x - spot > maxf(12.0, ROLLS_ON[vehicle.kind] + TURNS_IN[vehicle.kind]) and vehicles.all(func(other): return _leaves_room(other, vehicle, spot)):
			(last if _has_someone_in_it(vehicle.kind, spot) else out).append(spot)
	return out + last


# Anywhere that it would nudge them from, which reaches a little onto the grass.
func _has_someone_in_it(kind: String, spot: float) -> bool:
	var half: float = LENGTHS[kind] / 2.0 + ROOM_TO_STAND
	return _home().spots_here().any(func(at): return at.y < Plot.LAYBY + HALF_WIDE + ROOM_TO_STAND + ONTO_THE_GRASS and at.x > spot - half and at.x < spot + half + ROLLS_ON[kind])


static func _leaves_room(other: Dictionary, vehicle: Dictionary, spot: float) -> bool:
	if other.doing == DRIVING:
		return true
	var between: float = absf(other.spot - spot) - (LENGTHS[other.kind] + LENGTHS[vehicle.kind]) / 2.0
	# Traffic goes towards 0 on this side. Whoever's further back has to get out round the one in front.
	var behind: String = vehicle.kind if spot > other.spot else other.kind
	var needs: float = STRAIGHT_OUT + TURNS_OUT[behind] * CLEAR_AFTER
	if spot < other.spot:
		# And I have to get in past them.
		needs = maxf(needs, ROLLS_ON[vehicle.kind] + TURNS_IN[vehicle.kind] * CLEAR_AFTER)
	return between >= needs


# The middle of the nearest painted sign that's ahead and close enough to read, or any sign at all, or null.
func _sign_ahead(vehicle: Dictionary, is_read := true) -> Variant:
	var out: Variant = null
	for build in _home().state.builds.values():
		if build.has("sells") and build.left <= 0 and not (is_read and build.sells.is_empty()):
			var at := Plot.middle(Plot.area(build)).x
			if vehicle.x > at and (not is_read or vehicle.x - at < READS_FROM) and (out == null or at > out):
				out = at
	return out


func _send_in(vehicle: Dictionary) -> void:
	_home().today.stopped += 1
	var shopper := {
		"id": vehicle.id, "at": _door_of(vehicle), "facing": PI / 2.0, "way": [], "doing": "in", "item": "", "many": vehicle.many,
		"from": 0, "wait": 0.6, "carries": "",
	}
	shoppers.append(shopper)
	_find_goods(shopper, vehicle.wants)
	# Once is enough, so they don't stop again further along.
	vehicle.wants = []


# Off to the nearest storage with something they want that they can walk to.
func _find_goods(shopper: Dictionary, wants: Array) -> void:
	var state := _home().state
	var offer := Homestead.on_offer(state)
	var blocked := _home().in_the_way()
	for item in wants:
		for id in offer.get(item, []):
			var way: Variant = Plot.way(Vector2i(shopper.at.floor()), Plot.beside(state.builds[id], blocked), blocked)
			if way != null:
				shopper.merge({"way": way, "item": item, "from": id}, true)
				return
	if wants.any(func(item): return offer.has(item)):
		_home().today.no_way += 1
		_home().change({"do": "no_way", "at": shopper.at})
	shopper.doing = "back"


func _shop(shopper: Dictionary, seconds: float) -> void:
	if shopper.wait > 0.0:
		shopper.wait -= seconds
		return
	if not shopper.way.is_empty():
		_walk(shopper, seconds)
		return
	match shopper.doing:
		"in":
			shopper.doing = "shopping"
			shopper.wait = SHOP_SECONDS
			var builds: Dictionary = _home().state.builds
			if builds.has(shopper.from):
				shopper.facing = (Plot.middle(Plot.area(builds[shopper.from])) - shopper.at).angle()
		"shopping":
			if _home().sell(shopper.item, maxi(shopper.many / Things.ITEMS[shopper.item].get("bulk", 1), 1), shopper.from, shopper.at) > 0:
				shopper.carries = shopper.item
			_head_back(shopper)
		"back":
			shopper.doing = "gone"
			_car_of(shopper).doing = LEAVING


func _car_of(shopper: Dictionary) -> Dictionary:
	return vehicles.filter(func(one): return one.id == shopper.id)[0]


# Whatever's been built in the way since, they get back to their car.
func _head_back(shopper: Dictionary) -> void:
	shopper.doing = "back"
	var door := Vector2i(_door_of(_car_of(shopper)).floor())
	var way: Variant = Plot.way(Vector2i(shopper.at.floor()), {door: true}, _home().in_the_way())
	shopper.way = [door] if way == null else way
	shopper.is_stuck = way == null


# Storage has gone somewhere else, so whoever's on the way to it goes there instead.
func has_moved(id: int) -> void:
	for shopper in shoppers:
		if shopper.doing == "in" and shopper.from == id:
			_look_again(shopper)


# Something's been built across the way. Round it, if they can still get there.
func _look_again(shopper: Dictionary) -> void:
	var builds: Dictionary = _home().state.builds
	var blocked := _home().in_the_way()
	if shopper.doing == "in" and builds.has(shopper.from):
		var way: Variant = Plot.way(Vector2i(shopper.at.floor()), Plot.beside(builds[shopper.from], blocked), blocked)
		if way != null:
			shopper.way = way
			return
		_home().today.no_way += 1
		_home().change({"do": "no_way", "at": shopper.at})
	_head_back(shopper)


func _walk(shopper: Dictionary, seconds: float) -> void:
	var here := Vector2i(shopper.at.floor())
	if not shopper.get("is_stuck", false) and here != shopper.way[0] and not _home().in_the_way().is_open(here, shopper.way[0]):
		_look_again(shopper)
		if shopper.way.is_empty():
			return
	var to: Vector2 = Vector2(shopper.way[0]) + Vector2.ONE * 0.5
	if shopper.at.distance_to(to) > 0.02:
		shopper.facing = (to - shopper.at).angle()
	shopper.at = shopper.at.move_toward(to, WALK * seconds)
	if shopper.at.distance_to(to) <= 0.02:
		shopper.way.pop_front()


const VEHICLE_FIELDS := 8
const SHOPPER_FIELDS := 5


# Small, because it's sent so often: vehicles as [id, kind, x, y, speed, way, doing, spot] and people as [id, x, y, facing, goods].
func packed() -> Dictionary:
	var cars := PackedFloat32Array()
	for one in vehicles:
		cars.append_array(PackedFloat32Array([one.id, LENGTHS.keys().find(one.kind), one.x, one.y, one.speed, one.way, one.doing, one.spot]))
	var people := PackedFloat32Array()
	for one in shoppers:
		people.append_array(PackedFloat32Array([one.id, one.at.x, one.at.y, one.facing, Things.GOODS.find(one.carries)]))
	people.append_array(_home().rescue.packed())
	return {"vehicles": cars, "people": people}
