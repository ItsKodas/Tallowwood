extends SceneTree

# The whole suite, quicker: tests/run.gd several times at once, each on its share of the test files, then the
# speed tests on their own once the rest are done, so nothing else on the PC slows them.
#
#   godot_console --headless --path . -s tests/all.gd
#   godot_console --headless --path . -s tests/all.gd -- --shards=4 --no-speed
#
# Options after "--":
#   --shards=N   how many at once (half the PC's cores to start with)
#   --no-speed   leave the speed tests out
#   a folder     another folder of tests
#
# Each one gets its own user folder, through APPDATA, so their saves and settings never meet. How long each file took
# is kept between runs, so the next run shares the files out evenly.

const TEST_DIR := "res://tests"
const RUNNER := "res://tests/run.gd"
# A file never timed yet counts as this long, in milliseconds.
const UNTIMED_MS := 5000
const PROGRESS_EVERY_MS := 30000


class Shard:
	var files: Array[String] = []
	var planned_ms := 0
	var pid := -1
	var out := ""
	var out_part := PackedByteArray()
	var err_part := PackedByteArray()
	var err := ""
	var err_line := ""
	var is_in_failure := false
	var home := ""
	# Each pipe is read on a thread of its own, so a test that says a lot never waits for room in its pipe.
	var _lock := Mutex.new()
	var _out_bytes := PackedByteArray()
	var _err_bytes := PackedByteArray()
	var _threads: Array[Thread] = []

	func listen(stdio: FileAccess, stderr: FileAccess) -> void:
		for pipe in [stdio, stderr]:
			var thread := Thread.new()
			thread.start(_pump.bind(pipe, pipe == stderr))
			_threads.append(thread)

	func _pump(pipe: FileAccess, is_err: bool) -> void:
		while true:
			var piece := pipe.get_buffer(4096)
			if piece.is_empty():
				if pipe.get_error() != OK:
					return
				OS.delay_msec(5)
				continue
			_lock.lock()
			if is_err:
				_err_bytes.append_array(piece)
			else:
				_out_bytes.append_array(piece)
			_lock.unlock()

	# What the pipes have brought since last time: [out, err].
	func take() -> Array:
		_lock.lock()
		var taken := [_out_bytes, _err_bytes]
		_out_bytes = PackedByteArray()
		_err_bytes = PackedByteArray()
		_lock.unlock()
		return taken

	func stop_listening() -> void:
		for thread in _threads:
			thread.wait_to_finish()
		_threads.clear()
	var is_done := false
	var exit_code := 0


var _work_dir := ""
var _timings := {}
var _new_timings := {}
# A part of a file, "<file>#1/3", and how long it's thought to take.
var _part_ms := {}
var _failed := 0
var _passed := 0


func _initialize() -> void:
	var shards := maxi(1, OS.get_processor_count() / 2)
	var is_speed := true
	var test_dir := TEST_DIR
	for extra in OS.get_cmdline_user_args():
		if extra.begins_with("--shards="):
			shards = maxi(1, int(extra.trim_prefix("--shards=")))
		elif extra == "--no-speed":
			is_speed = false
		else:
			test_dir = extra
	_work_dir = _make_work_dir()
	_timings = _load_timings()
	var began := Time.get_ticks_msec()
	var files := _test_files(test_dir)
	if files.is_empty():
		printerr("FAIL no test files found in %s" % test_dir)
		quit(1)
		return
	var groups := _share_out(files, mini(shards, files.size()))
	print("%d test files in %d at once" % [files.size(), groups.size()])
	await _run_all(groups, ["--speed=skip", "--times"], true, 0)
	if is_speed:
		# Each run names the files whose speed tests it left out.
		var speed_files: Array[String] = []
		for shard: Shard in groups:
			for line in shard.out.split("\n"):
				var speed_file := line.strip_edges().trim_prefix("SPEED ")
				if line.begins_with("SPEED ") and not speed_file in speed_files:
					speed_files.append(speed_file)
		speed_files.sort()
		if not speed_files.is_empty():
			print("Speed tests, on their own: %d files" % speed_files.size())
			var alone := Shard.new()
			alone.files = speed_files
			await _run_all([alone], ["--speed=only"], false, groups.size(), "speed")
	_save_timings()
	var seconds := (Time.get_ticks_msec() - began) / 1000
	print("%d passed, %d failed, in %d min %02d s" % [_passed, _failed, seconds / 60, seconds % 60])
	quit(1 if _failed > 0 else 0)


