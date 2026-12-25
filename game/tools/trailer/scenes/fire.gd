extends "res://tools/trailer/scene.gd"

# Late, with the last of the cars gone: two of them eating by the fire, and one of the others getting thrown across the deck, as friends
# can in the game. Then the name comes up over it.

const Place := preload("res://tools/trailer/place.gd")
const Cut := preload("res://tools/trailer/cut.gd")
const HOUR := 21.2
# In bars: the wordmark's all there as the song hits, with its lines a bar later, on the last note.
const CARD := 2.6
# When Tom has Jo over his head and when he throws, in seconds, and where he goes with him in between.
const LIFTS := 0.5
const THROWS := 2.5
const TOM := [[0.0, Vector2(63.4, 6.2), 0.0, "", ""], [0.9, Vector2(62.2, 6.9), 0.0, "", ""]]
const JO := Vector2(64.4, 6.4)
const THROWN := 0.12
# They're up again by now, and off to sit down.
const SITS := 4.5

var _ways := {"Tom": [Vector2(63.4, 6.3), Vector2(64.5, 6.1)], "Jo": [Vector2(67.4, 6.8), Vector2(66.8, 5.6), Vector2(65.5, 5.5)]}
var _was := 0.0
var _has_lifted := false
var _has_thrown := false


func _init() -> void:
	stop = "everything"


func setup(stage) -> void:
	stage.weather("clear")
	Session.world.traffic.clear()
	Place.light(stage, HOUR)
	stage.mate("Bec", Vector2(64.5, 8.5), -PI / 2.0, "hot_chips", "")
	stage.mate("Sam", Vector2(65.5, 8.5), -PI / 2.0, "salad_sandwich", "")
	_sit("Bec", 1, 1)
	_sit("Sam", 1, 0)
	stage.mate("Jo", JO, PI, "", "")
	Place.act(stage, "Tom", TOM, 0.0)
	stage.look(Vector2(65.5, 6.5), stage.turn, stage.zoom)
	if stage.words != null:
		stage.words.end_card(-1.0)


func step(stage, into: float, _length: float) -> void:
	_muck_around(stage, into, into - _was)
	_was = into
	if stage.words != null:
		stage.words.end_card(into - CARD * Cut.BAR)


# All of it's the game's own: Larks says whether he can, where Jo lands and when he's up.
func _muck_around(stage, into: float, seconds: float) -> void:
	if into < SITS:
		Place.act(stage, "Tom", TOM, into)
	var larks: Larks = Session.world.larks
	if not _has_lifted and into >= LIFTS:
		_has_lifted = true
		_check(larks.pick_up("Tom", "Jo"))
	elif _has_lifted and not _has_thrown:
		var at: Vector2 = Session.world.spot_of("Tom")
		stage.mate("Jo", at, PI, "", "")
		if into >= THROWS:
			_has_thrown = true
			_check(larks.throw("Tom", THROWN))
			stage.mate("Jo", Session.state.people.Jo.lark.get("to", at), PI, "", "")
	elif into >= SITS:
		for name: String in _ways:
			if not _ways[name].is_empty():
				_walk_on(stage, name, seconds)


# To the bench, the long way round the fire for Jo.
func _walk_on(stage, name: String, seconds: float) -> void:
	var next: Vector2 = _ways[name][0]
	var spot: Vector2 = Session.world.spot_of(name).move_toward(next, Place.WALKS * seconds)
	stage.mate(name, spot, (next - spot).angle(), "", "")
	if spot == next:
		_ways[name].pop_front()
		if _ways[name].is_empty():
			_sit(name, 0, 0 if name == "Tom" else 1)


func _sit(name: String, bench: int, place: int) -> void:
	Session.world.set_person(name, {"seat": {"id": Place.all_of("log_bench")[bench], "place": place, "is_turned": false}})


func _check(why: String) -> void:
	if why != "":
		push_error("The trailer's throw didn't work: %s" % why)
