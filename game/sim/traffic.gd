class_name Traffic
extends RefCounted

# The highway: who drives past, who pulls over for what's on the sign, and what they buy. The host's only. Everyone else
# gets packed(), a few times a second.

const KINDS := ["car", "car", "car", "ute", "ute", "caravan", "semi"]
const LENGTHS := {"car": 2, "ute": 2, "caravan": 4, "semi": 5}
# Vehicles come and go well past the edge of what anyone can see.
const BEYOND := 34.0
const CRUISE := 8.5
const BRAKES := 3.2
const PICKS_UP := 2.6
# How far off a sign can be read.
const READS_FROM := 32.0
const GAP := 2.5
const SPOTS := [0.0, 8.0, -8.0, 16.0]
# Bumper to bumper in the lay-by.
const LAYBY_GAP := 4.0
const IN_A_HURRY := 0.6
const WANTS := 2
# How much more each driver buys for every friend who's here, so more hands earn more.
const MORE_EACH := 0.4
const WALK := 2.1
const SHOP_SECONDS := 1.4
const DOOR := -0.5

const DRIVING := 0
const PULLING_IN := 1
const PARKED := 2
const LEAVING := 3

# {id, kind, x, y, way, speed, cruise, doing, spot, wants, many}
var vehicles: Array[Dictionary] = []
# {id, at, facing, way, doing, item, many, from, wait, carries}, with the same id as their vehicle. doing is "in",
# "shopping", "back" or "gone".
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
		var goods := Things.GOODS.duplicate()
		for i in WANTS:
			wanted.append(goods.pop_at(_luck.randi() % goods.size()))
	var vehicle := {
		"id": _next_id, "kind": kind if kind != "" else KINDS[_luck.randi() % KINDS.size()], "x": Plot.SIZE.x + BEYOND if near else -BEYOND,
		"y": Plot.NEAR_LANE if near else Plot.FAR_LANE, "way": -1 if near else 1, "speed": CRUISE, "cruise": CRUISE * _luck.randf_range(0.85, 1.1),
		"doing": DRIVING, "spot": 0.0, "wants": wanted, "many": roundi(_luck.randi_range(2, 6) * (1.0 + MORE_EACH * (_home().people_here().size() - 1))),
	}
	_next_id += 1
	vehicles.append(vehicle)
	return vehicle


func _drive(vehicle: Dictionary, seconds: float) -> void:
	match vehicle.doing:
		DRIVING:
			if not vehicle.wants.is_empty():
				_think_about_stopping(vehicle)
			vehicle.speed = move_toward(vehicle.speed, minf(vehicle.cruise, _room_ahead(vehicle)), BRAKES * 2.0 * seconds)
		PULLING_IN:
			var left: float = vehicle.x - vehicle.spot
			vehicle.speed = minf(vehicle.speed + PICKS_UP * seconds, minf(sqrt(2.0 * BRAKES * maxf(left, 0.0)) + 0.25, _room_ahead(vehicle)))
			vehicle.y = lerpf(Plot.LAYBY, Plot.NEAR_LANE, smoothstep(2.0, 9.0, left))
			if left <= 0.05:
				vehicle.doing = PARKED
				vehicle.speed = 0.0
				_send_in(vehicle)
				return
		PARKED:
			return
		LEAVING:
			if vehicle.speed == 0.0 and not _can_pull_out(vehicle):
				return
			vehicle.speed = move_toward(vehicle.speed, minf(vehicle.cruise, _room_ahead(vehicle)), PICKS_UP * seconds)
			vehicle.y = lerpf(Plot.LAYBY, Plot.NEAR_LANE, smoothstep(0.5, 6.0, vehicle.spot - vehicle.x))
			if vehicle.spot - vehicle.x > 6.0:
				vehicle.doing = DRIVING
	vehicle.x += vehicle.way * vehicle.speed * seconds


