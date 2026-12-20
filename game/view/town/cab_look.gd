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
# It comes with the traffic, nose first, in sight for its last IN_SIGHT seconds and slowing all the way: in the near lane
# from FROM_X, just short of the land's west end, then from PULLS_OFF easing off the road, on the verge by ON_THE_VERGE, and
# stopped at the stand. It's never traffic, so cars can't see it: if one's in the near lane within CLEAR_BEHIND of where it
# would start, or over its path, as it comes into sight, it keeps off the lane, from VERGE_FROM, already partly onto the
# verge. Leaving, it rolls on AWAY along the verge over LEAVES seconds, out of sight. In town it rolls off along the street the
# same way, and the next pulls up over ROLLS_IN.
const IN_SIGHT := 2.0
const FROM_X := 1.0
const PULLS_OFF := 0.0
const ON_THE_VERGE := Taxi.STAND.x + 1.5
const VERGE_FROM := Vector2(-2.0, Plot.NEAR_LANE + (Taxi.STAND.y - Plot.NEAR_LANE) * 0.6)
const CLEAR_BEHIND := 8.0
# Half a lane's width, and a car's length past the stand.
const LANE_HALF := 1.0
const CLEAR_AHEAD := 2.5
const ROLLS_IN := 2.0
const LEAVES := 1.5
const AWAY := 18.0
# Its wheels, along it, as the station wagon's.
const WHEELS := [0.58, -0.58]
const WHEEL := 0.17

var _wheels: Array[MeshInstance3D] = []
# Which pull-up was last decided, and whether it comes along the lane.
var _lane_for := ""
var _takes_lane := true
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
# Pulling up at the stop, it comes along the near lane, or with takes_lane false keeps off it. A pose pulling up says which
# pull-up it is, as pulling_up.
static func pose(in_state: Dictionary, now: float, place: String, takes_lane := true) -> Dictionary:
	return _at_the_rank(in_state, now) if place == Town.IN_TOWN else _at_the_stop(in_state, now, takes_lane)


# Whether the near lane's clear for it to come along, from the cars as they're drawn: [{at, kind}, ...]. A car's nose is half
# its length ahead of where it's drawn from, and a whole length behind covers any trailer.
static func lane_is_clear(cars: Array) -> bool:
	for car: Dictionary in cars:
		var at: Vector2 = car.at
		var long: float = VehicleLook.LONG.get(car.get("kind", ""), 0.0) * Highway.SCALE
		if absf(at.y - Plot.NEAR_LANE) < LANE_HALF and at.x + long > Taxi.STAND.x - CLEAR_AHEAD and at.x - long / 2.0 < FROM_X + CLEAR_BEHIND:
			return false
	return true


static func _at_the_stop(in_state: Dictionary, now: float, takes_lane: bool) -> Dictionary:
	var out := Taxi.cab_of(in_state, "out")
	match out.get("doing", ""):
		"coming":
			# Until it's in sight, a cab home still dropping friends off is drawn.
			var coming := _pulling_up(_seconds(out.at - now), "out", out.at, takes_lane)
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
				return _pulling_up(to_go, key, cab.at, takes_lane)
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


# Pulling up at the stand with this many seconds to go, or {} while it's still further off: slowing, nose west all the way,
# along the near lane then easing off onto the verge, or with takes_lane false from partly onto the verge already.
static func _pulling_up(left: float, key: String, at: float, takes_lane: bool) -> Dictionary:
	if left > IN_SIGHT:
		return {}
	var t := 1.0 - pow(maxf(left, 0.0) / IN_SIGHT, 2.0)
	var from := Vector2(FROM_X, Plot.NEAR_LANE) if takes_lane else VERGE_FROM
	var x := lerpf(from.x, Taxi.STAND.x, t)
	var off := smoothstep(minf(PULLS_OFF, from.x), ON_THE_VERGE, x)
	var out := _there(Vector2(x, lerpf(from.y, Taxi.STAND.y, off)), PI, key)
	out.pulling_up = "%s@%s" % [key, at]
	return out


static func _there(at: Vector2, facing: float, key: String) -> Dictionary:
	return {"at": at, "facing": facing, "key": key}


# Game hours as real seconds.
static func _seconds(hours: float) -> float:
	return hours * Day.SECONDS_AN_HOUR


# Drawn where state has it, at now. As a pull-up comes into sight, it's decided once, from the cars drawn then, whether it
# comes along the lane; cars is them, or a Callable that gives them.
func follow(in_state: Dictionary, now: float, place: String, cars: Variant) -> void:
	var where := pose(in_state, now, place, _takes_lane)
	var pulling_up: String = where.get("pulling_up", "")
	if pulling_up == "":
		_lane_for = ""
	elif pulling_up != _lane_for:
		_lane_for = pulling_up
		_takes_lane = lane_is_clear(cars.call() if cars is Callable else cars)
		where = pose(in_state, now, place, _takes_lane)
	show_pose(where)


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
