extends SceneTree

# One bot in its own copy of the game. net_check starts these.

const SESSION := preload("res://net/session.gd")
const DELAY_SECONDS := 0.15
const LEAVES_AT := 60.0
const COMES_BACK_AT := 90.0
const SETTLE_SECONDS := 2.0
const WAIT_FOR_OTHERS_SECONDS := 3.0

var _options := {}
var _session: Node
var _bot := Bot.new()
var _asked: Array[String] = []
var _view := {}
var _started_at := 0.0
var _comes_back_at := INF
var _finished_at := INF
var _saved := false
var _next_second := 1.0
var _result := {
	"names": [], "events": [], "accepted": 0, "refused": 0, "done": {}, "news": "", "upload": [],
	"left_at": 0.0, "back_at": 0.0, "dropped_at": 0.0,
}


func _initialize() -> void:
	for word in OS.get_cmdline_user_args():
		_options[word.get_slice("=", 0)] = word.get_slice("=", 1)
	_started_at = _now()
	_begin.call_deferred()


func _process(delta: float) -> bool:
	if _session == null:
		return false
	if _now() - _started_at > _options.limit.to_float():
		printerr("ERROR: out of time")
		quit(1)
		return false
	_walk()
	_start_when_everyone_is_here()
	_come_back_when_its_time()
	_measure_upload(delta)
	_finish()
	return false


func _begin() -> void:
	_use(root.get_node("Session"))
	if _options.role == "host":
		_check(_session.host(_look(), _port()))
	else:
		_join()


func _use(session: Node) -> void:
	_session = session
	session.folder = _options.folder
	session.test_delay = DELAY_SECONDS
	session.test_speed = _options.speed.to_float()
	session.joined.connect(_on_joined)
	session.state_changed.connect(_on_state_changed)
	session.answered.connect(_on_answered)
	session.event.connect(func(e): _result.events.append(e))
	session.could_not_join.connect(func(why): printerr("ERROR: could not join: " + why))
	session.lost_host.connect(func(): printerr("ERROR: lost the host") if _finished_at == INF else null)


func _join() -> void:
	_check(_session.join("127.0.0.1", _look(), _port()))


func _look() -> Dictionary:
	return {"name": _options.name, "color": "green", "hat": "cap", "pronoun": "she"}


func _port() -> int:
	return _options.port.to_int()


func _check(error: Error) -> void:
	if error != OK:
		printerr("ERROR: " + error_string(error))


static func _now() -> float:
	return Time.get_unix_time_from_system()


func _walk() -> void:
	var angle := fmod(_now() - _started_at, TAU)
	_session.move(Vector2(12.0, 7.0) + Vector2.from_angle(angle) * 4.0, angle, _bot.busy())


func _start_when_everyone_is_here() -> void:
	if _options.role != "host" or _session.world != null or _session.looks.size() < _options.players.to_int():
		return
	var badges := {}
	for player in _session.looks:
		badges[player] = Tuning.BADGES_BY_CREW[_session.looks.size()][badges.size()]
	_check(_session.start_evening(1, badges))


func _on_joined(player: String, _position: Vector2, _facing: float) -> void:
	_result.names.append(player)
	if _result.names.size() == 2:
		_result.back_at = _now()


func _on_state_changed(view: Dictionary) -> void:
	_view = view
	if view.day > 1:
		_finished_at = minf(_finished_at, _now() + SETTLE_SECONDS)
		return
	_note_dropouts(view)
	if _options.role == "leaver" and view.phase == "dusk" and view.clock >= LEAVES_AT and _result.left_at == 0.0:
		_vanish()
		return
	_bot.act(view, _session.me, view.players[_session.me].badge, _ask)


func _ask(action: String, args: Dictionary) -> void:
	_asked.append(action)
	_session.ask(action, args)


func _on_answered(ok: bool, why: String) -> void:
	_result["accepted" if ok else "refused"] += 1
	var action: String = _asked.pop_front()
	if ok:
		_result.done[action] = _result.done.get(action, 0) + 1
	if action == "answer_radio" and ok:
		_result.news = why
		_bot.hear(why)


# Like a cable pulled out: nothing more is sent or read, and nobody is told.
func _vanish() -> void:
	_session.set_process(false)
	_result.left_at = _now()
	_comes_back_at = _now() + (COMES_BACK_AT - LEAVES_AT) / _options.speed.to_float()


func _come_back_when_its_time() -> void:
	if _now() < _comes_back_at:
		return
	_comes_back_at = INF
	_asked.clear()
	var again := SESSION.new()
	root.add_child(again)
	_use(again)
	_join()


func _note_dropouts(view: Dictionary) -> void:
	if _options.role == "host" and _result.dropped_at == 0.0 and view.players.values().any(func(p): return not p.connected):
		_result.dropped_at = _now()


func _measure_upload(delta: float) -> void:
	_next_second -= delta
	if _next_second > 0.0 or _view.is_empty() or _finished_at != INF or _session._link == null:
		return
	_next_second += 1.0
	_result.upload.append(_session._link.take_bytes_on_the_wire())


func _finish() -> void:
	if _now() >= _finished_at and not _saved:
		_saved = true
		_result.merge({
			"view": _view, "looks": _session.looks, "sent": _session._link.sent, "seconds": _now() - _started_at,
		})
		_check(Saves.write(_options.folder + "result", _result))
	if _now() >= _finished_at + WAIT_FOR_OTHERS_SECONDS:
		quit()
