class_name BotBody
extends RefCounted

# How a bot walks, works, picks what to do and shares work with others. Bot decides what's worth doing.
# It works only from the view it's given and what it remembers.
# An idea is something worth doing: {action, args, at, takes}. A thought is a Callable that returns an idea, or {}.

const WALK_SECONDS := 4.0
const VARIED_WALK_SECONDS := [2.0, 6.0]
const MOST_HESITATION_SECONDS := 3.0
const HANDS_SECONDS := 0.5
const LOOK_SECONDS := 0.5
const GIVE_UP_SECONDS := 5.0

var ready_early := false
# How many times longer everything takes. With an rng, walks vary and every action starts with a moment's thought.
var slowness := 1.0
var rng: RandomNumberGenerator = null
var idle := false
var watching_pot := false

var _view: Dictionary
var _me: String
var _jobs: PackedStringArray
var _at := "shelves"
var _doing := {}
var _walking := false
var _busy_until := 0.0
var _last_try := {"key": "", "at": -INF}
var _put_off := {}
var _noticed := {}


func act(view: Dictionary, player: String, badge: String, ask: Callable) -> void:
	idle = false
	watching_pot = false
	if view.over or not view.players.has(player):
		return
	_view = view
	_me = player
	_jobs = badge.split("+")
	if view.phase == "pause":
		_plan_tonight(ask)
	elif view.phase in World.WORKING:
		_look_around()
		_carry_on(ask)


# The idea it's walking to or working on, or {}.
func doing() -> Dictionary:
	return _doing


# What it's busy at for the others to see, one of Messages.BUSY.
func busy() -> String:
	var action: String = _doing.get("action", "")
	return action if not _walking and action in Messages.BUSY else ""


# Bot fills these in.

func _plan_tonight(_ask: Callable) -> void:
	pass


func _look_around() -> void:
	pass


func _thoughts() -> Array[Callable]:
	return []


func _remember(_idea_done: Dictionary, _answer: Variant) -> void:
	pass


func _is_watching_pot() -> bool:
	return false


func _all_set() -> bool:
	return true


func _forget_today() -> void:
	_doing = {}
	_walking = false
	_busy_until = 0.0
	_put_off = {}
	_noticed = {}


# Walking, working and choosing.

func _carry_on(ask: Callable) -> void:
	if _view.now < _busy_until - Tuning.TOLERANCE:
		return
	if _doing.is_empty():
		_choose(ask)
	elif _walking:
		_arrive(ask)
	else:
		_finish(ask)


func _choose(ask: Callable) -> void:
	for thought in _thoughts():
		var idea: Dictionary = thought.call()
		if not idea.is_empty() and not _keeps_failing(idea):
			_set_off(idea, thought)
			return
	watching_pot = _is_watching_pot()
	idle = not watching_pot
	if ready_early and idle and _view.phase == "prep" and not _view.players[_me].ready and _all_set():
		ask.call("ready", {"phase": "prep"})


func _set_off(idea: Dictionary, thought: Callable) -> void:
	_doing = idea.merged({"thought": thought})
	if idea.at in ["", _at]:
		_start_work()
	else:
		_walking = true
		_busy_until = _view.now + slowness * (WALK_SECONDS if rng == null else rng.randf_range(VARIED_WALK_SECONDS[0], VARIED_WALK_SECONDS[1]))


# Someone else may have got there first, so look again before starting.
func _arrive(ask: Callable) -> void:
	_at = _doing.at
	_walking = false
	var thought: Callable = _doing.thought
	var idea: Dictionary = thought.call()
	_doing = {}
	if idea.is_empty() or not idea.at in ["", _at] or _keeps_failing(idea):
		_choose(ask)
		return
	_set_off(idea, thought)


func _start_work() -> void:
	_walking = false
	var hesitation := 0.0 if rng == null else rng.randf_range(0.0, MOST_HESITATION_SECONDS)
	_busy_until = _view.now + slowness * (hesitation + maxf(_doing.takes, HANDS_SECONDS))


func _finish(ask: Callable) -> void:
	var idea := _doing
	_doing = {}
	_last_try = {"key": _key(idea), "at": _view.now}
	_busy_until = _view.now + LOOK_SECONDS
	_remember(idea, ask.call(idea.action, idea.args))


# Wanting to do exactly what was just done means it didn't work, so leave it for a bit.
func _keeps_failing(idea: Dictionary) -> bool:
	var key := _key(idea)
	if key == _last_try.key and _view.now - _last_try.at < 2.0 * LOOK_SECONDS + Tuning.TOLERANCE:
		_put_off[key] = _view.now + GIVE_UP_SECONDS
	return _put_off.get(key, 0.0) > _view.now


static func _key(idea: Dictionary) -> String:
	return str([idea.action, idea.args])


static func _idea(action: String, args: Dictionary, at: String, takes := 0.0) -> Dictionary:
	return {"action": action, "args": args, "at": at, "takes": takes}


func _add(thoughts: Array[Callable], job: String, more: Array[Callable]) -> void:
	if _jobs.has(job):
		thoughts.append_array(more)


# Sharing the work.

func _crew() -> Array:
	return _view.players.keys().filter(func(name): return _view.players[name].connected)


func _with_job(job: String) -> Array:
	return _crew().filter(func(name): return _view.players[name].badge.split("+").has(job))


# Who decides, where one person should. Builders lead from the back, so fire and building split in a crew of three.
func _leads(job: String) -> bool:
	var holders := _with_job(job)
	if holders.is_empty():
		holders = _crew()
	return _me == (holders.back() if job == "builder" else holders.front())


# Whoever it falls to goes at once. Each next person waits a little longer before stepping in.
func _my_turn(thing: Variant, first: String, wait: float) -> bool:
	var crew := _crew()
	var places_behind := posmod(crew.find(_me) - crew.find(first), crew.size())
	return _view.now - _noticed.get_or_add(thing, _view.now) >= places_behind * wait


# Bots spread out over a list instead of all going for the first thing on it.
func _my_share(things: Array) -> Variant:
	return null if things.is_empty() else things[_crew().find(_me) % things.size()]
