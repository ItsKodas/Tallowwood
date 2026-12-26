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
# Seconds a car on its way in or out of a car park is kept with no news of it, in case news was lost on the way.
const LOST_AFTER := 3.0
# A car park is drawn a moment late, as people are, and the road isn't. So a car booked into a space falls this far
# behind on the road before it turns in, and one back on the road catches up again, at LATE_CHANGES seconds a second:
# about a quarter slower or faster for most of a second, never a stop or a spurt at the turn. One booked close to its
# turn falls behind faster, up to LATE_CHANGES_AT_MOST, so it's never drawn at less than half speed.
const LATE := SmoothWalk.BEHIND_SECONDS + SmoothWalk.SETTLE_SECONDS
const LATE_CHANGES := 0.25
const LATE_CHANGES_AT_MOST := 0.5

# Higher than any vehicle the host sends. It's a red ute with a swag in the back.
const GUEST := 1000002

# {id: {look, kind, x, to_x, speed, way, doing, spot, bay, back, tail}}. back is where its back wheels are, and tail its
# trailer's. One on its way in or out of a car park has walk, where it was heard, and heard_at, when it was last heard of.
# One parked in a space is drawn where the land says it is.
# Whether what's at a spot is drawn. Everything is, unless a test says otherwise.
var sees := func(_at: Vector2, _reach := 0.0) -> bool: return true
var _vehicles := {}
# {car id: space id} for every car the land last said was parked. The news never has them.
var _parked := {}
# {id: {person, walk, carries}}
var _shoppers := {}
# Strangers heard of but not dressed yet, in the order they were heard: {id: {heard_at, first, at, facing, carries, sits}}.
# One's dressed a frame, so a rush never makes a frame stutter. They aren't in _shoppers, where everyone's a Person.
var _waiting := {}
# Main says while the loading screen's up, when everyone's dressed at once. So is everyone whose shapes are made in the first
# news after clear(), which is what a friend joining mid-rush hears first.
var is_loading := false
# Main says when someone else made a body shape this frame, so a stranger waits for the next.
var may_make := true
var _is_fresh := true
# The barbecues someone's cooking at, from the host: [id].
var _grilling := []
# Everyone in a queue: {id: [item, left, of]}.
var rings := {}
# The doors strangers and staff are going through: {door: {id: when it was last heard}}. Kept for CLEARS_DOOR seconds after the last
# news of it, while they're drawn walking out of the way of it, and for as long as they're held up IN_DOORWAY.
var _doorways := {}
const CLEARS_DOOR := 0.7
const IN_DOORWAY := 0.4
var _time := 0.0
# Strangers have gone since faces were last let go, and when they can be let go next: at most once a second.
var _has_forgotten := false
var _let_go_after := 0.0
# Where each of us is, for strangers to look at.
var players: Array = []
# Where I am, or null. Strangers further off than FAR are posed every other frame, which nobody can tell from there.
var near: Variant = null
const FAR := 12.0
var _frame := 0
# What there is to look at this frame, worked out when someone first wants it: [{at, worth}].
var _things: Variant = null
# When the sun's low enough to shade their eyes from, by the clock.
const DUSK := Vector2(17.5, 18.5)
# How near facing the sun, and how slow is standing still.
const INTO_THE_SUN := 0.6
const STILL := 0.3


func clear() -> void:
	for one in _vehicles.values():
		one.look.queue_free()
	for one in _shoppers.values():
		one.person.queue_free()
	_vehicles.clear()
	_shoppers.clear()
	_parked = {}
	_waiting.clear()
	_grilling = []
	rings = {}
	_doorways = {}
	_is_fresh = true


