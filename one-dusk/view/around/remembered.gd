class_name Remembered
extends RefCounted

# What I typed and picked last time, kept on this PC. The connection test used the same file, so anyone who did that
# finds their name, color and the host's address waiting.

const FILE := "connection_test.cfg"
const PART := "last_time"


# {look, address}. The first time there's no name, and something to wear is picked for them.
static func read(folder: String) -> Dictionary:
	var file := ConfigFile.new()
	file.load(folder + FILE)
	var look := Looks.surprise(_gender(file))
	for field in Looks.CHOICES:
		var kept: Variant = file.get_value(PART, field, "")
		if kept is String and kept in Looks.CHOICES[field]:
			look[field] = kept
	var name: Variant = file.get_value(PART, "name", "")
	look.name = Looks.clean({"name": name}).name if name is String and name.strip_edges() != "" else ""
	return {"look": look, "address": str(file.get_value(PART, "address", ""))}


static func save(folder: String, look: Dictionary, address: String) -> void:
	var file := ConfigFile.new()
	for field in look:
		file.set_value(PART, field, look[field])
	file.set_value(PART, "address", address)
	file.save(folder + FILE)


# Builds before 13 only asked what to call people.
static func _gender(file: ConfigFile) -> String:
	return {"he": "male", "she": "female"}.get(file.get_value(PART, "pronoun", ""), Looks.CHOICES.gender.pick_random())
