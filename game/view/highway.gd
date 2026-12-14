class_name Highway
extends Node3D

# Draws who's on the road and who's shopping. News of them comes a few times a second, so they're carried along between.

const SCALE := 1.6
const SETTLE_SECONDS := 0.15
# Further than this off and it's quicker to jump.
const JUMP := 6.0
const IN_HAND := Vector3(0.0, 0.62, 0.36)
# From the front wheels to the back ones, as a share of how long it is.
const WHEELS := 0.62

# {id: {look, kind, x, to_x, speed, way, doing, spot, back}}. back is where its back wheels are.
var _vehicles := {}
# {id: {person, walk, carries}}
var _shoppers := {}
var _time := 0.0


func clear() -> void:
	for one in _vehicles.values():
		one.look.queue_free()
	for one in _shoppers.values():
		one.person.queue_free()
	_vehicles.clear()
	_shoppers.clear()


func hear(traffic: Dictionary) -> void:
	var here := {}
	for from in range(0, traffic.vehicles.size(), Traffic.VEHICLE_FIELDS):
		var fields: PackedFloat32Array = traffic.vehicles.slice(from, from + Traffic.VEHICLE_FIELDS)
		var id := int(fields[0])
		here[id] = true
		if not _vehicles.has(id):
			_vehicles[id] = {"look": _make(id, Traffic.LENGTHS.keys()[int(fields[1])], fields[5]), "kind": Traffic.LENGTHS.keys()[int(fields[1])], "x": fields[2], "back": null}
		var one: Dictionary = _vehicles[id]
		one.merge({"to_x": fields[2], "speed": fields[4], "way": fields[5], "doing": int(fields[6]), "spot": fields[7]}, true)
	_forget(_vehicles, here, "look")
	here = {}
	for from in range(0, traffic.people.size(), Traffic.SHOPPER_FIELDS):
		var fields: PackedFloat32Array = traffic.people.slice(from, from + Traffic.SHOPPER_FIELDS)
		var id := int(fields[0])
		here[id] = true
		if not _shoppers.has(id):
			_shoppers[id] = {"person": _stranger(id), "walk": SmoothWalk.new(), "carries": -1}
		var one: Dictionary = _shoppers[id]
		one.walk.hear(_time, Vector2(fields[1], fields[2]), fields[3])
		if one.carries != int(fields[4]):
			one.carries = int(fields[4])
			one.person.carry("" if one.carries < 0 else Things.GOODS[one.carries], 4)
	_forget(_shoppers, here, "person")


func step(seconds: float, lamps: float) -> void:
	_time += seconds
	for one in _vehicles.values():
		one.to_x += one.way * one.speed * seconds
		var share := 1.0 - exp(-seconds / SETTLE_SECONDS)
		if absf(one.x - one.to_x) < JUMP:
			one.x = lerpf(one.x, one.to_x, share) + one.way * one.speed * seconds * (1.0 - share)
		else:
			one.x = one.to_x
			one.back = null
		# News that's late mustn't carry it past where it's stopping.
		if one.doing == Traffic.PULLING_IN:
			one.to_x = maxf(one.to_x, one.spot)
			one.x = maxf(one.x, one.spot)
		_steer(one)
		one.look.shine(lamps)
	for one in _shoppers.values():
		var drawn: Dictionary = one.walk.step(_time, seconds)
		one.person.stand_at(drawn.position, drawn.facing, seconds)


# The front wheels go where they're steered and the back ones are pulled along behind, so it only turns as it rolls.
static func _steer(one: Dictionary) -> void:
	var apart: float = Traffic.LENGTHS[one.kind] * WHEELS
	var ahead := Vector2(one.way * apart / 2.0, 0.0)
	var front := Vector2(one.x, Traffic.across(one.kind, one.way, one.doing, one.spot, one.x)) + ahead
	var back: Vector2 = front - ahead * 2.0 if one.back == null else one.back
	one.back = front + (back - front).normalized() * apart
	var middle: Vector2 = (front + one.back) / 2.0
	one.look.position = Vector3(middle.x, 0.0, middle.y)
	one.look.rotation.y = -(front - one.back).angle()


func spots() -> Array:
	return _shoppers.values().map(func(one): return Vector2(one.person.position.x, one.person.position.z))


# Where to write over someone who's shopping, or null once they've gone.
func above(id: int) -> Variant:
	return _shoppers[id].person.above_head() if _shoppers.has(id) else null


func _make(id: int, kind: String, _way: float) -> VehicleLook:
	var out := VehicleLook.new({"id": id, "kind": kind, "squares": {"semi": 3, "caravan": 2}.get(kind, 1), "col": false})
	out.show_loose(false)
	out.scale = Vector3.ONE * SCALE
	add_child(out)
	return out


func _stranger(id: int) -> Person:
	var luck := RandomNumberGenerator.new()
	luck.seed = id
	var look := {}
	for field in Looks.CHOICES:
		look[field] = Looks.CHOICES[field][luck.randi() % Looks.CHOICES[field].size()]
	if look.gender == "female":
		look.beard = "none"
	var out := Person.new()
	out.wear(look)
	add_child(out)
	return out


static func _forget(list: Dictionary, here: Dictionary, node: String) -> void:
	for id in list.keys():
		if not here.has(id):
			list[id][node].queue_free()
			list.erase(id)
