class_name World
extends RefCounted

const WORKING := ["practice", "prep", "dusk"]
const PLANNING := ["pause", "prep"]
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
	return world


static func from_snapshot(snapshot_state: Dictionary) -> World:
	var world := World.new()
	world.state = snapshot_state.duplicate(true)
	return world


func snapshot() -> Dictionary:
	return state.duplicate(true)


func take_events() -> Array[Dictionary]:
	var taken := _events
	_events = []
	return taken


func request(player: String, action: Variant, args: Variant = {}) -> Dictionary:
	var why := _try(player, action, args)
	return {"ok": why == "", "why": why}


func set_connected(player: String, connected: bool) -> void:
	if not state.players.has(player):
		return
	state.players[player].connected = connected
	if not connected:
		state.players[player].ready = false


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
func _find_action(action: String) -> Dictionary:
	for table: Dictionary in [_actions(), Kitchen.actions()]:
		if table.has(action):
			return table[action]
	return {}


static func _actions() -> Dictionary:
	return {"ready": {"run": _ready_up, "needs": {"phase": TYPE_STRING}, "phases": PLANNING}}


func _try(player: String, action: Variant, args: Variant) -> String:
	if not state.players.has(player):
		return "You're not on the crew."
	if not state.players[player].connected:
		return "You've dropped out. Join again to keep going."
	var found := _find_action(action) if typeof(action) == TYPE_STRING else {}
	if found.is_empty() or not _has_args(args, found.needs):
		return "That didn't make sense. Give it another go."
	if not state.phase in found.phases:
		return _wrong_phase()
	return found.run.call(self, player, args)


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
	state.now += seconds
	state.clock += seconds
	if state.clock >= _phase_seconds() - Tuning.TOLERANCE:
		_end_phase()


func _end_phase() -> void:
	match state.phase:
		"pause":
			Kitchen.morning(self)
			_enter("prep")
		"prep":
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
