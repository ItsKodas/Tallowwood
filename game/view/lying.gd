class_name Lying
extends RefCounted

# Lying down to sleep and getting up again, as a few still poses that Person goes between, the way Moves does a swing. On the
# ground they crouch, sit and lie back. Into a bed or swag they sit on its edge, swing their legs up and lie back, while Folks
# turns them round and slides them in. Getting up is the same backwards.
#
# Measured as in Moves, from their own side: they face z and their right hand is at -x. Ankles are from the ground under
# them, hands from their hips, and on is how high what they lie on is.

# How long each takes, down and up again, in seconds.
const TAKES := {"ground": Vector2(1.6, 1.3), "bed": Vector2(1.3, 1.1)}
# {how far through: pose}, in order.
const GROUND := [[0.0, "stand"], [0.3, "crouch"], [0.62, "sit"], [1.0, "lie"]]
const BED := [[0.0, "edge"], [0.45, "legs_up"], [1.0, "lie"]]
# Up to here, getting into bed, Folks swings them round from the edge and into the middle. See swung().
const SWUNG_BY := 0.45
# How high their hips are off what they lie on, lying flat.
const FLAT := 0.11

const HANGING_ELBOWS := Vector3(0.12, -0.2, -1.0)
const KNEES_FORWARD := Vector3(0.15, 0.0, 1.0)
const KNEES_UP := Vector3(0.2, 1.0, 0.3)


# How far round and in they are, from 0 on the edge to 1 in the middle, for how far through getting in they are.
static func swung(through: float) -> float:
	return smoothstep(0.0, SWUNG_BY, through)


static func takes(how: String, is_down: bool) -> float:
	var both: Vector2 = TAKES.get(how, TAKES.ground)
	return both.x if is_down else both.y


# The pose this far through, from 0 standing (or sitting on the edge) to 1 flat out. body is {shoulders, arm_long, breath}.
static func pose(how: String, through: float, on: float, body: Dictionary) -> Dictionary:
	var keys: Array = BED if how == "bed" else GROUND
	var at := 1
	while at < keys.size() - 1 and keys[at][0] < through:
		at += 1
	var from: Dictionary = _key(keys[at - 1][1], on, body)
	var to: Dictionary = _key(keys[at][1], on, body)
	var part := smoothstep(keys[at - 1][0], keys[at][0], through)
	return _as_moves(_between(from, to, part), on)


static func _between(a: Dictionary, b: Dictionary, part: float) -> Dictionary:
	var out := {}
	for field in b:
		if b[field] is Array:
			out[field] = range(b[field].size()).map(func(i): return lerp(a[field][i], b[field][i], part))
		else:
			out[field] = lerp(a[field], b[field], part)
	return out


