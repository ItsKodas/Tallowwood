class_name Music
extends Volume

# The owner's music. One track at a time, picked by the hour and whether there's anything for sale, fading into the next when it changes.
# Each track plays from its start and then loops from its own loop point, or has a rest and starts again. The volume is kept per PC.

const FADE_SECONDS := 3.0
# Seconds to go all the way down for a radio, or back up.
const DUCK_FADE := 1.0
const SETTINGS_FILE := "user://music.json"
const NIGHT := "night"
const DUSK_FROM := 17.0
const NIGHT_FROM := 20.5
# The rush, and a calmer one for when there's nothing to sell. Selling out for a moment doesn't change the song.
const DUSK := "dusk"
const CLOSED := "closed"
const SETTLES := 15.0
# For the title screen, and everything before playing.
const MENU := "menu"
# Which file each track is, and where in it the loop jumps back to (seconds). One with a rest plays right to its end, and
# again after that many quiet seconds.
const TRACKS := {
	"day": {"file": "res://music/day.ogg", "loop_offset": 116.540},
	DUSK: {"file": "res://music/dusk-rush.ogg", "loop_offset": 36.870},
	CLOSED: {"file": "res://music/dusk-closed.ogg", "rest": 8.0},
	MENU: {"file": "res://music/menu.ogg", "loop_offset": 60.610},
	NIGHT: {"file": "res://music/night.ogg", "loop_offset": 69.420},
}

# The track that should be playing now.
var track := ""

# How far the music is let down while a radio is loud where I stand. Radios says, and the music eases there.
var duck := 1.0
var duck_now := 1.0

# How long the other dusk song has been the right one.
var _other_for := 0.0

# One entry for each player still making sound: {"name", "player", "fade", "target"}.
var _voices: Array[Dictionary] = []


func _init() -> void:
	settings_path = SETTINGS_FILE


static func track_for(state: Dictionary) -> String:
	if state.hour >= DUSK_FROM and state.hour < NIGHT_FROM:
		return CLOSED if Homestead.on_offer(state).is_empty() else DUSK
	return "day" if state.hour < DUSK_FROM else NIGHT


func _ready() -> void:
	load_settings()
	Session.joined.connect(func(_position, _facing): play(track_for(Session.state)))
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


# Plays this, but only goes between the two dusk songs once it's been right for a while.
func settle(name: String, seconds: float) -> void:
	_other_for = _other_for + seconds if name != track and name in [DUSK, CLOSED] and track in [DUSK, CLOSED] else 0.0
	if _other_for == 0.0 or _other_for >= SETTLES:
		play(name)


func play(name: String) -> void:
	_other_for = 0.0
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
	if TRACKS[name].has("rest"):
		player.finished.connect(func(): player.create_tween().tween_callback(player.play).set_delay(TRACKS[name].rest))
	_voices.append({"name": name, "player": player, "fade": 0.0, "target": 1.0})


# The track the time of day calls for, for a radio on Game music to play in step with it. null before there is one.
func current_stream() -> AudioStream:
	var player := _current_player()
	return player.stream if player != null else null


# Where that track is playing (seconds), for a radio to start at the same place. -1 while it rests between plays, or
# before there is one.
func current_position() -> float:
	var player := _current_player()
	return player.get_playback_position() if player != null and player.playing else -1.0


func _current_player() -> AudioStreamPlayer:
	for voice in _voices:
		if voice.name == track and voice.target > 0.0:
			return voice.player
	return null


func step(seconds: float) -> void:
	duck_now = move_toward(duck_now, duck, seconds / DUCK_FADE)
	for voice in _voices.duplicate():
		voice.fade = move_toward(voice.fade, voice.target, seconds / FADE_SECONDS)
		if voice.target == 0.0 and voice.fade == 0.0:
			_voices.erase(voice)
			voice.player.queue_free()
		else:
			voice.player.volume_db = to_db(voice.fade * gain() * duck_now)


func _on_changed(change: Dictionary) -> void:
	if change.do == "clock":
		settle(track_for(Session.state), Homestead.CLOCK_SECONDS)


func _apply() -> void:
	for voice in _voices:
		voice.player.volume_db = to_db(voice.fade * gain() * duck_now)
	super()


func _stream(name: String) -> AudioStream:
	var stream: AudioStreamOggVorbis = load(TRACKS[name].file)
	stream.loop = TRACKS[name].has("loop_offset")
	stream.loop_offset = TRACKS[name].get("loop_offset", 0.0)
	return stream
