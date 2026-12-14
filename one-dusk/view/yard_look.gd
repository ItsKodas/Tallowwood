class_name YardLook
extends Node3D

# Vehicles, the people in them, benches and the parking row. Views only say who is where, so this makes them
# drive in, get out, walk, eat and leave. Anyone who drops out of the view finishes up and goes on their own.

const COMES_FROM_X := -24.0
const GONE_AT_X := 44.0
const DRIVE_SPEED := 8.0
const CREEP_SPEED := 0.6
const TURNS_IN_WITHIN := 2.2
const WALK_SPEED := 2.2
const EATS_SECONDS := 3.0
const LEAVES_ANYWAY_SECONDS := 12.0
# The news about someone can come a moment after the view without them, so they wait for it.
const WAITS_FOR_NEWS_SECONDS := 0.6
const SPEECH_SECONDS := 5.0
const LIGHTS_OFF_SECONDS := 4.0
const BENCH := Color("c06c43")
const BENCH_SHADE := Color("a15236")
const LINE := Color("e8dcc0")
const GRAVEL := Color("a98a78")
const FRESH_GRAVEL := Color("bf9f86")
const SHIRTS := [Color("b1bab6"), Color("c0b572"), Color("9b8bb0"), Color("b39d8c"), Color("83929a"), Color("97985c")]
# Straw hats show up from furthest away, so they're only for whoever is playing.
const HATS := ["cap", "none", "beanie", "none", "bucket", "none"]
# How far along the choices each next stranger is, so they don't all change together.
const STRIDES := {"skin": 5, "hair": 2, "hair_color": 3, "beard": 3, "top": 1, "pants": 3, "pants_color": 5}
const LONGER := ["long", "ponytail", "bun", "curly", "short"]
const DINER_SIZE := 0.92
const MARK_EDGE := Color("2f2848")
const MARK_PARTS := 14

var _vehicles := {}
var _diners := {}
var _built := MeshInstance3D.new()
var _built_shown := []
var _has_seen_any := false
var _lamps := 0.0
var _time := 0.0
# The rings around people whose order someone is doing: {diner: {node, people}}.
var _marks := {}


func _init() -> void:
	add_child(_built)


func show_yard(view: Dictionary) -> void:
	_show_built(view)
	_show_vehicles(view)
	_show_diners(view)
	_has_seen_any = true


func show_lamps(lamps: float) -> void:
	_lamps = lamps


# An event can be about someone who has just left the view. If they were never here, there's nothing to show.
func hear(event: Dictionary) -> void:
	if not event.type in ["served", "left_hungry"] or not _diners.has(event.diner):
		return
	var diner: Dictionary = _diners[event.diner]
	var is_served: bool = event.type == "served"
	diner.reaction = {"picture": event.result if is_served else "hungry", "says": event.says if is_served else "", "until": _time + SPEECH_SECONDS}
	diner.busy_until = _time + EATS_SECONDS
	if is_served:
		diner.person.hold(Carry.plate_mesh({"dish": event.dish, "splash": null}), false, false)


# Puts a ring on the ground around everyone whose order someone is doing, in the color of that person's shirt. If two
# people are on it, they share the ring. tickets is as in Crew.tickets().
func mark(tickets: Dictionary) -> void:
	for diner in _marks.keys():
		if not tickets.has(diner) or _marks[diner].people != tickets[diner]:
			_marks[diner].node.queue_free()
			_marks.erase(diner)
	for diner in tickets:
		if not _marks.has(diner):
			var ring := MeshInstance3D.new()
			ring.mesh = _ring(tickets[diner].map(func(one): return one.color))
			ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			ring.visible = false
			add_child(ring)
			_marks[diner] = {"node": ring, "people": tickets[diner]}


# Who is waiting at a bench: {vehicle id: [seats]}.
func seated() -> Dictionary:
	var out := {}
	for diner in _diners.values():
		if diner.is_seated and not diner.is_done:
			out.get_or_add(diner.vehicle, []).append(diner.seat)
	return out


