class_name AllVolume
extends Volume

# How loud everything is on this PC, and whether it's all muted: the All row in the options. It moves the Master bus, so
# Music, Sounds and Radio are each a share of it.

const SETTINGS_FILE := "user://all.json"
# Where it's kept. Tests point it somewhere else, as they do the UI size.
static var kept_in := SETTINGS_FILE


func _init() -> void:
	settings_path = kept_in


func _ready() -> void:
	load_settings()


func _apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(gain()))
	AudioServer.set_bus_mute(0, gain() == 0.0)
	changed.emit()
