class_name Remembered
extends RefCounted

# What I typed and picked last time, kept on this PC. The connection test used the same file, so anyone who did that
# finds their name, color and the host's address waiting. address may be a join code instead.

const FILE := "connection_test.cfg"
const PART := "last_time"


# {look, address, password, port}. The first time there's no name, and something to wear is picked for them.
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
	return {"look": look, "address": str(file.get_value(PART, "address", "")), "password": str(file.get_value(PART, "password", "")), "port": str(file.get_value(PART, "port", ""))}


static func save(folder: String, look: Dictionary, address: String, password: String, port: String) -> void:
	var file := ConfigFile.new()
	for field in look:
		file.set_value(PART, field, look[field])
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
