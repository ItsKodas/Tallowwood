class_name Manner
extends RefCounted

# How someone on the land is feeling: the face they pull, how puffed they are, and what they do while they stand about. It's only
# for looking at. Every PC works it out from what it can see them doing, so nothing about it is sent but that they're thinking.

# How many seconds of each it takes to be puffed right out, and to get over it: standing, then walking.
const PUFFED_IN := {"axe": 17.0, "pickaxe": 14.0, "scythe": 28.0, "hoe": 24.0, "hammer": 36.0, "saw": 36.0}
const RESTS_IN := Vector2(9.0, 24.0)
const WORN_OUT := 1.6
const SHOWS_FROM := 0.45
# Puffed this much when they stop, they lean on their knees until they're down to the other one.
const SPENT := 0.62
const RECOVERED := 0.3
const BREATHS := Vector2(2.1, 6.5)
# How soon they do something while nothing's going on.
const IDLES_AFTER := Vector2(3.5, 8.0)
const BLINKS_EVERY := Vector2(1.8, 5.0)
const BLINK_SECONDS := 0.12
# A face stays at least this long, or it would only be a flicker.
const HOLDS_FACE := 0.22
# These go straight from one to the next. All the others change behind a blink.
const QUICK := ["focus", "effort", "puffed", "puffing"]
# How much of a swing is the hard part.
const HARD := Vector2(0.16, 0.6)
const DROP_EVERY := 1.3
const DROP_RUNS := 0.6
const TIRED_FROM := 0.15
# The least puffed anyone worn out gets, which shows, and isn't enough to have them leaning on their knees.
const WORN_PUFF := 0.5

# What Folks knows about them. tired is from 0 to 1, as in Tiredness.
var tired := 0.0
var is_sore := false
# Worn out by hard work: they never quite get their breath back, and wipe their brow. See Energy.
var is_worn := false
var is_thinking := false
# Making something by hand.
var is_making := false

var puff := 0.0
# One of Idles.ALL, or "", and how far through it they are from 0 to 1.
var idle := ""
var through := 0.0
var is_spent := false
# Goes round with each breath.
var breath := randf() * TAU

var _until_idle := randf_range(IDLES_AFTER.x, IDLES_AFTER.y)
var _last := ""
var _next := ""
var _pleased := 0.0
var _beams := false
var _face := "plain"
var _face_for := 0.0
var _until_blink := randf_range(BLINKS_EVERY.x, BLINKS_EVERY.y)
var _blink := 0.0
var _sweat := 0.0


# doing is what Person is working at, swing how far through it, and hands what's in them: "", "tool" or "goods". is_still is
# when they're standing with nothing else going on.
func step(seconds: float, doing: String, swing: float, is_still: bool, hands: String, is_asleep: bool) -> void:
	_rest_or_puff(seconds, doing, is_still)
	breath = fposmod(breath + seconds * lerpf(BREATHS.x, BREATHS.y, puff), TAU)
	_pleased = maxf(_pleased - seconds, 0.0)
	_stand_about(seconds, is_still and not is_asleep, hands)
	_pull(_wanted(doing, swing, is_asleep), seconds)


# Something went well. beams is for the best of it.
func please(seconds: float, beams := false) -> void:
	_pleased = maxf(_pleased, seconds)
	_beams = beams


# The first thing they do if they stay where they are.
func then(next: String) -> void:
	_next = next
	_until_idle = 0.5


func face() -> String:
	return _face


func is_blinking() -> bool:
	return _blink > 0.0


# How far down a drop of sweat is, from 0, or -1 for none.
func drop() -> int:
	if puff < SHOWS_FROM or _sweat > DROP_RUNS:
		return -1
	return mini(int(_sweat / DROP_RUNS * FarFace.DROPS), FarFace.DROPS - 1)


func is_tired() -> bool:
	return tired > TIRED_FROM or is_sore or is_worn


func _rest_or_puff(seconds: float, doing: String, is_still: bool) -> void:
	if PUFFED_IN.has(doing):
		puff += seconds / PUFFED_IN[doing] * (WORN_OUT if is_tired() else 1.0)
	else:
		puff -= seconds / (RESTS_IN.x if is_still else RESTS_IN.y)
	puff = clampf(puff, minf(puff + seconds, WORN_PUFF) if is_worn else 0.0, 1.0)
	is_spent = is_still and puff > (RECOVERED if is_spent else SPENT)
	_sweat = fposmod(_sweat + seconds, DROP_EVERY)


func _stand_about(seconds: float, is_free: bool, hands: String) -> void:
	if not is_free or is_spent or is_thinking or is_making:
		# Wiping it off is what comes after leaning there.
		if is_spent:
			then("wipe")
		elif idle != "" or _next == "":
			_until_idle = randf_range(IDLES_AFTER.x, IDLES_AFTER.y)
		idle = ""
		return
	if idle == "":
		_until_idle -= seconds
		if _until_idle <= 0.0:
			idle = _next if _next != "" and Idles.suits(_next, hands) else _pick(hands)
			_next = ""
			_last = idle
			through = 0.0
		return
	through += seconds / Idles.ALL[idle].seconds
	if through >= 1.0 or not Idles.suits(idle, hands):
		idle = ""
		_until_idle = randf_range(IDLES_AFTER.x, IDLES_AFTER.y)


func _pick(hands: String) -> String:
	var could := ["look", "shift", "hips", "scratch", "stretch"]
	if is_tired():
		could = ["wipe", "wipe", "hips", "yawn", "shift", "look"] if is_worn else ["shift", "yawn", "yawn", "stretch", "look"]
	return could.filter(func(one): return one != _last and Idles.suits(one, hands)).pick_random()


func _wanted(doing: String, swing: float, is_asleep: bool) -> String:
	if is_asleep:
		return "asleep"
	var is_puffed := puff > SHOWS_FROM
	var breathes := "puffed" if sin(breath) > -0.2 else "puffing"
	if doing == "saw":
		return "tongue"
	if doing != "":
		if swing > HARD.x and swing < HARD.y:
			return "effort"
		return breathes if is_puffed else "focus"
	if is_puffed or is_spent:
		return breathes
	if is_thinking:
		return "think"
	if is_making:
		return "tongue"
	if _pleased > 0.0:
		return "beam" if _beams else "smile"
	if idle != "":
		var face: String = Idles.face(idle, through)
		if face != "":
			return face
	return "tired" if is_tired() else "plain"


func _pull(wanted: String, seconds: float) -> void:
	_face_for += seconds
	_until_blink -= seconds
	var was := _blink
	_blink = maxf(_blink - seconds, 0.0)
	if wanted == _face:
		pass
	elif wanted in QUICK and _face in QUICK:
		if _face_for > HOLDS_FACE / 2.0:
			_change_to(wanted)
	elif was > 0.0:
		# Their eyes are shut, so nobody sees it change.
		_change_to(wanted)
	elif _face_for > HOLDS_FACE:
		_until_blink = 0.0
	if _until_blink <= 0.0:
		_blink = BLINK_SECONDS
		_until_blink = randf_range(BLINKS_EVERY.x, BLINKS_EVERY.y) * (0.6 if is_tired() else 1.0)


func _change_to(wanted: String) -> void:
	_face = wanted
	_face_for = 0.0
