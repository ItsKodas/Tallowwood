const FOLDER := "user://test_saves/"


func _init() -> void:
	clear(FOLDER)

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
	t.expect_error("buff.size()")
	var token := Saves.token(FOLDER)
	t.ok(Saves.is_token(token), "a token")
	t.eq(Saves.token(FOLDER), token, "kept")

func test_what_counts_as_a_token(t):
	t.ok(Saves.is_token("0123456789abcdef0123456789abcdef"), "32 hex letters")
	for nonsense in ["", "Sam", null, 5, "0123456789abcdef0123456789abcde", "0123456789abcdef0123456789abcdeg", "0123456789abcdef0123456789abcdef0"]:
		t.ok(not Saves.is_token(nonsense), "%s" % [nonsense])
