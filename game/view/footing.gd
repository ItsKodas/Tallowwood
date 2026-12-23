class_name Footing
extends RefCounted

# Which way each part of someone's turned. Told to face somewhere, their head's first round to it, their shoulders come after, and
# their feet stay where they're put until it's too far to twist. Then they step round, one foot at a time. Walking some other
# way than they face, their hips and feet go partly the way they're going, and they twist back to look.
#
# All of these are as rotation.y, on the land. They're never brought back round to 0, so each always knows which way round it's going.

# How far the shoulders twist from the hips, and the head from the shoulders.
const TWISTS := 0.75
const HEAD_TURNS := 0.6
# Standing, how far round from their feet they look before the feet have to come too, and with a tool swinging. Less far round
# than that, their feet still come after a while, if it's further than SETTLES_FROM.
const STEPS_FROM := 0.6
const WORKS_FROM := 0.25
const SETTLES_FROM := 0.3
const SETTLES_AFTER := 1.1
# Feet this near to straight ahead are done.
const SQUARE := 0.12
# One foot's turned no further out from the other than this, and no further in.
const OPENS := 1.15
const CLOSES := 0.45
# How long a step round takes with little to turn and with a lot, and how high the foot comes up.
const STEP_TAKES := Vector2(0.2, 0.06)
const LIFTS := 0.075
# Working, they hurry round, to be there before the swing lands. Aiming a light, their feet hurry nearly as much, and the rest of
# them turns this many times as quickly, so the light's soon where they point it.
const HURRIES := 0.55
const AIMING := 0.6
const AIMS_QUICKER := 1.6
# The hips go a little of the way before the feet do.
const HIPS_LEAD := 0.3
const HIPS_LEAD_MOST := 0.22
# How quickly the shoulders get there, the most they turn in a second, and how quickly the hips do.
const SHOULDERS := 20.0
const FASTEST := 16.0
const HIPS := 14.0
# Walking, past this far round from where they face they go backwards, until it's less than the other.
const BACKS_FROM := 1.75
const BACKS_UNTIL := 1.45

# Where they've been told to face.
var told := 0.0
var shoulders := 0.0
var hips := 0.0
# The right first, and how far each is off the ground.
var feet: Array[float] = [0.0, 0.0]
var lifted: Array[float] = [0.0, 0.0]
# Which foot's in the air, or -1, how far through its step, and where it's from and to.
var _stepping := -1
var _through := 0.0
var _takes := 0.0
var _from := 0.0
var _to := 0.0
# Partway through coming round, which may take a few steps.
var _is_coming_round := false
var _off_for := 0.0
var _is_backing := false


# All of them there at once.
func put(to: float) -> void:
	told = to
	shoulders = to
	hips = to
	feet = [to, to]
	_down()


# How far round the head is from the shoulders.
func head() -> float:
	return clampf(told - shoulders, -HEAD_TURNS, HEAD_TURNS)


func is_stepping() -> bool:
	return _stepping >= 0


# Standing on their own feet.
func stand(to: float, is_working: bool, is_aiming: bool, seconds: float) -> void:
	_tell(to)
	var quicker := AIMS_QUICKER if is_aiming else 1.0
	var off := told - _middle()
	_off_for = _off_for + seconds if absf(off) > SETTLES_FROM else 0.0
	if absf(off) > (WORKS_FROM if is_working else STEPS_FROM) or _off_for > SETTLES_AFTER:
		_is_coming_round = true
	if _stepping < 0 and _is_coming_round:
		_start_step(HURRIES if is_working else AIMING if is_aiming else 1.0)
	if _stepping >= 0:
		_through = minf(_through + seconds / _takes, 1.0)
		feet[_stepping] = lerpf(_from, _to, smoothstep(0.0, 1.0, _through))
		# A little turn's only a shuffle.
		lifted[_stepping] = LIFTS * sin(PI * _through) * clampf(absf(_to - _from), 0.35, 1.0)
		if _through >= 1.0:
			lifted[_stepping] = 0.0
			_stepping = -1
	hips = lerpf(hips, _middle() + clampf(off * HIPS_LEAD, -HIPS_LEAD_MOST, HIPS_LEAD_MOST), 1.0 - exp(-HIPS * quicker * seconds))
	_turn_shoulders(seconds * quicker)


# Going this way over the land, whichever way they face. With a tool swinging they twist enough already, so their hips stay nearer.
func walk(to: float, way: float, is_working: bool, is_aiming: bool, seconds: float) -> void:
	_tell(to)
	_down()
	var off := angle_difference(told, way)
	_is_backing = absf(off) > (BACKS_UNTIL if _is_backing else BACKS_FROM)
	if _is_backing:
		off = angle_difference(PI, off)
	var most := WORKS_FROM if is_working else TWISTS
	var quicker := AIMS_QUICKER if is_aiming else 1.0
	var soon := 1.0 - exp(-HIPS * quicker * seconds)
	hips = lerpf(hips, told + clampf(off, -most, most), soon)
	for i in 2:
		feet[i] = lerpf(feet[i], hips, soon)
	_turn_shoulders(seconds * quicker)


# Sitting, lying or off the ground, all of them turn together, and whatever they were twisted soon goes.
func turn_whole(to: float, seconds: float) -> void:
	var was := told
	_tell(to)
	_down()
	var left := exp(-HIPS * seconds)
	shoulders = told + (shoulders - was) * left
	hips = told + (hips - was) * left
	for i in 2:
		feet[i] = told + (feet[i] - was) * left


func _tell(to: float) -> void:
	told += angle_difference(told, to)
	# More than half way round from their feet, the other way's shorter. Well past it, so they never dither between the two.
	var off := told - _middle()
	if absf(off) > PI + 0.5:
		told -= TAU * signf(off)


func _middle() -> float:
	return (feet[0] + feet[1]) / 2.0


func _down() -> void:
	_stepping = -1
	_is_coming_round = false
	_off_for = 0.0
	lifted = [0.0, 0.0]


# The foot with further to go steps next, and from square the one on the side they're turning to, so the feet never cross.
func _start_step(hurries: float) -> void:
	var gaps := [told - feet[0], told - feet[1]]
	if maxf(absf(gaps[0]), absf(gaps[1])) < SQUARE:
		_is_coming_round = false
		return
	var foot := 0 if absf(gaps[0]) > absf(gaps[1]) else 1
	if absf(gaps[0] - gaps[1]) < 0.05:
		foot = 1 if gaps[0] > 0.0 else 0
	var other := feet[1 - foot]
	# Out is to the left for the left foot, and to the right for the right.
	var to := other + (clampf(told - other, -CLOSES, OPENS) if foot == 1 else clampf(told - other, -OPENS, CLOSES))
	_stepping = foot
	_through = 0.0
	_from = feet[foot]
	_to = to
	_takes = lerpf(STEP_TAKES.x, STEP_TAKES.y, clampf(inverse_lerp(0.4, 2.6, absf(told - _middle())), 0.0, 1.0)) * hurries


func _turn_shoulders(seconds: float) -> void:
	var by := (told - shoulders) * (1.0 - exp(-SHOULDERS * seconds))
	shoulders += clampf(by, -FASTEST * seconds, FASTEST * seconds)
	shoulders = clampf(shoulders, hips - TWISTS, hips + TWISTS)
