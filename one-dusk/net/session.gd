extends Node

# Playing together. One PC hosts and runs the only World. Everyone else sends requests and gets views.
# Registered as the autoload Session. Each player is known by the name they were given on joining.

# In the crew, as this player. Comes again if carrying on an old evening gives them back an old name.
signal joined(player: String, position: Vector2, facing: float)
signal looks_changed(looks: Dictionary)
signal state_changed(view: Dictionary)
signal event(e: Dictionary)
# Answers arrive in the order they were asked, each after the view that shows its result.
signal answered(ok: bool, why: String)
# busy is one of Messages.BUSY. ticket is the diner whose order they're doing, or 0.
signal player_moved(player: String, position: Vector2, facing: float, busy: String, ticket: int)
signal conditions_changed(conditions: Dictionary)
signal could_not_join(why: String)
signal lost_host
# What I'm asked after the last day: PrivateAnswers.ANOTHER_DAY, PrivateAnswers.QUESTIONS, or "" once the host has my
# answer. Only ever about me. Comes again after joining again, if I still haven't answered.
signal asked(what: String)
# How the vote went, the same for everyone. Nobody is told how many said yes, or who.
signal vote_ended(another_day: bool)
# Who has picked which job, on every PC. Only in the lobby, so it also means that's where I am.
signal jobs_changed(jobs: Dictionary)
# The host's only: whether the questions are all answered: NOT_YET, EVERYONE_HERE if someone who dropped out still
# hasn't, or EVERYONE. Never how many have, or who hasn't.
signal finished_changed(who: String)
# The host's only: false once the evening can't be saved or written down, and true when it can again.
signal keeping_changed(is_kept: bool)

const NOT_YET := "not yet"
const EVERYONE_HERE := "everyone here"
const EVERYONE := "everyone"
const PORT := 24680
const MOST_PLAYERS := Tuning.MAX_CROWD_PLAYERS
const JOIN_SECONDS := 10.0
const STRANGER_SECONDS := 5.0
const VIEW_SECONDS := 0.2
const PLACE_SECONDS := 0.05
const CONDITIONS_SECONDS := 1.0
const SAVE_AGAIN_SECONDS := 5.0
const STRUGGLING_SECONDS := 2.0
# How long the pause holds for someone who dropped out.
const AWAIT_SECONDS := 60.0
# What's in a save, before looking inside each part.
const SAVE := {"version": "", "saved_at": 0.0, "state": {}, "looks": {}, "tokens": {}, "log": ""}
const START_PLACE := {"position": Vector2(12.0, 7.0), "facing": 0.0, "busy": "", "ticket": 0}
const CANT_REACH := "Can't reach them."
const OLD_VERSION := "You've got an older version. Ask for the new zip."
const ALREADY_STARTED := "They've already started. Ask them to add you next time."
const FULL := "There's no room. Six is the most."
const SAME_PC := "This PC is already hosting."
const TOO_FAST := "Hang on, one thing at a time."
const NOT_STARTED := "We haven't started yet."

# My name in the crew, or "" until I'm in.
var me := ""
# By player, in the order they joined. Change them with change_look.
var looks := {}
# How everyone's connection is going, once a second, the same for all: {player: {delay, fps, seconds, drops, here}}.
# delay is there and back to the host in milliseconds (Attendance.NOT_MEASURED at first). here is false for someone who has gone, and delay is then their last one.
var conditions := {}
# The host's only. null for everyone else, and before the evening starts.
var world: World = null
# What asked said last, and what everyone's being asked just then. They differ once I've answered.
var now_asked := ""
var now_due := ""
# {player: badge} for whoever has picked a job in the lobby. See CrewJobs.
var jobs := {}
# The host's only: saved days that saved_days() couldn't offer, [{evening, day, why}]. why is "broken" or "old version".
var skipped_days: Array[Dictionary] = []

# Where this PC keeps its token and saves. Two copies on one PC each need their own.
var folder := "user://"
var version: String = ProjectSettings.get_setting("application/config/version")
# For net_check only.
var test_delay := 0.0
var test_speed := 1.0

var _link: Link = null
var _my_look := {}
var _join_seconds_left := 0.0
var _places := {}
var _answers: Array[Dictionary] = []
var _waits := {}
# Since the host last told me anything that has to arrive. Where people stand doesn't count.
var _quiet := 0.0

