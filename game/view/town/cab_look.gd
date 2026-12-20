class_name CabLook
extends Node3D

# Wal's cab: a cream sedan with a darker stripe down its sides and a roof light reading TAXI in the game's letters. No firm's
# livery, no real brand. Each PC draws it from state.taxi (see pose): at the stand at the stop while it waits or drops friends
# off, and at the town's rank whenever I'm in town. It's never traffic, so it can't take a spot or block a car.

const CREAM := Color("f2d0a2")
const STRIPE := Color("b45f28")
const ROOF_LIGHT := Color("fff3c4")
const ROOF_WORDS := Color("2a2438")
const TAXI_WORDS := "TAXI"
# As big as a car on the road.
const SCALE := Highway.SCALE
# It comes with the traffic, nose first: in sight for its last IN_SIGHT seconds, all the while it's coming, along the near
# lane from FROM_X at the traffic's speed, slowing all the way. From PULLS_OFF, just past the land's west end, it eases off the road onto the verge,
# and is on the verge by ON_THE_VERGE, before it stops at the stand. Leaving, it rolls on AWAY along the verge over LEAVES
# seconds, out of sight. In town it rolls off along the street the same way, and the next pulls up over ROLLS_IN.
const IN_SIGHT := Taxi.COMES * Day.SECONDS_AN_HOUR
const FROM_X := Taxi.STAND.x + Traffic.CRUISE * IN_SIGHT / 2.0
const PULLS_OFF := 0.0
const ON_THE_VERGE := Taxi.STAND.x + 1.5
const ROLLS_IN := 2.0
const LEAVES := 1.5
const AWAY := 18.0
# Its wheels, along it, as the station wagon's.
const WHEELS := [0.58, -0.58]
const WHEEL := 0.17

var _wheels: Array[MeshInstance3D] = []
var _rolled := 0.0
var _was: Variant = null


func _init() -> void:
	scale = Vector3.ONE * SCALE
	add_child(body().node())
	for along in WHEELS:
		var wheel := MeshInstance3D.new()
		wheel.mesh = VehicleLook.wheel_mesh(WHEEL, "steel")
		wheel.position = Vector3(along, WHEEL, 0.0)
		add_child(wheel)
		_wheels.append(wheel)
	# TAXI on both sides of the roof light.
	for side in [0.0, PI]:
		var words := roof_words().node()
		words.rotation.y = side
		add_child(words)
	visible = false


# Where it's drawn in a place, at now: {at, facing, key} in the place's own cells, or {} for none. At the stop: the cab to
# town pulling up, waiting and rolling on, or a cab home pulling up and dropping friends off, but never both at the stand at
# once: while the cab to town comes or waits, the one dropping off isn't drawn. In town: one always waits at the rank, unless
# the cab home has just left with everyone and the next hasn't pulled up yet.
static func pose(in_state: Dictionary, now: float, place: String) -> Dictionary:
	return _at_the_rank(in_state, now) if place == Town.IN_TOWN else _at_the_stop(in_state, now)


static func _at_the_stop(in_state: Dictionary, now: float) -> Dictionary:
	var out := Taxi.cab_of(in_state, "out")
	match out.get("doing", ""):
		"coming":
			# Until it's in sight, a cab home still dropping friends off is drawn.
			var coming := _pulling_up(_seconds(out.at - now), "out")
			if not coming.is_empty():
				return coming
		"waiting":
			return _there(Taxi.STAND, PI, "out")
		"going":
			var gone := _seconds(now - out.until)
			if gone < LEAVES:
				return _there(Taxi.STAND + Vector2.LEFT * AWAY * pow(gone / LEAVES, 2.0), PI, "out")
	for key in ["home", "last"]:
		var cab := Taxi.cab_of(in_state, key)
		if Taxi.is_dropping_off(cab):
			var left := _seconds(cab.until - now)
			return _there(Taxi.STAND + Vector2.LEFT * AWAY * pow(1.0 - minf(left / LEAVES, 1.0), 2.0), PI, key)
		if cab.get("doing", "") == "going":
			var to_go := _seconds(cab.at - now)
			if to_go <= IN_SIGHT:
				return _pulling_up(to_go, key)
	return {}


static func _at_the_rank(in_state: Dictionary, now: float) -> Dictionary:
	for key in ["home", "last"]:
		var cab := Taxi.cab_of(in_state, key)
		if cab.get("doing", "") == "going" and not Taxi.is_dropping_off(cab):
			var gone := _seconds(now - cab.until)
			return _there(Town.RANK + Vector2.RIGHT * AWAY * pow(gone / LEAVES, 2.0), 0.0, key) if gone < LEAVES else {}
	for key in ["home", "last"]:
		var cab := Taxi.cab_of(in_state, key)
		if Taxi.is_dropping_off(cab):
			# The ride's over: the next one pulls up at the rank.
			var since := _seconds(now - cab.at)
			if since < ROLLS_IN:
				var t := 1.0 - pow(1.0 - since / ROLLS_IN, 2.0)
				return _there(Town.RANK + Vector2.LEFT * AWAY * (1.0 - t), 0.0, "home")
	return _there(Town.RANK, 0.0, "home")


