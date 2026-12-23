class_name AllVolume
extends Volume

# How loud everything is on this PC, and whether it's all muted: the Master row in the settings. It moves the Master bus, so
# Music, Sounds and Radio are each a share of it.

const SETTINGS_FILE := "user://all.json"
# Where it's kept. Tests point it somewhere else, as they do the UI size.
static var kept_in := SETTINGS_FILE
# Everything starts at full, so nobody gets quieter when this arrives.
const FULL := 1.0


func _init() -> void:
	settings_path = kept_in
	volume = FULL


func _ready() -> void:
	load_settings()


# Without a file it's full, and the bus is set either way, so the slider and the bus agree from the start.
func load_settings() -> void:
	super()
	if not FileAccess.file_exists(settings_path):
		volume = FULL
	_apply()


func _apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(gain()))
	AudioServer.set_bus_mute(0, gain() == 0.0)
	changed.emit()
