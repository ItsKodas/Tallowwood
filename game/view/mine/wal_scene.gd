class_name WalScene
extends Node3D

# The first time Wal brings me to the mine: he gets out, walks up to the rocks and we have a yarn about what happened to it (Talk). It's only
# on my own screen, so everyone has it on their own first trip, and those who came in the same cab each have their own. The day goes on, I can
# walk about till he's there, and the Stop key skips it. Once it's over or I've had enough, the host's told (see "mine_told"), and he walks
# back to his cab. If the game shuts halfway, he tells it again next time.

const NAME := "Wal"
const SKIPS := "Skip Wal's story"
const LOOK := {"gender": "male", "skin": "sand", "build": "larger", "height": "middle", "hair": "short_curly", "hair_color": "grey",
	"beard": "full", "top": "polo", "color": "blue", "pants": "shorts", "pants_color": "khaki", "shoes": "sneakers", "shoe_color": "white", "nose": "broad"}

const SHUT := {"who": NAME, "mood": "sad", "says": "Price fell through and they shut it. Decades back, now. Everyone just went home.", "at_rocks": true}
# Lines as in Chats. He looks at the rocks for those with at_rocks, and at me for the rest.
const STORY: Array[Dictionary] = [
	{"who": NAME, "mood": "thinking", "says": "Hollow Hill. Copper mine, once. My old man used to drive the ore down to the siding.", "at_rocks": true},
	{"who": Chats.ME, "choices": [
		{"mood": "surprised", "says": "Your dad worked here?", "then": [
			{"who": NAME, "mood": "happy", "says": "Years, he did. Came home red with dust every night, and Mum made him hose off in the yard."},
			SHUT,
		]},
		{"mood": "thinking", "says": "What happened to it?", "then": [SHUT]},
	]},
]
const BLOCKED: Array[Dictionary] = [
	{"who": NAME, "mood": "plain", "says": "Then one big wet brought the front down. Nobody was in there, thank goodness.", "at_rocks": true},
	{"who": Chats.ME, "choices": [
		{"mood": "cheeky", "says": "I've got a pickaxe. How hard can it be?", "then": [
			{"who": NAME, "mood": "laugh", "says": "Ha! Copper won't even scratch that lot. You'll want bronze. That's copper with a bit of tin in it."},
		]},
		{"mood": "unsure", "says": "How would anyone get past those?", "then": [
			{"who": NAME, "mood": "thinking", "says": "With bronze. That's copper with a bit of tin in it. Copper on its own won't even scratch them."},
		]},
	]},
	{"who": NAME, "mood": "happy", "says": "Have a look around, {me}. I'll be in the cab when you want to go home."},
]
const OPENED: Array[Dictionary] = [
	{"who": NAME, "mood": "surprised", "says": "And now your lot's got it open again. Dad would've loved that.", "at_rocks": true},
	{"who": Chats.ME, "mood": "happy", "says": "Want to come in for a look?"},
	{"who": NAME, "mood": "laugh", "says": "In the dark? Not me. I'll be in the cab when you want to go home."},
]

# Out of his door, round the back of the cab, clear of where everyone lands, and past the rocks to stand beside them, where his words don't cover them.
const WAY: Array[Vector2] = [Vector2(46.2, 59.0), Vector2(43.7, 58.8), Vector2(42.2, 57.0), Vector2(42.4, 52.9), Vector2(43.4, 52.2), Vector2(46.2, 52.4)]
const SPEED := 2.8
# He stops for a moment before he starts, in real seconds, and waits for me to be this close, in tiles.
const LOOKS_FOR := 0.4
const HEARS_WITHIN := 8.0

var _person: Person = null
var _lines: Array[Dictionary] = []
var _since := 0.0
# How far along his way back he is, in seconds, or below 0 while he's still telling it.
var _back := -1.0
# Whether he's looking at the rocks, and not at me.
var is_at_rocks := true


# is_open is whether the rocks have gone.
func start(is_open: bool) -> void:
	put_away()
	_lines = STORY + (OPENED if is_open else BLOCKED)
	_since = 0.0
	_back = -1.0
	is_at_rocks = true


# From when he gets out till it's over.
func is_telling() -> bool:
	return not _lines.is_empty() and _back < 0.0


# Whether he's there, and I'm near enough to talk to.
func is_ready(me: Vector2) -> bool:
	return is_telling() and _person != null and _since * SPEED >= _long() + LOOKS_FOR * SPEED and me.distance_to(WAY[-1]) <= HEARS_WITHIN \
		and not Mine.is_underground(me)


# What we say, as in Chats.
func lines() -> Array[Dictionary]:
	return _lines


# Once a frame while I'm there.
func step(seconds: float, me: Vector2) -> void:
	if _lines.is_empty():
		return
	var look := Looks.filled(LOOK)
	if not PersonLook.is_ready(look):
		PersonLook.make_one(look)
		return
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
			return
		_person.stand_at(_along(left), (_along(left - 0.1) - _along(left)).angle(), seconds)
		return
	_since += seconds
	var gone := _gone_by(_since)
	var at := _along(gone)
	var facing := (_along(gone + 0.1) - _along(gone)).angle()
	if gone >= _long():
		facing = (Vector2(Mine.MOUTH_LAMP) - Vector2(0.0, 0.6) - at).angle() if is_at_rocks else (me - at).angle()
	_person.stand_at(at, facing, seconds)


# He's said it, or I've skipped it, so back he goes.
func stop_telling() -> void:
	if is_telling():
		_back = 0.0


func put_away() -> void:
	_lines = []
	if _person != null:
		_person.queue_free()
		_person = null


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
