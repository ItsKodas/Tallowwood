class_name Highway
extends Node3D

# Draws who's on the road and who's shopping. News of them comes a few times a second, so they're carried along between.

const SCALE := 1.6
const WIDE := Traffic.HALF_WIDE * 2.0
const SETTLE_SECONDS := 0.15
# How long a car parked in a bay takes to straighten up.
const STRAIGHTENS := 1.2
# Further than this off and it's quicker to jump.
const JUMP := 6.0
const IN_HAND := Vector3(0.0, 0.62, 0.36)

# Higher than any vehicle the host sends. It's a red ute with a swag in the back.
const GUEST := 1000002

# {id: {look, kind, x, to_x, speed, way, doing, spot, back, tail}}. back is where its back wheels are, and tail its trailer's.
# Whether what's at a spot is drawn. Everything is, unless a test says otherwise.
var sees := func(_at: Vector2, _reach := 0.0) -> bool: return true
var _vehicles := {}
# {id: {person, walk, carries}}
var _shoppers := {}
# The barbecues someone's cooking at, from the host: [id].
var _grilling := []
var _time := 0.0


func clear() -> void:
	for one in _vehicles.values():
		one.look.queue_free()
	for one in _shoppers.values():
		one.person.queue_free()
	_vehicles.clear()
	_shoppers.clear()
	_grilling = []


func hear(traffic: Dictionary) -> void:
	var here := {}
	for from in range(0, traffic.vehicles.size(), Traffic.VEHICLE_FIELDS):
		var fields: PackedFloat32Array = traffic.vehicles.slice(from, from + Traffic.VEHICLE_FIELDS)
		var id := int(fields[0])
		here[id] = true
		if not _vehicles.has(id):
			_vehicles[id] = {"look": _make(id, Traffic.LENGTHS.keys()[int(fields[1])], fields[5]), "kind": Traffic.LENGTHS.keys()[int(fields[1])], "x": fields[2], "back": null, "tail": null}
		var one: Dictionary = _vehicles[id]
		one.merge({"to_x": fields[2], "speed": fields[4], "way": fields[5], "doing": int(fields[6]), "spot": fields[7], "bay": int(fields[8])}, true)
	_forget(_vehicles, here, "look")
	here = {}
	for from in range(0, traffic.people.size(), Traffic.SHOPPER_FIELDS):
		var fields: PackedFloat32Array = traffic.people.slice(from, from + Traffic.SHOPPER_FIELDS)
		var id := int(fields[0])
		here[id] = true
		if not _shoppers.has(id):
			_shoppers[id] = {"person": _stranger(id), "walk": SmoothWalk.new(), "carries": -1}
			_stretch_after_the_drive(id, Vector2(fields[1], fields[2]))
		var one: Dictionary = _shoppers[id]
		one.walk.hear(_time, Vector2(fields[1], fields[2]), fields[3])
		if one.carries != int(fields[4]):
			one.carries = int(fields[4])
			one.person.carry(Traffic.carried(one.carries), 1 if Traffic.is_plate(one.carries) else 4)
		one.person.sit(fields[5])
		one.sits = fields[5] >= 0.0
	_forget(_shoppers, here, "person")
	_hear_grills(traffic.get("grills", PackedFloat32Array()))


# Whoever's cooking works the tongs, and everyone else puts them down. News from before there was any cooking has none.
func _hear_grills(grills: PackedFloat32Array) -> void:
	var cooks := {}
	_grilling = []
	for from in range(0, grills.size() - Traffic.GRILL_FIELDS + 1, Traffic.GRILL_FIELDS):
		cooks[int(grills[from])] = true
		_grilling.append(int(grills[from + 1]))
	for id in _shoppers:
		var one: Dictionary = _shoppers[id]
		var is_cooking := cooks.has(id)
		if is_cooking != one.get("cooks", false):
			one.cooks = is_cooking
			if is_cooking:
				one.person.cook(id)
			else:
				one.person.work("")