# Pulling up at the stand with this many seconds to go, or {} while it's still further off: along the near lane, slowing,
# then easing off onto the verge, nose west all the way.
static func _pulling_up(left: float, key: String) -> Dictionary:
	if left > IN_SIGHT:
		return {}
	var t := 1.0 - pow(maxf(left, 0.0) / IN_SIGHT, 2.0)
	var x := lerpf(FROM_X, Taxi.STAND.x, t)
	var off := smoothstep(PULLS_OFF, ON_THE_VERGE, x)
	return _there(Vector2(x, lerpf(Plot.NEAR_LANE, Taxi.STAND.y, off)), PI, key)


static func _there(at: Vector2, facing: float, key: String) -> Dictionary:
	return {"at": at, "facing": facing, "key": key}


# Game hours as real seconds.
static func _seconds(hours: float) -> float:
	return hours * Day.SECONDS_AN_HOUR


# Drawn there, or hidden for {}.
func show_pose(where: Dictionary) -> void:
	visible = not where.is_empty()
	if not visible:
		_was = null
		return
	position = Vector3(where.at.x, 0.0, where.at.y)
	rotation.y = -where.facing
	var at := Vector2(position.x, position.z)
	if _was != null:
		_rolled += (at - _was).dot(Vector2.from_angle(where.facing)) / SCALE
	_was = at
	for wheel in _wheels:
		wheel.rotation.z = -_rolled / WHEEL


# A sedan: a long low body with a boot, a cabin of glass in the middle, and a darker stripe along each side.
static func body() -> Blocks:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, 0.34, 0.0), Vector3(1.86, 0.24, 0.76), CREAM)
	blocks.box(Vector3(0.0, 0.36, 0.0), Vector3(1.87, 0.06, 0.78), STRIPE)
	# Bonnet and boot, a touch lighter on top.
	blocks.box(Vector3(0.64, 0.47, 0.0), Vector3(0.52, 0.05, 0.7), CREAM.lightened(0.08))
	blocks.box(Vector3(-0.72, 0.47, 0.0), Vector3(0.38, 0.05, 0.7), CREAM.lightened(0.08))
	# The cabin: glass all round, with cream pillars and roof.
	blocks.box(Vector3(-0.06, 0.58, 0.0), Vector3(0.86, 0.22, 0.64), VehicleLook.GLASS)
	for x in [-0.47, -0.06, 0.35]:
		blocks.box(Vector3(x, 0.58, 0.0), Vector3(0.06, 0.23, 0.68), CREAM)
	blocks.box(Vector3(-0.08, 0.72, 0.0), Vector3(0.8, 0.05, 0.66), CREAM.lightened(0.12))
	# The roof light, a box of warm light across the roof.
	blocks.box(Vector3(-0.08, 0.84, 0.0), Vector3(0.52, 0.19, 0.2), Blocks.lamp(ROOF_LIGHT))
	blocks.box(Vector3(-0.08, 0.755, 0.0), Vector3(0.56, 0.02, 0.24), STRIPE)
	blocks.box(Vector3(-0.94, 0.42, 0.0), Vector3(0.04, 0.08, 0.7), Blocks.lamp(VehicleLook.TAIL))
	# Grille, bumper and headlights, as every car has.
	blocks.box(Vector3(0.92, 0.36, 0.0), Vector3(0.04, 0.24, 0.3), VehicleLook.TYRE)
	blocks.box(Vector3(0.95, 0.18, 0.0), Vector3(0.06, 0.08, 0.68), VehicleLook.CHROME)
	for z in [-0.24, 0.24]:
		blocks.box(Vector3(0.93, 0.38, z), Vector3(0.05, 0.14, 0.15), Blocks.lamp(VehicleLook.HEADLIGHT))
	blocks.box(Vector3(-0.95, 0.2, 0.0), Vector3(0.06, 0.08, 0.68), VehicleLook.CHROME)
	return blocks


# TAXI on the roof light's side that looks out to -z, as big as the game's letters ever are on a sign, so it reads.
static func roof_words() -> Blocks:
	var blocks := Blocks.new()
	var rows := PixelFont.rows_of(TAXI_WORDS)
	var dot := Vector2(0.46 / (rows[0] as String).length(), 0.15 / rows.size())
	TownThingsLook._words(blocks, rows, ROOF_WORDS, Vector3(-0.08, 0.84 + rows.size() * dot.y / 2.0, -0.101), dot)
	return blocks