# The host's only.
var _tokens := {}
var _peer_of := {}
var _strangers := {}
var _attendance := Attendance.new()
var _has_news := false
# The day whose start is safely on disk, and a newer one that isn't yet.
var _saved_day := 0
var _unsaved := {}
var _is_old_save_gone := false
# What each player asked to do, whoever asked first coming first. jobs is worked out from it.
var _wanted_jobs := {}
# The evening's log, and what people say after the last day. null in the lobby and in practice.
var _log: NightLog = null
var _private: PrivateAnswers = null
# What was due last time, and what each player has been told they're asked.
var _last_due := ""
var _told_asked := {}
var _finished := NOT_YET
var _is_kept := true


func _process(delta: float) -> void:
	step(delta)


func _exit_tree() -> void:
	leave()


# For everyone.

func host(look: Dictionary, port := PORT) -> Error:
	leave()
	var link := _new_link()
	var error := link.host(port)
	if error != OK:
		return error
	_link = link
	var clean := Looks.clean(look)
	_add_player(clean.name, Saves.token(folder), Link.HOST, clean)
	_become(clean.name, START_PLACE.position, START_PLACE.facing)
	if _link == link:
		_share_jobs()
	return OK


# An error means the address can't be used at all. Otherwise joined or could_not_join follows.
func join(address: String, look: Dictionary, port := PORT) -> Error:
	leave()
	var link := _new_link()
	var error := link.join(address.strip_edges(), port)
	if error != OK:
		return error
	_link = link
	_my_look = Looks.clean(look)
	_join_seconds_left = JOIN_SECONDS
	return OK


func leave() -> void:
	if not _unsaved.is_empty():
		_try_to_save()
	if _log != null:
		_log.close()
	_log = null
	_private = null
	_last_due = ""
	_told_asked.clear()
	now_asked = ""
	now_due = ""
	if _link != null:
		_link.close()
	_link = null
	me = ""
	looks = {}
	jobs = {}
	conditions = {}
	_attendance = Attendance.new()
	world = null
	_join_seconds_left = 0.0
	for list in [_places, _answers, _waits, _tokens, _peer_of, _strangers, _unsaved, _wanted_jobs]:
		list.clear()
	_has_news = false
	_saved_day = 0
	_is_kept = true
	_quiet = 0.0


func is_host() -> bool:
	return me != "" and _peer_of.has(me)


# In the crew, but what's going on isn't getting here.
func is_struggling() -> bool:
	return me != "" and _quiet > STRUGGLING_SECONDS


# Whoever is hosting is always first. "" before we know.
func host_name() -> String:
	return "" if looks.is_empty() else looks.keys()[0]


func ask(action: String, args := {}) -> void:
	if me == "":
		return
	var request := {"action": action, "args": args}
	if not Messages.fits("request", request):
		_answer(me, false, World.NONSENSE)
	elif is_host():
		_do_request(me, request)
	else:
		_link.send([Link.HOST], "request", request)


# Everything but the name. That stays, because it's who they are in the world.
func change_look(look: Dictionary) -> void:
	if is_host():
		_set_look(me, look)
	elif me != "":
		_link.send([Link.HOST], "look", {"look": Looks.clean(look)})


# In the lobby, the card I'd like from CrewJobs.cards, or "" to give mine up. jobs_changed says how it went.
func pick_job(badge: String) -> void:
	if is_host():
		_hear_job(me, badge)
	elif me != "" and Messages.fits("job", {"job": badge}):
		_link.send([Link.HOST], "job", {"job": badge})


# My private yes or no, while now_asked is PrivateAnswers.ANOTHER_DAY. Only the first counts.
func answer_another_day(yes: bool) -> void:
	if now_asked != PrivateAnswers.ANOTHER_DAY:
		return
	if is_host():
		_hear_vote(me, yes)
	else:
		_link.send([Link.HOST], "another_day", {"yes": yes})