func hear(traffic: Dictionary) -> void:
	var here := {}
	for from in range(0, traffic.vehicles.size(), Traffic.VEHICLE_FIELDS):
		var fields: PackedFloat32Array = traffic.vehicles.slice(from, from + Traffic.VEHICLE_FIELDS)
		var id := int(fields[0])
		var doing := int(fields[6])
		# Parked, as far as the land says, so news from before it parked can't take it back out.
		if _parked.has(id) or doing == Traffic.IN_SPACE:
			continue
		here[id] = true
		var at := Vector2(fields[2], fields[3])
		if not _vehicles.has(id):
			var kind: String = Traffic.LENGTHS.keys()[int(fields[1])]
			_vehicles[id] = {"look": _make(id, kind, fields[5]), "kind": kind, "x": fields[2], "back": null, "tail": null}
			# First seen already on its way to a space, such as by someone who's just joined: drawn as late as the car park
			# from the first, so it's never in a hurry to fall behind.
			if doing == Traffic.DRIVING and int(fields[8]) != 0:
				_vehicles[id].merge({"x": fields[2] - fields[5] * fields[4] * LATE, "late": LATE}, true)
			_place(_vehicles[id], at, fields[9])
		var one: Dictionary = _vehicles[id]
		one.merge({"to_x": fields[2], "speed": fields[4], "way": fields[5], "doing": doing, "spot": fields[7], "bay": int(fields[8]), "eases": Vector2(fields[10], fields[11])}, true)
		if doing in [Traffic.TURNING_IN, Traffic.BACKING_OUT]:
			_hear_in_car_park(one, at, fields[9])
		elif one.has("walk"):
			_back_on_road(one)
	_forget(_vehicles, here, "look")
	here = {}
	for from in range(0, traffic.people.size(), Traffic.SHOPPER_FIELDS):
		var fields: PackedFloat32Array = traffic.people.slice(from, from + Traffic.SHOPPER_FIELDS)
		var id := int(fields[0])
		here[id] = true
		var at := Vector2(fields[1], fields[2])
		if not _shoppers.has(id):
			_waiting.get_or_add(id, {"heard_at": _time, "first": at}).merge({"at": at, "facing": fields[3], "carries": int(fields[4]), "sits": fields[5]}, true)
			continue
		_heard(id, at, fields[3], int(fields[4]), fields[5])
	var were := _shoppers.size()
	_forget(_shoppers, here, "person")
	_has_forgotten = _has_forgotten or _shoppers.size() < were
	for id in _waiting.keys():
		if not here.has(id):
			_waiting.erase(id)
	# Behind the loading screen everyone's dressed at once. In the first news there's been, so is everyone whose shapes are
	# made: the rest wait their turn, so a friend joining mid-rush never freezes while they're made.
	for id in _waiting.keys():
		if is_loading or _is_fresh and PersonLook.is_ready(look_of(id)):
			_dress(id, true)
	_is_fresh = false
	_hear_grills(traffic.get("grills", PackedFloat32Array()))
	_hear_rings(traffic.get("rings", PackedFloat32Array()))
	_hear_doors(traffic.get("doors", PackedFloat32Array()))


func _heard(id: int, at: Vector2, facing: float, carries: int, sits: float) -> void:
	var one: Dictionary = _shoppers[id]
	one.walk.hear(_time, at, facing)
	if one.carries != carries:
		one.carries = carries
		one.person.carry(Traffic.carried(one.carries), 1 if Traffic.is_plate(one.carries) else 4)
	one.person.sit(sits)
	one.sits = sits >= 0.0


# Dresses whoever's waited longest, once their shapes are made, making one more of those if they aren't. at_once makes them all.
# Someone dressed well after they got out is already walking, too late to stretch.
func _dress(id: int, at_once := false) -> void:
	var look := look_of(id)
	if not at_once and not PersonLook.is_ready(look):
		if may_make:
			PersonLook.make_one(look)
		if not PersonLook.is_ready(look):
			return
	var waited: Dictionary = _waiting[id]
	_waiting.erase(id)
	var kind := kind_of(id)
	_shoppers[id] = {"person": _stranger(id, kind), "walk": SmoothWalk.new(), "carries": -1, "kind": kind}
	if _time - waited.heard_at <= Moving.STRETCH_SECONDS:
		_stretch_after_the_drive(id, waited.first)
	_heard(id, waited.at, waited.facing, waited.carries, waited.sits)


