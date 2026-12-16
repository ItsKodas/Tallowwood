class_name NightBrightness
extends Volume

# How bright nights are on this PC: the Night row in the options. It uses the volume as the brightness, and never the mute.

const SETTINGS_FILE := "user://night.json"


func _init() -> void:
	settings_path = SETTINGS_FILE


func _ready() -> void:
	load_settings()