# Out of the way of everything else, and of other worktrees' runs: one folder per project.
func _make_work_dir() -> String:
	var temp := OS.get_environment("TEMP")
	if temp == "":
		temp = OS.get_user_data_dir()
	var project := ProjectSettings.globalize_path("res://")
	var dir := "%s/tallowwood-tests/%s" % [temp.replace("\\", "/"), project.md5_text().substr(0, 10)]
	DirAccess.make_dir_recursive_absolute(dir)
	return dir


func _test_files(test_dir: String) -> Array[String]:
	var found: Array[String] = []
	for name in DirAccess.get_files_at(test_dir):
		if name.begins_with("test_") and name.ends_with(".gd"):
			found.append("%s/%s" % [test_dir, name])
	found.sort()
	return found


# The longest first, each to whichever share is shortest so far. A file longer than a fair share is split in parts,
# so no one run is left with far more than the others.
func _share_out(files: Array[String], count: int) -> Array:
	var groups := []
	for i in count:
		groups.append(Shard.new())
	var total := 0
	for path in files:
		total += _length_of(path)
	var fair := maxi(1, total / count)
	var by_length: Array[String] = []
	for path in files:
		var parts := mini(count, ceili(float(_length_of(path)) / fair))
		if parts <= 1:
			by_length.append(path)
			continue
		for part in parts:
			var piece := "%s#%d/%d" % [path, part, parts]
			_part_ms[piece] = _length_of(path) / parts
			by_length.append(piece)
	by_length.sort_custom(func(a, b): return _length_of(a) > _length_of(b))
	for path in by_length:
		var shortest: Shard = groups[0]
		for group: Shard in groups:
			if group.planned_ms < shortest.planned_ms:
				shortest = group
		shortest.files.append(path)
		shortest.planned_ms += _length_of(path)
	return groups


func _length_of(path: String) -> int:
	if _part_ms.has(path):
		return _part_ms[path]
	return int(_timings.get(path, UNTIMED_MS))


# The first is numbered from, for ports; the folder name, when there's one, is for a run on its own.
func _run_all(groups: Array, options: Array, is_counted: bool, first: int, folder := "") -> void:
	var total := 0
	for i in groups.size():
		var shard: Shard = groups[i]
		total += shard.files.size()
		_start(shard, first + i, folder if folder != "" else "shard_%d" % (first + i), options)
	var last_note := Time.get_ticks_msec()
	while groups.any(func(shard: Shard): return not shard.is_done):
		for shard: Shard in groups:
			_read(shard)
		if is_counted and Time.get_ticks_msec() - last_note >= PROGRESS_EVERY_MS:
			last_note = Time.get_ticks_msec()
			var done := 0
			for shard: Shard in groups:
				done += shard.out.count("\nTIME ") + (1 if shard.out.begins_with("TIME ") else 0)
			print("  %d of %d files done" % [done, total])
		await process_frame
		OS.delay_msec(20)
	for shard: Shard in groups:
		_finish(shard)


func _start(shard: Shard, index: int, folder: String, options: Array) -> void:
	var home := "%s/%s" % [_work_dir, folder]
	shard.home = home
	DirAccess.make_dir_recursive_absolute(home)
	var list := "%s/files.txt" % home
	var file := FileAccess.open(list, FileAccess.WRITE)
	file.store_string("\n".join(shard.files))
	file.close()
	# Started processes take these with them: their own user folder, and their own block of ports.
	OS.set_environment("APPDATA", home)
	OS.set_environment("TALLOWWOOD_TEST_SHARD", str(index))
	OS.set_environment("TALLOWWOOD_TEST_RUN", str(OS.get_process_id()))
	var args := ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", RUNNER, "--", "@" + list]
	args.append_array(options)
	var started := OS.execute_with_pipe(OS.get_executable_path(), PackedStringArray(args), true)
	if started.is_empty():
		shard.is_done = true
		shard.exit_code = -1
		return
	shard.pid = started.pid
	shard.listen(started.stdio, started.stderr)


