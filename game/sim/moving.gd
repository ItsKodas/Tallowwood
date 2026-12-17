class_name Moving
extends RefCounted

# How a stranger gets about, from who they are and what kind of person: their own speed, which wanders a little as they go,
# and whether they stop for a look on the way back to the car. Every PC works out the same from the same number. Staff walk
# as they always have. How fast each kind goes, and how often they pause or stretch, is in Kinds.

# Nobody's slower or quicker than this, whatever their kind or age.
const SLOWEST := 1.4
const QUICKEST := 2.4
# An older person who walks slower goes this much of their speed, and a brisk one this much.
const SLOWER := 0.8
const BRISKER := 1.08
# How far their speed wanders either way, and how slowly.
const DRIFT := 0.1
const DRIFT_SECONDS := 4.0
# How long someone who pauses on the way back stands there.
const PAUSES := Vector2(1.0, 3.0)
# Idles' stretch, and getting into it.
const STRETCH_SECONDS := 3.2


static func _luck(id: int, salt: String) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = hash([id, salt])
	return out


static func speed_of(id: int, kind: String) -> float:
	var speeds: Vector2 = Kinds.ALL.get(kind, Kinds.ALL[Kinds.ANYONE]).speeds
	var speed := _luck(id, "speed").randf_range(speeds.x, speeds.y)
	if Kinds.is_old(id, kind):
		match Kinds.old_walk(id):
			"slow":
				speed *= SLOWER
			"brisk":
				speed *= BRISKER
	return clampf(speed, SLOWEST, QUICKEST)


# Times their own speed, at this many seconds of walking. Two slow waves, so it never jumps.
static func drift(id: int, time: float) -> float:
	var luck := _luck(id, "drift")
	var one := sin(time * TAU / (DRIFT_SECONDS * 2.0) + luck.randf() * TAU)
	var two := sin(time * TAU / (DRIFT_SECONDS * 3.3) + luck.randf() * TAU)
	return 1.0 + DRIFT * (0.6 * one + 0.4 * two)


# kind is what kind of person they are. Nobody at work stretches.
static func stretches(id: int, kind: String) -> bool:
	return _luck(id, "stretch").randf() < Kinds.ALL.get(kind, {}).get("stretch", 0.0)


# Arms up, or hands to the small of the back.
static func stretch_pose(id: int) -> String:
	var luck := _luck(id, "stretch")
	luck.randf()
	return "stretch" if luck.randf() < 0.5 else "stretch_back"


# How long they stand and look about on the way back, or 0.
static func pause_of(id: int, kind: String) -> float:
	var luck := _luck(id, "pause")
	if luck.randf() >= Kinds.ALL.get(kind, {}).get("pause", 0.0):
		return 0.0
	return luck.randf_range(PAUSES.x, PAUSES.y)