# Who's waiting in a queue, as {id: [item, left, of]}: how much patience they have left of what they started with.
func _hear_rings(sent: PackedFloat32Array) -> void:
	rings = {}
	for from in range(0, sent.size() - Traffic.RING_FIELDS + 1, Traffic.RING_FIELDS):
		rings[int(sent[from])] = [Traffic.carried(int(sent[from + 1])), sent[from + 2], sent[from + 3]]


func _hear_doors(sent: PackedFloat32Array) -> void:
	for from in range(0, sent.size() - Traffic.DOOR_FIELDS + 1, Traffic.DOOR_FIELDS):
		_doorways.get_or_add(Vector2i(int(sent[from + 1]), int(sent[from + 2])), {})[int(sent[from])] = _time


# Whoever's going through a door, as {door: [where each is drawn]}.
func at_doors() -> Dictionary:
	var out := {}
	for door: Vector2i in _doorways.keys():
		var ids: Dictionary = _doorways[door]
		for id: int in ids.keys():
			var person := person_of(id)
			var at := Vector2(person.position.x, person.position.z) if person != null else Vector2.INF
			if person == null or _time - ids[id] > CLEARS_DOOR and at.distance_to(Edges.middle(door)) > IN_DOORWAY:
				ids.erase(id)
				continue
			out.get_or_add(door, []).append(at)
		if ids.is_empty():
			_doorways.erase(door)
	return out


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


# Staff working at our benches, as Benches.staff_at has them. They put down what they've got once they're not.
func show_makers(makers: Dictionary) -> void:
	for id in _shoppers:
		var one: Dictionary = _shoppers[id]
		var now: Array = makers.get(id, [])
		if now != one.get("makes", []):
			one.makes = now
			one.person.work(now[0] if not now.is_empty() else "", now[1] if not now.is_empty() else 0.4)


# On its way in to a space or out of one. It's drawn a moment late, between where it was heard, like someone walking. Its
# first news there carries on from where it's drawn, so it doesn't jump.
func _hear_in_car_park(one: Dictionary, at: Vector2, facing: float) -> void:
	if not one.has("walk"):
		# Drawn about LATE behind on the road, so where it's drawn is where it was then, and it carries on at speed.
		var was := _drawn(one)
		one.walk = SmoothWalk.new()
		one.walk.hear(_time - maxf(one.get("late", 0.0), SmoothWalk.BEHIND_SECONDS), was.at, was.facing)
		one.walk.draw_from(was.at, was.facing)
	one.walk.hear(_time, at, facing)
	one.heard_at = _time


# Out of the car park and onto the road: steered along it from where it's drawn and the way it's facing.
func _back_on_road(one: Dictionary) -> void:
	var was := _drawn(one)
	one.x = was.at.x
	# As late as it was drawn in the car park, which it catches up bit by bit.
	one.late = clampf((one.to_x - one.x) * one.way / absf(one.speed), 0.0, LATE * 2.0) if absf(one.speed) > 0.5 else 0.0
	one.back = was.at + Vector2.from_angle(was.facing) * VehicleLook.BACK_WHEELS[one.kind] * SCALE
	one.tail = null
	for key in ["walk", "heard_at", "parked"]:
		one.erase(key)


