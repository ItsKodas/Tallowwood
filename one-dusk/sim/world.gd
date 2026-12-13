class_name World
extends RefCounted

const WORKING := ["practice", "prep", "dusk"]
const PLANNING := ["pause", "prep"]
const NONSENSE := "That didn't make sense. Give it another go."
const CREDIT := ["by", "parts_by", "saved_by"]
const PHASE_SECONDS := {"prep": Tuning.PREP_SECONDS, "dusk": Tuning.DUSK_SECONDS}

var state: Dictionary
var _events: Array[Dictionary] = []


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


# null for a snapshot from a build that kept its state differently, because half of one breaks later.
static func from_snapshot(snapshot_state: Dictionary) -> World:
	if not can_load(snapshot_state):
		return null
	var world := World.new()
	world.state = snapshot_state.duplicate(true)
	return world


static func can_load(saved: Dictionary) -> bool:
	var fresh := World.start(1, {}).state
	return (saved.has_all(fresh.keys()) and saved.pots.has_all(fresh.pots.keys())
		and saved.pots.values().all(func(pot): return pot.has_all(fresh.pots.sauce.keys()))
		and saved.crates.values().all(func(crate): return crate.has_all(Food.make("pickle").keys())))


func snapshot() -> Dictionary:
	return state.duplicate(true)


# What every player may see. The full state never leaves the host.
func view_for_players() -> Dictionary:
	var view := snapshot()
	view.erase("removed_job")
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


# In any phase: a crate goes on the ground at this spot on the map, and a plate on the pass.
func put_down(player: String, position: Vector2) -> void:
	if state.players.has(player):
		Kitchen.put_down(state, player, position)


func tick(seconds: float) -> void:
	_move_on_if_everyone_is_ready()
	var left := seconds
	while left > 0.0 and state.phase in WORKING:
		var step := minf(minf(left, Tuning.STEP_SECONDS), _phase_seconds() - state.clock)
		_step(step)
		left -= step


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
	if state.over or not state.phase in PLANNING:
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
