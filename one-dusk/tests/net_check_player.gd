extends SceneTree

# One bot in its own copy of the game. net_check starts these.

const SESSION := preload("res://net/session.gd")
const DELAY_SECONDS := 0.15
const LEAVES_AT := 60.0
const COMES_BACK_AT := 90.0
# For dropping out after the day. Long enough to be noticed, and well within the minute the pause waits.
const AWAY_SECONDS := 12.0
const SETTLE_SECONDS := 2.0
const WAIT_FOR_OTHERS_SECONDS := 3.0
const PRACTICE_FOR := 60.0
# Starts everything anyone types, so it's easy to see whether it ever reached someone else.
const PRIVATE := "private words from "

var _options := {}
var _session: Node
var _bot := Bot.new()
var _asked: Array[String] = []
var _view := {}
var _started_at := 0.0
var _comes_back_at := INF
var _finished_at := INF
var _saved := false
var _is_ready := false
var _are_answers_in := false
var _has_answerer_gone := false
var _next_second := 1.0
var _result := {
	"names": [], "events": [], "accepted": 0, "refused": 0, "done": {}, "news": "", "upload": [],
	"left_at": 0.0, "back_at": 0.0, "dropped_at": 0.0,
	"was_held_up": false, "finished": [],
	"practice_plates": 0, "asked": [], "votes": [], "private_words_heard": 0, "log": [], "page": "",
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
	_go_on_from_practice()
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
	session.asked.connect(_on_asked)
	session.vote_ended.connect(_on_vote_ended)
	session.finished_changed.connect(func(who): _result.finished.append(who))
	session.could_not_join.connect(func(why): printerr("ERROR: could not join: " + why))
	session.lost_host.connect(func(): printerr("ERROR: lost the host") if _finished_at == INF else null)


func _join() -> void:
	_check(_session.join("127.0.0.1", _look(), _port()))


func _look() -> Dictionary:
	return {"name": _options.name, "color": "green", "hat": "cap", "gender": "female", "hair": "bun"}


func _port() -> int:
	return _options.port.to_int()


func _check(error: Error) -> void:
	if error != OK:
		printerr("ERROR: " + error_string(error))


static func _now() -> float:
	return Time.get_unix_time_from_system()


func _walk() -> void:
	var angle := fmod(_now() - _started_at, TAU)
	_session.move(Vector2(12.0, 7.0) + Vector2.from_angle(angle) * 4.0, angle, _bot.busy(), _bot.ticket())


func _start_when_everyone_is_here() -> void:
	if _options.role != "host" or _session.world != null or _session.looks.size() < _options.players.to_int():
		return
	_check(_session.start_practice(_badges()))


func _go_on_from_practice() -> void:
	if _options.role == "host" and _session.world != null and _session.world.state.phase == "practice" and _session.world.state.clock >= PRACTICE_FOR:
		_result.practice_plates = _session.world.state.tonight.plates.size()
		_check(_session.start_evening(1, _badges()))


func _badges() -> Dictionary:
	var badges := {}
	for player in _session.looks:
		badges[player] = Tuning.BADGES_BY_CREW[_session.looks.size()][badges.size()]
	return badges


func _on_joined(player: String, _position: Vector2, _facing: float) -> void:
	_result.names.append(player)
	if _result.names.size() == 2:
		_result.back_at = _now()


func _on_state_changed(view: Dictionary) -> void:
	_view = view
	if view.day > 1:
		_after_the_day(view)
		return
	_note_dropouts(view)
	if _options.role == "leaver" and view.phase == "dusk" and view.clock >= LEAVES_AT and _result.left_at == 0.0:
		_vanish((COMES_BACK_AT - LEAVES_AT) / _options.speed.to_float())
		return
	_bot.act(view, _session.me, view.players[_session.me].badge, _ask)


# Three days would take too long, so day 1 is the last, once whoever drops out in the pause is back.
func _after_the_day(view: Dictionary) -> void:
	var is_held_up: bool = _options.pauser != "" and view.awaited.has(_options.pauser)
	_result.was_held_up = _result.was_held_up or is_held_up
	if _result.asked.is_empty() and not view.over:
		if _options.role == "pauser" and _result.names.size() == 1:
			_vanish(AWAY_SECONDS)
		elif _options.role != "pauser" and not _is_ready:
			_is_ready = true
			_ask("ready", {"phase": "pause"})
		if _options.role == "host" and (_options.pauser == "" or (_result.was_held_up and not is_held_up)):
			_session.world.state.over = true
	if _options.answerer != "" and _are_answers_in:
		_has_answerer_gone = _has_answerer_gone or not view.players[_options.answerer].connected
		if _has_answerer_gone and view.players[_options.answerer].connected:
			_finish_soon()


func _finish_soon() -> void:
	_finished_at = minf(_finished_at, _now() + SETTLE_SECONDS)


func _ask(action: String, args: Dictionary) -> void:
	_asked.append(action)
	_session.ask(action, args)


func _on_answered(ok: bool, why: String) -> void:
	_result["accepted" if ok else "refused"] += 1
	var action: String = _asked.pop_front()
	if ok and _view.phase != "practice":
		_result.done[action] = _result.done.get(action, 0) + 1
	if action == "answer_radio" and ok:
		_result.news = why
		_bot.hear(why)


func _on_asked(what: String) -> void:
	_result.asked.append(what)
	if what == PrivateAnswers.ANOTHER_DAY:
		_listen_for_private_words()
		_session.answer_another_day(_options.role != "leaver")
	elif what == PrivateAnswers.QUESTIONS:
		var named: String = BotEvening.NAMES[1] if _options.name != BotEvening.NAMES[1] else ""
		_check(_session.answer_questions({
			"remember": PRIVATE + _options.name, "depended_on": named, "what_they_did": PRIVATE + _options.name, "nothing_to_do": "a bit"}))
	elif _result.asked.has(PrivateAnswers.QUESTIONS):
		_are_answers_in = true
		if _options.answerer == "" or _result.names.size() == 2 and _options.role == "answerer":
			_finish_soon()
		elif _options.role == "answerer":
			_vanish(AWAY_SECONDS)


# And that extra day is over at once too.
func _on_vote_ended(another_day: bool) -> void:
	_result.votes.append(another_day)
	if _options.role == "host" and another_day:
		_session.world.state.over = true


func _listen_for_private_words() -> void:
	if _options.role != "host":
		_session._link.arrived.connect(func(_peer, _kind, body):
			if str(body).contains(PRIVATE):
				_result.private_words_heard += 1)


# Like a cable pulled out: nothing more is sent or read, and nobody is told.
func _vanish(seconds: float) -> void:
	_session.set_process(false)
	_result.left_at = _now()
	_comes_back_at = _now() + seconds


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
		if _options.role == "host":
			_result.log = NightReport.read(_session._log.path).lines
			_result.page = NightLog.report(_session._log.path)
		_result.merge({
			"view": _view, "looks": _session.looks, "sent": _session._link.sent, "seconds": _now() - _started_at,
		})
		_check(Saves.write(_options.folder + "result", _result))
	if _now() >= _finished_at + WAIT_FOR_OTHERS_SECONDS:
		quit()
