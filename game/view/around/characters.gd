class_name Characters
extends RefCounted

# Who this PC plays as: up to six characters, each with a secret of their own, in one file in Session.folder.
# The first keeps this PC's old token, so every old save and friend's game still knows them.

const FILE := "characters"
const OLD := ".old"
const ASIDE := "_unopened"
const MOST := 6
const FORMAT := 1

# Who is played as in a file made by a newer version, which can't be written: folder -> id. Until the game closes.
static var _played_in_memory := {}
# Folders whose characters were lost, until the Characters screen has said so: folder -> true. Until the game closes.
static var _lost := {}


# {characters, playing, retired, is_newer, lost} and whatever else the file holds. find_saves is only for the very
# first time, to find the name this PC's token had in a save; the rebuilt first character is only kept if it is given.
static func read(folder: String, find_saves := Callable()) -> Dictionary:
	var path := folder + FILE
	Saves.keep_only_copy(path)
	var lost := false
	# A damaged file that couldn't be kept aside stays where it is, and nothing is written over it.
	var is_stuck := false
	var data := {}
	if FileAccess.file_exists(path):
		data = _usable(Saves.read(path))
		if data.is_empty() and not _keep_aside(folder):
			is_stuck = true
			lost = true
	# Missing, or just kept aside: the copy from before the last write is still whole.
	if data.is_empty():
		data = _usable(Saves.read(path + OLD))
		if not data.is_empty():
			if not is_stuck:
				_restore(path, data)
		elif FileAccess.file_exists(path + OLD) or FileAccess.file_exists(folder + FILE + ASIDE):
			lost = true
	var is_missing := data.is_empty()
	if is_missing:
		data = _rebuilt(folder, find_saves)
	data = _tidied(data)
	if lost:
		_lost[folder] = true
	data.lost = _lost.has(folder)
	data.is_newer = int(data.get("format", FORMAT)) > FORMAT
	if data.is_newer and _played_in_memory.has(folder):
		var chosen: String = _played_in_memory[folder]
		if data.characters.any(func(c): return c.id == chosen):
			data.playing = chosen
	if is_missing and find_saves.is_valid() and not data.characters.is_empty() and not is_stuck:
		_write(folder, data)
	return data


# Once the Characters screen has said some were lost, read stops saying it.
static func said_lost(folder: String) -> void:
	_lost.erase(folder)


# The character played as, or {}.
static func playing(data: Dictionary) -> Dictionary:
	for character: Dictionary in data.characters:
		if character.id == data.playing:
			return character
	return {}


# The whole look to send: name, body and first outfit, every choice one this build knows.
static func look_of(character: Dictionary) -> Dictionary:
	var look: Dictionary = character.get("look", {}).duplicate()
	look.name = character.get("name", "")
	return Looks.clean(look)


# Every token, live and retired.
static func tokens(data: Dictionary) -> Array:
	var out: Array = data.characters.map(func(c): return c.token)
	out.append_array(data.retired)
	return out


# The new character, or {} if there are already MOST, there's no name, the file is newer or it can't be written.
static func add(folder: String, name: String, look: Dictionary) -> Dictionary:
	var data := read(folder)
	var tidy_name := Looks.tidy(name, Looks.NAME_LETTERS)
	if data.is_newer or data.characters.size() >= MOST or tidy_name == "":
		return {}
	var token := Saves.token(folder)
	if token in tokens(data):
		token = Saves.new_token()
	var character := {"id": _new_id(data), "token": token, "name": tidy_name, "look": _kept_look(look)}
	data.characters.append(character)
	if data.playing == "":
		data.playing = character.id
	return character if _write(folder, data) == OK else {}


static func change(folder: String, id: String, name: String, look: Dictionary) -> Error:
	var data := read(folder)
	if data.is_newer:
		return ERR_UNAUTHORIZED
	var tidy_name := Looks.tidy(name, Looks.NAME_LETTERS)
	if tidy_name == "":
		return ERR_INVALID_PARAMETER
	for character: Dictionary in data.characters:
		if character.id == id:
			character.name = tidy_name
			character.look = _kept_look(look)
			return _write(folder, data)
	return ERR_DOES_NOT_EXIST


# Their token is never given to anyone else.
static func remove(folder: String, id: String) -> Error:
	var data := read(folder)
	if data.is_newer:
		return ERR_UNAUTHORIZED
	for n in data.characters.size():
		if data.characters[n].id == id:
			var gone: Dictionary = data.characters[n]
			data.characters.remove_at(n)
			if gone.token not in data.retired:
				data.retired.append(gone.token)
			if data.playing == id:
				data.playing = data.characters[0].id if not data.characters.is_empty() else ""
			return _write(folder, data)
	return ERR_DOES_NOT_EXIST


