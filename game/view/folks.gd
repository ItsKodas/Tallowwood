class_name Folks
extends Node3D

# Everyone who lives here. Mine walks with the keys, and the others go where Session says.

const TURN_SPEED := 14.0
# If the window freezes with a key held, carry on from there instead of leaping.
const LONGEST_STEP := 0.1
# How fast someone is moved off a spot that something now stands on.
const GET_OUT_SPEED := 7.0
const CRAFT_SECONDS := 1.4
const RING := Color("fff3c4")
const RING_EDGE := Color("2f2848")
const RING_PARTS := 14
# On the ground, people lie across the screen, so it's plain they're lying down.
const ACROSS := PI
const BED_HEIGHTS := {"swag": 0.14, "bed": 0.42}

var spot := Plot.START
var facing := -PI / 4.0
# Nobody walks while someone else has these.
var keys := KeySwitch.new()
# What I'm holding, from Things.ITEMS, how many, and what I'm doing, from Messages.WORK.
var held := ""
var held_count := 1
var work := ""
var pace := Homestead.SWING_SECONDS

# Off while I'm still on my way here, and while there's nothing for me to do.
var shows_me := true
var shows_ring := true

var _people := {}
var _walks := {}
var _looks := {}
var _blocked := Obstacles.new()
var _is_blocked_old := true
var _ring: MeshInstance3D


func _init() -> void:
	var ring := Blocks.new()
	for i in RING_PARTS:
		var turn := Basis(Vector3.UP, i * TAU / RING_PARTS)
		ring.box(turn * Vector3(0.0, 0.05, 0.5), Vector3(0.28, 0.02, 0.14), RING_EDGE, turn)
		ring.box(turn * Vector3(0.0, 0.06, 0.45), Vector3(0.22, 0.02, 0.08), RING, turn)
	_ring = ring.node(Blocks.bright())
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)


func clear() -> void:
	for player in _people.keys():
		_remove(player)
	_ring.visible = false


func enter(place: Vector2, my_facing: float) -> void:
	clear()
	spot = place
	facing = my_facing
	held = ""
	work = ""
	for player in Session.state.people:
		change(player)
	ground_changed()


# What can be walked through may be different now.
func ground_changed() -> void:
	_is_blocked_old = true


func blocked() -> Obstacles:
	if _is_blocked_old:
		_is_blocked_old = false
		_blocked = Plot.blocked(Session.state)
	return _blocked


# Someone came, went, changed clothes or lay down.
func change(player: String) -> void:
	var person: Dictionary = Session.state.people[player]
	if not person.here:
		if _people.has(player):
			_remove(player)
		return
	if not _people.has(player):
		_people[player] = Person.new()
		_walks[player] = SmoothWalk.new()
		add_child(_people[player])
	if _looks.get(player) != person.look:
		_looks[player] = person.look
		_people[player].wear(person.look)
	_people[player].lie(-1.0 if not person.asleep else BED_HEIGHTS.get(_bed_of(person).get("what", ""), 0.0))


func hear(player: String, place: Dictionary) -> void:
	if player != Session.me and _people.has(player):
		_walks[player].hear(_now(), place.position, place.facing)
		_people[player].carry(place.held, 6)
		_people[player].work(place.work, Homestead.swing_seconds(Session.state.people[player], Session.state.hour))


# Their swing landed, on every PC at once.
func land(player: String) -> void:
	if player != Session.me and _people.has(player):
		_people[player].land()


# Mine landed. That's when Hands says so, whatever the host thinks of it.
func land_mine() -> void:
	if _people.has(Session.me):
		_people[Session.me].land()


# They bend down to what they just put there or picked up.
func reach_for(player: String) -> void:
	if _people.has(player):
		_people[player].reach_for()


func craft(player: String, item: String, at: Vector2) -> void:
	if not _people.has(player):
		return
	if player == Session.me:
		facing = (at - spot).angle()
	_people[player].craft("saw" if item == "planks" else "hammer", CRAFT_SECONDS)


func is_asleep() -> bool:
	return Session.is_in() and Session.state.people[Session.me].asleep


# {player: where to write their name} for everyone who can be seen.
func name_places() -> Dictionary:
	var out := {}
	for player in _people:
		if _people[player].visible:
			out[player] = _people[player].above_head()
	return out


# {player: the spots on them that Hiding looks for} for everyone who's here.
func seen_spots() -> Dictionary:
	var out := {}
	for player in _people:
		if _people[player].visible:
			out[player] = _people[player].spots()
	return out


# {player: where they are} for everyone who can be seen.
func places() -> Dictionary:
	var out := {}
	for player in _people:
		if _people[player].visible:
			out[player] = Vector2(_people[player].position.x, _people[player].position.z)
	return out


# {player: {at, steps}}, for hearing them walk.
func steps() -> Dictionary:
	var out := places()
	for player in out:
		out[player] = {"at": out[player], "steps": _people[player].steps()}
	return out


# Where everyone stands, as drawn here.
func spots() -> Array:
	return _people.values().map(func(person): return Vector2(person.position.x, person.position.z))


func look_towards(there: Vector2, seconds: float) -> void:
	if there.distance_to(spot) > 0.05:
		facing = lerp_angle(facing, (there - spot).angle(), 1.0 - exp(-TURN_SPEED * seconds))


func step(seconds: float) -> void:
	for player in _walks:
		if player != Session.me and _walks[player].is_known():
			var drawn: Dictionary = _walks[player].step(_now(), seconds)
			_put(player, drawn.position, drawn.facing, seconds)
	if not _people.has(Session.me):
		return
	if not is_asleep():
		_walk(minf(seconds, LONGEST_STEP))
	Session.move(spot, facing, held, work)
	_people[Session.me].carry(held, held_count)
	_people[Session.me].work(work, pace)
	_put(Session.me, spot, facing, seconds)
	_people[Session.me].visible = shows_me
	_ring.visible = shows_ring and not is_asleep()
	_ring.position = Vector3(spot.x, 0.0, spot.y)


# Where they stand, or the bed they're in.
func _put(player: String, place: Vector2, their_facing: float, seconds: float) -> void:
	var person: Dictionary = Session.state.people[player]
	var bed := _bed_of(person)
	if not bed.is_empty():
		place = Plot.middle(Plot.area(bed))
		# Heads go at the end with the pillow.
		their_facing = PI / 2.0 + bed.turn * PI / 2.0
	elif person.asleep:
		their_facing = ACROSS
	_people[player].stand_at(place, their_facing, seconds)


static func _bed_of(person: Dictionary) -> Dictionary:
	return Session.state.builds.get(person.bed, {}) if person.asleep else {}


func _walk(seconds: float) -> void:
	if not Walking.is_free(spot, blocked()):
		spot = spot.move_toward(Walking.way_out(spot, blocked()), GET_OUT_SPEED * seconds)
		return
	if not keys.are_free():
		return
	var direction := Iso.map_direction(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	if direction == Vector2.ZERO:
		return
	spot = Walking.step(spot, direction, seconds, blocked())
	if work == "":
		facing = lerp_angle(facing, direction.angle(), 1.0 - exp(-TURN_SPEED * seconds))


func _remove(player: String) -> void:
	_people[player].queue_free()
	for list in [_people, _walks, _looks]:
		list.erase(player)


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
