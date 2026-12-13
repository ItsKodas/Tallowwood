class_name Saves
extends RefCounted

# Files that survive a crash. Each is written beside the old one, then swapped in.

const TOKEN_FILE := "token"
const TOKEN_BYTES := 16
const NEW := ".new"


static func write(path: String, what: Dictionary) -> Error:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path + NEW, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_var(what)
	var error := file.get_error()
	file.close()
	return error if error != OK else DirAccess.rename_absolute(path + NEW, path)


# {} if there's nothing usable. Windows removes the old file before the swap, so a crash right then
# leaves only the new one, which is complete.
static func read(path: String) -> Dictionary:
	var whole := path if FileAccess.file_exists(path) else path + NEW
	if not FileAccess.file_exists(whole):
		return {}
	var file := FileAccess.open(whole, FileAccess.READ)
	if file == null or file.get_length() == 0:
		return {}
	var what: Variant = file.get_var()
	return what if typeof(what) == TYPE_DICTIONARY else {}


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