# Someone who isn't traffic, such as whoever drops me off. Whoever adds them sets their speed and what they're doing.
func add_guest(kind: String, x: float, spot: float) -> Dictionary:
	_vehicles[GUEST] = {"look": _make(GUEST, kind, -1.0), "kind": kind, "x": x, "to_x": x, "back": null, "tail": null, "speed": 0.0, "way": -1.0, "doing": Traffic.PULLING_IN, "spot": spot, "bay": 0}
	return _vehicles[GUEST]


func drop_guest() -> void:
	if _vehicles.has(GUEST):
		_vehicles[GUEST].look.queue_free()
		_vehicles.erase(GUEST)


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
			one.tail = null
		# News that's late mustn't carry it past where it's stopping.
		if one.doing == Traffic.PULLING_IN:
			one.to_x = maxf(one.to_x, one.spot)
			one.x = maxf(one.x, one.spot)
		_steer(one, seconds)
		one.look.shine(lamps)
		one.look.visible = sees.call(Vector2(one.look.position.x, one.look.position.z), VehicleLook.LONG[one.kind] * SCALE / 2.0)
	for one in _shoppers.values():
		var drawn: Dictionary = one.walk.step(_time, seconds)
		one.person.stand_at(drawn.position, drawn.facing, seconds)
		one.person.visible = sees.call(drawn.position)


# The front wheels go where they're steered and the back ones are pulled along behind, so it only turns as it rolls. Once
# it's parked in a bay, it straightens up, the way a driver nudges into line, since a bay's too short to roll straight.
static func _steer(one: Dictionary, seconds := 0.0) -> void:
	var wheels: float = VehicleLook.FRONT_WHEELS[one.kind] * SCALE
	var ahead := Vector2(one.way, 0.0)
	var front := Vector2(one.x, Traffic.across(one.kind, one.way, one.doing, one.spot, one.x, one.get("bay", 0) != 0)) + ahead * wheels
	var apart: float = wheels - VehicleLook.BACK_WHEELS[one.kind] * SCALE
	one.back = _pulled(one.back, front, ahead, apart)
	if one.doing != Traffic.PARKED or one.get("bay", 0) == 0:
		one.erase("parked")
	else:
		# Eased in and out, so it never jerks.
		var parked: Dictionary = one.get_or_add("parked", {"from": one.back - front, "for": 0.0})
		parked.for += seconds
		one.back = front + (parked.from as Vector2).slerp(-ahead * apart, smoothstep(0.0, STRAIGHTENS, parked.for))
	var along: Vector2 = (front - one.back).normalized()
	var middle: Vector2 = front - along * wheels
	one.look.position = Vector3(middle.x, 0.0, middle.y)
	one.look.rotation.y = -along.angle()
	if one.look.trailer != null:
		var hitch: Vector2 = middle + along * VehicleLook.HITCH[one.kind] * SCALE
		one.tail = _pulled(one.tail, hitch, ahead, (VehicleLook.HITCH[one.kind] - VehicleLook.TRAILER_WHEELS[one.kind]) * SCALE)
		one.look.trailer.rotation.y = -along.angle_to(hitch - one.tail)


# Where something that was here ends up, this far behind what's pulling it.
static func _pulled(from: Variant, by: Vector2, ahead: Vector2, apart: float) -> Vector2:
	return by - ahead * apart if from == null else by + (from - by).normalized() * apart


# {bay id: true} for every bay a car's heading for, parked in or pulling out of.
func bays_in_use() -> Dictionary:
	var out := {}
	for one: Dictionary in _vehicles.values():
		if one.get("bay", 0) != 0:
			out[one.bay] = true
	return out


# What could cover someone here, for Hiding.
func before(spot: Vector2) -> Array:
	var out := []
	for one in _vehicles.values():
		if Hiding.could_cover(Vector2(one.look.position.x, one.look.position.z), spot, Hiding.ASIDE + VehicleLook.LONG[one.kind] * SCALE / 2.0):
			out.append_array(one.look.shapes().map(func(part): return [part.mesh, part.global_transform]))
	return out


