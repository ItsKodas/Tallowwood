class_name Rescue
extends RefCounted

# Anyone who walks out onto the highway can be hit by a car. Nobody's ever badly hurt. They're out cold beside the road until an
# ambulance pulls up, and its two paramedics tell them to look both ways and take a little of the money. The host's only,
# apart from what's static.
#
# While someone's out, their person has {"out": {at}}, which is where they're lying. Whoever passes out at three has it too, with late
# in it, while the ones who are away are found: see Finding. Whoever the dark of the mine got to has dark in it: see Fading.

# Slower than this and they only get nudged.
const HURTS_FROM := 2.0
# What a friend sees is a moment behind, so whoever says they were hit only has to be about there.
const ABOUT := Vector2(7.0, 2.2)
# How far back from the road they end up, and how far along it they could.
const LANDS := 0.9
const LANDS_WITHIN := 8
# At least this long in the dark, and no longer than the other, however bad the traffic is.
const SHORTEST := 3.2
const LONGEST := 8.0
# It's put where it was going after that, or this much later if somebody's in the way of it.
const WAITS := 3.0
const COMES_FROM := 24.0
const HURRIES := 12.5
const CLEAR_OF := 9.0
# This far along from them, so it isn't between them and whoever's watching.
const STOPS_PAST := 3.0
const STAYS := 6.5
const WALK := 2.6
const CREW := 2
# Their share of the money, and the least and most that is. There's nothing to pay for anyone who's broke, or who's paid today.
const SHARE := 0.05
const COSTS := Vector2i(5, 40)
# Paramedics are numbered from here, two to an ambulance.
const CREW_FROM := 2000000

# {name, at, doing, since, car, crew}. car is the ambulance's id, or 0 if there was nowhere to stop. crew is [{at, facing}].
# doing is "coming", "telling", "going" or "gone".
var calls: Array[Dictionary] = []

var _land: WeakRef


func _init(land: Homestead) -> void:
	_land = weakref(land)


func _home() -> Homestead:
	return _land.get_ref()


static func is_out(person: Dictionary) -> bool:
	return not person.get("out", {}).is_empty()


# Whether it's the hour they're out from, and not a car.
static func is_late(person: Dictionary) -> bool:
	return person.get("out", {}).get("late", false)


# Whether it's the dark of the mine they're out from.
static func is_from_dark(person: Dictionary) -> bool:
	return person.get("out", {}).get("dark", false)


static func cost(money: int) -> int:
	return mini(money, clampi(roundi(money * SHARE), COSTS.x, COSTS.y))


# What someone asks for when they've been hit by this vehicle.
func knock_down(name: String, id: int) -> String:
	var land := _home()
	var hit: Array = land.traffic.vehicles.filter(func(one): return one.id == id)
	if hit.is_empty() or is_out(land.state.people[name]):
		return Homestead.NONSENSE
	var spot := land.spot_of(name)
	if hit[0].speed < HURTS_FROM or absf(hit[0].y - spot.y) > ABOUT.y or absf(hit[0].x - spot.x) > ABOUT.x + Traffic.LENGTHS[hit[0].kind] / 2.0:
		return Homestead.NONSENSE
	var at := _lands_by(spot.x, name)
	# Asked before they're out, which ends the throw.
	var is_free := land.larks.was_just_thrown(name)
	land.change({"do": "knocked", "by": name, "at": spot})
	land.set_person(name, {"out": {"at": at}, "asleep": false, "bed": 0, "seat": {}, "lark": {}})
	calls.append({"name": name, "at": at, "doing": "coming", "since": 0.0, "car": _send_for(at.x - STOPS_PAST), "crew": [], "is_free": is_free})
	return ""


# Somewhere clear on the grass, near where they were.
func _lands_by(x: float, name: String) -> Vector2:
	var land := _home()
	var blocked := land.in_the_way()
	var by := Vector2(clampf(x, 1.0, Plot.SIZE.x - 1.0), LANDS)
	var others: Array = land.people_here().filter(func(one): return one != name and land.has_spot(one)).map(func(one): return land.spot_of(one))
	others.append_array(calls.map(func(one): return one.at))
	var places: Array = Plot.cells(Rect2i(floori(by.x) - LANDS_WITHIN, 0, LANDS_WITHIN * 2 + 1, 4)).map(func(cell): return Vector2(cell) + Vector2(0.5, 0.6))
	places = places.filter(func(one): return Plot.is_land(Vector2i(one.floor())) and Walking.is_free(one, blocked) and others.all(func(other): return other.distance_to(one) > 1.0))
	places.sort_custom(func(a, b): return a.distance_squared_to(by) < b.distance_squared_to(by))
	return Walking.way_out(by, blocked) if places.is_empty() else places[0]


