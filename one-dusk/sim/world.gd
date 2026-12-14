class_name World
extends RefCounted

const WORKING := ["practice", "prep", "dusk"]
const PLANNING := ["pause", "prep"]
const NONSENSE := "That didn't make sense. Give it another go."
const CREDIT := ["by", "parts_by", "saved_by"]
const PHASE_SECONDS := {"practice": Tuning.PRACTICE_SECONDS, "prep": Tuning.PREP_SECONDS, "dusk": Tuning.DUSK_SECONDS}

var state: Dictionary
var _events: Array[Dictionary] = []
# By player: how much longer the pause holds for someone who dropped out. Never saved, because nobody's here after that.
var _awaited := {}


static func start(evening: int, players: Dictionary, removed_job := "") -> World:
	var world := World.new()
	world.state = {
		"evening": evening, "day": 1, "last_day": Tuning.LAST_DAY, "over": false,
		"phase": "pause", "clock": 0.0, "now": 0.0, "next_id": 1,
		"money": Tuning.START_MONEY, "removed_job": removed_job, "players": {}, "last_night": {},
	}
	for player in players:
		world.state.players[player] = {"badge": players[player], "holding": null, "ready": false, "connected": true}
	Kitchen.setup(world)
	Yard.setup(world)
	Building.setup(world)
	return world


# Five minutes that don't count. When it's over, throw this world away and start the real one.
static func start_practice(players: Dictionary) -> World:
	var world := start(1, players)
	Kitchen.practice(world)
	Yard.practice(world)
	world.state.phase = "practice"
	return world


# null if any part of it is missing or the wrong type, because half a state breaks later.
static func from_snapshot(snapshot_state: Dictionary) -> World:
	if not can_load(snapshot_state):
		return null
	var world := World.new()
	world.state = snapshot_state.duplicate(true)
	return world


static func can_load(saved: Variant) -> bool:
	return is_like(saved, _example()) and _leads_somewhere(saved)


# Whether a value has every part of the example, with the same types all the way down. Extra parts are fine.
# In an example, a list holds one example of what goes in it, and a Callable checks a value itself.
static func is_like(value: Variant, example: Variant) -> bool:
	if example is Callable:
		return example.call(value)
	if typeof(value) != typeof(example):
		return false
	if value is Dictionary:
		return not value.is_typed() and value.has_all(example.keys()) and example.keys().all(func(key): return is_like(value[key], example[key]))
	if value is Array:
		return example.is_empty() or value.all(func(item): return is_like(item, example[0]))
	return true


# A new world, plus one of everything that comes and goes. test_world.gd finds anything left out of here.
static func _example() -> Dictionary:
	var like := World.start(1, {"Sam": ""}).state
	var names := [""]
	var whole_crate := Food.make("pickle").merged({"where": "", "by": names}, true)
	var crate := func(c): return is_like(c, whole_crate) and is_like(c.get("position", Vector2.ZERO), Vector2.ZERO)
	var page: Dictionary = like.tonight
	page.plates = [{"dish": "", "result": "", "flaw": "", "pay": 0, "says": "", "parts_by": names, "saved_by": "", "col": false}]
	page.drove_on = [{"vehicle": "", "col": false, "diners": 0}]
	page.left_hungry = [{"vehicle": "", "col": false, "order": ""}]
	page.patches = [{"vehicle": "", "col": false, "by": ""}]
	like.last_night = _maybe_empty(page)
	like.players = _each(TYPE_STRING, like.players.Sam.merged({"holding": _nothing_or({"what": "", "id": 0})}, true))
	like.crates = _each(TYPE_INT, crate)
	like.plates = _each(TYPE_INT, {"id": 0, "dish": "", "parts": [crate], "splash": _nothing_or(crate), "by": names, "where": ""})
	like.rack = [{"id": 0, "heat": "", "label": "", "by": names}]
	like.builds = [{"what": "", "cell": Vector2i.ZERO, "by": ""}]
	for pot in like.pots.values():
		pot.crate = _nothing_or(0)
		pot.fire.by = names
	for counts in ["guess", "crowd"]:
		like.forecast[counts] = _maybe_empty(like.forecast[counts])
	var coming: Dictionary = like.yard.coming[0]
	var arrived := coming.merged({"id": 0, "square": 0, "seconds_left": 0.0})
	arrived.erase("arrives")
	like.yard.vehicles = [arrived]
	like.yard.diners = [{"id": 0, "vehicle": 0, "want": "", "says": "", "bench": false, "patience": 0.0, "served": false}]
	like.yard.orders = [0]
	like.yard.bell.held = [0]
	return like