# Everything on the road that nobody can walk through: [{id, box, speed}], with speed the way it's facing.
func in_the_way() -> Array:
	var out := []
	for id in _vehicles:
		var one: Dictionary = _vehicles[id]
		if id == GUEST:
			continue
		var long: float = VehicleLook.LONG[one.kind]
		var back: float = VehicleLook.TOWS_FROM.get(one.kind, -long / 2.0)
		out.append({"id": id, "box": _box(one.look, back, long / 2.0), "speed": one.speed})
		if one.look.trailer != null:
			out.append({"id": id, "box": _box(one.look.trailer, VehicleLook.TRAILER_BACK[one.kind], 0.0), "speed": one.speed})
	return out


# From one end of it to the other, both along its own x.
func _box(part: Node3D, from: float, to: float) -> Box:
	var middle := part.global_transform * Vector3((from + to) / 2.0, 0.0, 0.0)
	var along := part.global_basis.x
	return Box.of(Vector2(middle.x, middle.z), Vector2((to - from) * SCALE, WIDE), Vector2(along.x, along.z).angle())


# The visitor this is, if they're sitting down, or 0.
func sitter_id(person: Person) -> int:
	for id in _shoppers:
		if _shoppers[id].person == person and (_shoppers[id].get("sits", false) or id == Session.state.get("applicant", {}).get("id", 0)):
			return id
	return 0


# The barbecues someone's cooking at.
func grilling() -> Array:
	return _grilling.duplicate()


func everyone() -> Array:
	return _shoppers.values().map(func(one): return one.person)


func spots() -> Array:
	return _shoppers.values().map(func(one): return Vector2(one.person.position.x, one.person.position.z))


# {id: {at, steps}} for whoever's shopping.
func steps() -> Dictionary:
	var out := {}
	for id in _shoppers:
		var person: Person = _shoppers[id].person
		out[id] = {"at": Vector2(person.position.x, person.position.z), "steps": person.steps()}
	return out


# Everything on the road, for hearing it: [{id, kind, at, speed, way, doing, own}]. own is how high its engine is next to the rest.
func heard() -> Array:
	return _vehicles.keys().map(func(id):
		var one: Dictionary = _vehicles[id]
		return {"id": id, "kind": one.kind, "at": Vector2(one.look.position.x, one.look.position.z), "speed": one.speed, "way": one.way, "doing": one.doing, "own": 0.9 + (id * 7 % 11) * 0.02})


# Where to write over someone who's shopping, or null once they've gone.
func above(id: int) -> Variant:
	return _shoppers[id].person.above_head() if _shoppers.has(id) else null


func _make(id: int, kind: String, _way: float) -> VehicleLook:
	var out := VehicleLook.new({"id": id, "kind": kind, "col": false})
	out.show_loose(false)
	out.scale = Vector3.ONE * SCALE
	add_child(out)
	return out


# Someone just out of their car after a long drive stretches, as the host holds them there for it. Only when they're seen at the
# door: anyone first seen further along, by a friend who's just joined, is past it.
func _stretch_after_the_drive(id: int, at: Vector2) -> void:
	var vehicle: Dictionary = _vehicles.get(id, {})
	if vehicle.is_empty() or vehicle.doing != Traffic.PARKED or not Moving.stretches(id, vehicle.kind):
		return
	if at.distance_to(Traffic._door_of(vehicle)) > 0.3:
		return
	if Session.state.get("staff", {}).values().any(func(one): return one.get("look", 0) == id):
		return
	_shoppers[id].person.manner.then(Moving.stretch_pose(id))


func _stranger(id: int) -> Person:
	var look := RestTalk.look_of(id)
	if id >= Rescue.CREW_FROM:
		look = Chats.CAST[Chats.CREW[id % Rescue.CREW]]
	var out := Person.new()
	out.wear(look)
	out.walk_style = WalkStyle.of(id)
	out.eats = true
	add_child(out)
	return out


static func _forget(list: Dictionary, here: Dictionary, node: String) -> void:
	for id in list.keys():
		if not here.has(id) and id != GUEST:
			list[id][node].queue_free()
			list.erase(id)