# Every car the land says is parked in a space, from state.in_spaces, drawn there facing into it. Parked cars are never in
# the news, so this is all there is of them. One that's left its space backs out once there's news of it.
func show_parked(in_spaces: Dictionary, builds: Dictionary) -> void:
	var parked := {}
	for space: int in in_spaces:
		var car: Dictionary = in_spaces[space]
		var build: Dictionary = builds.get(space, {})
		if car.is_empty() or build.is_empty():
			continue
		var id: int = car.id
		parked[id] = space
		if not _vehicles.has(id):
			_vehicles[id] = {"look": _make(id, car.kind, -1.0), "kind": car.kind}
		var one: Dictionary = _vehicles[id]
		var at := Plot.middle_of(build)
		one.merge({"x": at.x, "to_x": at.x, "speed": 0.0, "way": -1.0, "doing": Traffic.IN_SPACE, "spot": at.x, "bay": space, "back": null, "tail": null}, true)
		for key in ["walk", "heard_at", "parked", "late"]:
			one.erase(key)
		_place(one, at, Vector2(-Plot.side_way("front", build.turn)).angle())
	for id in _vehicles:
		if _vehicles[id].doing == Traffic.IN_SPACE and not parked.has(id):
			_vehicles[id].merge({"doing": Traffic.BACKING_OUT, "heard_at": _time}, true)
	_parked = parked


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
	# By now whoever went has left the tree, and their faces with them.
	if _has_forgotten and _time >= _let_go_after:
		_has_forgotten = false
		_let_go_after = _time + 1.0
		FarFace.let_go()
	_let_go()
	for one in _vehicles.values():
		if Traffic.is_in_car_park(one):
			_follow(one, seconds)
			# Its lights are off while it's parked, and once the land's let it go, until there's news of it moving.
			one.look.shine(lamps if one.has("walk") else 0.0)
			one.look.visible = sees.call(Vector2(one.look.position.x, one.look.position.z), VehicleLook.LONG[one.kind] * SCALE / 2.0)
			continue
		one.to_x += one.way * one.speed * seconds
		var is_booked: bool = one.doing == Traffic.DRIVING and one.get("bay", 0) != 0
		one.late = move_toward(one.get("late", 0.0), LATE if is_booked else 0.0, _late_changes(one, is_booked) * seconds)
		var to_x: float = one.to_x - one.way * one.speed * one.late
		var share := 1.0 - exp(-seconds / SETTLE_SECONDS)
		if absf(one.x - to_x) < JUMP:
			one.x = lerpf(one.x, to_x, share) + one.way * one.speed * seconds * (1.0 - share)
		else:
			one.x = to_x
			one.back = null
			one.tail = null
		# News that's late mustn't carry it past where it's stopping.
		if one.doing == Traffic.PULLING_IN:
			one.to_x = maxf(one.to_x, one.spot)
			one.x = maxf(one.x, one.spot)
		_steer(one, seconds)
		one.look.shine(lamps)
		one.look.visible = sees.call(Vector2(one.look.position.x, one.look.position.z), VehicleLook.LONG[one.kind] * SCALE / 2.0)
	_things = null
	_frame += 1
	if not _waiting.is_empty():
		_dress(_waiting.keys()[0])
	var hour: float = Session.state.get("hour", 12.0)
	for id in _shoppers:
		var one: Dictionary = _shoppers[id]
		var drawn: Dictionary = one.walk.step(_time, seconds)
		one.unposed = one.get("unposed", 0.0) + seconds
		# Nobody out of sight is posed, and anyone far off only every other frame.
		if not sees.call(drawn.position):
			one.person.move_unseen(drawn.position)
			one.unposed = 0.0
		elif near == null or drawn.position.distance_to(near) <= FAR or (_frame + id) % 2 == 0:
			one.person.stand_at(drawn.position, drawn.facing, one.unposed)
			one.unposed = 0.0
		_look_about(id, one, drawn, seconds, hour)


# How fast a car on the road falls behind or catches up, in seconds a second. Booked, it's as late as the car park by
# the time the host has it at its turn.
static func _late_changes(one: Dictionary, is_booked: bool) -> float:
	var short: float = LATE - one.get("late", 0.0)
	if not is_booked or short <= 0.0:
		return LATE_CHANGES
	var to_turn: float = (one.spot - one.to_x) * one.way
	return clampf(short * absf(one.speed) / maxf(to_turn, 0.01), LATE_CHANGES, LATE_CHANGES_AT_MOST)