# My private answers, like PrivateAnswers.ANSWERS, while now_asked is PrivateAnswers.QUESTIONS.
# An error means they weren't sent. OK means they're on their way, and asked("") follows once the host has them.
func answer_questions(answers: Dictionary) -> Error:
	if now_asked != PrivateAnswers.QUESTIONS:
		return ERR_UNAVAILABLE
	var clean := PrivateAnswers.clean(answers, me, looks.keys())
	if clean.is_empty():
		return ERR_INVALID_PARAMETER
	if is_host():
		_hear_answers(me, clean)
	else:
		_link.send([Link.HOST], "answers", {"answers": clean})
	return OK


# Where I stand on the map (see Layout), what I'm busy at (see Messages.BUSY) and whose order I'm doing (a diner, or 0),
# as often as you like. Only the latest is sent.
func move(position: Vector2, facing: float, busy := "", ticket := 0) -> void:
	if me != "":
		_places[me] = _tidy_place(position, facing, busy, ticket)


# Called by _process. Tests call it to make time pass faster.
# Anyone hearing a signal may leave, host or join. Then _link changes, and whatever was going on must stop.
func step(seconds: float) -> void:
	var link := _link
	if link == null:
		return
	link.delay = test_delay
	link.step(seconds)
	if _link != link:
		return
	if is_host():
		_step_host(seconds)
	else:
		_step_player(seconds)
	link.flush()


# For the host.

# In the lobby, gives a job to everyone who hasn't picked one.
func share_out_jobs() -> void:
	if is_host() and world == null:
		_wanted_jobs = CrewJobs.fill_in(_wanted_jobs, looks.keys())
		_share_jobs()


# Where this evening's log is, or "" if there isn't one.
func log_path() -> String:
	return "" if _log == null else _log.path


# Five minutes to try things, never saved or logged. The view says over once the time's up. Go on to the evening
# with start_evening, then or sooner. badges as for start_evening.
func start_practice(badges: Dictionary) -> Error:
	if not is_host():
		return ERR_UNAUTHORIZED
	if world != null:
		return ERR_ALREADY_IN_USE
	var crew := _crew_with(badges)
	if crew.is_empty():
		return ERR_INVALID_PARAMETER
	world = World.start_practice(crew)
	_has_news = true
	return OK


# From practice, with everyone who's still here and the jobs they had.
func back_to_lobby() -> Error:
	if not is_host() or world == null or world.state.phase != "practice":
		return ERR_UNAVAILABLE
	var link := _link
	world = null
	_answers.clear()
	for player in looks.keys():
		if _peer_of[player] == 0:
			_remove(player)
		elif player != me:
			_link.send([_peer_of[player]], "welcome", _welcome_words(player))
	_become(me, _places[me].position, _places[me].facing)
	if _link == link:
		_share_looks()
	return OK


# In the pause after any day but the last. There's no vote, only the questions.
func finish_here() -> Error:
	if not is_host() or world == null or not world.can_finish():
		return ERR_UNAVAILABLE
	world.finish()
	_save_again()
	_has_news = true
	return OK


# From the lobby or from practice. badges: {player: badge} for exactly the people in looks.
func start_evening(evening: int, badges: Dictionary) -> Error:
	if not is_host():
		return ERR_UNAUTHORIZED
	if world != null and world.state.phase != "practice":
		return ERR_ALREADY_IN_USE
	var crew := _crew_with(badges)
	if not Evenings.DAYS.has([evening, 1]) or crew.is_empty():
		return ERR_INVALID_PARAMETER
	world = World.start(evening, crew)
	for player in crew:
		world.set_connected(player, _peer_of[player] != 0)
		if _attendance.has_dropped(_tokens[player]):
			world.await_back(player, AWAIT_SECONDS)
	_start_log("")
	_has_news = true
	_save_new_day(0.0)
	return OK


# {} if the badges don't match the people.
func _crew_with(badges: Dictionary) -> Dictionary:
	if not badges.has_all(looks.keys()) or badges.size() != looks.size():
		return {}
	var crew := {}
	for player in looks:
		if typeof(badges[player]) != TYPE_STRING:
			return {}
		crew[player] = badges[player]
	return crew


