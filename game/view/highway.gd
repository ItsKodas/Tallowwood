class_name Highway
extends Node3D

# Draws who's on the road and who's shopping. News of them comes a few times a second, so they're carried along between.

const SCALE := 1.6
const SETTLE_SECONDS := 0.15
# Further than this off and it's quicker to jump.
const JUMP := 6.0
const IN_HAND := Vector3(0.0, 0.62, 0.36)

# {id: {look, x, y, speed, way, seen}}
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
			_vehicles[id] = {"look": _make(id, Traffic.LENGTHS.keys()[int(fields[1])], fields[5]), "x": fields[2], "y": fields[3]}
		var one: Dictionary = _vehicles[id]
		one.merge({"to_x": fields[2], "to_y": fields[3], "speed": fields[4], "way": fields[5]}, true)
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
		one.x = lerpf(one.x, one.to_x, share) + one.way * one.speed * seconds * (1.0 - share) if absf(one.x - one.to_x) < JUMP else one.to_x
		var before: float = one.y
		one.y = lerpf(one.y, one.to_y, share)
		one.look.position = Vector3(one.x, 0.0, one.y)
		# Turned a little while it changes lanes.
		var drift: float = (one.y - before) / maxf(seconds, 0.001)
		one.look.rotation.y = (PI if one.way < 0.0 else 0.0) - atan2(drift, maxf(one.speed, 1.0)) * one.way
		one.look.shine(lamps)
	for one in _shoppers.values():
		var drawn: Dictionary = one.walk.step(_time, seconds)
		one.person.stand_at(drawn.position, drawn.facing, seconds)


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