# In a car park, along where it was heard. Parked, or out of its space with no news yet, it stays where it is.
func _follow(one: Dictionary, seconds: float) -> void:
	if not one.has("walk"):
		return
	var drawn: Dictionary = one.walk.step(_time, seconds)
	_place(one, drawn.position, drawn.facing)
	one.x = drawn.position.x
	one.to_x = one.x


# Drawn here, its nose this way.
static func _place(one: Dictionary, at: Vector2, facing: float) -> void:
	one.look.position = Vector3(at.x, 0.0, at.y)
	one.look.rotation.y = -facing
	if one.look.trailer != null:
		one.look.trailer.rotation.y = 0.0


# Where it's drawn, and the way its nose points.
static func _drawn(one: Dictionary) -> Dictionary:
	return {"at": Vector2(one.look.position.x, one.look.position.z), "facing": -one.look.rotation.y}


# Where along the road a car's steered for. One back on the road, drawn a little late as it catches up, keeps left by
# where it is, so it isn't swung across and back; one booked into a car park is meant to be late, and goes by where it's
# drawn.
static func steers_at(one: Dictionary) -> float:
	if one.doing != Traffic.DRIVING or one.get("bay", 0) != 0:
		return one.x
	return one.x + one.get("way", -1.0) * one.get("speed", 0.0) * one.get("late", 0.0)


# The front wheels go where they're steered and the back ones are pulled along behind, so it only turns as it rolls. Once
# it's parked in a bay, it straightens up, the way a driver nudges into line, since a bay's too short to roll straight.
static func _steer(one: Dictionary, seconds := 0.0) -> void:
	var wheels: float = VehicleLook.FRONT_WHEELS[one.kind] * SCALE
	var ahead := Vector2(one.way, 0.0)
	var front := Vector2(one.x, Traffic.across(one.kind, one.way, one.doing, one.spot, steers_at(one), one.get("bay", 0) != 0, one.get("eases", Vector2(-1.0, 0.0)))) + ahead * wheels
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
		var record := {"id": id, "box": _box(one.look, back, long / 2.0), "speed": one.speed}
		# A car in a car park: people step aside out of its long sides, and from its back while it reverses. A released car
		# not yet driving has speed 0, so it counts as parked.
		if one.doing in [Traffic.TURNING_IN, Traffic.IN_SPACE, Traffic.BACKING_OUT]:
			record.off_road = true
			if one.speed < 0.0:
				record.backwards = true
		out.append(record)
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
		if _shoppers[id].person == person and (_shoppers[id].get("sits", false) or id in [Session.state.get("applicant", {}).get("id", 0), Farmer.waiting_id(Session.state), Passerby.waiting_id(Session.state), Nadine.waiting_id(Session.state)]):
			return id
	return 0


# How a visitor's drawn, or null.
func person_of(id: int) -> Person:
	return _shoppers[id].person if _shoppers.has(id) else null


func is_sitting(id: int) -> bool:
	return _shoppers.has(id) and _shoppers[id].get("sits", false)


# The barbecues someone's cooking at.
func grilling() -> Array:
	return _grilling.duplicate()


func everyone() -> Array:
	return _shoppers.values().map(func(one): return one.person)


func spots() -> Array:
	return _shoppers.values().map(func(one): return Vector2(one.person.position.x, one.person.position.z))


# {id: where they are} for whoever's shopping.
func walkers() -> Dictionary:
	var out := {}
	for id in _shoppers:
		var person: Person = _shoppers[id].person
		out[id] = Vector2(person.position.x, person.position.z)
	return out


# {id: {at, steps}} for whoever's shopping.
func steps() -> Dictionary:
	var out := {}
	for id in _shoppers:
		var person: Person = _shoppers[id].person
		out[id] = {"at": Vector2(person.position.x, person.position.z), "steps": person.steps()}
	return out