# Days this build can carry on from, latest first: {evening, day, over, players, saved_at}.
# Any that are there but can't be opened end up in skipped_days.
func saved_days() -> Array[Dictionary]:
	var days: Array[Dictionary] = []
	var mine := Saves.token(folder)
	skipped_days = []
	# The questions after the fourth day come in a pause of their own.
	for evening_and_day in Evenings.DAYS.keys() + [[1, Tuning.BONUS_DAY + 1], [2, Tuning.BONUS_DAY + 1]]:
		var save := _load_day(evening_and_day[0], evening_and_day[1])
		if not save.is_empty():
			days.append({
				"evening": save.state.evening, "day": save.state.day, "over": save.state.over,
				"players": save.looks.keys(), "saved_at": save.saved_at, "my_look": save.looks.get(save.tokens.find_key(mine), {}),
			})
		elif Saves.is_there(_path(evening_and_day[0], evening_and_day[1])):
			skipped_days.append({"evening": evening_and_day[0], "day": evening_and_day[1], "why": _why_skipped(evening_and_day[0], evening_and_day[1])})
	days.sort_custom(func(a, b): return a.saved_at > b.saved_at)
	return days


# Starts a saved day again with whoever is in the lobby. The rest of that crew can join later.
func carry_on(evening: int, day: int) -> Error:
	if not is_host():
		return ERR_UNAUTHORIZED
	if world != null:
		return ERR_ALREADY_IN_USE
	var save := _load_day(evening, day)
	if save.is_empty():
		return ERR_FILE_NOT_FOUND
	if save.tokens.find_key(_tokens[me]) == null:
		return ERR_UNAUTHORIZED
	_saved_day = day
	_give_back_characters(save)
	return OK


func _step_host(seconds: float) -> void:
	var link := _link
	_drop_strangers(seconds)
	if world != null:
		world.tick(seconds * test_speed)
		if _log != null:
			_log.watch(world.state)
		_save_new_day(seconds)
		_send_news(seconds)
	if _link == link and _log != null:
		_check_keeping(seconds)
	if _link == link:
		_ask_around()
	if _link == link:
		_give_answers()
	if _link != link:
		return
	if _is_time("places", seconds, PLACE_SECONDS):
		_send_places()
	_attendance.count(seconds)
	if _is_time("conditions", seconds, CONDITIONS_SECONDS):
		_send_conditions()


func _do_request(player: String, request: Dictionary) -> void:
	if world == null:
		_answer(player, false, NOT_STARTED)
		return
	var answer := world.request(player, request.action, request.args)
	if answer.ok and _log != null:
		_log.note_action(player, request.action, request.args, world.state)
	_has_news = _has_news or answer.ok
	_answer(player, answer.ok, answer.why)


func _send_news(seconds: float) -> void:
	var link := _link
	var events := world.take_events().map(world.event_for_players)
	if not _is_time("view", seconds, VIEW_SECONDS):
		if not _has_news and events.is_empty():
			return
		_waits.view = VIEW_SECONDS
	_has_news = false
	var view := world.view_for_players()
	_tell_everyone("view", {"view": view})
	if not events.is_empty():
		_tell_everyone("events", {"events": events})
	state_changed.emit(view)
	for e in events:
		if _link == link:
			event.emit(e)


func _send_places() -> void:
	var places := {}
	var busy := {}
	var tickets := {}
	for player in _peer_of:
		if _peer_of[player] != 0:
			places[player] = Vector3(_places[player].position.x, _places[player].position.y, _places[player].facing)
			if _places[player].busy != "":
				busy[player] = _places[player].busy
			if _places[player].ticket != 0:
				tickets[player] = _places[player].ticket
	_tell_everyone("places", {"places": places, "busy": busy, "tickets": tickets})


func _send_conditions() -> void:
	_attendance.add_delay(_tokens[me], 0)
	_attendance.set_fps(_tokens[me], _fps())
	conditions = _attendance.report()
	_tell_everyone("conditions", {"at": Time.get_ticks_msec(), "conditions": conditions})
	conditions_changed.emit(conditions)


func _tell_everyone(kind: String, body: Dictionary) -> void:
	_link.send(_peer_of.values().filter(func(peer): return peer != Link.HOST and peer != 0), kind, body)


# After the last day, kept between each player and the host's log.

func _start_log(earlier: String) -> void:
	_private = PrivateAnswers.new()
	_last_due = ""
	_told_asked.clear()
	_finished = NOT_YET
	_log = NightLog.new(folder, earlier)
	_log.begin(world.state, _peer_of.find_key(Link.HOST), version)


