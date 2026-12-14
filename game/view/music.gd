class_name Music
extends Node

# The volume, or whether it's muted.
signal changed

# The owner's music. One track at a time, picked by the hour, fading into the next when it changes.
# Each track plays from its start and then loops from its own loop point. The volume is kept per PC.

const FADE_SECONDS := 3.0
const DEFAULT_VOLUME := 0.5
# Silent enough, as far as a person can tell.
const SILENT_DB := -80.0
const SETTINGS_FILE := "user://music.json"
const NIGHT := "night"
const DUSK_FROM := 17.0
const NIGHT_FROM := 20.5
# For the title screen, and everything before playing.
const MENU := "menu"
# Which file each track is, and where in it the loop jumps back to (seconds).
const TRACKS := {
	"day": {"file": "res://music/day.ogg", "loop_offset": 116.540},
	"dusk": {"file": "res://music/dusk-rush.ogg", "loop_offset": 36.870},
	MENU: {"file": "res://music/menu.ogg", "loop_offset": 60.610},
	NIGHT: {"file": "res://music/night.ogg", "loop_offset": 69.420},
}

# Where the volume is kept. Tests point it somewhere else.
var settings_path := SETTINGS_FILE
# 0 to 1, as the slider shows it.
var volume := DEFAULT_VOLUME
var muted := false
# The track that should be playing now.
var track := ""

# One entry for each player still making sound: {"name", "player", "fade", "target"}.
var _voices: Array[Dictionary] = []


static func track_for(hour: float) -> String:
	return "day" if hour < DUSK_FROM else "dusk" if hour < NIGHT_FROM else NIGHT


func _ready() -> void:
	load_settings()
	Session.joined.connect(func(_position, _facing): play(track_for(Session.state.hour)))
	Session.changed.connect(_on_changed)
	play(MENU)


func _process(delta: float) -> void:
	step(delta)


# Which tracks are making sound now, including the one fading out.
func sounding() -> Array[String]:
	var out: Array[String] = []
	for voice in _voices:
		out.append(voice.name)
	return out


# How loud a track is, 0 to 1, before the volume setting.
func fade_of(name: String) -> float:
	for voice in _voices:
		if voice.name == name and voice.target > 0.0:
			return voice.fade
	return 0.0


func play(name: String) -> void:
	if name == track:
		return
	track = name
	for voice in _voices:
		voice.target = 0.0
	var player := AudioStreamPlayer.new()
	player.stream = _stream(name)
	player.volume_db = SILENT_DB
	add_child(player)
	player.play()
	_voices.append({"name": name, "player": player, "fade": 0.0, "target": 1.0})


func step(seconds: float) -> void:
	for voice in _voices.duplicate():
		voice.fade = move_toward(voice.fade, voice.target, seconds / FADE_SECONDS)
		if voice.target == 0.0 and voice.fade == 0.0:
			_voices.erase(voice)
			voice.player.queue_free()
		else:
			voice.player.volume_db = _db(voice.fade)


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


func _on_changed(change: Dictionary) -> void:
	if change.do == "clock":
		play(track_for(change.hour))


func _apply() -> void:
	for voice in _voices:
		voice.player.volume_db = _db(voice.fade)
	changed.emit()


func _db(fade: float) -> float:
	return maxf(SILENT_DB, linear_to_db(fade * gain()))


func _stream(name: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(TRACKS[name].file)
	stream.loop = true
	stream.loop_offset = TRACKS[name].loop_offset
	return stream
