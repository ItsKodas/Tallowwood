class_name TitleTraffic
extends RefCounted

# What's driving past on the title screen, and where. One lane goes each way, and nobody ever drives into anyone.
# Distances are in units of the map, from where a lane comes onto the screen.

# Roughly how often each one turns up.
const KINDS := ["car", "semi", "car", "ute", "car", "semi", "caravan", "ute"]
const LENGTHS := {"semi": 3.0, "ute": 1.1, "caravan": 2.1, "car": 1.1}
# How far past each end of the screen they go, so nobody appears or vanishes in view. Headlights reach that far.
const BEYOND := 8.0
const CLOSEST := 1.4
const GAPS := Vector2(2.5, 11.0)
# The slowest share of its lane's speed that anyone does.
const SLOWEST := 0.82
# If the window was held still for a while, they carry on from where they were.
const LONGEST_STEP := 0.25

# For each lane, whoever's furthest along first: {id, kind, at, speed}.
var lanes: Array[Array] = []

# How fast each lane goes past.
var _speeds: Array
var _next_gap := []
var _next_id := 0
var _luck := RandomNumberGenerator.new()


func _init(speeds: Array, luck_seed := 0) -> void:
	_speeds = speeds
	if luck_seed != 0:
		_luck.seed = luck_seed
	for lane in speeds:
		lanes.append([])
		_next_gap.append(0.0)


# width is how much road is showing.
func step(seconds: float, width: float) -> void:
	seconds = minf(seconds, LONGEST_STEP)
	for i in lanes.size():
		var lane := lanes[i]
		for place in lane.size():
			var limit := INF
			if place > 0:
				limit = back_of(lane[place - 1]) - CLOSEST - LENGTHS[lane[place].kind] / 2.0
			lane[place].at = maxf(minf(lane[place].at + lane[place].speed * seconds, limit), lane[place].at)
		while not lane.is_empty() and back_of(lane[0]) > width + BEYOND:
			lane.pop_front()
		var room: float = INF if lane.is_empty() else back_of(lane.back()) + BEYOND
		if room > _next_gap[i]:
			_send_one(i)


# As if it had been going for a while.
func fill(width: float) -> void:
	for i in 900:
		step(0.1, width)


static func back_of(vehicle: Dictionary) -> float:
	return vehicle.at - LENGTHS[vehicle.kind] / 2.0


func _send_one(lane: int) -> void:
	var kind: String = KINDS[_luck.randi() % KINDS.size()]
	_next_id += 1
	_next_gap[lane] = _luck.randf_range(GAPS.x, GAPS.y)
	lanes[lane].append({"id": _luck.randi() % 600, "number": _next_id, "kind": kind, "at": -BEYOND - LENGTHS[kind] / 2.0, "speed": _speeds[lane] * _luck.randf_range(SLOWEST, 1.0)})
