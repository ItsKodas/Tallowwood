class_name Saves
extends RefCounted

# Files that survive a crash. Each is written beside the old one, then swapped in.

const TOKEN_FILE := "token"
const TOKEN_BYTES := 16
const NEW := ".new"
const OLD := ".old"
const LENGTH_BYTES := 4


static func write(path: String, what: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	keep_only_copy(path)
	var file := FileAccess.open(path + NEW, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var is_stored := file.store_var(what)
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or not is_stored:
		return error if error != OK else ERR_FILE_CANT_WRITE
	return swap_in(path)


# Only a whole new file may replace the old one.
static func swap_in(path: String) -> Error:
	return DirAccess.rename_absolute(path + NEW, path) if _is_whole(path + NEW) else ERR_FILE_CORRUPT


# Windows removes the old file before the swap, so a crash right then leaves only the new one.
# Give it its proper name before anything writes over it.
static func keep_only_copy(path: String) -> void:
	if not FileAccess.file_exists(path):
		swap_in(path)


# {} if there's nothing usable.
static func read(path: String) -> Dictionary:
	var whole := path if FileAccess.file_exists(path) else path + NEW
	if not _is_whole(whole):
		return {}
	var what: Variant = FileAccess.open(whole, FileAccess.READ).get_var()
	return what if typeof(what) == TYPE_DICTIONARY else {}


# Whether or not it can be read.
static func is_there(path: String) -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + NEW)


# Keeps a file but stops offering it.
static func set_aside(path: String) -> Error:
	keep_only_copy(path)
	var error := OK
	if FileAccess.file_exists(path + NEW):
		error = DirAccess.remove_absolute(path + NEW)
	if error == OK and FileAccess.file_exists(path):
		error = DirAccess.rename_absolute(path, path + OLD)
	return error


# store_var writes how long the rest is, then the rest.
static func _is_whole(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	return file != null and file.get_length() > LENGTH_BYTES and file.get_32() == file.get_length() - LENGTH_BYTES


# This PC's secret, made once. It's how the host knows someone who comes back.
static func token(folder: String) -> String:
	var saved: Variant = read(folder + TOKEN_FILE).get("token")
	if is_token(saved):
		return saved
	var new_token := Crypto.new().generate_random_bytes(TOKEN_BYTES).hex_encode()
	var error := write(folder + TOKEN_FILE, {"token": new_token})
	if error != OK:
		push_warning("Couldn't save this PC's token: %s" % error_string(error))
	return new_token


static func is_token(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and value.length() == TOKEN_BYTES * 2 and value.is_valid_hex_number()