# Pictures and words to put over people and vehicles: [{at, picture, says, urgent}]. Urgent means about to leave.
func bubbles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for vehicle in _vehicles.values():
		if vehicle.picture != "" and not vehicle.is_leaving:
			out.append({"at": vehicle.node.position + Vector3.UP * (1.9 if vehicle.node.kind == "semi" else 1.4), "picture": vehicle.picture, "says": "", "urgent": vehicle.picture.ends_with("_soon")})
	for diner in _diners.values():
		if not diner.person.visible:
			continue
		var is_reacting: bool = diner.reaction.until > _time
		var picture: String = diner.reaction.picture if is_reacting else diner.picture
		if picture != "":
			out.append({"at": diner.person.above_head(), "picture": picture, "says": diner.reaction.says if is_reacting else "", "urgent": picture.ends_with("_soon")})
	return out


func _process(delta: float) -> void:
	_time += delta
	for id in _diners.keys():
		_step_diner(id, delta)
	for id in _vehicles.keys():
		_step_vehicle(id, delta)
	for id in _marks:
		var ring: MeshInstance3D = _marks[id].node
		ring.visible = _diners.has(id) and _diners[id].is_out
		if ring.visible:
			ring.position = Vector3(_diners[id].at.x, 0.0, _diners[id].at.y)


static func _ring(colors: Array) -> ArrayMesh:
	var blocks := Blocks.new()
	for i in MARK_PARTS:
		var turn := Basis(Vector3.UP, i * TAU / MARK_PARTS)
		blocks.box(turn * Vector3(0.0, 0.05, 0.62), Vector3(0.34, 0.03, 0.22), MARK_EDGE, turn)
		blocks.box(turn * Vector3(0.0, 0.07, 0.6), Vector3(0.3, 0.03, 0.12), colors[i % colors.size()], turn)
	return blocks.mesh(Blocks.bright())


# Vehicles.

func _show_vehicles(view: Dictionary) -> void:
	var here := {}
	for vehicle in view.yard.vehicles:
		here[vehicle.id] = true
		var middle := YardSpots.vehicle_rect(vehicle, view.yard.vehicles).get_center()
		if not _vehicles.has(vehicle.id):
			_add_vehicle(vehicle, middle)
		var shown: Dictionary = _vehicles[vehicle.id]
		if shown.goal != middle:
			shown.goal = middle
			shown.still_for = 0.0
		shown.is_parked = vehicle.square > 0
		shown.picture = DinerSigns.of_vehicle(vehicle)
		shown.node.show_loose(vehicle.loose)
	for id in _vehicles:
		if not here.has(id) and not _vehicles[id].is_leaving:
			_vehicles[id].is_leaving = true
			_vehicles[id].left_at = _time


func _add_vehicle(vehicle: Dictionary, middle: Vector2) -> void:
	var node := VehicleLook.new(vehicle)
	# Whatever is already there when we arrive doesn't drive in again.
	node.position = Vector3(COMES_FROM_X, 0.0, YardSpots.LANE_Y) if _has_seen_any else Vector3(middle.x, 0.0, middle.y)
	add_child(node)
	_vehicles[vehicle.id] = {
		"node": node, "goal": middle, "is_parked": false, "is_leaving": false, "left_at": 0.0, "picture": "", "still_for": 0.0,
	}