# {id: {at}} for those of these who are shopping, as steps() has them, without their steps.
func spots_of(ids: Array) -> Dictionary:
	var out := {}
	for id in ids:
		if _shoppers.has(id):
			var person: Person = _shoppers[id].person
			out[id] = {"at": Vector2(person.position.x, person.position.z)}
	return out


# Everything on the road, for hearing it: [{id, kind, at, speed, way, doing, own}]. own is how high its engine is next to the rest.
# A car that's left its space as far as the land says, with no news of it moving yet, is still parked to the ear: its door
# and engine are heard once it's backing out, and never if it goes unseen, as at the day's end.
func heard() -> Array:
	return _vehicles.keys().map(func(id):
		var one: Dictionary = _vehicles[id]
		var doing: int = Traffic.IN_SPACE if one.doing == Traffic.BACKING_OUT and not one.has("walk") else one.doing
		return {"id": id, "kind": one.kind, "at": Vector2(one.look.position.x, one.look.position.z), "speed": one.speed, "way": one.way, "doing": doing, "own": 0.9 + (id * 7 % 11) * 0.02})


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
	if vehicle.is_empty() or vehicle.doing != Traffic.PARKED or not Moving.stretches(id, kind_of(id)):
		return
	if at.distance_to(Traffic._door_of(vehicle)) > 0.3:
		return
	if Session.state.get("staff", {}).values().any(func(one): return one.get("look", 0) == id):
		return
	_shoppers[id].person.manner.then(Moving.stretch_pose(id))


# A truck on the near lane is waved at as far off as before the road was widened.
const WAVES_FROM := Glances.SEES + Plot.TURNS_FROM - Plot.NEAR_LANE


# Now and then a look at something nearby, at once when they've stopped on the way somewhere, a wave at a passing truck, and
# a hand over their eyes against a low sun.
func _look_about(id: int, one: Dictionary, drawn: Dictionary, seconds: float, hour: float) -> void:
	if not one.has("luck"):
		one.luck = RandomNumberGenerator.new()
		one.luck.seed = hash([id, "glance"])
		var every := Glances.every(one.get("kind", ""))
		one.merge({"until_glance": one.luck.randf_range(every.x, every.y), "glance_left": 0.0, "was": drawn.position, "still": 0.0, "waved": {}, "shaded": false}, true)
	var at: Vector2 = drawn.position
	var person: Person = one.person
	var is_still: bool = seconds > 0.0 and at.distance_to(one.was) / seconds < STILL
	# Stopped after walking: a pause, so a look about.
	if is_still and one.still == 0.0 and not one.get("sits", false):
		one.until_glance = minf(one.until_glance, 0.0)
	one.still = one.still + seconds if is_still else 0.0
	one.was = at
	if one.glance_left > 0.0:
		one.glance_left -= seconds
		if one.glance_left <= 0.0:
			person.glance(null)
	one.until_glance -= seconds
	if one.until_glance <= 0.0:
		var every := Glances.every(one.get("kind", ""))
		one.until_glance = one.luck.randf_range(every.x, every.y)
		var spot: Variant = Glances.pick(at, drawn.facing, _things_to_see(), one.luck, one.get("kind", ""))
		if spot != null:
			person.glance(spot)
			one.glance_left = one.luck.randf_range(Glances.LASTS.x, Glances.LASTS.y)
	if one.still <= 0.0 or one.get("carries", -1) >= 0 or one.get("sits", false):
		return
	var is_dusk := hour >= DUSK.x and hour <= DUSK.y
	for vehicle_id in _vehicles:
		var vehicle: Dictionary = _vehicles[vehicle_id]
		if not is_dusk or vehicle.kind != "semi" or vehicle.doing != Traffic.DRIVING or one.waved.has(vehicle_id):
			continue
		var to := Vector2(vehicle.look.position.x, vehicle.look.position.z) - at
		# Only at a truck they can see, and only some of them.
		if to.length() < WAVES_FROM and absf(angle_difference(drawn.facing, to.angle())) < Person.SEES_TO:
			one.waved[vehicle_id] = true
			if Glances.waves_at(id, vehicle_id):
				person.manner.then("wave")
	if not one.shaded and is_dusk and absf(angle_difference(drawn.facing, sun_way(hour))) < INTO_THE_SUN:
		one.shaded = true
		person.manner.then("shade")


