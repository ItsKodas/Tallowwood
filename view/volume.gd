class_name Volume
extends Node

# How loud something is on this PC, and whether it's muted. Kept in a small file of its own.

signal changed

const DEFAULT_VOLUME := 0.5
# Silent enough, as far as a person can tell.
const SILENT_DB := -80.0

# Where it's kept. Tests point it somewhere else.
var settings_path := ""
# 0 to 1, as the slider shows it.
var volume := DEFAULT_VOLUME
var muted := false


func set_volume(value: float) -> void:
	volume = clampf(value, 0.0, 1.0) if is_finite(value) else DEFAULT_VOLUME
	_apply()


func set_muted(is_muted: bool) -> void:
	muted = is_muted
	_apply()


# What the slider's number really means: it is squared, so the quiet end has room to move.
func gain() -> float:
	return 0.0 if muted else volume * volume


func save_settings() -> void:
	var file := FileAccess.open(settings_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"volume": volume, "muted": muted}))


# A missing or broken file means the plain defaults.
func load_settings() -> void:
	volume = DEFAULT_VOLUME
	muted = false
	if not FileAccess.file_exists(settings_path):
		return
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(settings_path)) != OK or typeof(reader.data) != TYPE_DICTIONARY:
		return
	var found: Dictionary = reader.data
	var saved = found.get("volume")
	if (typeof(saved) == TYPE_FLOAT or typeof(saved) == TYPE_INT) and is_finite(saved):
		volume = clampf(saved, 0.0, 1.0)
	var was_muted = found.get("muted")
	muted = typeof(was_muted) == TYPE_BOOL and was_muted
	_apply()


# Makes it so.
func _apply() -> void:
	changed.emit()


static func to_db(loud: float) -> float:
	return maxf(SILENT_DB, linear_to_db(loud))
