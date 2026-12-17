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

static var PLAIN := WalkStyle.new()


static func of(id: int) -> WalkStyle:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([id, "walk"])
	var out := WalkStyle.new()
	out.stride = luck.randf_range(0.88, 1.12)
	out.bounce = luck.randf_range(0.6, 1.4)
	out.swing = luck.randf_range(0.5, 1.3)
	out.lean = luck.randf_range(-0.02, 0.05)
	out.jog_look = luck.randf_range(0.45, 0.6)
	return out


# The speed whose look in Gait is theirs at this speed. Where their feet land still goes by how fast they really go.
func looked(speed: float) -> float:
	if jog_look == 1.0:
		return speed
	return lerpf(Gait.STROLLS, Gait.JOGS, Gait.pace(speed) * jog_look)