# Which way the sun is on the map at this hour, as SkyLight points it.
static func sun_way(hour: float) -> float:
	var around := lerpf(SkyLight.FRONT_ANGLE, SkyLight.BEHIND_ANGLE, SkyLight._light_at(hour).sun_side)
	var along := -Iso.RIGHT * cos(around) + Iso.UP * sin(around)
	return along.angle()


# Everything worth a look, as [{at, worth}]: our sign and garden most, then us and passing traffic, then anything we've built.
func _things_to_see() -> Array:
	if _things != null:
		return _things
	var out := []
	for spot in players:
		out.append({"at": spot, "worth": Glances.MOVING, "what": "player"})
	for one in _vehicles.values():
		if one.doing == Traffic.DRIVING:
			out.append({"at": Vector2(one.look.position.x, one.look.position.z), "worth": Glances.MOVING, "what": "vehicle"})
	var state: Dictionary = Session.state
	for build in state.get("builds", {}).values():
		if build.get("left", 0) <= 0:
			out.append({"at": Plot.middle_of(build), "worth": Glances.OURS if build.what in ["sign", "counter", "bell", Tills.BOX] else Glances.BUILT, "what": "build"})
	for cell in state.get("soil", {}):
		out.append({"at": Vector2(cell) + Vector2.ONE * 0.5, "worth": Glances.OURS, "what": "soil"})
	_things = out
	return out


# What kind of person someone is: who they were when we met them, or else by the vehicle they came in.
func kind_of(id: int) -> String:
	return Known.kind_of(Session.state, id, vehicle_kind(id))


# How someone looks, the same as their body here, for their face in a chat.
func look_of(id: int) -> Dictionary:
	if id >= Rescue.CREW_FROM:
		return Chats.CAST[Chats.CREW[id % Rescue.CREW]]
	return Known.look_of(Session.state, id, vehicle_kind(id))


# What someone came in, or a car if it hasn't been heard of.
func vehicle_kind(id: int) -> String:
	var vehicle: Dictionary = _vehicles.get(id, {})
	return vehicle.get("kind", "car")


func _stranger(id: int, kind: String) -> Person:
	var look := look_of(id)
	var out := Person.new()
	out.wear(look)
	out.walk_style = WalkStyle.of(id, kind)
	out.eats = true
	add_child(out)
	return out


# Whoever isn't in the news has gone, except a car parked in a space, which never is, and one on its way in or out of a car
# park, which may only have missed some news. See _let_go.
func _forget(list: Dictionary, here: Dictionary, node: String) -> void:
	for id in list.keys():
		if not here.has(id) and id != GUEST and not _is_kept(list[id]):
			list[id][node].queue_free()
			list.erase(id)


func _is_kept(one: Dictionary) -> bool:
	match one.get("doing", -1):
		Traffic.IN_SPACE:
			return true
		Traffic.TURNING_IN, Traffic.BACKING_OUT:
			return _time - one.get("heard_at", _time) < LOST_AFTER
	return false


# A car on its way in or out of a car park that there's been no news of for a while has gone: it drove off unseen.
func _let_go() -> void:
	for id in _vehicles.keys():
		var one: Dictionary = _vehicles[id]
		if one.doing in [Traffic.TURNING_IN, Traffic.BACKING_OUT] and not _is_kept(one):
			one.look.queue_free()
			_vehicles.erase(id)
