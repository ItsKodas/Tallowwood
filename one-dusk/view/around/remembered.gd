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
	if not file.has_section_key(PART, "name"):
		return {"look": {"name": "", "color": Looks.CHOICES.color.pick_random(), "hat": Looks.CHOICES.hat.pick_random(), "pronoun": "they"}, "address": ""}
	var kept := {}
	for field in ["name"] + Looks.CHOICES.keys():
		kept[field] = file.get_value(PART, field, "")
	var look := Looks.clean(kept)
	if not kept.name is String or kept.name.strip_edges() == "":
		look.name = ""
	return {"look": look, "address": str(file.get_value(PART, "address", ""))}


static func save(folder: String, look: Dictionary, address: String) -> void:
	var file := ConfigFile.new()
	for field in look:
		file.set_value(PART, field, look[field])
	file.set_value(PART, "address", address)
	file.save(folder + FILE)