# up is how high their hips are off what they're on, back how far behind their feet, and knees which way each knee bends.
static func _key(name: String, on: float, body: Dictionary) -> Dictionary:
	var shoulders: Vector2 = body.shoulders
	var breath: float = sin(body.breath)
	match name:
		"stand":
			var hangs: float = shoulders.y - body.arm_long * 0.975
			return {"up": PersonLook.HIP, "back": 0.0, "lean": 0.0, "nod": 0.0, "look": 0.0,
				"ankles": [Vector3(-0.1, Gait.ANKLE, 0.0), Vector3(0.1, Gait.ANKLE, 0.0)], "toes": [0.0, 0.0], "knees": [KNEES_FORWARD, KNEES_FORWARD],
				"hands": [Vector3(-shoulders.x - 0.02, hangs, 0.03), Vector3(shoulders.x + 0.02, hangs, 0.03)], "elbows": [HANGING_ELBOWS, HANGING_ELBOWS]}
		"crouch":
			# Down on their haunches, a hand going to the ground.
			return {"up": 0.3, "back": -0.06, "lean": 0.55, "nod": -0.3, "look": 0.0,
				"ankles": [Vector3(-0.15, Gait.ANKLE, 0.04), Vector3(0.15, Gait.ANKLE, 0.0)], "toes": [0.0, 0.0], "knees": [Vector3(0.35, 0.0, 1.0), Vector3(0.35, 0.0, 1.0)],
				"hands": [Vector3(-0.2, -0.24, 0.18), Vector3(0.16, -0.05, 0.2)], "elbows": [Vector3(0.4, -0.3, -0.5), Vector3(0.4, -0.3, -0.5)]}
		"sit":
			# On the ground, knees up, leaning back on their hands.
			return {"up": FLAT, "back": -0.14, "lean": -0.42, "nod": 0.25, "look": 0.0,
				"ankles": [Vector3(-0.13, Gait.ANKLE, 0.3), Vector3(0.13, Gait.ANKLE, 0.26)], "toes": [0.0, 0.0], "knees": [KNEES_UP, KNEES_UP],
				"hands": [Vector3(-0.19, -FLAT + 0.03, -0.28), Vector3(0.19, -FLAT + 0.03, -0.28)], "elbows": [Vector3(0.3, 0.0, -1.0), Vector3(0.3, 0.0, -1.0)]}
		"edge":
			# Sitting on the edge, feet on the floor and hands on their knees, as Person sits.
			return {"up": Person.SITS_OVER, "back": 0.0, "lean": -0.04, "nod": 0.0, "look": 0.0,
				"ankles": [Vector3(-0.12, Gait.ANKLE, Person.SITS_OUT), Vector3(0.12, Gait.ANKLE, Person.SITS_OUT)], "toes": [0.0, 0.0], "knees": [KNEES_FORWARD, KNEES_FORWARD],
				"hands": [Vector3(-0.12, 0.08, 0.2), Vector3(0.12, 0.08, 0.2)], "elbows": [HANGING_ELBOWS, HANGING_ELBOWS]}
		"legs_up":
			# Legs up along it, leaning back on their hands.
			return {"up": FLAT, "back": -0.06, "lean": -0.36, "nod": 0.2, "look": 0.0,
				"ankles": [Vector3(-0.12, on + Gait.ANKLE, 0.5), Vector3(0.12, on + Gait.ANKLE, 0.46)], "toes": [0.7, 0.7], "knees": [KNEES_UP, KNEES_UP],
				"hands": [Vector3(-0.2, -FLAT + 0.03, -0.24), Vector3(0.2, -FLAT + 0.03, -0.24)], "elbows": [Vector3(0.3, 0.0, -1.0), Vector3(0.3, 0.0, -1.0)]}
	# Flat on their back, breathing slow. On the ground one knee's up and a hand's under their head. In bed it's straight
	# legs and hands folded on top of the covers.
	var is_bed := on > 0.0
	var head := -(shoulders.y + 0.16)
	return {"up": FLAT, "back": 0.0, "lean": -PI / 2.0 + 0.06 + breath * 0.012, "nod": 0.12, "look": 0.0 if is_bed else 0.35,
		"ankles": [Vector3(-0.11, on + FLAT, 0.6), Vector3(0.11, on + FLAT, 0.58) if is_bed else Vector3(0.14, Gait.ANKLE, 0.3)],
		"toes": [1.25, 1.25 if is_bed else 0.0], "knees": [Vector3(0.1, 1.0, 0.1), Vector3(0.1, 1.0, 0.1) if is_bed else KNEES_UP],
		"hands": [Vector3(-0.09, 0.16, -0.2) if is_bed else Vector3(-0.06, 0.02, head), Vector3(0.09, 0.16 + breath * 0.01, -0.14)],
		"elbows": [Vector3(0.8, 0.2, 0.2) if is_bed else Vector3(1.0, 0.4, -0.3), Vector3(0.8, 0.2, 0.2)]}


# Into the fields Person goes between: drop, lean and the hands as Moves has them, and soles under the ankles.
static func _as_moves(key: Dictionary, on: float) -> Dictionary:
	var out := Moves.resting("")
	out.merge({"nod": key.nod, "look": key.look, "tilt": 0.0, "sway": 0.0, "lift": 0.0, "grip": 0.0}, true)
	out.drop = (PersonLook.HIP - on - key.up) / Person.DROPS
	out.lean = key.lean
	out.back = key.back
	out.toes = key.toes
	out.knees = key.knees
	out.elbows = key.elbows
	# Hands are from the hips as the ground has it, and Moves has them from the chest, which leans.
	var chest := Basis(Vector3.RIGHT, key.lean).inverse()
	var hips := Vector3(0.0, Person.HIP, 0.0)
	out.at = chest * key.hands[0] + hips
	out.left = chest * key.hands[1] + hips
	out.feet = range(2).map(func(i): return _sole_under(key.ankles[i], key.toes[i]))
	return out


# Where the sole goes for the ankle to be here, with the toes turned up this far. See Gait.ankle().
static func _sole_under(ankle: Vector3, toes: float) -> Vector3:
	var on := -Gait.HEEL if toes > 0.0 else Gait.BALL
	return Vector3(ankle.x, ankle.y + on * sin(toes) - Gait.ANKLE * cos(toes), ankle.z - (on - on * cos(toes) - Gait.ANKLE * sin(toes)))
