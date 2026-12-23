extends SceneTree

# Optional extras after "--": another folder of tests, one file, or "@" and a file listing test files one to a
# line; then another time limit in seconds. Options anywhere among them:
#   --speed=skip   leave out the speed tests      --speed=only   run nothing else
# A line of the list can be part of a file, as "<file>#1/3": every third test, from the second (0 is the first).
#   --times        print how long each file took, as "TIME <file> <ms>", and each file whose speed tests were
#                  left out, as "SPEED <file>"
# The whole suite is quicker through tests/all.gd, which runs this several times at once.
const TEST_DIR := "res://tests"
const TIME_LIMIT_SECONDS := 900
const TEST_UI_SIZE := "user://test_ui_size.cfg"
const TEST_ALL_VOLUME := "user://test_all.json"
const TEST_KEYS := "user://test_keys.cfg"
# A speed test times something and fails when it's slow, so it only means much on a PC with little else to do.
# Name one so: test_..._is_quick, test_..._are_quick, test_..._is_cheap or test_..._are_cheap. Any other test that
# keeps to the clock goes in its file's list: const RUN_ALONE := ["test_..."].
const SPEED_TEST := "^test_\\w*_(is|are)_(quick|cheap)"


class ErrorCatcher extends Logger:
	var messages: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_lock.lock()
		messages.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
		_lock.unlock()

	func take() -> Array[String]:
		_lock.lock()
		var taken := messages.duplicate()
		messages.clear()
		_lock.unlock()
		return taken


class Checker:
	var checks := 0
	var failures: Array[String] = []
	var _expected: Array[String] = []

	# Only for errors the engine logs by itself. Every one must turn up.
	func expect_error(text: String) -> void:
		_expected.append(text)

	func unexpected(errors: Array[String]) -> Array[String]:
		for text in _expected:
			if not errors.any(func(e): return e.contains(text)):
				failures.append("expected an error about: %s" % text)
		return errors.filter(func(e): return not _expected.any(func(text): return e.contains(text)))

	func eq(a, b, note := "") -> void:
		checks += 1
		if typeof(a) != typeof(b) or a != b:
			failures.append("%s: expected %s, got %s" % [note, str(b), str(a)])

	func near(a, b, note := "") -> void:
		checks += 1
		if not _is_number(a) or not _is_number(b):
			failures.append("%s: near needs numbers, got %s and %s" % [note, str(a), str(b)])
		elif not (absf(a - b) <= 0.001):
			failures.append("%s: expected about %s, got %s" % [note, str(b), str(a)])

	func _is_number(value) -> bool:
		return typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT

	func ok(value, note := "") -> void:
		checks += 1
		if not value:
			failures.append("%s: expected true" % note)


# Runs beside the tests, because a test stuck in a loop never gives anything else a turn.
class TimeLimit:
	var _seconds: int
	var _test := "loading"
	var _is_done := false
	var _lock := Mutex.new()
	var _thread := Thread.new()

	func _init(seconds: int) -> void:
		_seconds = seconds
		_thread.start(_watch)

	func now_on(test: String) -> void:
		_lock.lock()
		_test = test
		_lock.unlock()

	func finish() -> void:
		_lock.lock()
		_is_done = true
		_lock.unlock()
		_thread.wait_to_finish()

	func _watch() -> void:
		var stop_at := Time.get_ticks_msec() + _seconds * 1000
		while Time.get_ticks_msec() < stop_at:
			OS.delay_msec(50)
			_lock.lock()
			var is_done := _is_done
			_lock.unlock()
			if is_done:
				return
		_lock.lock()
		var message := "Out of time after %d seconds, during %s" % [_seconds, _test]
		_lock.unlock()
		printerr("FAIL " + message)
		# Nothing gentler gets out of a stuck loop, and OS.kill would exit with 0 on Windows.
		OS.crash(message)


var _catcher := ErrorCatcher.new()
var _time_limit: TimeLimit
var _test_dir := TEST_DIR
var _passed := 0
# The window as the run started: [size, content_scale_size, content_scale_factor, mode].
var _window := []
var _failed := 0
# "all", "skip" or "only": what happens to the speed tests.
var _speed := "all"
var _is_timing := false
var _speed_test := RegEx.create_from_string(SPEED_TEST)


