class_name NightBrightness
extends Volume

# How bright nights are on this PC: the Night row in the options. It uses the volume as the brightness, and never the mute. And whether
# the mine's black is lifted a little: Brighter underground, off to begin with.

const SETTINGS_FILE := "user://night.json"

var is_brighter_underground := false


func _init() -> void:
	settings_path = SETTINGS_FILE


func _ready() -> void:
	load_settings()


func set_brighter_underground(on: bool) -> void:
	is_brighter_underground = on
	_apply()


# In the same file as the brightness.
func save_settings() -> void:
	var file := FileAccess.open(settings_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"volume": volume, "muted": muted, "underground": is_brighter_underground}))


func load_settings() -> void:
	is_brighter_underground = false
	if FileAccess.file_exists(settings_path):
		var reader := JSON.new()
		if reader.parse(FileAccess.get_file_as_string(settings_path)) == OK and reader.data is Dictionary:
			is_brighter_underground = reader.data.get("underground") is bool and reader.data.underground
	super()