func _step_vehicle(id: int, delta: float) -> void:
	var vehicle: Dictionary = _vehicles[id]
	var node: VehicleLook = vehicle.node
	if vehicle.is_leaving and _everyone_is_in(id, vehicle):
		vehicle.goal = Vector2(GONE_AT_X, YardSpots.LANE_Y)
		if node.position.x >= GONE_AT_X - 1.0:
			_vehicles.erase(id)
			node.queue_free()
			return
	var before := node.position
	var pulls_out: bool = vehicle.is_leaving and absf(node.position.z - vehicle.goal.y) > 0.05
	var turns_in: bool = absf(vehicle.goal.x - node.position.x) < TURNS_IN_WITHIN
	node.position.x = _drive(node.position.x, vehicle.goal.x, delta * (0.3 if pulls_out else 1.0))
	if turns_in or pulls_out:
		node.position.z = _drive(node.position.z, vehicle.goal.y, delta * 0.5)
	var moved := node.position - before
	var turn := clampf(-moved.z / maxf(delta * 4.0, 0.001), -0.5, 0.5) * signf(moved.x + 0.0001)
	node.rotation.y = lerp_angle(node.rotation.y, turn, minf(delta * 8.0, 1.0))
	vehicle.still_for = 0.0 if moved.length() > 0.01 * delta else vehicle.still_for + delta
	node.shine(0.0 if vehicle.is_parked and vehicle.still_for > LIGHTS_OFF_SECONDS else _lamps)


func _everyone_is_in(id: int, vehicle: Dictionary) -> bool:
	return _time - vehicle.left_at > LEAVES_ANYWAY_SECONDS or not _diners.values().any(func(d): return d.vehicle == id)


static func _drive(from: float, to: float, seconds: float) -> float:
	return move_toward(from, to, clampf(absf(to - from) * 2.0, CREEP_SPEED, DRIVE_SPEED) * seconds)


# Diners.

func _show_diners(view: Dictionary) -> void:
	var here := {}
	for diner in view.yard.diners:
		here[diner.id] = true
		if not _diners.has(diner.id):
			_add_diner(diner, view)
			_diners[diner.id].has_said = diner.says != ""
		_diners[diner.id].says = diner.says
		_diners[diner.id].picture = DinerSigns.of(diner, view)
		if not StationWords.is_waiting(diner):
			_finish_up(_diners[diner.id])
	for id in _diners:
		if not here.has(id) and not _diners[id].is_leaving:
			_finish_up(_diners[id])
			_diners[id].is_leaving = true
			_diners[id].picture = ""


# Once they've eaten or given up, they wait by their vehicle, and someone else can have their seat (R29).
func _finish_up(diner: Dictionary) -> void:
	if not diner.is_done:
		diner.is_done = true
		diner.busy_until = maxf(diner.busy_until, _time + WAITS_FOR_NEWS_SECONDS)


# The same for everyone playing, because it only depends on the number.
static func stranger(id: int) -> Dictionary:
	var out := Looks.clean({})
	out.gender = Looks.CHOICES.gender[id % 2]
	out.hat = HATS[id / 2 % HATS.size()]
	for field in STRIDES:
		out[field] = Looks.CHOICES[field][id * STRIDES[field] / 2 % Looks.CHOICES[field].size()]
	if out.gender == "female":
		out.beard = "none"
		out.hair = LONGER[id / 2 % LONGER.size()]
	return out


func _add_diner(diner: Dictionary, view: Dictionary) -> void:
	var person := Person.new()
	person.scale = Vector3.ONE * DINER_SIZE
	person.wear(stranger(diner.id), SHIRTS[diner.id % SHIRTS.size()])
	add_child(person)
	var together: Array = view.yard.diners.filter(func(d): return d.vehicle == diner.vehicle).map(func(d): return d.id)
	var vehicle: Dictionary = view.yard.vehicles.filter(func(v): return v.id == diner.vehicle)[0]
	var rect := YardSpots.vehicle_rect(vehicle, view.yard.vehicles)
	var door := YardSpots.beside(rect, together.find(diner.id))
	var seat := YardSpots.NO_SEAT
	if diner.bench and StationWords.is_waiting(diner):
		var benches: Array = view.builds.filter(func(b): return b.what == "bench").map(func(b): return b.cell)
		seat = YardSpots.free_seat(benches, _diners.values().filter(func(d): return not d.is_done).map(func(d): return d.seat))
	var spot := door if seat == YardSpots.NO_SEAT else YardSpots.seat_spot(seat)
	_diners[diner.id] = {
		"person": person, "vehicle": diner.vehicle, "door": door, "seat": seat, "spot": spot,
		"at": door if _has_seen_any else spot, "is_out": not _has_seen_any, "is_done": false, "is_seated": false, "is_leaving": false, "picture": "",
		"reaction": {"picture": "", "says": "", "until": 0.0}, "busy_until": 0.0,
		"says": "", "has_said": false,
	}


