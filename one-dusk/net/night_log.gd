class_name NightLog
extends RefCounted

# What happened this evening, for the owner to read afterwards. One line of JSON at a time, each on disk before the
# next, so a crash breaks the last line at most. Only the host has one. Practice is never written down.

const NAME := "one_dusk_"
const ENDING := ".jsonl"
const PLAYING := ["prep", "dusk"]
# What's worth knowing about an action. Anything else a player sent along is left out.
const DETAILS := ["bed", "spot", "style", "pot", "on", "logs", "label", "log", "dishes", "item", "dish", "splash", "line", "square", "what", "cell"]

var path := ""

var _earlier_path := ""
var _file: FileAccess = null
var _unwritten: Array[String] = []
var _has_warned := false
var _day := 0
var _now := 0.0
# By player, for those here while a day is being played, in state.now: since they last did something, and since they came.
var _since := {}
var _came := {}
# By player: seconds they were here today.
var _here := {}


# For an evening that's carried on, earlier_name is its file so far. The days before this one are copied into a new file,
# so each file holds an evening as it was played in the end.
func _init(folder: String, earlier_name := "") -> void:
	path = _unused_path(folder)
	if earlier_name.begins_with(NAME) and earlier_name.ends_with(ENDING) and earlier_name.is_valid_filename():
		_earlier_path = folder + earlier_name


# owner is whoever is hosting.
func begin(state: Dictionary, owner: String, version: String) -> void:
	_day = state.day
	var earlier: Array = NightReport.read(_earlier_path).lines if _earlier_path != "" else []
	for line in earlier:
		if _still_happened(line, state.day):
			_unwritten.append(JSON.stringify(line, "", false))
	var badges := {}
	for player in state.players:
		badges[player] = state.players[player].badge
	_add("started" if state.day == 1 and _unwritten.is_empty() else "carried_on", {
		"date": Time.get_date_string_from_system(), "evening": state.evening, "players": badges, "owner": owner, "version": version,
	})


# Call this after every bit of time that passes.
func watch(state: Dictionary) -> void:
	_now = state.now
	var is_playing: bool = state.phase in PLAYING and state.day == _day
	for player in _since.keys():
		if not is_playing or not state.players[player].connected:
			_stop_counting(player)
			if is_playing:
				_add("left", {"player": player})
	if state.day != _day:
		_finish_day(state.last_night)
		_day = state.day
	if not state.phase in PLAYING:
		return
	for player in state.players:
		if state.players[player].connected and not _since.has(player):
			if _here.has(player):
				_add("back", {"player": player})
			_since[player] = _now
			_came[player] = _now


# Call this straight after the world says yes.
func note_action(player: String, action: String, args: Dictionary, state: Dictionary) -> void:
	watch(state)
	_note_idle(player)
	var details := {}
	for name in DETAILS:
		if args.has(name):
			details[name] = args[name] if args[name] is String else str(args[name])
	var moment := {"player": player, "phase": state.phase, "clock": snappedf(state.clock, 0.1)}
	_add("did", moment.merged({"action": action, "with": details}))
	if action == "serve":
		_add("served", moment.merged(state.tonight.plates.back()))


# Counts only, so even this file doesn't say who wanted what. The owner's own is separate: "yes", "no" or "".
func note_vote(others_yes: int, others_no: int, owner_said: String, another_day: bool, state: Dictionary) -> void:
	_day = state.day
	_add("vote", {"others_yes": others_yes, "others_no": others_no, "owner_said": owner_said, "another_day": another_day})


func note_answers(player: String, answers: Dictionary, is_owner: bool, state: Dictionary) -> void:
	_day = state.day
	_add("answers", answers.merged({"player": player, "owner": is_owner}))


# False while something is waiting for a file that won't take it.
func is_writing() -> bool:
	return _unwritten.is_empty()


func try_again() -> void:
	_write()


func close() -> void:
	for player in _since.keys():
		_stop_counting(player)
	_write()
	_file = null


# The same page as a text file beside the log, for opening. Gives its path, or "" if it couldn't be written.
static func write_report(file_path: String) -> String:
	var beside := file_path.trim_suffix(ENDING) + ".txt"
	var file := FileAccess.open(beside, FileAccess.WRITE)
	if file == null:
		return ""
	file.store_string(report(file_path))
	return beside


# One page for the owner, from the file at this path.
static func report(file_path: String) -> String:
	return NightReport.page(file_path)


# The whole rule: half a minute or more between two accepted actions is all idle, whatever they were doing with their feet.
static func idle_seconds(gap: float) -> float:
	return gap if gap >= Tuning.IDLE_SECONDS - Tuning.TOLERANCE else 0.0


func _note_idle(player: String) -> void:
	if not _since.has(player):
		return
	var seconds := idle_seconds(_now - _since[player])
	_since[player] = _now
	if seconds > 0.0:
		_add("idle", {"player": player, "seconds": snappedf(seconds, 0.1)})


func _stop_counting(player: String) -> void:
	_note_idle(player)
	_here[player] = _here.get(player, 0.0) + _now - _came[player]
	_since.erase(player)
	_came.erase(player)


func _finish_day(results: Dictionary) -> void:
	var here := {}
	for player in _here:
		here[player] = snappedf(_here[player], 0.1)
	_add("day", {
		"here": here, "takings": results.takings, "patches": results.patches.size(), "hungry": results.left_hungry.size(),
		"drove_on": results.drove_on.reduce(func(sum, vehicle): return sum + vehicle.diners, 0),
	})
	_here = {}


# Anything from the day that's starting again never happened. The vote and the answers are the exception: they come
# in the pause after a day, which is already the next one's, and someone who answered may not be back.
static func _still_happened(line: Dictionary, day: int) -> bool:
	match line.type:
		"started":
			return true
		"vote", "answers":
			return line.day <= day
	return line.day < day


func _add(type: String, what: Dictionary) -> void:
	var line := {"type": type, "day": _day, "at": Time.get_time_string_from_system()}
	_unwritten.append(JSON.stringify(line.merged(what), "", false))
	_write()


# Anything that can't be written waits for the next try. The evening goes on either way.
func _write() -> void:
	if _unwritten.is_empty():
		return
	if _file == null:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
		_file = FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if _file == null:
		if not _has_warned:
			push_warning("Can't write the evening's log yet: %s" % error_string(FileAccess.get_open_error()))
		_has_warned = true
		return
	_file.seek_end()
	var start := _file.get_position()
	var is_stored := _unwritten.all(_file.store_line)
	var end := _file.get_position()
	_file.flush()
	if is_stored and _is_on_disk(end):
		_unwritten.clear()
		return
	# Nothing half-written stays, so next time all of it can go in again.
	_file.resize(start)
	_file = null


# A full disk only shows once it's looked at afresh.
func _is_on_disk(bytes: int) -> bool:
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_length() >= bytes


static func _unused_path(folder: String) -> String:
	var stem := folder + NAME + Time.get_date_string_from_system()
	var number := 1
	var found := stem + ENDING
	while FileAccess.file_exists(found):
		number += 1
		found = "%s_%d%s" % [stem, number, ENDING]
	return found
