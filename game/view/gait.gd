class_name Gait
extends RefCounted

# How someone's body goes as they walk, from a stroll to the jog everyone does. A foot on the ground stays where it was put while
# they go over it, and rolls from its heel to its toes. Everything else hangs off that.
#
# phase goes up by 1 for each two steps. The right foot lands on every whole number, and the left halfway between.

# In cells a second.
const STROLLS := 1.2
const JOGS := 3.6
# How far two steps take them, and for how much of that each foot's on the ground. Less than half and they leave it.
const LONG := Vector2(0.9, 1.5)
# How far in front of their middle each foot comes down, less how far behind it leaves. A jog pushes off from well behind.
const AHEAD := Vector2(-0.01, -0.13)
const DOWN_FOR := Vector2(0.58, 0.32)
const APART := Vector2(0.095, 0.065)
const LIFTS := Vector2(0.07, 0.2)
# The ankle, over the middle of the sole, and how far off the heel and the ball of the foot are.
const ANKLE := 0.1
const HEEL := 0.08
const BALL := 0.1
# How much the toes are up as the heel lands, and down as they push off.
const LANDS_AT := Vector2(0.32, 0.16)
const LEAVES_AT := Vector2(0.65, 0.95)
# The knees never quite straighten, and the hips go up and down twice in each phase.
const SINKS := Vector2(0.012, 0.0)
const BOBS := Vector2(-0.012, 0.024)
const SWAYS := Vector2(0.02, 0.008)
const ROLLS := Vector2(0.03, 0.012)
const TWISTS := Vector2(0.09, 0.15)
# Nearly upright. Seen from up there, any more looks like falling over.
const LEANS := Vector2(0.0, 0.06)
# The right hand at its furthest forward and back, from where it hangs. The left's the same the other way round.
const HAND_FORWARD := [Vector3(0.02, 0.03, 0.15), Vector3(0.07, 0.2, 0.2)]
const HAND_BACK := [Vector3(-0.01, 0.01, -0.17), Vector3(-0.01, 0.15, -0.13)]
# Arms follow the legs a little late.
const ARMS_LATE := 0.05


# How much of a jog it is, from 0 to 1.
static func pace(speed: float) -> float:
	return clampf(inverse_lerp(STROLLS, JOGS, speed), 0.0, 1.0)


# stride is how much longer than most theirs are.
static func long(speed: float, stride := 1.0) -> float:
	return _of(LONG, pace(speed)) * stride


static func down_for(speed: float) -> float:
	return _of(DOWN_FOR, pace(speed))


static func _of(ends: Vector2, part: float) -> float:
	return lerpf(ends.x, ends.y, part)


# One foot's sole, this far on from when it landed: {z, y, toes}. toes is how far up they point.
static func foot(phase: float, speed: float, stride := 1.0) -> Dictionary:
	var part := pace(speed)
	var down := down_for(speed)
	var half := long(speed, stride) * down / 2.0
	var ahead := _of(AHEAD, part)
	var lands := _of(LANDS_AT, part)
	var leaves := _of(LEAVES_AT, part)
	phase = fposmod(phase, 1.0)
	if phase < down:
		var gone := phase / down
		return {"z": ahead + half - 2.0 * half * gone, "y": 0.0, "toes": lands * (1.0 - smoothstep(0.0, 0.22, gone)) - leaves * pow(clampf((gone - 0.45) / 0.55, 0.0, 1.0), 2.0)}
	var gone := (phase - down) / (1.0 - down)
	# It carries on back a little as it leaves the ground, and comes back a little before it lands.
	var pull := -0.35 * 2.0 * half / down * (1.0 - down)
	var z := hermite(-half, half, pull, pull, gone)
	return {"z": ahead + z, "y": _of(LIFTS, part) * sin(PI * pow(gone, 0.8)), "toes": lerpf(-leaves, lands, smoothstep(0.0, 0.95, gone)) - 0.3 * part * sin(PI * gone)}


static func hermite(a: float, b: float, leaves_a: float, gets_to_b: float, part: float) -> float:
	var two := part * part
	var three := two * part
	return (2.0 * three - 3.0 * two + 1.0) * a + (three - 2.0 * two + part) * leaves_a + (3.0 * two - 2.0 * three) * b + (three - two) * gets_to_b


# Where the ankle is over a sole there, as y and z. The heel or the ball stays put as the foot rolls over it.
static func ankle(sole: Dictionary) -> Vector2:
	var on := -HEEL if sole.toes > 0.0 else BALL
	return Vector2(sole.y - on * sin(sole.toes) + ANKLE * cos(sole.toes), sole.z + on - on * cos(sole.toes) - ANKLE * sin(sole.toes))


# Everything else: how far up the hips are and how far to the left, and the chest's roll, twist and lean. arm is how far forward
# the right hand is, from 1 to -1.
static func body(phase: float, speed: float) -> Dictionary:
	var part := pace(speed)
	var down := down_for(speed)
	# 1 while all their weight's on the right foot, and -1 on the left.
	var on_right := cos(TAU * (phase - down / 2.0))
	return {
		"up": _of(BOBS, part) * cos(TAU * 2.0 * (phase - (down + 0.5) / 2.0)) - _of(SINKS, part),
		"left": -on_right * _of(SWAYS, part),
		"roll": on_right * _of(ROLLS, part),
		"twist": -cos(TAU * phase) * _of(TWISTS, part),
		"lean": _of(LEANS, part),
		"arm": -cos(TAU * (phase - ARMS_LATE)),
	}


# The right hand, from where it hangs. far is as arm.
static func hand(far: float, speed: float) -> Vector3:
	var part := pace(speed)
	var ends := [HAND_BACK[0].lerp(HAND_BACK[1], part), HAND_FORWARD[0].lerp(HAND_FORWARD[1], part)]
	return ends[0].lerp(ends[1], (far + 1.0) / 2.0)