func _ask_around() -> void:
	if _private == null:
		return
	var due := _private.due(world.state)
	if due != _last_due:
		# The view that says it's over goes first, and the questions on the next step.
		_last_due = due
		_has_news = true
		return
	var link := _link
	for player in _people_here():
		if _link != link:
			return
		var what := _private.due_from(player, world.state)
		# Someone who's back is told even if they've answered, so they know it arrived.
		if due != "" and what != _told_asked.get(player):
			_told_asked[player] = what
			if player == me:
				_be_asked(what, due)
			else:
				_link.send([_peer_of[player]], "asked", {"what": what, "due": due})
	if _link != link:
		return
	if due == PrivateAnswers.ANOTHER_DAY and _private.has_voted(_people_here()):
		_end_vote()
	elif due == PrivateAnswers.QUESTIONS and _who_has_finished() != _finished:
		_finished = _who_has_finished()
		finished_changed.emit(_finished)


func _who_has_finished() -> String:
	if not _people_here().all(_private.has_answered):
		return NOT_YET
	return EVERYONE if _peer_of.keys().all(_private.has_answered) else EVERYONE_HERE


# Those who have gone don't count, whether or not they answered first.
func _end_vote() -> void:
	var here := _people_here()
	var yes := _private.yes_among(here)
	var another_day := yes * 2 > here.size()
	var mine := _private.said(me)
	var others_yes := yes - (1 if mine == "yes" else 0)
	_log.note_vote(others_yes, here.size() - 1 - others_yes, mine, another_day, world.state)
	_private.is_vote_over = true
	if another_day:
		world.add_a_day()
		_save_again()
	_has_news = true
	_tell_everyone("vote_ended", {"another_day": another_day})
	vote_ended.emit(another_day)


func _hear_vote(player: String, yes: bool) -> void:
	if _private != null and _private.due_from(player, world.state) == PrivateAnswers.ANOTHER_DAY:
		_private.vote(player, yes)


func _hear_answers(player: String, given: Variant) -> void:
	if _private == null or _private.due_from(player, world.state) != PrivateAnswers.QUESTIONS:
		return
	var answers := PrivateAnswers.clean(given, player, world.state.players.keys())
	if answers.is_empty():
		return
	_private.note_answered(player)
	_log.note_answers(player, answers, player == me, world.state)


func _people_here() -> Array:
	return _peer_of.keys().filter(func(player): return _peer_of[player] != 0)


func _be_asked(what: String, due: String) -> void:
	now_asked = what
	now_due = due
	asked.emit(what)


# The crew, as the host keeps it.

func _add_player(player: String, token: String, peer: int, look: Dictionary) -> void:
	_tokens[player] = token
	_peer_of[player] = peer
	_places[player] = START_PLACE.merged(_attendance.place_for(token), true)
	if peer != 0:
		_attendance.arrive(token, player, look.name)
	looks[player] = look.merged({"name": player}, true)


func _welcome(player: String) -> void:
	_strangers.erase(_peer_of[player])
	_link.send([_peer_of[player]], "welcome", _welcome_words(player))
	_has_news = true
	_share_looks()


func _welcome_words(player: String) -> Dictionary:
	return {"player": player, "position": _places[player].position, "facing": _places[player].facing}


func _share_looks() -> void:
	var link := _link
	_tell_everyone("looks", {"looks": looks})
	looks_changed.emit(looks.duplicate(true))
	if _link == link and world == null:
		_share_jobs()


# Someone else's color isn't there for the taking, so theirs stays as it was.
func _set_look(player: String, look: Dictionary) -> void:
	var clean := Looks.clean(look)
	if clean.color in _colors_but(player):
		clean.color = looks[player].color
	looks[player] = clean.merged({"name": player}, true)
	_share_looks()


func _colors_but(player: String) -> Array:
	return looks.keys().filter(func(other): return other != player).map(func(other): return looks[other].color)


func _hear_job(player: String, badge: String) -> void:
	if world != null or (badge != "" and not CrewJobs.can_take(jobs, looks.keys(), player, badge)):
		return
	_wanted_jobs = CrewJobs.want(_wanted_jobs, player, badge)
	_share_jobs()


func _share_jobs() -> void:
	jobs = CrewJobs.shared_out(_wanted_jobs, looks.keys())
	_tell_everyone("jobs", {"jobs": jobs})
	jobs_changed.emit(jobs.duplicate())


