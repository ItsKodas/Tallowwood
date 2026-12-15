class_name ViewSettings
extends RefCounted

# What's kept about how this PC looks at the world. It's the same on every game, so it's not in a save.

const SETTINGS_FILE := "user://view.cfg"
const PART := "view"


# Which way the camera was turned, in quarter turns. Anything missing or odd is the way it starts.
static func load_turn(path := SETTINGS_FILE) -> int:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return 0
	var kept: Variant = file.get_value(PART, "turn", 0)
	return kept if kept is int and kept >= 0 and kept < 4 else 0


static func save_turn(turn: int, path := SETTINGS_FILE) -> void:
	var file := ConfigFile.new()
	file.set_value(PART, "turn", posmod(turn, 4))
	file.save(path)