func _initialize() -> void:
	var extras: Array[String] = []
	for extra in OS.get_cmdline_user_args():
		if extra.begins_with("--speed="):
			_speed = extra.trim_prefix("--speed=")
		elif extra == "--times":
			_is_timing = true
		else:
			extras.append(extra)
	if not _speed in ["all", "skip", "only"]:
		_fail("--speed=%s: it's all, skip or only" % _speed)
		quit(1)
		return
	_test_dir = extras[0] if extras.size() > 0 else TEST_DIR
	_time_limit = TimeLimit.new(int(extras[1]) if extras.size() > 1 else TIME_LIMIT_SECONDS)
	OS.add_logger(_catcher)
	# The UI size picked while playing on this PC stays out of the tests: every Main here starts at the usual size.
	UiSize.kept_in = TEST_UI_SIZE
	DirAccess.remove_absolute(TEST_UI_SIZE)
	AllVolume.kept_in = TEST_ALL_VOLUME
	DirAccess.remove_absolute(TEST_ALL_VOLUME)
	Keys.kept_in = TEST_KEYS
	DirAccess.remove_absolute(TEST_KEYS)
	Keys.start()
	_window = [root.size, root.content_scale_size, root.content_scale_factor, root.mode]
	var files := _test_files()
	if files.is_empty():
		_fail("no test files found in %s" % _test_dir)
	for path in files:
		var began := Time.get_ticks_msec()
		await _run_file(path)
		if _is_timing:
			print("TIME %s %d" % [path, Time.get_ticks_msec() - began])
	OS.remove_logger(_catcher)
	_time_limit.finish()
	print("%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _test_files() -> Array[String]:
	var found: Array[String] = []
	# A list of files.
	if _test_dir.begins_with("@"):
		for line in FileAccess.get_file_as_string(_test_dir.substr(1)).split("\n", false):
			if line.strip_edges() != "":
				found.append(line.strip_edges())
		return found
	# One file on its own.
	if _test_dir.ends_with(".gd"):
		found.append(_test_dir)
		return found
	for name in DirAccess.get_files_at(_test_dir):
		if name.begins_with("test_") and name.ends_with(".gd"):
			found.append("%s/%s" % [_test_dir, name])
	found.sort()
	return found


func _run_file(entry: String) -> void:
	var path := entry.get_slice("#", 0)
	var part := 0
	var parts := 1
	if entry.contains("#"):
		part = int(entry.get_slice("#", 1).get_slice("/", 0))
		parts = maxi(1, int(entry.get_slice("#", 1).get_slice("/", 1)))
	# Settings opens on the tab last used, which mustn't carry from one file to the next.
	load("res://view/around/settings_panel.gd").set("last_tab", "Sound")
	_catcher.take()
	var script = load(path)
	var load_errors := _catcher.take()
	if script == null or not script.can_instantiate():
		_fail("%s: could not load%s" % [path, _join(load_errors)])
		return
	if not load_errors.is_empty():
		_fail("%s: errors while loading%s" % [path, _join(load_errors)])
		return
	var names: Array[String] = []
	var all_tests: Array[String] = []
	for method in script.get_script_method_list():
		if method.name.begins_with("test_") and not method.name in all_tests:
			all_tests.append(method.name)
	all_tests.sort()
	var run_alone: Array = script.get_script_constant_map().get("RUN_ALONE", [])
	for name in run_alone:
		if part == 0 and not name in all_tests:
			_fail("%s: RUN_ALONE names %s, which isn't a test here" % [path, name])
	var left_out := 0
	for i in all_tests.size():
		var name := all_tests[i]
		if i % parts != part:
			continue
		var is_speed := _speed_test.search(name) != null or name in run_alone
		if _speed == "all" or (_speed == "only") == is_speed:
			names.append(name)
		else:
			left_out += 1
	names.sort()
	if all_tests.is_empty():
		_fail("%s: no tests found" % path)
	if _is_timing and _speed == "skip" and left_out > 0:
		print("SPEED %s" % path)
	for test_name in names:
		await _run_test(path, script, test_name)


func _run_test(path: String, script: GDScript, test_name: String) -> void:
	var label := "%s::%s" % [path, test_name]
	_time_limit.now_on(label)
	var checker := Checker.new()
	var instance = script.new()
	# What one test leaves behind must not reach the next.
	Iso.turn = 0
	Iso.slope = Iso.SLOPE
	Iso.eighth = 0.0
	# The phone opens where it was last left, so one test's Storage would be the next one's home screen.
	var phone: GDScript = load("res://view/panels/phone/phone_panel.gd")
	phone.set("last_app", phone.get("HOME"))
	phone.set("last_page", null)
	root.mode = _window[3]
	root.size = _window[0]
	root.content_scale_size = _window[1]
	root.content_scale_factor = _window[2]
	root.get_node("Session").wants_pause = false
	_catcher.take()
	await instance.call(test_name, checker)
	var errors := checker.unexpected(_catcher.take())
	if not errors.is_empty():
		_fail("%s: script error%s" % [label, _join(errors)])
	elif checker.checks == 0:
		_fail("%s: checked nothing" % label)
	elif not checker.failures.is_empty():
		_fail("%s:\n  %s" % [label, "\n  ".join(checker.failures)])
	else:
		_passed += 1


func _fail(message: String) -> void:
	_failed += 1
	printerr("FAIL " + message)


func _join(messages: Array[String]) -> String:
	return "" if messages.is_empty() else "\n  " + "\n  ".join(messages)