func _meet(peer: int, hello: Dictionary) -> void:
	if not _strangers.has(peer):
		return
	var token: Variant = hello.get("token")
	if hello.version != version:
		_refuse(peer, OLD_VERSION)
	elif not Saves.is_token(token):
		_strangers.erase(peer)
		_link.cut(peer)
	elif token == _tokens[me]:
		_refuse(peer, SAME_PC)
	elif world != null:
		_let_back_in(peer, token)
	else:
		_let_into_lobby(peer, token, Looks.clean(hello.get("look")))


func _let_back_in(peer: int, token: String) -> void:
	var player: Variant = _tokens.find_key(token)
	if player == null:
		_refuse(peer, ALREADY_STARTED)
		return
	_link.cut(_peer_of[player])
	_attendance.arrive(token, player, player)
	_peer_of[player] = peer
	_told_asked.erase(player)
	world.set_connected(player, true)
	_welcome(player)


func _let_into_lobby(peer: int, token: String, look: Dictionary) -> void:
	var earlier: Variant = _tokens.find_key(token)
	if earlier != null:
		_link.cut(_peer_of[earlier])
		_forget(earlier, true)
	if looks.size() >= MOST_PLAYERS:
		_refuse(peer, FULL)
		return
	var player := _attendance.name_for(token, look.name)
	look.color = Looks.free_color(look.color, _colors_but(player))
	_add_player(player, token, peer, look)
	_welcome(player)


# They stay connected until STRANGER_SECONDS is up, so the reason has time to arrive.
func _refuse(peer: int, why: String) -> void:
	_link.send([peer], "refused", {"why": why})


func _drop_strangers(seconds: float) -> void:
	for peer in _strangers.keys():
		_strangers[peer] -= seconds
		if _strangers[peer] <= 0.0:
			_strangers.erase(peer)
			_link.cut(peer)


func _lose_player(player: String, dropped: bool) -> void:
	_places[player].merge({"busy": "", "ticket": 0}, true)
	if world == null:
		_forget(player, dropped)
		_share_looks()
	else:
		_attendance.leave(_tokens[player], _places[player], dropped)
		_drop_out(player)
		if dropped:
			world.await_back(player, AWAIT_SECONDS)


func _drop_out(player: String) -> void:
	_peer_of[player] = 0
	world.put_down(player, _places[player].position)
	world.set_connected(player, false)
	_has_news = true


func _forget(player: String, dropped: bool) -> void:
	_attendance.leave(_tokens[player], _places[player], dropped)
	_remove(player)


func _remove(player: String) -> void:
	for list in [_tokens, _peer_of, _places, looks, _wanted_jobs]:
		list.erase(player)


# Saving.

# Every pause, as it was before anyone did anything in it, even if it takes a few tries to write.
func _save_new_day(seconds: float) -> void:
	var day: int = world.state.day
	if world.state.phase == "pause" and day != _saved_day and (_unsaved.is_empty() or _unsaved.state.day != day):
		_unsaved = {
			"version": version, "saved_at": Time.get_unix_time_from_system(),
			"state": world.snapshot(), "looks": looks.duplicate(true), "tokens": _tokens.duplicate(), "log": _log.path.get_file(),
		}
		_waits.save = 0.0
		_is_old_save_gone = false
	if not _unsaved.is_empty() and _is_time("save", seconds, SAVE_AGAIN_SECONDS):
		_try_to_save()


# The same pause, changed enough that a crash mustn't bring back how it was.
func _save_again() -> void:
	_saved_day = 0
	_unsaved = {}


# Whatever _save_new_day has just tried is either on disk or still unsaved.
func _check_keeping(seconds: float) -> void:
	if not _log.is_writing() and _is_time("log", seconds, SAVE_AGAIN_SECONDS):
		_log.try_again()
	var is_kept := _unsaved.is_empty() and _log.is_writing()
	if is_kept != _is_kept:
		_is_kept = is_kept
		keeping_changed.emit(is_kept)


