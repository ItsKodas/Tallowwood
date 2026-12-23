class_name WalScene
extends Node3D

# The first time Wal brings me to the mine: he gets out, walks up to the rocks with me and says what happened to it. It's only on my own screen,
# so everyone sees it on their own first trip, and those who came in the same cab see it together. The day goes on and I can walk about,
# and the Stop key skips the rest. Once he's done or I've had enough, the host's told (see "mine_told"), and he walks back to his cab. If the
# game shuts halfway, he tells it again next time.

const WAL := "wal:"
const SKIPS := "Skip what Wal's saying"
const LOOK := {"gender": "male", "skin": "sand", "build": "larger", "height": "middle", "hair": "short_curly", "hair_color": "grey",
	"beard": "full", "top": "polo", "color": "blue", "pants": "shorts", "pants_color": "khaki", "shoes": "sneakers", "shoe_color": "white", "nose": "broad"}

const STORY: Array[String] = [
	"Hollow Hill. Copper mine, once. My old man used to drive the ore down to the siding.",
	"Price fell through and they shut it. Decades back, now. Everyone just went home.",
]
const BLOCKED: Array[String] = [
	"Then one big wet brought the front down. Nobody was in there, thank goodness.",
	"You'll want bronze for that lot. Copper with a bit of tin in it.",
]
const OPENED: Array[String] = ["Your lot got it open again."]

# Out of his door, round the back of the cab, clear of where everyone lands, and past the rocks to stand beside them, where his words don't cover them.
const WAY: Array[Vector2] = [Vector2(46.2, 59.0), Vector2(43.7, 58.8), Vector2(42.2, 57.0), Vector2(42.4, 52.9), Vector2(43.4, 52.2), Vector2(46.2, 52.4)]
const SPEED := 2.8
# When he starts talking, and how long each line's up for, in real seconds: time to look at it, and then so long a word.
const SAYS_FROM := 1.0
const LINE_TAKES := 1.0
const WORD_TAKES := 1.0 / 3.0
# He looks at the rocks as he says this many of them, and then at us.
const LOOKS_AT_ROCKS := 1

var _person: Person = null
var _lines: Array[String] = []
var _since := 0.0
# How far along his way back he is, in seconds, or below 0 while he's still telling it.
var _back := -1.0


# is_open is whether the rocks have gone.
func start(is_open: bool) -> void:
	put_away()
	_lines = STORY + (OPENED if is_open else BLOCKED)
	_since = 0.0
	_back = -1.0


func is_telling() -> bool:
	return not _lines.is_empty() and _back < 0.0


# Once a frame while I'm there. Gives the line he starts on this frame, or "", and clears is_telling once he's said it all.
func step(seconds: float, me: Vector2) -> String:
	if _lines.is_empty():
		return ""
	var look := Looks.filled(LOOK)
	if not PersonLook.is_ready(look):
		PersonLook.make_one(look)
		return ""
	if _person == null:
		_person = Person.new()
		_person.visible = false
		_person.wear(look)
		add_child(_person)
	if _back >= 0.0:
		_back += seconds
		var left := _gone_by(_since) - _back * SPEED
		if left <= 0.0:
			put_away()
			return ""
		_person.stand_at(_along(left), (_along(left - 0.1) - _along(left)).angle(), seconds)
		return ""
	var was := _line_at(_since)
	_since += seconds
	var now := _line_at(_since)
	var gone := _gone_by(_since)
	var at := _along(gone)
	var facing := (_along(gone + 0.1) - _along(gone)).angle()
	if gone >= _long():
		facing = (Vector2(Mine.MOUTH_LAMP) - Vector2(0.0, 0.6) - at).angle() if now < LOOKS_AT_ROCKS + 1 else (me - at).angle()
	_person.stand_at(at, facing, seconds)
	if now >= _lines.size():
		stop_telling()
		return ""
	return _lines[now] if now != was and now >= 0 else ""


# He's said it, or I've skipped it, so back he goes.
func stop_telling() -> void:
	if is_telling():
		_back = 0.0


func put_away() -> void:
	_lines = []
	if _person != null:
		_person.queue_free()
		_person = null


# Where to write over him, or null.
func above() -> Variant:
	return null if _person == null or not _person.visible else _person.above_head()


# Which line he's on, or -1 before the first, and past the last once he's done.
func _line_at(since: float) -> int:
	var left := since - SAYS_FROM
	for i in _lines.size():
		if left < 0.0:
			return i - 1
		left -= says_for(_lines[i])
	return _lines.size() - 1 if left < 0.0 else _lines.size()


static func says_for(line: String) -> float:
	return LINE_TAKES + line.split(" ").size() * WORD_TAKES


func _gone_by(since: float) -> float:
	return minf(since * SPEED, _long())


static func _long() -> float:
	var out := 0.0
	for i in WAY.size() - 1:
		out += WAY[i].distance_to(WAY[i + 1])
	return out


# This many tiles along his way.
static func _along(gone: float) -> Vector2:
	var left := maxf(gone, 0.0)
	for i in WAY.size() - 1:
		var leg := WAY[i].distance_to(WAY[i + 1])
		if left <= leg:
			return WAY[i].lerp(WAY[i + 1], left / leg)
		left -= leg
	return WAY[-1] + (WAY[-1] - WAY[-2]).normalized() * minf(left, 0.2)
