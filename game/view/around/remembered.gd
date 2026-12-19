class_name Remembered
extends RefCounted

# What I typed and picked last time, kept on this PC. The connection test used the same file, so anyone who did that
# finds the host's address waiting. address may be a join code instead. The name and look in it are only read now, to
# make this PC's first character for someone who played before there were characters.

const FILE := "connection_test.cfg"
const PART := "last_time"


# {look, has_look, address, password, port}. The first time there's no name, and something to wear is picked for them.
# has_look is whether a look was ever kept here: builds before 13 kept only the name.
static func read(folder: String) -> Dictionary:
	var file := ConfigFile.new()
	file.load(folder + FILE)
	# Someone who's played before is as they were, with the first of anything newer. Only someone new gets a surprise.
	var has_played := Looks.CHOICES.keys().any(func(field): return file.has_section_key(PART, field))
	var look := Looks.clean({"gender": _gender(file, Looks.CHOICES.gender[0])}) if has_played else Looks.surprise(_gender(file, Looks.CHOICES.gender.pick_random()))
	for field in Looks.CHOICES:
		var kept: Variant = file.get_value(PART, field, "")
		if kept is String and kept in Looks.CHOICES[field]:
			look[field] = kept
	var name: Variant = file.get_value(PART, "name", "")
	look.name = Looks.clean({"name": name}).name if name is String and name.strip_edges() != "" else ""
	return {"look": look, "has_look": has_played, "address": str(file.get_value(PART, "address", "")), "password": str(file.get_value(PART, "password", "")), "port": str(file.get_value(PART, "port", ""))}


# Only the way in. The file that's there is loaded first, so the look and name in it never change.
static func save(folder: String, address: String, password: String, port: String) -> void:
	var file := ConfigFile.new()
	file.load(folder + FILE)
	file.set_value(PART, "address", address)
	file.set_value(PART, "password", password)
	file.set_value(PART, "port", port)
	file.save(folder + FILE)


# Only the port, and everything else as it was.
static func save_port(folder: String, port: String) -> void:
	var file := ConfigFile.new()
	file.load(folder + FILE)
	file.set_value(PART, "port", port)
	file.save(folder + FILE)


# Builds before 13 only asked what to call people. Without that, someone who's played before is the first, every time.
static func _gender(file: ConfigFile, otherwise: String) -> String:
	return {"he": "male", "she": "female"}.get(file.get_value(PART, "pronoun", ""), otherwise)