# The last time through this day goes first. If it stayed and this save failed, it would look like this one.
func _try_to_save() -> void:
	var path := _path(_unsaved.state.evening, _unsaved.state.day)
	var error := OK if _is_old_save_gone else Saves.set_aside(path)
	if error == OK:
		_is_old_save_gone = true
		error = Saves.write(path, _unsaved)
	if error != OK:
		push_warning("Couldn't save the evening: %s" % error_string(error))
		return
	_saved_day = _unsaved.state.day
	_unsaved = {}


func _load_day(evening: int, day: int) -> Dictionary:
	var save := Saves.read(_path(evening, day))
	if _is_usable(save, evening, day):
		return save
	if Saves.is_there(_path(evening, day)):
		push_warning("Couldn't open the save for evening %d, day %d: %s" % [evening, day, _why_skipped(evening, day)])
	return {}


func _why_skipped(evening: int, day: int) -> String:
	var saved_by: Variant = Saves.read(_path(evening, day)).get("version")
	return "old version" if saved_by is String and saved_by != version else "broken"


# Checked before any of it is used, so a broken save is never offered and never hides a good one.
func _is_usable(save: Dictionary, evening: int, day: int) -> bool:
	if not World.is_like(save, SAVE) or save.version != version or not World.can_load(save.state):
		return false
	var crew: Array = save.state.players.keys()
	return (save.state.evening == evening and save.state.day == day
		and save.looks.size() == crew.size() and save.looks.has_all(crew)
		and save.tokens.size() == crew.size() and save.tokens.has_all(crew) and save.tokens.values().all(Saves.is_token)
		and crew.all(func(player): return _is_look_of(player, save.looks[player])))


static func _is_look_of(player: String, look: Variant) -> bool:
	return World.is_like(look, Looks.clean({})) and Looks.clean(look).merged({"name": player}, true) == look


func _path(evening: int, day: int) -> String:
	return folder + "evening_%d_day_%d.save" % [evening, day]


func _give_back_characters(save: Dictionary) -> void:
	var link := _link
	var here := {}
	for player in _tokens:
		here[_tokens[player]] = _peer_of[player]
	for list in [_tokens, _peer_of, _places, looks]:
		list.clear()
	_attendance = Attendance.new()
	world = World.from_snapshot(save.state)
	for player in save.looks:
		_add_player(player, save.tokens[player], here.get(save.tokens[player], 0), save.looks[player])
		here.erase(save.tokens[player])
	_start_log(save.log)
	for peer in here.values():
		_strangers[peer] = STRANGER_SECONDS
		_refuse(peer, ALREADY_STARTED)
	for player in save.looks:
		if _link != link:
			return
		world.set_connected(player, _peer_of[player] != 0)
		if _peer_of[player] == 0:
			_drop_out(player)
		elif _peer_of[player] == Link.HOST:
			_become(player, _places[player].position, _places[player].facing)
		else:
			_welcome(player)


# For someone who joined.

func _step_player(seconds: float) -> void:
	var link := _link
	_quiet += minf(seconds, Link.LONGEST_QUIET_STEP)
	_give_answers()
	if _link != link:
		return
	if me == "":
		_join_seconds_left -= seconds
		if _join_seconds_left <= 0.0:
			_give_up(CANT_REACH)
	elif _is_time("places", seconds, PLACE_SECONDS):
		_link.send([Link.HOST], "place", _places[me])


func _give_up(why: String) -> void:
	leave()
	could_not_join.emit(why)


# What arrives.

func _new_link() -> Link:
	var link := Link.new()
	link.opened.connect(_on_opened)
	link.closed.connect(_on_closed)
	link.arrived.connect(_on_arrived)
	link.too_fast.connect(_on_too_fast)
	return link


func _on_opened(peer: int) -> void:
	if is_host():
		_strangers[peer] = STRANGER_SECONDS
	else:
		_link.send([Link.HOST], "hello", {"version": version, "token": Saves.token(folder), "look": _my_look})


func _on_closed(peer: int, on_purpose: bool) -> void:
	if is_host():
		_strangers.erase(peer)
		var player: Variant = _peer_of.find_key(peer)
		if player != null:
			_lose_player(player, not on_purpose)
	elif me == "":
		_give_up(CANT_REACH)
	else:
		leave()
		lost_host.emit()


func _on_arrived(peer: int, kind: String, body: Dictionary) -> void:
	if is_host():
		_hear_player(peer, kind, body)
	else:
		if not Messages.KINDS[kind].get("latest_only", false):
			_quiet = 0.0
		_hear_host(kind, body)


