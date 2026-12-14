class_name Crew
extends Node3D

# Everyone on the crew. Mine walks with the keys, and the others go where Session says.

const TURN_SPEED := 14.0
# If the window freezes with a key held, carry on from there instead of leaping.
const LONGEST_STEP := 0.1
# How fast someone is moved off a spot that a bench or a vehicle just took.
const GET_OUT_SPEED := 7.0
const FACING_CAMERA := -PI / 4.0
# How long to wait to hear where the others are before picking a spot to start.
const LOOK_AROUND_SECONDS := 1.0
# Someone new walks in from here to where they'll stand.
const WALKS_IN_FROM := 13.4
# Anyone past this is still on their way in, or has gone for a wander.
const STANDING_BEFORE := 9.0
const RING := Color("fff3c4")
const RING_EDGE := Color("2f2848")
const RING_PARTS := 14
const NOTHING_IN_THE_WAY := {"builds": [], "yard": {"vehicles": []}}

var spot: Vector2 = Walking.START_SPOTS[0]
var facing := FACING_CAMERA
# Nobody walks while someone else has these.
var keys := KeySwitch.new()
# What I'm busy at, one of Messages.BUSY.
var busy := ""
# The diner whose order I'm doing, or 0.
var ticket := 0
# Whether I walk in from the road once I've picked a spot. Only until I'm somewhere.
var walks_in := false

var _people := {}
var _walks := {}
# Everyone, in the order the host keeps them, which is the same on every PC.
var _order := []
# Where each of the others last said they were. They're drawn a little behind that.
var _heard := {}
# What everyone is busy at, and for how long as seen from here: {player: {word, seconds}}.
var _jobs := {}
# Whose order everyone is doing: {player: diner}.
var _tickets := {}
var _colors := {}
# Where every vehicle is: {station: Rect2}.
var _vehicles := {}
var _blocked := {}
var _open := {}
var _looking_around := 0.0
# The spot I'm walking in to, or null.
var _heading_for: Variant = null
var _ring: MeshInstance3D


func _init() -> void:
	var ring := Blocks.new()
	for i in RING_PARTS:
		var turn := Basis(Vector3.UP, i * TAU / RING_PARTS)
		ring.box(turn * Vector3(0.0, 0.02, 0.55), Vector3(0.28, 0.02, 0.15), RING_EDGE, turn)
		ring.box(turn * Vector3(0.0, 0.03, 0.5), Vector3(0.24, 0.02, 0.09), RING, turn)
	_ring = ring.node(Blocks.bright())
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.material_overlay = Blocks.covered(RING)
	_ring.visible = false
	add_child(_ring)
	show_view(NOTHING_IN_THE_WAY)


func clear() -> void:
	for player in _people.keys():
		_remove(player)
	_ring.visible = false


# I go where Session says, which is my old place if I'm coming back.
func enter(place: Vector2, my_facing: float) -> void:
	clear()
	show_view(NOTHING_IN_THE_WAY)
	spot = place
	facing = my_facing
	walks_in = false
	_heading_for = null
	_looking_around = LOOK_AROUND_SECONDS if place == Session.START_PLACE.position else 0.0


func show_looks(looks: Dictionary) -> void:
	_order = looks.keys()
	for player in _people.keys():
		if not looks.has(player):
			_remove(player)
	for player in looks:
		if not _people.has(player):
			_people[player] = Person.new()
			_walks[player] = SmoothWalk.new()
			add_child(_people[player])
		_colors[player] = PlainLook.PEOPLE[looks[player].color]
		_people[player].wear(_colors[player], looks[player].hat)


# What's in the way, what everyone is holding, and who has dropped out.
func show_view(view: Dictionary) -> void:
	var blocked := Walking.blocked_cells(view)
	if blocked != _blocked:
		_blocked = blocked
		_open = Walking.open_ground(blocked)
	_vehicles = {}
	if view.has("players"):
		var places := Stations.places(view)
		for station in places.keys().filter(func(one): return one.begins_with(Stations.VEHICLE)):
			_vehicles[station] = places[station]
	for player in view.get("players", {}):
		if _people.has(player):
			_show_hands(_people[player], view.players[player].holding, view)
			_people[player].is_away = not view.players[player].connected
			if _people[player].is_away:
				_set_busy(player, "")
				_tickets.erase(player)


func hear(player: String, place: Vector2, their_facing: float, their_busy := "", their_ticket := 0) -> void:
	if player != Session.me and _walks.has(player):
		# Nobody's drawn until they've picked a spot.
		if place != Session.START_PLACE.position:
			_walks[player].hear(_now(), place, their_facing)
		_heard[player] = place
		_set_busy(player, their_busy)
		_tickets[player] = their_ticket


# Who is doing each order right now: {diner: [{name, color}]}. The color is their shirt.
func tickets() -> Dictionary:
	var out := {}
	for player in _order:
		if _tickets.get(player, 0) != 0:
			out.get_or_add(_tickets[player], []).append({"name": player, "color": _colors[player]})
	return out


