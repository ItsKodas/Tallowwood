extends SceneTree

# Plays a minute of practice, then evening 1, day 1 with bots, each in its own copy of the game, over a slow connection.
# Then they vote and answer the questions as if it were the last day:
#   godot_console --headless --path one-dusk -s tests/net_check.gd -- --players 5 --speed 1
# One of them vanishes at dusk + 60 s and is back at + 90 s. At speed 1 that's long enough to be dropped. With four or
# more at speed 1, another vanishes in the pause, and another just after sending their answers.

const PLAYER_SCRIPT := "res://tests/net_check_player.gd"
const LEAVER := 1
const PAUSER := 2
const ANSWERER := 3
const SPARE_SECONDS := 100.0
const MOST_VIEW_BYTES := 16384
const QUIET_LIMITS := [7.5, 10.0]
# If the bots stop doing these, the check isn't playing the game any more.
const MUST_HAPPEN := ["answer_radio", "pick", "chop", "load_pot", "pull_pot", "lay_fire", "light", "stir", "plate", "serve"]

# Each run has its own, so two runs on one PC don't trip over each other.
static var _base := "user://net_check_%d/" % OS.get_process_id()
static var _port := 27100 + OS.get_process_id() / 4 % 220 * 100

var _players := 5
var _speed := 1.0
var _has_started := false
var _pids: Array[int] = []
var _deadline := 0.0
var _problems: Array[String] = []
var _judged := false


func _initialize() -> void:
	_read_options()
	if _players < Tuning.MIN_CROWD_PLAYERS or _players > Tuning.MAX_CROWD_PLAYERS or _speed <= 0.0:
		printerr("--players goes from 2 to 6, and --speed is above 0")
		quit(1)
		return
	var limit := (preload(PLAYER_SCRIPT).PRACTICE_FOR + Tuning.PREP_SECONDS + Tuning.DUSK_SECONDS) / _speed + SPARE_SECONDS
	_deadline = _now() + limit
	print("%d players at speed %s. This takes up to %d s." % [_players, _speed, limit])
	for i in _players:
		_start_player(i, limit)
	_has_started = true


func _process(_delta: float) -> bool:
	if not _has_started:
		return false
	if _pids.any(OS.is_process_running) and _now() < _deadline:
		return false
	_judge()
	if not _judged:
		_problems.append("the check itself broke, or someone never finished")
	for problem in _problems:
		printerr("PROBLEM " + problem)
	if _problems.is_empty():
		_remove_folders()
	print("NET CHECK %s" % ("PASSED" if _problems.is_empty() else "FAILED"))
	quit(0 if _problems.is_empty() else 1)
	return false


# Runs however this ends. Only ever closes what this run started.
func _finalize() -> void:
	for pid in _pids:
		if OS.is_process_running(pid):
			OS.kill(pid)


func _read_options() -> void:
	var words := OS.get_cmdline_user_args()
	for i in words.size() - 1:
		match words[i]:
			"--players":
				_players = words[i + 1].to_int()
			"--speed":
				_speed = words[i + 1].to_float()


func _start_player(i: int, limit: float) -> void:
	var folder := _folder(i)
	DirAccess.make_dir_recursive_absolute(folder)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)
	_pids.append(OS.create_process(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ProjectSettings.globalize_path(_log(i)), "-s", PLAYER_SCRIPT, "--",
		"folder=" + folder, "name=" + BotEvening.NAMES[i], "players=%d" % _players, "port=%d" % _port,
		"speed=%s" % _speed, "limit=%s" % limit, "role=" + _role(i),
		"pauser=" + (BotEvening.NAMES[PAUSER] if _has_late_dropouts() else ""), "answerer=" + (BotEvening.NAMES[ANSWERER] if _has_late_dropouts() else ""),
	]))
	if _pids.back() <= 0:
		_pids.pop_back()
		_problems.append("couldn't start %s" % BotEvening.NAMES[i])


func _role(i: int) -> String:
	if i > LEAVER and not _has_late_dropouts():
		return "player"
	return {0: "host", LEAVER: "leaver", PAUSER: "pauser", ANSWERER: "answerer"}.get(i, "player")


# Being dropped takes 8 real seconds, however fast the day goes.
func _has_late_dropouts() -> bool:
	return _players > ANSWERER and _speed == 1.0


static func _folder(i: int) -> String:
	return _base + BotEvening.NAMES[i] + "/"


func _remove_folders() -> void:
	for i in _players:
		for file in DirAccess.get_files_at(_folder(i)):
			DirAccess.remove_absolute(_folder(i) + file)
		DirAccess.remove_absolute(_folder(i))
	DirAccess.remove_absolute(_base)


static func _log(i: int) -> String:
	return _folder(i) + "log.txt"


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


func _judge() -> void:
	var results: Array[Dictionary] = []
	for i in _players:
		_read_log(i)
		var result := Saves.read(_folder(i) + "result")
		if result.is_empty():
			_problems.append("%s never finished. See %s" % [BotEvening.NAMES[i], ProjectSettings.globalize_path(_log(i))])
		else:
			results.append(result)
	if results.size() < _players:
		return
	for i in range(1, _players):
		_compare(results[0], results[i], i)
	_judge_return(results[0], results[LEAVER])
	if _has_late_dropouts():
		_judge_late_dropouts(results)
	_judge_work(results)
	_judge_private(results)
	_report(results)
	_judged = true


func _read_log(i: int) -> void:
	for line in FileAccess.get_file_as_string(_log(i)).split("\n"):
		if line.contains("ERROR"):
			_problems.append("%s logged: %s" % [BotEvening.NAMES[i], line.strip_edges()])


