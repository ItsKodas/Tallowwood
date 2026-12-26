class_name Music
extends Volume

# The owner's music. One song at a time, picked by the mood: the mine's own down there, and otherwise the weather first, then
# the hour and whether there's anything for sale. It fades into the next song when the mood changes, and moves on to another
# song of the mood now and then.
# Each song plays from its start and then loops from its own loop point, or has a rest and starts again. The volume is kept per PC.

const FADE_SECONDS := 3.0
# Seconds to go all the way down for a radio, or back up.
const DUCK_FADE := 1.0
# And for a song in the mine to go over to its dark version, or back.
const DARK_FADE := 8.0
const SETTINGS_FILE := "user://music.json"
const NIGHT := "night"
const DAWN_TO := 8.0
const DUSK_FROM := 17.0
const NIGHT_FROM := 20.5
# The calm one for dusk, when there's nothing to sell.
const CLOSED := "closed"
# How long a different mood has to stay right before the song changes, when weather or the rush is involved.
const SETTLES := 15.0
# How long one song plays in a mood before the next one in the order.
const NEXT_SONG_SECONDS := 360.0
# Mixed into the song order. Changing it changes every order, so leave it be.
const MUSIC_SALT := 40213
# For the title screen, and everything before playing.
const MENU := "menu"
# Down the mine, past the mouth.
const MINE := "mine"
# Which file each song is, and where in it the loop jumps back to (seconds). One with a rest plays right to its end, and
# again after that many quiet seconds. One that's once plays once instead, and the mood's next song follows. Seasons are for songs that only play in some seasons (none yet).
# title is the name players see on the radio. dark is the same recording heard from far down a tunnel, for the mine alone: as
# long as its song to the sample, with the same loop, so the two can play as one.
const SONGS := {
	"day": {"title": "Open Road", "file": "res://music/day.ogg", "loop_offset": 116.540, "seasons": []},
	CLOSED: {"title": "Last Orders", "file": "res://music/dusk-closed.ogg", "rest": 8.0, "seasons": []},
	MENU: {"title": "Tallowwood", "file": "res://music/menu.ogg", "loop_offset": 60.610, "seasons": []},
	NIGHT: {"title": "Night Shift", "file": "res://music/night.ogg", "loop_offset": 69.420, "seasons": []},
	"first-light": {"title": "First Light", "file": "res://music/first-light.ogg", "loop_offset": 56.84, "seasons": []},
	"sunny-dusty-roadside": {"title": "Red Dust", "file": "res://music/sunny-dusty-roadside.ogg", "loop_offset": 28.72, "seasons": []},
	"lazy-afternoon": {"title": "Smoko", "file": "res://music/lazy-afternoon.ogg", "loop_offset": 57.60, "seasons": []},
	"golden-hour-peace": {"title": "Golden Hour", "file": "res://music/golden-hour-peace.ogg", "loop_offset": 83.20, "seasons": []},
	"2am-truck-stop": {"title": "Small Hours", "file": "res://music/2am-truck-stop.ogg", "loop_offset": 97.56, "seasons": []},
	"light-rain": {"title": "Drizzle", "file": "res://music/light-rain.ogg", "loop_offset": 40.02, "seasons": []},
	"wet-weather": {"title": "Wet Season", "file": "res://music/wet-weather.ogg", "loop_offset": 65.66, "seasons": []},
	"storms-rolling-in": {"title": "Storm Front", "file": "res://music/storms-rolling-in.ogg", "loop_offset": 48.56, "seasons": []},
	"sun-breaking-through": {"title": "Clearing Up", "file": "res://music/sun-breaking-through.ogg", "loop_offset": 33.32, "seasons": []},
	"crowded-truck-stop": {"title": "Full House", "file": "res://music/crowded-truck-stop.ogg", "loop_offset": 58.030, "seasons": []},
	"trucks-pulling-in": {"title": "Air Brakes", "file": "res://music/trucks-pulling-in.ogg", "loop_offset": 95.650, "seasons": []},
	"headlights-at-dusk": {"title": "Headlights", "file": "res://music/headlights-at-dusk.ogg", "loop_offset": 51.650, "seasons": []},
	"busy-roadhouse-at-dusk": {"title": "Rush Hour", "file": "res://music/busy-roadhouse-at-dusk.ogg", "loop_offset": 69.090, "seasons": []},
	"crystal-caverns": {"title": "Crystals", "file": "res://music/crystal-caverns.ogg", "dark": "res://music/crystal-caverns-dark.ogg", "loop_offset": 55.300, "seasons": []},
	"outback-journey": {"title": "The Journey", "file": "res://music/outback-journey.ogg", "rest": 4.0, "once": true, "seasons": []},
	"deep-sonar": {"title": "Deep Sonar", "file": "res://music/deep-sonar.ogg", "dark": "res://music/deep-sonar-dark.ogg", "loop_offset": 41.120, "seasons": []},
}
# Which songs are in which mood. A song can be in more than one. A mood's place in here goes into its order, so a new one goes
# last, or every save's songs would change places.
const MOODS := {
	"menu": ["menu"],
	"storm": ["storms-rolling-in", "wet-weather", "outback-journey"],
	"rain": ["light-rain", "wet-weather"],
	"clearing": ["sun-breaking-through"],
	"dawn": ["first-light"],
	"day": ["day", "sunny-dusty-roadside", "lazy-afternoon"],
	"rush": ["crowded-truck-stop", "trucks-pulling-in", "headlights-at-dusk", "busy-roadhouse-at-dusk"],
	"closed": ["closed", "golden-hour-peace"],
	"night": ["night", "2am-truck-stop"],
	MINE: ["crystal-caverns", "deep-sonar"],
}
# The big one is for the land at its wildest: it opens about two storms in three, and plays to its end even if the sky's clearing by
# then. It opens an ordinary day now and then too, about one in this many, and every day that blows hard, and starts only once that day.
const JOURNEY := "outback-journey"
const JOURNEY_ONE_IN := 6
# The moods that come from the weather. These play through their song before the clock's mood takes over (a storm doesn't wait).
const WEATHER_MOODS := ["storm", "rain", "clearing"]

