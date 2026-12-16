class_name RadioVolume
extends Volume

# How loud radios are on this PC, and whether they're muted: the Radio row in the options, beside Music and Sounds.

const SETTINGS_FILE := "user://radio.json"
# The top of the slider, as Sounds has it.
const MOST_GAIN := 1.6


func _init() -> void:
	settings_path = SETTINGS_FILE


func _ready() -> void:
	load_settings()


# What a radio's loudness is multiplied by. The middle of the slider is a radio as it is; the top is only a bit more.
func level() -> float:
	return gain() * 4.0 if volume <= 0.5 or muted else lerpf(1.0, MOST_GAIN, (volume - 0.5) * 2.0)
