class_name WalkStyle
extends RefCounted

# How one person walks, on top of Gait: longer or shorter strides, more or less bounce, how much the arms swing, and a little
# lean. It comes from who they are, so every PC sees the same walk. Players walk as they always have, with PLAIN.

# Times Gait.LONG.
var stride := 1.0
# Times how much the hips go up and down.
var bounce := 1.0
# Times how far the hands swing.
var swing := 1.0
# Added to the walk's lean. Forward is more than 0.
var lean := 0.0
# Times how much of a jog it looks. Strangers never hurry like we do, so at their briskest it's still a walk.
var jog_look := 1.0
# For this many seconds of walking they're stiff from the drive: shorter steps and less swing, easing off over the last.
var stiff := 0.0

static var PLAIN := WalkStyle.new()

# Each kind's own ranges, narrowing everyone's. A local takes it easy, a tradie strides out, a trucker's stiff at first.
const EVERYONE := {"stride": Vector2(0.88, 1.12), "bounce": Vector2(0.6, 1.4), "swing": Vector2(0.5, 1.3), "lean": Vector2(-0.02, 0.05)}
const KINDS := {
	"local": {"bounce": Vector2(0.6, 1.0), "swing": Vector2(0.5, 0.9), "stride": Vector2(0.9, 1.05)},
	"farmer": {"bounce": Vector2(0.7, 1.1), "swing": Vector2(0.6, 1.0)},
	"tradie": {"stride": Vector2(1.0, 1.12), "swing": Vector2(0.9, 1.3), "lean": Vector2(0.02, 0.05)},
	"trucker": {"swing": Vector2(0.5, 0.9)},
}
const STIFF_TRUCKERS := 8.0
# An older person with a slight stoop leans this much further forward.
const STOOP := 0.06
# How much shorter their steps and how much less their arms swing at their stiffest.
const STIFF_STRIDE := 0.85
const STIFF_SWING := 0.6


# kind is what kind of person they are, or "" for everyone's ranges.
static func of(id: int, kind := "") -> WalkStyle:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([id, "walk"])
	var ranges: Dictionary = EVERYONE.merged(KINDS.get(kind, {}), true)
	var out := WalkStyle.new()
	out.stride = luck.randf_range(ranges.stride.x, ranges.stride.y)
	out.bounce = luck.randf_range(ranges.bounce.x, ranges.bounce.y)
	out.swing = luck.randf_range(ranges.swing.x, ranges.swing.y)
	out.lean = luck.randf_range(ranges.lean.x, ranges.lean.y)
	out.jog_look = luck.randf_range(0.45, 0.6)
	if kind != "" and Kinds.is_old(id, kind) and Kinds.old_walk(id) == "stoop":
		out.lean += STOOP
	if kind == "trucker":
		out.stiff = STIFF_TRUCKERS
	return out


# How stiff they are after this many seconds of walking: 1 at first, easing to 0 over the last second.
func stiffness(walked: float) -> float:
	return clampf(stiff - walked, 0.0, 1.0)


# The speed whose look in Gait is theirs at this speed. Where their feet land still goes by how fast they really go.
func looked(speed: float) -> float:
	if jog_look == 1.0:
		return speed
	return lerpf(Gait.STROLLS, Gait.JOGS, Gait.pace(speed) * jog_look)