# For a file from a newer version, only until the game closes.
static func play_as(folder: String, id: String) -> Error:
	var data := read(folder)
	if not data.characters.any(func(c): return c.id == id):
		return ERR_DOES_NOT_EXIST
	if data.is_newer:
		_played_in_memory[folder] = id
		return OK
	data.playing = id
	return _write(folder, data)


# What goes in the file. Keeps the file before it as characters.old, and never writes over a newer one.
static func _write(folder: String, data: Dictionary) -> Error:
	if data.get("is_newer", false):
		return ERR_UNAUTHORIZED
	var path := folder + FILE
	# Only a file that can be read replaces the copy before it, so a good copy is never lost to a bad one. A damaged
	# file still here couldn't be kept aside, and is never written over.
	if FileAccess.file_exists(path):
		if _usable(Saves.read(path)).is_empty():
			return ERR_FILE_CORRUPT
		var error := DirAccess.copy_absolute(path, path + OLD)
		if error != OK:
			return error
	var stored := data.duplicate(true)
	stored.erase("is_newer")
	stored.erase("lost")
	stored.format = FORMAT
	return Saves.write(path, stored)


# The file's own words if it holds characters, else {}.
static func _usable(data: Dictionary) -> Dictionary:
	return data if data.get("characters") is Array else {}


# Puts the copy back as the file, crash-safe. If that fails the characters are still used from memory, and the copy
# stays as it is.
static func _restore(path: String, data: Dictionary) -> void:
	var error := Saves.write(path, data)
	if error != OK:
		push_warning("Couldn't put the old characters file back: %s" % error_string(error))


# A damaged file is never written over: it keeps its own name with _unopened, and _2 and so on after it. False if it
# couldn't be moved.
static func _keep_aside(folder: String) -> bool:
	var name := FILE + ASIDE
	var n := 1
	while FileAccess.file_exists(folder + name):
		n += 1
		name = "%s%s_%d" % [FILE, ASIDE, n]
	var error := DirAccess.rename_absolute(folder + FILE, folder + name)
	if error != OK:
		push_warning("Couldn't keep a damaged characters file aside: %s" % error_string(error))
	return error == OK


# The first character of someone who's played before, if anyone: from the last name typed, else from a save. A name
# typed before looks were kept takes its body from the newest save that knows this PC, and is only a surprise without one.
static func _rebuilt(folder: String, find_saves: Callable) -> Dictionary:
	var data := {"format": FORMAT, "characters": [], "playing": "", "retired": []}
	var token := Saves.token(folder)
	var last_time := Remembered.read(folder)
	var kept: Dictionary = last_time.look
	var name: String = kept.name
	var look := kept if name != "" else {}
	if (name == "" or not last_time.has_look) and find_saves.is_valid():
		var newest := -1.0
		for save: Dictionary in find_saves.call():
			var who: Variant = save.get("tokens", {}).find_key(token)
			var found: Variant = save.get("state", {}).get("people", {}).get(who, {}).get("look") if who != null else null
			if found is Dictionary and float(save.get("saved_at", 0)) > newest:
				newest = float(save.get("saved_at", 0))
				if kept.name == "":
					name = str(who)
				look = found
	if name == "":
		return data
	data.characters.append({"id": _new_id(data), "token": token, "name": name, "look": _kept_look(look)})
	data.playing = data.characters[0].id
	return data


# As stored, except the ones that can't be used: a character without a token of the right shape is dropped.
static func _tidied(data: Dictionary) -> Dictionary:
	var out := data.duplicate(true)
	var characters: Array = []
	for character: Variant in data.get("characters", []):
		if character is Dictionary and Saves.is_token(character.get("token")):
			var fixed: Dictionary = character
			if not (fixed.get("id") is String and fixed.id != ""):
				fixed.id = _new_id({"characters": characters})
			if not fixed.get("name") is String:
				fixed.name = ""
			if not fixed.get("look") is Dictionary:
				fixed.look = {}
			characters.append(fixed)
	out.characters = characters
	var retired: Array = []
	for token: Variant in data.get("retired", []) if data.get("retired") is Array else []:
		if Saves.is_token(token):
			retired.append(token)
	out.retired = retired
	var chosen: Variant = data.get("playing")
	if not (chosen is String and characters.any(func(c): return c.id == chosen)):
		chosen = characters[0].id if not characters.is_empty() else ""
	out.playing = chosen
	out.format = data.get("format", FORMAT)
	return out


# The body and first outfit, without the name.
static func _kept_look(look: Dictionary) -> Dictionary:
	var kept := look.duplicate()
	kept.erase("name")
	return kept


static func _new_id(data: Dictionary) -> String:
	var taken: Array = data.characters.map(func(c): return c.get("id"))
	var id := Saves.new_token().left(8)
	while id in taken:
		id = Saves.new_token().left(8)
	return id