func _on_too_fast(peer: int, kind: String) -> void:
	var player: Variant = _peer_of.find_key(peer)
	if player != null and kind == "request":
		_answer(player, false, TOO_FAST)


# Who it's from is decided by the connection, never by what the message says.
func _hear_player(peer: int, kind: String, body: Dictionary) -> void:
	var player: Variant = _peer_of.find_key(peer)
	if player == null:
		if kind == "hello":
			_meet(peer, body)
		return
	match kind:
		"request":
			_do_request(player, body)
		"look":
			_set_look(player, body.look)
		"job":
			_hear_job(player, body.job)
		"heard":
			_attendance.add_delay(_tokens[player], Time.get_ticks_msec() - body.at)
			_attendance.set_fps(_tokens[player], body.fps)
		"place":
			_places[player] = _tidy_place(body.position, body.facing, body.busy, body.ticket)
			player_moved.emit(player, _places[player].position, _places[player].facing, _places[player].busy, _places[player].ticket)
		"another_day":
			_hear_vote(player, body.yes)
		"answers":
			_hear_answers(player, body.answers)


func _hear_host(kind: String, body: Dictionary) -> void:
	var link := _link
	match kind:
		"refused":
			_give_up(body.why)
		"welcome":
			_become(body.player, body.position, body.facing)
		"looks":
			looks = body.looks
			looks_changed.emit(looks.duplicate(true))
		"view":
			state_changed.emit(body.view)
		"events":
			for e in body.events:
				if _link == link:
					event.emit(e)
		"answer":
			_answer(me, body.ok, body.why)
		"places":
			_see_places(body.places, body.busy, body.tickets)
		"conditions":
			# The host times this reply.
			_link.send([Link.HOST], "heard", {"at": body.at, "fps": _fps()})
			conditions = body.conditions
			conditions_changed.emit(conditions)
		"asked":
			_be_asked(body.what, body.due)
		"vote_ended":
			vote_ended.emit(body.another_day)
		"jobs":
			jobs = body.jobs
			jobs_changed.emit(jobs.duplicate())


# Places can overtake the welcome and the looks, so only believe them for people we know.
func _see_places(places: Dictionary, busy: Dictionary, tickets: Dictionary) -> void:
	var link := _link
	for player in places:
		if _link == link and player != me and looks.has(player):
			player_moved.emit(player, Vector2(places[player].x, places[player].y), places[player].z, busy.get(player, ""), tickets.get(player, 0))


func _become(player: String, position: Vector2, facing: float) -> void:
	var link := _link
	me = player
	_places[me] = _tidy_place(position, facing, "", 0)
	joined.emit(player, position, facing)
	if _link == link and is_host():
		looks_changed.emit(looks.duplicate(true))


# Small helpers.

func _answer(player: String, ok: bool, why: String) -> void:
	_answers.append({"player": player, "ok": ok, "why": why})


func _give_answers() -> void:
	var link := _link
	var answers := _answers.duplicate()
	_answers.clear()
	for answer in answers:
		if _link != link:
			return
		if answer.player == me:
			answered.emit(answer.ok, answer.why)
		elif _peer_of.get(answer.player, 0) != 0:
			_link.send([_peer_of[answer.player]], "answer", {"ok": answer.ok, "why": answer.why})


# True once every so many seconds, without rushing to catch up after a hiccup.
func _is_time(what: String, seconds: float, every: float) -> bool:
	_waits[what] = _waits.get(what, 0.0) - seconds
	if _waits[what] > 0.0:
		return false
	_waits[what] = maxf(_waits[what] + every, 0.0)
	return true


static func _fps() -> int:
	return roundi(Engine.get_frames_per_second())


static func _tidy_place(position: Vector2, facing: float, busy: String, ticket: int) -> Dictionary:
	var map := Vector2(Tuning.GRID_WIDTH, Tuning.GRID_HEIGHT)
	return {
		"position": position.clamp(Vector2.ZERO, map) if position.is_finite() else START_PLACE.position,
		"facing": wrapf(facing, -PI, PI) if is_finite(facing) else 0.0,
		"busy": busy if busy in Messages.BUSY else "",
		"ticket": maxi(ticket, 0),
	}