func _step_diner(id: int, delta: float) -> void:
	var diner: Dictionary = _diners[id]
	if not diner.is_out:
		# They get out once their vehicle has stopped.
		if _vehicles.has(diner.vehicle) and _vehicles[diner.vehicle].still_for <= 0.2 and not diner.is_leaving:
			return
		diner.is_out = true
	# They say their order once, out loud, as soon as they've given it.
	if diner.says != "" and not diner.has_said and not diner.is_done:
		diner.has_said = true
		diner.reaction = {"picture": diner.picture, "says": diner.says, "until": _time + SPEECH_SECONDS}
	var goes_back: bool = diner.is_done and _time >= diner.busy_until
	var goal: Vector2 = diner.door if goes_back else diner.spot
	if goes_back:
		# Finished eating, so they don't look like crew bringing food.
		diner.person.hold(null, false, false)
	if goes_back and diner.is_leaving and diner.at.distance_to(goal) < 0.05:
		diner.person.queue_free()
		_diners.erase(id)
		return
	var ahead: Vector2 = goal - diner.at
	var is_there := ahead.length() < 0.02
	diner.at = diner.at.move_toward(goal, WALK_SPEED * delta)
	diner.is_seated = is_there and diner.seat != YardSpots.NO_SEAT and not goes_back
	var facing := -PI / 2.0 if is_there else ahead.angle()
	diner.person.sit(diner.is_seated)
	diner.person.stand_at(diner.at, YardSpots.seat_facing(diner.seat) if diner.is_seated else facing, delta)


# Benches and parking.

func _show_built(view: Dictionary) -> void:
	var now := [view.yard.squares, view.builds.map(func(b): return b.cell)]
	if now == _built_shown:
		return
	_built_shown = now
	var blocks := Blocks.new()
	for square in range(1, view.yard.squares + 1):
		var cell := Vector2(Layout.yard_cell(square))
		blocks.box(Vector3(cell.x + 0.5, 0.005, cell.y + 0.5), Vector3(1.0, 0.02, 1.0), GRAVEL if square <= Tuning.YARD_SQUARES else FRESH_GRAVEL)
		blocks.box(Vector3(cell.x, 0.02, cell.y + 0.5), Vector3(0.08, 0.02, 0.94), LINE)
	var end := Vector2(Layout.yard_cell(view.yard.squares + 1))
	blocks.box(Vector3(end.x, 0.02, end.y + 0.5), Vector3(0.08, 0.02, 0.94), LINE)
	blocks.box(Vector3((end.x + Layout.YARD_ROW_START.x) / 2.0, 0.02, end.y + 0.97), Vector3(view.yard.squares, 0.02, 0.06), LINE)
	for build in view.builds:
		if build.what == "bench":
			_bench(blocks, Vector3(build.cell.x, 0.0, build.cell.y))
	_built.mesh = blocks.mesh()


func _bench(blocks: Blocks, corner: Vector3) -> void:
	blocks.box(corner + Vector3(0.5, 0.56, 0.5), Vector3(0.98, 0.08, 0.36), BENCH)
	for x in [0.15, 0.85]:
		blocks.box(corner + Vector3(x, 0.28, 0.5), Vector3(0.08, 0.5, 0.3), BENCH_SHADE)
	for z in [0.12, 0.88]:
		blocks.box(corner + Vector3(0.5, 0.28, z), Vector3(0.98, 0.07, 0.2), BENCH)
		for x in [0.12, 0.88]:
			blocks.box(corner + Vector3(x, 0.12, z), Vector3(0.07, 0.25, 0.14), BENCH_SHADE)
