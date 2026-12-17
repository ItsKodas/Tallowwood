class_name Idles
extends RefCounted

# What people do with themselves when they aren't working. Each changes the pose Person is after, and Person gets to it bit by bit,
# so they run into each other and into everything else. Measured like everything in Moves, for a man. Women are a little lower.

const LOWER := 0.055
# hands are what can be in them: "", "tool" in the right one, or "goods" in both. "seat" is for
# sitting down, with them on their knees.
const ALL := {
	"look": {"seconds": 4.2, "hands": ["", "tool", "goods", "seat"]},
	"shift": {"seconds": 5.0, "hands": ["", "tool", "goods"]},
	"hips": {"seconds": 5.5, "hands": [""]},
	"scratch": {"seconds": 2.4, "hands": ["", "seat"]},
	"stretch": {"seconds": 2.8, "hands": ["", "seat"]},
	# Only after a long drive.
	"stretch_back": {"seconds": 2.8, "hands": [""]},
	# A hand over the eyes against a low sun, and a wave at a passing truck. Only when there's a reason.
	"shade": {"seconds": 2.0, "hands": [""]},
	"wave": {"seconds": 1.6, "hands": [""]},
	"yawn": {"seconds": 2.6, "hands": ["", "tool", "seat"]},
	"wipe": {"seconds": 1.7, "hands": ["", "tool"]},
}
# Elbows out wide, and down in front.
const WIDE := Vector3(1.0, -0.1, -0.4)
const DOWN := Vector3(0.45, -1.0, 0.1)
const UP := Vector3(1.0, 0.5, 0.0)
const BACK := Vector3(0.9, -0.3, -0.2)


static func suits(idle: String, hands: String) -> bool:
	return hands in ALL[idle].hands


# "" for how they'd look anyway. Eyes go first, and the head comes after.
static func face(idle: String, through: float) -> String:
	match idle:
		"look":
			return "right" if through < 0.12 else "left" if through > 0.42 and through < 0.56 else ""
		"stretch", "stretch_back":
			return "yawn" if through > 0.15 and through < 0.7 else "smile" if through >= 0.7 else ""
		"yawn":
			return "yawn" if through > 0.12 and through < 0.8 else ""
		"scratch":
			return "think"
		"hips", "wave":
			return "smile" if through > 0.35 and through < 0.75 else ""
	return ""


# Changes out. time only ever goes up, for what goes back and forth.
static func pose(out: Dictionary, idle: String, through: float, time: float, is_woman: bool) -> void:
	var low := Vector3.DOWN * (LOWER if is_woman else 0.0)
	# In and out again. The last bit is for getting back.
	var is_on := through < 0.86
	match idle:
		"look":
			out.look += 0.0 if through < 0.06 else 0.62 if through < 0.46 else -0.62 if through < 0.88 else 0.0
			out.twist += signf(out.look) * 0.1
		"shift":
			var side := 1.0 if through < 0.5 else -1.0
			out.sway = side * 0.035 if is_on else 0.0
			out.look += side * 0.16
			out.tilt = side * 0.05
		"hips":
			if is_on:
				out.at = Vector3(-0.185, 0.5, 0.05) + low * 0.5
				out.left = Vector3(0.185, 0.5, 0.05) + low * 0.5
				out.elbows = [WIDE, WIDE]
				out.lean -= 0.05
				out.look += sin(through * TAU) * 0.35
				out.sway = 0.02
		"scratch":
			if is_on:
				out.at = Vector3(-0.15, 1.1 + sin(time * 17.0) * 0.022, 0.03) + low
				out.elbows = [UP, out.elbows[1]]
				out.tilt = -0.12
				out.nod += 0.08
		"stretch":
			if through < 0.68:
				out.at = Vector3(-0.17, 1.19, 0.0) + low
				out.left = Vector3(0.17, 1.19, 0.0) + low
				out.elbows = [WIDE, WIDE]
				out.lean -= 0.13
				out.nod -= 0.16
				out.sway = sin(through * 9.0) * 0.02
			elif is_on:
				out.twist += 0.2
		"shade":
			if is_on:
				out.at = Vector3(-0.06, 1.22, 0.17) + low
				out.elbows = [UP, out.elbows[1]]
				out.nod -= 0.06
		"wave":
			if is_on:
				out.at = Vector3(-0.27 + sin(time * 11.0) * 0.06, 1.3, 0.06) + low
				out.elbows = [UP, out.elbows[1]]
				out.tilt = -0.06
		"stretch_back":
			# Hands to the small of the back, and a lean back that eases off.
			if is_on:
				var back := sin(smoothstep(0.0, 0.86, through) * PI)
				out.at = Vector3(-0.12, 0.56, -0.13) + low
				out.left = Vector3(0.12, 0.56, -0.13) + low
				out.elbows = [BACK, BACK]
				out.lean -= 0.15 * back
				out.nod -= 0.1 * back
		"yawn":
			if is_on:
				out.left = Vector3(0.05, 0.93, 0.21) + low
				out.elbows = [out.elbows[0], DOWN]
				out.nod -= 0.2
				out.lean -= 0.05
		"wipe":
			if is_on:
				var across := smoothstep(0.2, 0.75, through)
				out.left = Vector3(lerpf(-0.06, 0.16, across), 1.1, 0.17) + low
				out.elbows = [out.elbows[0], UP]
				out.nod += 0.06
				out.look += lerpf(-0.15, 0.2, across)


# Leaning on their knees to get their breath back. With a tool it's only the left one.
static func get_breath(out: Dictionary, hands: String, breath: float) -> void:
	if hands == "goods":
		out.lean += 0.05 + breath * 0.03
		return
	var is_free := hands == ""
	out.lean += (0.6 if is_free else 0.5) + breath * 0.045
	out.drop += 0.06
	out.left = Vector3(0.13, 0.43, 0.16)
	out.elbows = [WIDE if is_free else out.elbows[0], WIDE]
	if is_free:
		out.at = Vector3(-0.13, 0.43, 0.16)
	out.nod -= 0.12 + breath * 0.05


# A hand on their chin: the left one, if there's a tool in the right.
static func think(out: Dictionary, hands: String, time: float, is_woman: bool) -> void:
	var low := Vector3.DOWN * (LOWER if is_woman else 0.0)
	out.tilt = 0.09 + sin(time * 0.9) * 0.04
	out.nod -= 0.05
	out.look += 0.14 + sin(time * 0.55) * 0.12
	if hands == "goods":
		return
	var chin := Vector3(0.04, 0.87 + sin(time * 5.0) * 0.006, 0.19) + low
	if hands == "tool":
		out.left = chin
		out.elbows = [out.elbows[0], DOWN]
	else:
		out.at = chin * Vector3(-1.0, 1.0, 1.0)
		out.left = Vector3(-0.07, 0.68, 0.17) + low
		out.elbows = [DOWN, WIDE]


# Putting something small together in front of them.
static func make(out: Dictionary, time: float, is_woman: bool) -> void:
	var low := Vector3.DOWN * (LOWER if is_woman else 0.0) * 0.5
	var round := Vector3(0.0, sin(time * 9.0), cos(time * 9.0)) * 0.028
	out.at = Vector3(-0.055, 0.66, 0.25) + round + low
	out.left = Vector3(0.055, 0.66, 0.25) - round + low
	out.elbows = [DOWN, DOWN]
	out.lean += 0.08
	out.nod += 0.2