static func _nothing_or(example: Variant) -> Callable:
	return func(value): return value == null or is_like(value, example)


static func _maybe_empty(example: Dictionary) -> Callable:
	return func(value): return is_like(value, {}) and (value.is_empty() or is_like(value, example))


static func _each(key_type: int, example: Variant) -> Callable:
	return func(value):
		return is_like(value, {}) and value.keys().all(func(key): return typeof(key) == key_type and is_like(value[key], example))


# Everything named by its id is there, and there's a forecast if that day has one. Only for a state that's like _example().
static func _leads_somewhere(saved: Dictionary) -> bool:
	var yard: Dictionary = saved.yard
	var vehicles: Array = yard.vehicles.map(func(v): return v.id)
	var diners: Array = yard.diners.map(func(d): return d.id)
	var things := {"crate": saved.crates, "plate": saved.plates}
	var has_forecast := Evenings.DAYS.has([saved.evening, saved.day])
	return (saved.pots.values().all(func(pot): return pot.crate == null or saved.crates.has(pot.crate))
		and saved.players.values().all(func(p): return p.holding == null or things.get(p.holding.what, {}).has(p.holding.id))
		and things.values().all(func(list): return list.keys().all(func(id): return list[id].id == id))
		and yard.diners.all(func(d): return vehicles.has(d.vehicle))
		and (yard.orders + yard.bell.held).all(func(id): return diners.has(id))
		and saved.forecast.guess.is_empty() != has_forecast and saved.forecast.crowd.is_empty() != has_forecast)


func snapshot() -> Dictionary:
	return state.duplicate(true)


# What every player may see. The full state never leaves the host.
func view_for_players() -> Dictionary:
	var view := snapshot()
	view.erase("removed_job")
	view.awaited = _awaited.keys()
	Yard.hide_secrets(view)
	if not _credit_is_out():
		for key in view:
			if key != "players":
				_strip_credit(view[key])
	return view


func event_for_players(event: Dictionary) -> Dictionary:
	var sent := event.duplicate(true)
	if not _credit_is_out():
		_strip_credit(sent)
	return sent


func take_events() -> Array[Dictionary]:
	var taken := _events
	_events = []
	return taken


func request(player: String, action: Variant, args: Variant = {}) -> Dictionary:
	var answer: Variant = _try(player, action, args)
	return answer if answer is Dictionary else {"ok": answer == "", "why": answer}


# For a handler that did what was asked and has something to tell whoever asked.
static func done_saying(text: String) -> Dictionary:
	return {"ok": true, "why": text}


func set_connected(player: String, connected: bool) -> void:
	if not state.players.has(player):
		return
	state.players[player].connected = connected
	if not connected:
		state.players[player].ready = false
	_awaited.erase(player)


func await_back(player: String, seconds: float) -> void:
	_awaited[player] = seconds


# In any phase: a crate goes on the ground at this spot on the map, and a plate on the pass.
func put_down(player: String, position: Vector2) -> void:
	if state.players.has(player):
		Kitchen.put_down(state, player, position)


func tick(seconds: float) -> void:
	for player in _awaited.keys():
		_awaited[player] -= seconds
		if _awaited[player] <= Tuning.TOLERANCE:
			_awaited.erase(player)
	_move_on_if_everyone_is_ready()
	var left := seconds
	while left > 0.0 and state.phase in WORKING and not state.over:
		var step := minf(minf(left, Tuning.STEP_SECONDS), _phase_seconds() - state.clock)
		_step(step)
		left -= step


# One more day after the last one (R7).
func add_a_day() -> void:
	state.last_day = state.day
	state.over = false


# Between two days, so there's something to ask about and nothing half played.
func can_finish() -> bool:
	return state.phase == "pause" and state.day > 1 and not state.over


# Without a last day, there's no vote about one more. See PrivateAnswers.due.
func finish() -> void:
	state.last_day = 0
	state.over = true


func new_id() -> int:
	var id: int = state.next_id
	state.next_id += 1
	return id


func send_event(type: String, details := {}) -> void:
	var event := {"id": new_id(), "type": type}
	event.merge(details.duplicate(true))
	_events.append(event)