func _compare(host: Dictionary, player: Dictionary, i: int) -> void:
	var who: String = BotEvening.NAMES[i]
	if player.names.any(func(name): return name != who):
		_problems.append("%s was called %s" % [who, player.names])
	if player.looks != host.looks:
		_problems.append("%s sees other looks" % who)
	for key in host.view:
		if player.view.get(key) != host.view[key]:
			_problems.append("%s has a different %s" % [who, key])
	if player.view.size() != host.view.size():
		_problems.append("%s has extra things in view" % who)
	if i != LEAVER and player.events != host.events:
		_problems.append("%s missed events" % who)
	if player.accepted == 0:
		_problems.append("%s never did anything" % who)


func _judge_return(host: Dictionary, leaver: Dictionary) -> void:
	if leaver.names.size() != 2:
		_problems.append("%s didn't come back" % leaver.names)
		return
	var away: float = leaver.back_at - leaver.left_at
	var noticed: float = host.dropped_at - leaver.left_at if host.dropped_at > 0.0 else INF
	print("%s was away %.1f s. The host %s." % [
		leaver.names[0], away, "never noticed" if noticed == INF else "dropped them after %.1f s" % noticed])
	if away > QUIET_LIMITS[1] and (noticed < QUIET_LIMITS[0] or noticed > QUIET_LIMITS[1]):
		_problems.append("a dropout should be noticed after about 8 s")
	if away < QUIET_LIMITS[0] and noticed != INF:
		_problems.append("a short dropout should be forgiven")


func _judge_late_dropouts(results: Array[Dictionary]) -> void:
	for i in [PAUSER, ANSWERER]:
		if results[i].names.size() != 2:
			_problems.append("%s didn't come back" % results[i].names)
	for result in results:
		if not result.was_held_up and result != results[PAUSER]:
			_problems.append("%s never saw the pause wait for someone" % result.names)
	if results[ANSWERER].asked.slice(-2) != ["", ""]:
		_problems.append("whoever came back after answering wasn't told it's in: %s" % results[ANSWERER].asked)
	if results[0].finished.back() != "everyone":
		_problems.append("the host last heard that %s had finished" % results[0].finished)
	print("The pause waited for %s, and %s came back to 'your answers are in'. The host heard: %s." % [results[PAUSER].names[0], results[ANSWERER].names[0], results[0].finished])


func _judge_work(results: Array[Dictionary]) -> void:
	var done := {}
	for result in results:
		for action in result.done:
			done[action] = done.get(action, 0) + result.done[action]
	print("Done by everyone together: %s" % done)
	for action in MUST_HAPPEN:
		if not done.has(action):
			_problems.append("nobody managed to %s" % action)
	var heard := results.filter(func(r): return r.news != "").size()
	if heard != 1:
		_problems.append("%d people heard the radio news, not 1" % heard)


func _judge_private(results: Array[Dictionary]) -> void:
	var host := results[0]
	if host.practice_plates == 0:
		_problems.append("nobody served a plate in practice")
	# Everyone but the leaver says yes, which isn't enough with two.
	for result in results:
		if result.votes != [_players > 2]:
			_problems.append("%s heard the vote end as %s" % [result.names, result.votes])
		if result.asked.filter(func(what): return what != "") != ["another_day", "questions"] or result.asked.back() != "":
			_problems.append("%s was asked %s" % [result.names, result.asked])
		if result.private_words_heard > 0:
			_problems.append("%s was sent someone's answers" % result.names)
	var answers: Array = host.log.filter(func(line): return line.type == "answers")
	if answers.size() != _players or answers.filter(func(line): return line.owner).size() != 1:
		_problems.append("the log has %d answers" % answers.size())
	var logged: int = host.log.filter(func(line): return line.type == "did").size()
	var accepted: int = results.reduce(func(sum, r): return sum + r.done.values().reduce(func(a, b): return a + b, 0), 0)
	if logged < accepted or not host.log.any(func(line): return line.type == "served"):
		_problems.append("the log has %d actions of at least %d" % [logged, accepted])
	if not host.page.contains("1 day finished") or not host.page.contains(BotEvening.NAMES[_players - 1]):
		_problems.append("the report is wrong:\n" + host.page)
	print("Practice: %d plates. Logged %d actions, %d plates, %d answers." % [
		host.practice_plates, logged, host.log.filter(func(line): return line.type == "served").size(), answers.size()])


func _report(results: Array[Dictionary]) -> void:
	var host := results[0]
	print("Day 1: $%d. Accepted %s, refused %s." % [
		host.view.last_night.takings, results.map(func(r): return r.accepted), results.map(func(r): return r.refused)])
	for who in [0, _players - 1]:
		print("%s sent, over %d s:" % ["The host" if who == 0 else "A player", results[who].seconds])
		for kind in results[who].sent:
			var tally: Dictionary = results[who].sent[kind]
			print("  %-8s %6.1f a second, %5d bytes on average, %5d at most" % [
				kind, tally.count / results[who].seconds, tally.bytes / tally.count, tally.biggest])
		var upload: Array = results[who].upload
		print("  upload: %.0f kbit/s on average, %.0f in the busiest second" % [
			upload.reduce(func(a, b): return a + b, 0) * 8.0 / 1000.0 / upload.size(), upload.max() * 8.0 / 1000.0])
	var biggest: int = host.sent.view.biggest
	print("Largest view: %d bytes" % biggest)
	if biggest >= MOST_VIEW_BYTES:
		_problems.append("the view should stay under %d bytes" % MOST_VIEW_BYTES)