# As fast as it can go without running into whoever's in front. Someone pulling out goes round anyone still at the side.
func _room_ahead(vehicle: Dictionary) -> float:
	var room := 99.0
	for other in vehicles:
		if other.id != vehicle.id and absf(other.y - vehicle.y) < 1.2 and not (vehicle.doing == LEAVING and _is_waiting(other)):
			var ahead: float = (other.x - vehicle.x) * vehicle.way
			if ahead > 0.0:
				room = minf(room, ahead - (LENGTHS[other.kind] + LENGTHS[vehicle.kind]) / 2.0)
	return maxf(room - GAP, 0.0) * 1.2


static func _is_waiting(vehicle: Dictionary) -> bool:
	return vehicle.doing == PARKED or vehicle.doing == LEAVING and vehicle.speed == 0.0


# Anyone else who's waiting to pull out lets the first one go.
func _can_pull_out(vehicle: Dictionary) -> bool:
	return vehicles.all(func(other):
		return other.id == vehicle.id or other.way == 1 or _is_waiting(other) or other.x < vehicle.x - 9.0 or other.x > vehicle.x + 15.0)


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
	for aside in SPOTS:
		var spot := clampf(sign + aside, 4.0, Plot.SIZE.x - 4.0)
		if vehicle.x - spot > 12.0 and vehicles.all(func(other): return _leaves_room(other, vehicle, spot)):
			vehicle.merge({"doing": PULLING_IN, "spot": spot, "wants": wanted}, true)
			return
	_home().today.no_space += 1
	_home().change({"do": "drove_on", "id": vehicle.id})


static func _leaves_room(other: Dictionary, vehicle: Dictionary, spot: float) -> bool:
	return other.doing == DRIVING or absf(other.spot - spot) >= (LENGTHS[other.kind] + LENGTHS[vehicle.kind]) / 2.0 + LAYBY_GAP


# The middle of the nearest painted sign that's ahead and close enough to read, or null.
func _sign_ahead(vehicle: Dictionary) -> Variant:
	var out: Variant = null
	for build in _home().state.builds.values():
		if build.has("sells") and build.left <= 0 and not build.sells.is_empty():
			var at := Plot.middle(Plot.area(build)).x
			if vehicle.x > at and vehicle.x - at < READS_FROM and (out == null or at > out):
				out = at
	return out


func _send_in(vehicle: Dictionary) -> void:
	_home().today.stopped += 1
	var shopper := {
		"id": vehicle.id, "at": Vector2(vehicle.spot, DOOR), "facing": PI / 2.0, "way": [], "doing": "in", "item": "", "many": vehicle.many,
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
	var blocked := Plot.blocked(state)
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
			if _home().sell(shopper.item, shopper.many, shopper.from, shopper.at) > 0:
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
	var door := Vector2i(Vector2(_car_of(shopper).spot, DOOR).floor())
	var way: Variant = Plot.way(Vector2i(shopper.at.floor()), {door: true}, Plot.blocked(_home().state))
	shopper.way = [door] if way == null else way


func _walk(shopper: Dictionary, seconds: float) -> void:
	var to: Vector2 = Vector2(shopper.way[0]) + Vector2.ONE * 0.5
	if shopper.at.distance_to(to) > 0.02:
		shopper.facing = (to - shopper.at).angle()
	shopper.at = shopper.at.move_toward(to, WALK * seconds)
	if shopper.at.distance_to(to) <= 0.02:
		shopper.way.pop_front()


const VEHICLE_FIELDS := 6
const SHOPPER_FIELDS := 5


# Small, because it's sent so often: vehicles as [id, kind, x, y, speed, way] and people as [id, x, y, facing, goods].
func packed() -> Dictionary:
	var cars := PackedFloat32Array()
	for one in vehicles:
		cars.append_array(PackedFloat32Array([one.id, LENGTHS.keys().find(one.kind), one.x, one.y, one.speed, one.way]))
	var people := PackedFloat32Array()
	for one in shoppers:
		people.append_array(PackedFloat32Array([one.id, one.at.x, one.at.y, one.facing, Things.GOODS.find(one.carries)]))
	return {"vehicles": cars, "people": people}
