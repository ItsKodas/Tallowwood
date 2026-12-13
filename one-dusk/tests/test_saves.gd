# Each test run has its own, so two runs on one PC don't trip over each other.
static var FOLDER := "user://test_saves_%d/" % OS.get_process_id()


func _init() -> void:
	clear(FOLDER)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		clear(FOLDER)
		DirAccess.remove_absolute(FOLDER)

static func clear(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(folder)
	for file in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder + file)

func test_writes_and_reads(t):
	t.eq(Saves.write(FOLDER + "a.save", {"day": 2}), OK, "write")
	t.eq(Saves.write(FOLDER + "a.save", {"day": 3}), OK, "write over it")
	t.eq(Saves.read(FOLDER + "a.save"), {"day": 3}, "read")
	t.eq(DirAccess.get_files_at(FOLDER), PackedStringArray(["a.save"]), "no leftovers")
	t.eq(Saves.read(FOLDER + "missing.save"), {}, "missing")

func test_a_crash_while_saving_keeps_the_last_good_one(t):
	Saves.write(FOLDER + "a.save", {"day": 2})
	FileAccess.open(FOLDER + "a.save.new", FileAccess.WRITE).store_string("half a fi")
	t.eq(Saves.read(FOLDER + "a.save"), {"day": 2}, "crashed while writing")
	Saves.write(FOLDER + "b.save", {"day": 3})
	DirAccess.rename_absolute(FOLDER + "b.save", FOLDER + "b.save.new")
	t.eq(Saves.read(FOLDER + "b.save"), {"day": 3}, "crashed while swapping files")

func test_a_cut_off_file_never_replaces_a_good_one(t):
	Saves.write(FOLDER + "a.save", {"day": 2, "long": "x".repeat(1000)})
	var whole := FileAccess.get_file_as_bytes(FOLDER + "a.save")
	for length in [0, 3, 4, 500, whole.size() - 1]:
		var file := FileAccess.open(FOLDER + "a.save.new", FileAccess.WRITE)
		file.store_buffer(whole.slice(0, length))
		file.close()
		t.eq(Saves.swap_in(FOLDER + "a.save"), ERR_FILE_CORRUPT, "%d bytes" % length)
		t.eq(Saves.read(FOLDER + "a.save").get("day"), 2, "the good one is still there")
		t.eq(Saves.read(FOLDER + "nothing.save"), {}, "nothing there")

func test_a_failed_save_says_so_and_keeps_the_good_one(t):
	Saves.write(FOLDER + "a.save", {"day": 2})
	DirAccess.make_dir_absolute(FOLDER + "a.save.new")
	t.ok(Saves.write(FOLDER + "a.save", {"day": 3}) != OK, "can't write")
	t.eq(Saves.read(FOLDER + "a.save"), {"day": 2}, "still there")
	DirAccess.remove_absolute(FOLDER + "a.save.new")

func test_a_failed_save_after_a_crashed_swap_loses_nothing(t):
	Saves.write(FOLDER + "a.save", {"day": 2})
	DirAccess.rename_absolute(FOLDER + "a.save", FOLDER + "a.save.new")
	Saves.keep_only_copy(FOLDER + "a.save")
	FileAccess.open(FOLDER + "a.save.new", FileAccess.WRITE).store_string("half a fi")
	t.eq(Saves.read(FOLDER + "a.save"), {"day": 2}, "still there")

func test_setting_aside(t):
	for ending in ["", ".new"]:
		Saves.write(FOLDER + "a.save", {"day": 2})
		if ending != "":
			DirAccess.rename_absolute(FOLDER + "a.save", FOLDER + "a.save" + ending)
		t.eq(Saves.set_aside(FOLDER + "a.save"), OK, "set aside" + ending)
		t.eq(Saves.read(FOLDER + "a.save"), {}, "not offered any more" + ending)
		t.eq(Saves.read(FOLDER + "a.save.old"), {"day": 2}, "but not lost" + ending)
	t.eq(Saves.set_aside(FOLDER + "b.save"), OK, "nothing to set aside")

func test_setting_aside_a_cut_off_file_keeps_the_good_old_one(t):
	Saves.write(FOLDER + "a.save", {"day": 2})
	Saves.set_aside(FOLDER + "a.save")
	FileAccess.open(FOLDER + "a.save.new", FileAccess.WRITE).store_string("half a fi")
	t.eq(Saves.set_aside(FOLDER + "a.save"), OK, "set aside")
	t.eq(Saves.read(FOLDER + "a.save.old"), {"day": 2}, "the good one is still there")
	t.ok(not FileAccess.file_exists(FOLDER + "a.save.new"), "the cut-off one is gone")

func test_objects_are_never_loaded(t):
	var file := FileAccess.open(FOLDER + "a.save", FileAccess.WRITE)
	file.store_var({"day": RefCounted.new()}, true)
	file.close()
	for error in ["p_allow_objects", "Error when trying to decode Variant", "Error when trying to encode Variant"]:
		t.expect_error(error)
	t.eq(Saves.read(FOLDER + "a.save"), {}, "refused")

func test_token_is_random_and_kept(t):
	var token := Saves.token(FOLDER)
	t.ok(Saves.is_token(token), "a token")
	t.eq(Saves.token(FOLDER), token, "kept")
	clear(FOLDER)
	t.ok(Saves.token(FOLDER) != token, "a new one each time")

func test_a_damaged_token_is_replaced(t):
	FileAccess.open(FOLDER + Saves.TOKEN_FILE, FileAccess.WRITE).store_string("oops")
	var token := Saves.token(FOLDER)
	t.ok(Saves.is_token(token), "a token")
	t.eq(Saves.token(FOLDER), token, "kept")

func test_what_counts_as_a_token(t):
	t.ok(Saves.is_token("0123456789abcdef0123456789abcdef"), "32 hex letters")
	for nonsense in ["", "Sam", null, 5, "0123456789abcdef0123456789abcde", "0123456789abcdef0123456789abcdeg", "0123456789abcdef0123456789abcdef0"]:
		t.ok(not Saves.is_token(nonsense), "%s" % [nonsense])