# Each action maps to its handler, the arguments it needs and the phases it's allowed in.
# A handler is func(world, player, args) -> String: a refusal a player can read, or "" once done.
# It can also return done_saying(text).
func _find_action(action: String) -> Dictionary:
	for table: Dictionary in [_actions(), Kitchen.actions(), Yard.actions(), Building.actions()]:
		if table.has(action):
			return table[action]
	return {}


static func _actions() -> Dictionary:
	return {"ready": {"run": _ready_up, "needs": {"phase": TYPE_STRING}, "phases": PLANNING}}


func _try(player: String, action: Variant, args: Variant) -> Variant:
	if not state.players.has(player):
		return "You're not on the crew."
	if not state.players[player].connected:
		return "You've dropped out. Join again to keep going."
	var found := _find_action(action) if typeof(action) == TYPE_STRING else {}
	var plain: Variant = _untyped(args)
	if found.is_empty() or not _has_args(plain, found.needs):
		return NONSENSE
	if state.over and state.phase == "practice":
		return "That's practice done."
	if not state.phase in found.phases:
		return _wrong_phase()
	return found.run.call(self, player, plain)


# Asking a typed dictionary or list about another type logs an engine error every time,
# so one PC could fill the host's log. Plain copies don't.
static func _untyped(args: Variant) -> Variant:
	if typeof(args) != TYPE_DICTIONARY:
		return args
	var plain := {}
	for key in args:
		var value: Variant = args[key]
		plain[key] = Array(value, TYPE_NIL, &"", null) if typeof(value) == TYPE_ARRAY else value
	return plain


static func _has_args(args: Variant, needs: Dictionary) -> bool:
	if typeof(args) != TYPE_DICTIONARY:
		return false
	for name in needs:
		if typeof(args.get(name)) != needs[name]:
			return false
	return true


func _wrong_phase() -> String:
	if state.over:
		return "That's the evening done."
	return {
		"pause": "Nothing moves until everyone's ready.",
		"dusk": "Too late for that, it's dusk.",
	}.get(state.phase, "Not just now.")


static func _ready_up(world: World, player: String, args: Dictionary) -> String:
	if world.state.over:
		return "That's the evening done."
	if args.phase != world.state.phase:
		return "That part's over. Press ready again if you still mean it."
	if world.state.players[player].ready:
		return "You're already ready."
	world.state.players[player].ready = true
	world._move_on_if_everyone_is_ready()
	return ""


func _move_on_if_everyone_is_ready() -> void:
	if state.over or not state.phase in PLANNING or (state.phase == "pause" and not _awaited.is_empty()):
		return
	var here: Array = state.players.values().filter(func(p): return p.connected)
	if not here.is_empty() and here.all(func(p): return p.ready):
		_end_phase()


func _phase_seconds() -> float:
	return PHASE_SECONDS.get(state.phase, INF)


func _step(seconds: float) -> void:
	Kitchen.step(self, seconds)
	Yard.step(self, seconds)
	state.now += seconds
	state.clock += seconds
	if state.clock >= _phase_seconds() - Tuning.TOLERANCE or (state.phase == "dusk" and Yard.is_finished(state)):
		_end_phase()


func _end_phase() -> void:
	match state.phase:
		"pause":
			Kitchen.morning(self)
			Yard.morning(self)
			Building.morning(self)
			_enter("prep")
		"prep":
			Yard.open(self)
			_enter("dusk")
		"dusk":
			_end_day()
			_enter("pause")
		"practice":
			state.over = true


func _enter(phase: String) -> void:
	state.phase = phase
	state.clock = 0.0
	for player in state.players.values():
		player.ready = false


func _end_day() -> void:
	state.over = state.day >= state.last_day
	state.day += 1
	Kitchen.night(self)
	Yard.night(self)


# R21: not in the pause before the bonus day, because players answer the questions then.
func _credit_is_out() -> bool:
	if state.evening != Tuning.BONUS_EVENING:
		return false
	return state.day > Tuning.BONUS_DAY or (state.day == Tuning.BONUS_DAY and state.phase != "pause")


static func _strip_credit(value: Variant) -> void:
	if value is Dictionary:
		for key in CREDIT:
			value.erase(key)
		value.values().map(_strip_credit)
	elif value is Array:
		value.map(_strip_credit)