# The mood now ("" before the first one, and after the menu), and the song playing.
var mood := ""
var track := ""

# How far the music is let down while a radio is loud where I stand. Radios says, and the music eases there.
var duck := 1.0
var duck_now := 1.0
# Whether I'm in the mine's tunnels, whether I'm past the light in them, and how far the song's gone over to its dark version,
# from 0 to 1. Main says where I am (see go_under), and the music eases there.
var is_under := false
var is_dark := false
var dark_now := 0.0
# In Wal's cab, the music's the cab's radio: it plays through the radios' small speaker at the radio's level, this, instead of
# the music's own. Below 0 out of the cab.
var cab_level := -1.0

# The mood wanted instead of this one, how long it has been wanted, and its songs in order.
var _wanted := ""
var _wanted_for := 0.0
var _wanted_songs: Array[String] = []
# The songs of this mood in order, and how long the current one has played.
var _songs: Array[String] = []
var _song_for := 0.0
# Whether a song has come to its end since this mood started.
var _ended := false
# The save and its day, and the one the big song last opened.
var _today := []
var _had_it_on := [0]

# One entry for each player still making sound: {"name", "player", "fade", "target", "last"}.
var _voices: Array[Dictionary] = []


func _init() -> void:
	settings_path = SETTINGS_FILE


# The mood the weather and the clock call for. The weather comes first, but from 5 to 8:30 pm with something for sale the
# rush carries on through everything but a storm. The clearing is only before 5.
static func mood_for(state: Dictionary, weather: Dictionary) -> String:
	var hour: float = state.hour
	var rush: bool = hour >= DUSK_FROM and hour < NIGHT_FROM and not Homestead.on_offer(state).is_empty()
	if weather.what == "storm" or (weather.what == "heavy" and not rush):
		return "storm"
	if rush:
		return "rush"
	if weather.what == "light":
		return "rain"
	if weather.what == "clearing" and hour < DUSK_FROM:
		return "clearing"
	if hour < DAWN_TO:
		return "dawn"
	if hour < DUSK_FROM:
		return "day"
	return "closed" if hour < NIGHT_FROM else NIGHT


# The mood's songs in the order they'll play, the same on every PC. Give the spell only for a weather mood, and -1 for the
# rest, so the clock's songs don't depend on the rain.
# The order for a mood now: by the spell of rain for a weather mood, and the same all day for the clock's.
static func order_for(state: Dictionary, weather: Dictionary, mood_name: String) -> Array[String]:
	var songs := order(state.number, state.day, mood_name, weather.spell if mood_name in WEATHER_MOODS else -1)
	# A day that blows hard always opens with it.
	if mood_name == "day" and songs[0] != JOURNEY and Wind.blows_hard(state, state.day):
		songs.push_front(JOURNEY)
	return songs


