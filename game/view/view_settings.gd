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
	_keep("turn", posmod(turn, 4), path)


# Whether Discord shows what I'm doing and lets friends join. On unless it's been turned off.
static func load_discord(path := SETTINGS_FILE) -> bool:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return true
	return file.get_value(PART, "discord", true) != false


static func save_discord(on: bool, path := SETTINGS_FILE) -> void:
	_keep("discord", on, path)


# Keeps the rest of what's there.
static func _keep(key: String, value: Variant, path: String) -> void:
	var file := ConfigFile.new()
	file.load(path)
	file.set_value(PART, key, value)
	file.save(path)
