extends SceneTree

const TEST_DIR := "res://tests"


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


var _catcher := ErrorCatcher.new()
var _passed := 0
var _failed := 0


func _initialize() -> void:
	OS.add_logger(_catcher)
	var files := _test_files()
	if files.is_empty():
		_fail("no test files found in %s" % TEST_DIR)
	for path in files:
		await _run_file(path)
	OS.remove_logger(_catcher)
	print("%d passed, %d failed" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _test_files() -> Array[String]:
	var found: Array[String] = []
	for name in DirAccess.get_files_at(TEST_DIR):
		if name.begins_with("test_") and name.ends_with(".gd"):
			found.append("%s/%s" % [TEST_DIR, name])
	found.sort()
	return found


func _run_file(path: String) -> void:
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
	for method in script.get_script_method_list():
		if method.name.begins_with("test_"):
			names.append(method.name)
	names.sort()
	if names.is_empty():
		_fail("%s: no tests found" % path)
	for test_name in names:
		await _run_test(path, script, test_name)


func _run_test(path: String, script: GDScript, test_name: String) -> void:
	var label := "%s::%s" % [path, test_name]
	var checker := Checker.new()
	var instance = script.new()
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
