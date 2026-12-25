class_name Unsteady
extends RefCounted

# Stumbling, from too long in the dark of the mine (see Gloom). My own feet veer and drag for a moment every few steps, which everyone sees, as
# it's really where I go. On top of that everyone's body sways as they walk, which each PC works out for itself.

# How long between stumbles, at first and at the worst of it, how long one takes, and how far round I veer, all in seconds and radians.
const EVERY := Vector2(7.0, 3.0)
const TAKES := 0.45
const VEERS := Vector2(0.35, 0.75)
# How much of my pace is left halfway through one.
const DRAGS := 0.5
# How far their body rolls, leans and nods at the worst of it, and how quickly it goes from side to side.
const ROLLS := 0.17
const LEANS := 0.13
const NODS := 0.2
const SWAYS := 0.045
const SWAYS_AT := 3.1
# Standing still, this much of it.
const STANDING := 0.35

# Since I last started one, only counting while I walk, and which way it goes.
var _since := 0.0
var _side := 1.0


# How I walk just now: how far round from where I meant to go, and how much of my pace I've got. level is Gloom's.
func step(seconds: float, level: float, may_stumble: bool) -> Dictionary:
	var much := Gloom.stumbles(level)
	var pace := Gloom.pace(level)
	if much <= 0.0 or not may_stumble:
		_since = TAKES
		return {"veers": 0.0, "pace": pace}
	_since += seconds
	if _since >= lerpf(EVERY.x, EVERY.y, much):
		_since = 0.0
		_side = -_side if randf() < 0.7 else _side
	var through := sin(clampf(_since / TAKES, 0.0, 1.0) * PI)
	return {"veers": _side * through * lerpf(VEERS.x, VEERS.y, much), "pace": pace * lerpf(1.0, DRAGS, through)}


# Onto how someone's body is just now (see Person). much is from 0 to 1, and walking the same.
static func sway(out: Dictionary, much: float, walking: float, time: float) -> void:
	much *= lerpf(STANDING, 1.0, walking)
	var beat := sin(time * SWAYS_AT)
	# A second one that never quite keeps time with it, or it'd be a dance.
	var off_beat := sin(time * SWAYS_AT * 0.62 + 1.0)
	out.roll += beat * ROLLS * much
	out.hips.x += beat * SWAYS * much
	out.lean += (0.6 + 0.4 * off_beat) * LEANS * much
	out.nod += (0.7 + 0.3 * off_beat) * NODS * much