# What each of the others is up to: {player: {ticket, busy, at}}. ticket is the diner whose order they're doing, or 0. at is
# the vehicle they're fixing, as a station, or "".
func others() -> Dictionary:
	var out := {}
	for player in _order.filter(func(one): return one != Session.me):
		var word: String = _jobs.get(player, {}).get("word", "")
		out[player] = {"ticket": _tickets.get(player, 0), "busy": word, "at": _vehicle_near(_heard[player]) if word == "patch" and _heard.has(player) else ""}
	return out


func _vehicle_near(place: Vector2) -> String:
	var best := ""
	for station in _vehicles:
		if best == "" or _far_from(place, _vehicles[station]) < _far_from(place, _vehicles[best]):
			best = station
	return best


static func _far_from(place: Vector2, rect: Rect2) -> float:
	return place.distance_to(place.clamp(rect.position, rect.end))


# {player: where to write their name} for everyone who can be seen.
func name_places() -> Dictionary:
	var out := {}
	for player in _people:
		if _people[player].visible:
			out[player] = _people[player].above_head()
	return out


func above_me() -> Vector3:
	return _people[Session.me].above_head() if _people.has(Session.me) else Vector3(spot.x, 0.0, spot.y)


# Where to show how far along everyone's work is, from 0 to 1: {player: {at, share}}.
func working() -> Dictionary:
	var out := {}
	for player in _jobs:
		if _people[player].visible:
			out[player] = {"at": _people[player].above_head(), "share": minf(_jobs[player].seconds / TimedWork.SECONDS[_jobs[player].word], 1.0)}
	return out


# Turns me towards a station, if it's in places.
func face(station: String, places: Dictionary) -> void:
	if places.has(station):
		facing = (Vector2(places[station].get_center()) - spot).angle()


func step(seconds: float) -> void:
	for job in _jobs.values():
		job.seconds += seconds
	for player in _walks:
		if player != Session.me and _walks[player].is_known():
			var drawn: Dictionary = _walks[player].step(_now(), seconds)
			_people[player].stand_at(drawn.position, drawn.facing, seconds)
	if not _people.has(Session.me):
		return
	if _looking_around > 0.0:
		_look_around(seconds)
		return
	_walk(minf(seconds, LONGEST_STEP))
	_set_busy(Session.me, busy)
	_tickets[Session.me] = ticket
	Session.move(spot, facing, busy, ticket)
	_people[Session.me].stand_at(spot, facing, seconds)
	_ring.visible = true
	_ring.position = Vector3(spot.x, 0.0, spot.y)


func _walk(seconds: float) -> void:
	if Walking.is_stuck(spot, _blocked, _open):
		spot = spot.move_toward(Walking.way_out(spot, _blocked, _open), GET_OUT_SPEED * seconds)
		return
	if not keys.are_free():
		return
	var direction := Iso.map_direction(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	if direction == Vector2.ZERO:
		_walk_in(seconds)
		return
	_heading_for = null
	spot = Walking.step(spot, direction, seconds, _blocked)
	facing = lerp_angle(facing, direction.angle(), 1.0 - exp(-TURN_SPEED * seconds))


func _walk_in(seconds: float) -> void:
	if _heading_for != null:
		spot = spot.move_toward(_heading_for, Walking.SPEED * seconds)
		facing = (_heading_for - spot).angle() if spot != _heading_for else FACING_CAMERA
		if spot == _heading_for:
			_heading_for = null


func _look_around(seconds: float) -> void:
	_looking_around -= seconds
	if _order.all(func(player): return player == Session.me or _heard.has(player)):
		_looking_around = 0.0
	if _looking_around > 0.0:
		return
	var standing := {}
	for player in _heard:
		# The host keeps newcomers at the start place until they pick a spot.
		if _heard[player] != Session.START_PLACE.position and _heard[player].y < STANDING_BEFORE:
			standing[player] = _heard[player]
	spot = Walking.start_for(Session.me, _order, standing)
	facing = FACING_CAMERA
	if walks_in:
		_heading_for = spot
		spot = Vector2(spot.x, WALKS_IN_FROM)


# Nobody says how far along they are. Everyone times it from when they first hear.
func _set_busy(player: String, word: String) -> void:
	if not TimedWork.SECONDS.has(word):
		_jobs.erase(player)
	elif _jobs.get(player, {}).get("word") != word:
		_jobs[player] = {"word": word, "seconds": 0.0}
	_people[player].work(_jobs.get(player, {}).get("word", ""))


static func _show_hands(person: Person, holding: Variant, view: Dictionary) -> void:
	if holding == null:
		person.hold(null, false, false)
	elif holding.what == "crate" and view.crates.has(holding.id):
		person.hold(Carry.crate_mesh(view.crates[holding.id]), true, Carry.is_hot(view.crates[holding.id], view.now))
	elif holding.what == "plate" and view.plates.has(holding.id):
		person.hold(Carry.plate_mesh(view.plates[holding.id]), false, Carry.is_plate_hot(view.plates[holding.id], view.now))


func _remove(player: String) -> void:
	_people[player].queue_free()
	_people.erase(player)
	_walks.erase(player)
	_heard.erase(player)
	_jobs.erase(player)
	_tickets.erase(player)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