# Gives the ambulance's id. It comes out of the traffic a little way up the road, so it's never long.
func _send_for(x: float) -> int:
	var traffic := _home().traffic
	var car := traffic.add(true, "ambulance")
	car.merge({"wants": [], "cruise": HURRIES, "speed": HURRIES}, true)
	var spot := _stops_by(x, car)
	if spot < 0.0:
		traffic.vehicles.erase(car)
		return 0
	var from := spot + COMES_FROM
	while from < Plot.SIZE.x + Traffic.BEYOND and traffic.vehicles.any(func(other): return other.id != car.id and other.way < 0 and absf(other.x - from) < CLEAR_OF):
		from += 2.0
	car.merge({"x": from, "spot": spot, "doing": Traffic.PULLING_IN}, true)
	return car.id


# The nearest room for it that's clear of a driveway, or failing that any room, or -1.
func _stops_by(x: float, car: Dictionary) -> float:
	var ends := Parking.driveway_ends(_home().state)
	var any := -1.0
	for aside in Plot.SIZE.x:
		for spot: float in [x + aside, x - aside]:
			if spot >= 4.0 and spot <= Plot.SIZE.x - 4.0 and _home().traffic.vehicles.all(func(other): return other.id == car.id or Traffic._leaves_room(other, car, spot)):
				if not Parking.covers(ends, spot, car.kind):
					return spot
				if any < 0.0:
					any = spot
	return any


func step(seconds: float) -> void:
	for call in calls:
		call.since += seconds
		var cars: Array = _home().traffic.vehicles.filter(func(one): return one.id == call.car)
		var car: Dictionary = {} if cars.is_empty() else cars[0]
		match call.doing:
			"coming":
				if call.since >= LONGEST and not car.is_empty() and car.doing != Traffic.PARKED and (call.since >= LONGEST + WAITS or _is_clear(car)):
					car.merge({"x": car.spot, "y": Plot.LAYBY, "doing": Traffic.PARKED, "speed": 0.0}, true)
				if call.since >= SHORTEST and (car.is_empty() or car.doing == Traffic.PARKED):
					_bring_round(call)
			"telling":
				if call.since >= STAYS:
					call.doing = "going"
			"going":
				_go_back(call, car, seconds)
	calls = calls.filter(func(one): return one.doing != "gone")


func _is_clear(car: Dictionary) -> bool:
	return _home().traffic.vehicles.all(func(other):
		return other.id == car.id or absf(other.y - Plot.LAYBY) > 1.5 or absf(other.x - car.spot) > (Traffic.LENGTHS[other.kind] + Traffic.LENGTHS[car.kind]) / 2.0)


func _go_back(call: Dictionary, car: Dictionary, seconds: float) -> void:
	# In through the back.
	var door := Vector2(call.at.x if car.is_empty() else car.spot + Traffic.LENGTHS.ambulance / 2.0, Traffic.DOOR)
	for one in call.crew:
		if one.at.distance_to(door) > 0.05:
			one.facing = (door - one.at).angle()
		one.at = one.at.move_toward(door, WALK * seconds)
	if not call.crew.all(func(one): return one.at.distance_to(door) < 0.05):
		return
	# Nobody came, or it's still on its way to someone who's left.
	if not car.is_empty() and car.doing == Traffic.PULLING_IN:
		return
	call.doing = "gone"
	if not car.is_empty():
		car.doing = Traffic.LEAVING


# They wake up with a paramedic on each side of them.
func _bring_round(call: Dictionary) -> void:
	var land := _home()
	call.doing = "telling"
	call.since = 0.0
	var blocked := land.in_the_way()
	if call.car != 0:
		for side in [Vector2(1.0, -0.35), Vector2(-1.0, -0.35)]:
			var at: Vector2 = call.at + side
			call.crew.append({"at": at if Walking.is_free(at, blocked) else call.at + side * 0.6, "facing": (-side).angle()})
	var has_paid: Array = land.today.get_or_add("has_paid", [])
	var is_again: bool = call.name in has_paid
	var paid := 0 if is_again or call.get("is_free", false) else cost(land.state.money)
	if paid > 0:
		has_paid.append(call.name)
		land.today.care = land.today.get("care", 0) + paid
		land.change({"do": "money", "money": land.state.money - paid, "spent": {Books.CARE: paid}})
	land.set_person(call.name, {"out": {}})
	land.change({"do": "came_round", "by": call.name, "paid": paid, "is_again": is_again, "at": call.at, \
		"talk": CallOuts.LINES.find(land.voices.pick(CallOuts.LINES, land.voices.facts_at(call.at)))})


# Whoever it was has gone, so there's nobody to wake up.
func forget(name: String) -> void:
	for call in calls:
		if call.name == name and call.doing == "coming":
			call.doing = "going"


# Someone back under a new name: whoever came for them knows it.
func rename(from: String, to: String) -> void:
	for call in calls:
		if call.name == from:
			call.name = to


# The night's over for everyone. The rest of the road is cleared with it.
func clear() -> void:
	calls.clear()
	for name in _home().state.people:
		if is_out(_home().state.people[name]):
			_home().set_person(name, {"out": {}})


# As Traffic's shoppers: [id, x, y, facing, goods].
func packed() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for call in calls:
		for i in call.crew.size():
			var one: Dictionary = call.crew[i]
			out.append_array(PackedFloat32Array([CREW_FROM + call.car * CREW + i, one.at.x, one.at.y, one.facing, -1, -1]))
	return out