static func order(number: int, day: int, mood_name: String, spell: int) -> Array[String]:
	var songs: Array[String] = []
	songs.assign(MOODS.get(mood_name, []))
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 1000003 + day * 7919 + MOODS.keys().find(mood_name) * 131 + (spell + 1) * 17 + MUSIC_SALT
	for i in range(songs.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap := songs[i]
		songs[i] = songs[j]
		songs[j] = swap
	if mood_name == "day" and rng.randi_range(1, JOURNEY_ONE_IN) == 1:
		songs.push_front(JOURNEY)
	# It's first in a third of them as they come.
	elif mood_name == "storm" and rng.randi_range(1, 2) == 1:
		songs.erase(JOURNEY)
		songs.push_front(JOURNEY)
	return songs


func _ready() -> void:
	load_settings()
	Session.joined.connect(func(_position, _facing): _follow_the_sky(0.0))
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


# Moves to this mood and its songs, but only once it has been right for a while when weather or the rush is involved. From no
# mood (just joined, or loaded) it starts at once. Leaving the weather for the clock also waits for the song to end.
func settle(to: String, songs: Array[String], seconds: float) -> void:
	if to == mood:
		_wanted = ""
		_wanted_for = 0.0
		_songs = songs
		return
	if to != _wanted:
		_wanted = to
		_wanted_for = 0.0
	_wanted_for += seconds
	_wanted_songs = songs
	_consider()


# Where I am in the mine, or both false anywhere else. Its music comes and goes at once, whatever's playing.
func go_under(under: bool, dark: bool) -> void:
	is_dark = dark
	if under == is_under:
		return
	is_under = under
	if mood != "" and Session.is_in():
		_follow_the_sky(0.0)


# A song has come to its end (it looped, or a resting one finished).
func song_ended() -> void:
	_ended = true
	_consider()


# Plays this song alone, with no mood, like the title music.
func play(song: String) -> void:
	mood = ""
	_wanted = ""
	_wanted_for = 0.0
	_songs = []
	_begin(song)


func _waits(from: String, to: String) -> bool:
	if from == "" or MINE in [from, to]:
		return false
	return from in WEATHER_MOODS or to in WEATHER_MOODS or (from in ["rush", "closed"] and to in ["rush", "closed"])


# Changes to the wanted mood if it has been right long enough.
func _consider() -> void:
	if _wanted == "" or _wanted == mood or _wanted_songs.is_empty():
		return
	if _waits(mood, _wanted):
		if _wanted_for < SETTLES:
			return
		if mood in WEATHER_MOODS and not _wanted in WEATHER_MOODS and not _ended:
			return
		if track == JOURNEY and mood == "storm" and not _ended:
			return
	mood = _wanted
	_songs = _wanted_songs
	_wanted = ""
	_wanted_for = 0.0
	_ended = false
	_song_for = 0.0
	if track in _songs:
		return
	# One that's still fading out carries on, for whoever only put their head in the mine.
	var going := _songs.filter(func(song: String) -> bool: return _voices.any(func(voice: Dictionary) -> bool: return voice.name == song and voice.player.playing))
	_begin(_not_heard()[0] if going.is_empty() else going[0])


# The mood's songs, but for the big one on an ordinary day that's had it.
func _not_heard() -> Array:
	return _songs.filter(func(song: String) -> bool: return song != JOURNEY) if mood == "day" and _had_it_on == _today else _songs


# After a long time on one song, the next one in the order (never the same one again).
func _next_song() -> void:
	_song_for = 0.0
	var at := _songs.find(track)
	var left := _not_heard()
	for i in range(1, _songs.size()):
		var song := _songs[(at + i) % _songs.size()]
		if song != track and song in left:
			_begin(song)
			return


func _begin(song: String) -> void:
	_song_for = 0.0
	if song == track:
		return
	track = song
	if song == JOURNEY and mood == "day":
		_had_it_on = _today
	# One that's between plays has nothing to fade back in, so it starts again.
	for voice in _voices.duplicate():
		if voice.name == song and not voice.player.playing:
			_voices.erase(voice)
			voice.player.queue_free()
	for voice in _voices:
		voice.target = 1.0 if voice.name == song else 0.0
	if not song in sounding():
		_sound(song)


func _sound(song: String) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _stream(song)
	player.volume_db = SILENT_DB
	add_child(player)
	player.play()
	if SONGS[song].has("rest"):
		player.finished.connect(func():
			if song == track:
				song_ended()
			player.create_tween().tween_callback(_after_rest.bind(song, player)).set_delay(SONGS[song].rest))
	_voices.append({"name": song, "player": player, "fade": 0.0, "target": 1.0, "last": 0.0})


# A song that plays to its end has had its rest.
func _after_rest(song: String, player: AudioStreamPlayer) -> void:
	if song != track:
		return
	if SONGS[song].has("once") and _songs.size() > 1:
		_next_song()
	else:
		player.play()


# The song the mood calls for, for a radio on Game music to play in step with it. null before there is one.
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
	dark_now = move_toward(dark_now, 1.0 if is_dark else 0.0, seconds / DARK_FADE)
	_song_for += seconds
	if mood != "" and _song_for >= NEXT_SONG_SECONDS:
		_next_song()
	for voice in _voices.duplicate():
		voice.fade = move_toward(voice.fade, voice.target, seconds / FADE_SECONDS)
		if voice.target == 0.0 and voice.fade == 0.0:
			_voices.erase(voice)
			voice.player.queue_free()
		else:
			_voice_sounds(voice)
			# A playing song whose place jumps back has looped.
			var at: float = voice.player.get_playback_position() if voice.player.playing else 0.0
			if voice.name == track and voice.target > 0.0 and at < voice.last - 1.0:
				song_ended()
			voice.last = at


func _on_changed(change: Dictionary) -> void:
	if change.do == "clock":
		_follow_the_sky(Homestead.CLOCK_SECONDS)


func _follow_the_sky(seconds: float) -> void:
	var state: Dictionary = Session.state
	var weather := Weather.now(state, state.hour)
	_today = [state.number, state.day]
	var to := MINE if is_under else mood_for(state, weather)
	settle(to, order_for(state, weather, to), seconds)


func _apply() -> void:
	for voice in _voices:
		_voice_sounds(voice)
	super()


# How loud a voice is, how much of it is its dark version, and through which speaker: the cab's radio while I ride, and otherwise
# the music's own.
func _voice_sounds(voice: Dictionary) -> void:
	var in_the_cab := cab_level >= 0.0
	var bus: StringName = Radios.BUS if in_the_cab else &"Master"
	if voice.player.bus != bus:
		voice.player.bus = bus
	voice.player.volume_db = to_db(voice.fade * (cab_level if in_the_cab else gain()) * duck_now)
	var pair := voice.player.stream as AudioStreamSynchronized
	if pair != null:
		var share := Radios.clear_and_far(dark_now)
		pair.set_sync_stream_volume(0, to_db(share.x))
		pair.set_sync_stream_volume(1, to_db(share.y))


# A song with a dark version plays both the whole time, as one sound, so they can't drift apart. Only how loud each is changes.
func _stream(name: String) -> AudioStream:
	if not SONGS[name].has("dark"):
		return song_stream(name)
	var pair := AudioStreamSynchronized.new()
	pair.stream_count = 2
	pair.set_sync_stream(0, song_stream(name))
	pair.set_sync_stream(1, _looped(name, SONGS[name].dark))
	return pair


# The song's sound, set to loop from its loop point, or not at all for one with a rest. The same one each time it's asked
# for, wherever it plays.
static func song_stream(name: String) -> AudioStream:
	return _looped(name, SONGS[name].file)


static func _looped(name: String, file: String) -> AudioStream:
	var stream := AudioFiles.open(file)
	if stream == null:
		return AudioFiles.quiet(AudioFiles.SONG_SECONDS, SONGS[name].has("loop_offset"))
	stream.loop = SONGS[name].has("loop_offset")
	stream.loop_offset = SONGS[name].get("loop_offset", 0.0)
	return stream


# Every file the songs are in.
static func files() -> Array:
	var out := []
	for song in SONGS.values():
		out.append(song.file)
		if song.has("dark"):
			out.append(song.dark)
	return out
