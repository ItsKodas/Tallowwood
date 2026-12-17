class_name Moving
extends RefCounted

# How a stranger gets about, from who they are: their own speed, which wanders a little as they go, and whether they stop for a
# look on the way back to the car. Every PC works out the same from the same number. Staff walk as they always have.

# In cells a second. Spread evenly, so on average it's Traffic.WALK, as everyone walked before.
const SPEEDS := Vector2(1.8, 2.4)
# How far their speed wanders either way, and how slowly.
const DRIFT := 0.1
const DRIFT_SECONDS := 4.0
# How many stop for a look on the way back, and for how long.
const PAUSE_CHANCE := 0.3
const PAUSES := Vector2(1.0, 3.0)
# How likely someone is to stretch as they get out, by what they came in. Nobody at work stretches.
const STRETCHES := {"semi": 1.0, "caravan": 0.6, "car": 0.15, "ute": 0.15}
# Idles' stretch, and getting into it.
const STRETCH_SECONDS := 3.2


static func _luck(id: int, salt: String) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = hash([id, salt])
	return out


static func speed_of(id: int) -> float:
	return _luck(id, "speed").randf_range(SPEEDS.x, SPEEDS.y)


# Times their own speed, at this many seconds of walking. Two slow waves, so it never jumps.
static func drift(id: int, time: float) -> float:
	var luck := _luck(id, "drift")
	var one := sin(time * TAU / (DRIFT_SECONDS * 2.0) + luck.randf() * TAU)
	var two := sin(time * TAU / (DRIFT_SECONDS * 3.3) + luck.randf() * TAU)
	return 1.0 + DRIFT * (0.6 * one + 0.4 * two)


static func stretches(id: int, kind: String) -> bool:
	return _luck(id, "stretch").randf() < STRETCHES.get(kind, 0.0)


# Arms up, or hands to the small of the back.
static func stretch_pose(id: int) -> String:
	var luck := _luck(id, "stretch")
	luck.randf()
	return "stretch" if luck.randf() < 0.5 else "stretch_back"


# How long they stand and look about on the way back, or 0.
static func pause_of(id: int) -> float:
	var luck := _luck(id, "pause")
	if luck.randf() >= PAUSE_CHANCE:
		return 0.0
	return luck.randf_range(PAUSES.x, PAUSES.y)