func _read(shard: Shard) -> void:
	if shard.is_done:
		return
	var is_running := OS.is_process_running(shard.pid)
	if not is_running:
		shard.stop_listening()
	var taken := shard.take()
	shard.out_part.append_array(taken[0])
	shard.err_part.append_array(taken[1])
	shard.out += _whole_lines(shard, false, not is_running)
	_show_errors(shard, _whole_lines(shard, true, not is_running))
	if not is_running:
		_show_errors(shard, "\n")
		shard.exit_code = OS.get_process_exit_code(shard.pid)
		shard.is_done = true


# Up to the last line break, so a letter that came in two pieces is read whole; all of it once the run is over.
func _whole_lines(shard: Shard, is_err: bool, is_all: bool) -> String:
	var bytes: PackedByteArray = shard.err_part if is_err else shard.out_part
	var end := bytes.size() if is_all else bytes.rfind(10) + 1
	if end <= 0:
		return ""
	var text := bytes.slice(0, end).get_string_from_utf8()
	if is_err:
		shard.err_part = bytes.slice(end)
	else:
		shard.out_part = bytes.slice(end)
	return text


# Failures come out as they happen, whole lines at a time. The engine's own notes as it closes, about what it
# hadn't freed, go only to the log.
func _show_errors(shard: Shard, text: String) -> void:
	if text == "":
		return
	shard.err += text
	var lines := (shard.err_line + text).split("\n")
	shard.err_line = lines[lines.size() - 1]
	for i in lines.size() - 1:
		var line := lines[i].trim_suffix("\r")
		if line.begins_with("FAIL "):
			shard.is_in_failure = true
		elif not line.begins_with("  ") or line.begins_with("   at:"):
			shard.is_in_failure = false
		if shard.is_in_failure:
			printerr(line)


func _finish(shard: Shard) -> void:
	if shard.home != "":
		var log := FileAccess.open("%s/log.txt" % shard.home, FileAccess.WRITE)
		if log != null:
			log.store_string(shard.out + "\n" + shard.err)
			log.close()
	var summary := RegEx.create_from_string("(\\d+) passed, (\\d+) failed").search(shard.out)
	for line in shard.out.split("\n"):
		if line.begins_with("TIME "):
			var parts := line.strip_edges().split(" ")
			if parts.size() == 3:
				var path := parts[1].get_slice("#", 0)
				_new_timings[path] = int(_new_timings.get(path, 0)) + int(parts[2])
	if summary == null:
		# What it timed is short of the truth, so the next run goes by the time before.
		for piece in shard.files:
			if not shard.out.contains("TIME %s " % piece):
				_new_timings.erase(piece.get_slice("#", 0))
		_failed += 1
		var tail := shard.out.right(1500)
		var unfinished := shard.files.filter(func(path): return not shard.out.contains("TIME %s " % path))
		var during: String = unfinished[0] if not unfinished.is_empty() else "the end"
		printerr("FAIL a run stopped without finishing (exit %d) during %s; %d of its files never finished. Its log: %s/log.txt. The last it said:\n%s" % [
			shard.exit_code, during, unfinished.size(), shard.home, tail])
		return
	_passed += int(summary.get_string(1))
	_failed += int(summary.get_string(2))
	if shard.exit_code != 0 and int(summary.get_string(2)) == 0:
		_failed += 1
		printerr("FAIL a run passed everything, then stopped with exit %d. Its log: %s/log.txt" % [shard.exit_code, shard.home])


# One timings file for every worktree, since a test file is called the same in each, and most worktrees run the
# whole suite only once.
func _timings_file() -> String:
	return "%s/timings.json" % _work_dir.get_base_dir()


func _load_timings() -> Dictionary:
	var text := FileAccess.get_file_as_string(_timings_file())
	var parsed = JSON.parse_string(text) if text != "" else null
	return parsed if parsed is Dictionary else {}


# Read again first, in case another worktree's run saved since, and written whole before it takes the old one's place.
func _save_timings() -> void:
	var timings := _load_timings()
	timings.merge(_new_timings, true)
	var part := "%s.%d" % [_timings_file(), OS.get_process_id()]
	var file := FileAccess.open(part, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(timings, "\t", true))
	file.close()
	DirAccess.rename_absolute(part, _timings_file())
