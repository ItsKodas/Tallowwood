class_name Radios
extends Node

# The radios this PC hears. Each frame step lists the radios on the land, works out how loud each is where I stand, picks
# which stations to stream, starts and stops their streams, and moves each stream's sound into the players of the radios
# tuned to it. Every radio plays through the Radio bus, which makes it sound like a small speaker, and the Radio far bus,
# the same speaker heard from a distance: treble gone and an echo. Each radio fades from the one to the other as I walk
# away from it.
#
# Each StationStream started is kept here until its thread is joined: a stream whose thread is still running mustn't
# be let go of. A stopped stream waits in _ending until it has finished, and is joined in step, or at once in stop_all.

const BUS := "Radio"
const FAR_BUS := "Radio far"
# Seconds a station has to be wanted before its stream starts, so turning the dial past stations opens nothing.
const WANTED_FOR := 1.0
# Seconds of sound a player holds ahead of what it's playing.
const FILL_AHEAD := 0.5
# The static: as loud as the radio would be, times this, and how it's made.
const STATIC_LOUD := 0.12
const STATIC_RATE := 22050
const STATIC_SECONDS := 1.5
# Seconds a radio on Game music may be apart from the music behind before it's put back in step, and how often at most
# (msec). A radio's player only starts on the next physics step, so a slow frame can leave it a little behind.
const IN_STEP := 0.04
const STEP_AGAIN_MSEC := 1000
# Further apart than this is a loop point, where one has jumped back to the loop offset a moment before the other: it is
# left to wrap by itself.
const AT_THE_LOOP := 1.0
# The small speaker, a cheap one in a box: a narrow band, a bump in the middle, soft overdrive, a squeeze, and a ceiling.
# Tuned by ear.
const HIGH_PASS_HZ := 500.0
const LOW_PASS_HZ := 3000.0
# AudioEffectEQ6 band 3 is 1 kHz.
const MID_HZ_BAND := 3
const MID_BUMP_DB := 4.0
const DRIVE := 0.55
const DRIVE_MODE := AudioEffectDistortion.MODE_OVERDRIVE
const SQUEEZE_DB := -16.0
const SQUEEZE_RATIO := 4.0
const CEILING_DB := -21.0
# Far off: most of the treble gone, a big wet room, and one soft slap back off something far away, like music across a
# paddock. Tuned by ear.
const FAR_LOW_PASS_HZ := 600.0
const ECHO_ROOM := 0.35
const ECHO_DAMPING := 0.8
const ECHO_WET := 0.15
const ECHO_DRY := 0.9
const ECHO_PREDELAY_MSEC := 20.0
# Out in the open there's hardly any reverb, just separate echoes coming back off the hills and the tree line,
# one from each side.
const SLAP_MSEC := 520.0
const SLAP_PAN := -0.4
const SECOND_ECHO_MSEC := 1150.0
const SECOND_ECHO_DB := -15.0
const SECOND_ECHO_PAN := 0.5
const SLAP_DB := -9.0
const SLAP_FEEDBACK_DB := -20.0
const SLAP_LOW_PASS_HZ := 2000.0
# A radio straight out to one side is this much quieter in the far ear (dB), so it sounds like it's coming from a spot.
const EAR_GAP_DB := 9.0
# Nearer than this (tiles), a radio is on top of me and sounds centred.
const ON_TOP := 0.05

# The static's sound, made once.
static var _hiss: AudioStreamWAV = null

# Makes a station's stream from its key. Tests give fake sources here, so nothing goes on the network.
var make_stream: Callable = func(key: String) -> StationStream: return StationStream.new(RadioSources.for_station(key))
# My Radio slider, and the music that fades down while a radio is loud and plays on radios tuned to Game music.
var volume: RadioVolume
var music: Music

# Station key -> {"stream": StationStream, "idle": seconds since nothing chose it, 0 while chosen}.
var _live := {}
# Stopped and not yet joined.
var _ending: Array[StationStream] = []
# Station key -> seconds it has been wanted without a stream yet.
var _waits := {}
# The stations chosen this frame, loudest first.
var _wanted: Array = []
# Build id -> Heard, for each radio that's on and loud enough to hear.
var _players := {}
var _duck := 1.0


# One radio being heard: its station, its clear and far players and static, and where it reads its stream.
class Heard:
	var key := ""
	# On the Radio bus, and on the Radio far bus. Both play the same sound, in step.
	var sound: AudioStreamPlayer2D
	var far: AudioStreamPlayer2D
	var crackle: AudioStreamPlayer2D
	var stream: StationStream = null
	var reader := 0
	var rate := 0
	var playback: AudioStreamGeneratorPlayback = null
	var far_playback: AudioStreamGeneratorPlayback = null
	var track: AudioStream = null
	# The song picked on Game music, or "" to play in step with the music behind.
	var chosen := ""
	# Until when (Time.get_ticks_msec()) the player still has the station's own sound to play.
	var sounding_until := 0
	# When (Time.get_ticks_msec()) Game music was last started or put back in step.
	var stepped_at := 0


func _init(with_music: Music = null, radio_volume: RadioVolume = null) -> void:
	music = with_music
	volume = radio_volume if radio_volume != null else RadioVolume.new()
	add_child(volume)


func _enter_tree() -> void:
	make_buses()


# Every thread is stopped and joined before this goes.
func _exit_tree() -> void:
	stop_all()


# The Radio and Radio far buses, each made once, sending to Master. Their gain is fixed so a radio up close stays below
# the bell.
static func make_buses() -> void:
	_make_bus(BUS, LOW_PASS_HZ, [])
	var echo := AudioEffectReverb.new()
	echo.room_size = ECHO_ROOM
	echo.damping = ECHO_DAMPING
	echo.wet = ECHO_WET
	echo.dry = ECHO_DRY
	echo.predelay_msec = ECHO_PREDELAY_MSEC
	var slap := AudioEffectDelay.new()
	slap.tap1_active = true
	slap.tap1_delay_ms = SLAP_MSEC
	slap.tap1_level_db = SLAP_DB
	slap.tap1_pan = SLAP_PAN
	slap.tap2_active = true
	slap.tap2_delay_ms = SECOND_ECHO_MSEC
	slap.tap2_level_db = SECOND_ECHO_DB
	slap.tap2_pan = SECOND_ECHO_PAN
	slap.feedback_active = true
	slap.feedback_delay_ms = SLAP_MSEC
	slap.feedback_level_db = SLAP_FEEDBACK_DB
	slap.feedback_lowpass = SLAP_LOW_PASS_HZ
	_make_bus(FAR_BUS, FAR_LOW_PASS_HZ, [slap, echo])


# The small speaker: bass and treble cut at high_cut_hz, a bump in the middle, soft overdrive, a squeeze, the echoes if
# there are any, and a ceiling.
static func _make_bus(named: String, high_cut_hz: float, echoes: Array[AudioEffect]) -> void:
	var bus := AudioServer.get_bus_index(named)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, named)
		var low_cut := AudioEffectHighPassFilter.new()
		low_cut.cutoff_hz = HIGH_PASS_HZ
		var high_cut := AudioEffectLowPassFilter.new()
		high_cut.cutoff_hz = high_cut_hz
		var mid := AudioEffectEQ6.new()
		mid.set_band_gain_db(MID_HZ_BAND, MID_BUMP_DB)
		var drive := AudioEffectDistortion.new()
		drive.mode = DRIVE_MODE
		drive.drive = DRIVE
		var squeeze := AudioEffectCompressor.new()
		squeeze.threshold = SQUEEZE_DB
		squeeze.ratio = SQUEEZE_RATIO
		var ceiling := AudioEffectHardLimiter.new()
		ceiling.ceiling_db = CEILING_DB
		var chain: Array[AudioEffect] = [low_cut, high_cut, mid, drive, squeeze]
		chain.append_array(echoes)
		chain.append(ceiling)
		for effect in chain:
			AudioServer.add_bus_effect(bus, effect)
	AudioServer.set_bus_send(bus, "Master")
	AudioServer.set_bus_volume_db(bus, RadioDial.BUS_DB)


# 1 within LOUDEST_WITHIN tiles, nothing from reach on, and falling off gently between, so a radio far off is still
# heard, muffled, rather than near silent: about 0.44 three-quarters out and 0.1 near the edge. Nothing at all with a
# reach that short.
static func loudness(far: float, reach: float) -> float:
	if reach <= RadioDial.LOUDEST_WITHIN:
		return 0.0
	var out := clampf((far - RadioDial.LOUDEST_WITHIN) / (reach - RadioDial.LOUDEST_WITHIN), 0.0, 1.0)
	return 1.0 - out * out


# How far off a radio sounds: 0 (clear) out to CLEAR_UNTIL of its reach, 1 (all distant) at the edge, smooth between.
static func distance_mix(far: float, reach: float) -> float:
	return smoothstep(RadioDial.CLEAR_UNTIL * reach, reach, far)


# Which side of me a radio is on, from -1 (straight out to my left) to 1 (straight out to my right), right being the
# camera's right as it's turned. Straight ahead, behind, or on top of me is 0.
static func side_of(ears: Vector2, at: Vector2, right: Vector2) -> float:
	var off := at - ears
	if off.length() < ON_TOP:
		return 0.0
	return clampf(off.normalized().dot(right.normalized()), -1.0, 1.0)


# The (left, right) gains Godot gives a 2D player at side * spread() of the screen's width off its middle, with
# panning_strength 1: pan = offset * 2d_panning_strength * 0.5, left 0.5 - pan, right 0.5 + pan. (Measured in Godot 4.8,
# with a steady tone on a captured bus: it matches to the fourth place.)
static func ears(side: float) -> Vector2:
	var pan := clampf(side, -1.0, 1.0) * spread() * _panning() * 0.5
	return Vector2(0.5 - pan, 0.5 + pan)


# How far off the screen's middle, as a share of its width, puts the far ear EAR_GAP_DB down for a radio straight out to
# one side.
static func spread() -> float:
	var k := db_to_linear(-EAR_GAP_DB)
	return 0.5 * (1.0 - k) / (1.0 + k) / (_panning() * 0.5)


static func _panning() -> float:
	var strength: float = ProjectSettings.get_setting("audio/general/2d_panning_strength", 0.5)
	return maxf(strength, 0.01)


# How much of a radio goes to the clear player (x) and the far one (y), so it's as loud all the way across.
static func clear_and_far(mix: float) -> Vector2:
	return Vector2(cos(mix * PI / 2.0), sin(mix * PI / 2.0))


# The live stations to stream, loudest first, at most MOST_STREAMS. heard is [{"id", "station", "loud"}], playing the
# stations streaming now (not lingering). A station counts as loud as its loudest radio. Game music and radios at 0
# never count. One already playing keeps its place unless another is louder by more than KEEPS_BY.
static func choose(heard: Array, playing: Array) -> Array:
	var loudest := {}
	for one: Dictionary in heard:
		var key: String = one.station
		var loud: float = one.loud
		if key == "game" or loud <= 0.0:
			continue
		var before: float = loudest.get(key, 0.0)
		loudest[key] = maxf(before, loud)
	var held := {}
	for key: String in loudest:
		var loud: float = loudest[key]
		held[key] = loud * RadioDial.KEEPS_BY if key in playing else loud
	var keys: Array = loudest.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
		var first: float = held[a]
		var second: float = held[b]
		if first != second:
			return first > second
		if (a in playing) != (b in playing):
			return a in playing
		return a < b)
	var out := keys.slice(0, RadioDial.MOST_STREAMS)
	out.sort_custom(func(a: String, b: String) -> bool:
		var first: float = loudest[a]
		var second: float = loudest[b]
		return first > second if first != second else a < b)
	return out


# is_away is while I'm in town: the stop's radios are miles off, so none is heard, and what was playing winds down as when I
# walk out of earshot.
func step(seconds: float, ears: Vector2, is_away := false) -> void:
	_join_finished()
	var heard := [] if is_away else _heard(ears)
	_wanted = choose(heard, _playing())
	_keep_streams(seconds)
	_keep_players(heard)
	_duck = 1.0
	for one: Dictionary in heard:
		var mix: float = one.mix
		_duck = minf(_duck, mix)
	if music != null:
		music.duck = _duck


# Sets every stream's stop flag, then joins them all. Nothing plays after.
func stop_all() -> void:
	for key: String in _live.keys():
		_stop(key)
	for id: int in _players.keys():
		_drop(id)
	for stream in _ending:
		stream.join()
	_ending.clear()
	_waits.clear()
	_wanted = []
	_duck = 1.0
	# At quit the music may already be gone.
	if is_instance_valid(music):
		music.duck = 1.0


# How loud the background music may be: 0 while I'm in the clear part of a radio that's on (crackling or not), back up
# by degrees through its muffled part, and 1 out of earshot. The radio that sounds clearest where I stand decides. The
# music eases towards this, out and back in.
func duck() -> float:
	return _duck


# Nothing streaming, waiting, playing or left to join, so stop_all has nothing to do.
func is_quiet() -> bool:
	return _live.is_empty() and _ending.is_empty() and _players.is_empty() and _waits.is_empty()


# "off", "tuning", "playing", "no_signal" (the station isn't answering and the sound has run out), or "static" (on,
# but two louder stations have this PC's streams, so it plays soft static until it's one of the two loudest).
func status_of(id: int) -> String:
	var builds: Dictionary = Session.state.get("builds", {})
	var build: Dictionary = builds.get(id, {})
	if not _is_radio(build):
		return "off"
	var tune := RadioDial.fields(build)
	var is_on: bool = tune.is_on
	var key: String = tune.station
	if not is_on:
		return "off"
	if key == "game":
		return "playing"
	if key in _wanted and _live.has(key):
		var stream: StationStream = _live[key].stream
		var radio: Heard = _players.get(id)
		return _status(radio) if radio != null and radio.stream == stream else stream.status()
	return "tuning" if key in _wanted else "static"


# The song a radio on Game music plays: the one picked on it, or else the one playing behind. "" for none.
func song_of(id: int) -> String:
	var builds: Dictionary = Session.state.get("builds", {})
	var picked: String = RadioDial.fields(builds.get(id, {})).track
	if picked != "":
		return picked
	return music.track if music != null and RadioDial.is_song(music.track) else ""


# The stations streaming now, lingering ones too. For tests.
func streams() -> Array:
	var out := _live.keys()
	out.sort()
	return out


# The radios with a player. For tests.
func heard() -> Array:
	var out := _players.keys()
	out.sort()
	return out


# The station whose stream this radio's player reads, or "". For tests.
func listening(id: int) -> String:
	var radio: Heard = _players.get(id)
	if radio == null or radio.stream == null:
		return ""
	for key: String in _live:
		if _live[key].stream == radio.stream:
			return key
	return ""


# The stations chosen in the last step. For tests.
func wanted() -> Array:
	return _wanted.duplicate()


# Streams stopped and not yet joined. For tests.
func ending() -> int:
	return _ending.size()


static func _is_radio(build: Dictionary) -> bool:
	var left: int = build.get("left", 0)
	return RadioDial.is_radio(build.get("what", "")) and left <= 0


# Every radio that's on and loud enough to hear: {"id", "station", "track", "loud", "mix", "side"}, mix being its
# distance_mix and side its side_of me.
func _heard(ears: Vector2) -> Array:
	var out := []
	var personal := volume.level()
	var builds: Dictionary = Session.state.get("builds", {})
	for id: int in builds:
		var build: Dictionary = builds[id]
		if not _is_radio(build):
			continue
		var tune := RadioDial.fields(build)
		var is_on: bool = tune.is_on
		var knob: int = tune.volume
		var at := Plot.middle_of(build)
		var far := ears.distance_to(at)
		var reach := RadioDial.reach(knob)
		var loud := loudness(far, reach) * knob / float(RadioDial.MOST_VOLUME) * personal
		if is_on and loud > 0.0:
			out.append({"id": id, "station": tune.station, "track": tune.track, "loud": loud, "mix": distance_mix(far, reach), "side": side_of(ears, at, Iso.heard_right())})
	return out


func _playing() -> Array:
	return _live.keys().filter(func(key: String) -> bool: return _live[key].idle == 0.0)


func _keep_streams(seconds: float) -> void:
	for key: String in _waits.keys():
		if not key in _wanted:
			_waits.erase(key)
	for key: String in _live.keys():
		var one: Dictionary = _live[key]
		if key in _wanted:
			one.idle = 0.0
			continue
		var idle: float = one.idle
		one.idle = idle + seconds
		if idle + seconds >= RadioDial.LINGER:
			_stop(key)
	for key: String in _wanted:
		if _live.has(key):
			continue
		var waited: float = _waits.get(key, 0.0)
		_waits[key] = waited + seconds
		if waited + seconds >= WANTED_FOR:
			_start(key)


# Never more than MOST_STREAMS + 1 at once: the one that has lingered longest makes way.
func _start(key: String) -> void:
	while _live.size() >= RadioDial.MOST_STREAMS + 1:
		var oldest := ""
		var longest := 0.0
		for other: String in _live:
			var idle: float = _live[other].idle
			if idle > longest:
				oldest = other
				longest = idle
		if oldest == "":
			break
		_stop(oldest)
	var stream: StationStream = make_stream.call(key)
	stream.start()
	_live[key] = {"stream": stream, "idle": 0.0}
	_waits.erase(key)


func _stop(key: String) -> void:
	var stream: StationStream = _live[key].stream
	_live.erase(key)
	stream.stop()
	_ending.append(stream)
	for radio: Heard in _players.values():
		if radio.stream == stream:
			_detach(radio)


func _join_finished() -> void:
	for stream in _ending.duplicate():
		if stream.is_finished():
			stream.join()
			_ending.erase(stream)


func _keep_players(heard: Array) -> void:
	var here := {}
	for one: Dictionary in heard:
		here[one.id] = one
	for id: int in _players.keys():
		if not here.has(id):
			_drop(id)
	for one: Dictionary in heard:
		var id: int = one.id
		var key: String = one.station
		var loud: float = one.loud
		var mix: float = one.mix
		var side: float = one.side
		if not _players.has(id):
			_players[id] = _new_heard()
		var radio: Heard = _players[id]
		if radio.key != key:
			_detach(radio)
			radio.key = key
		var crackles := false
		if key == "game":
			var song: String = one.track
			if song != radio.chosen:
				_detach(radio)
				radio.chosen = song
			if song == "":
				_play_track(radio)
			else:
				_play_song(radio, song)
		elif key in _wanted and _live.has(key):
			var stream: StationStream = _live[key].stream
			if radio.stream != stream:
				_detach(radio)
				radio.stream = stream
				radio.reader = stream.add_reader()
			_fill(radio)
			crackles = _status(radio) in ["tuning", "no_signal"]
		else:
			# Waiting a moment before streaming, or held back by two louder stations: soft static.
			_detach(radio)
			crackles = true
		for player: AudioStreamPlayer2D in [radio.sound, radio.far, radio.crackle]:
			_place(player, side)
		var share := clear_and_far(mix)
		radio.sound.volume_db = Volume.to_db(loud * share.x)
		radio.far.volume_db = Volume.to_db(loud * share.y)
		radio.crackle.volume_db = Volume.to_db(loud * STATIC_LOUD)
		if crackles and not radio.crackle.playing:
			radio.crackle.play(randf() * STATIC_SECONDS)
		elif not crackles and radio.crackle.playing:
			radio.crackle.stop()


# The stream's own word, except that "no_signal" waits until what the player holds has run out.
func _status(radio: Heard) -> String:
	var now := radio.stream.status()
	return "playing" if now == "no_signal" and Time.get_ticks_msec() < radio.sounding_until else now


# Tops both players up to FILL_AHEAD seconds from the stream: pulled once, and the same sound pushed into each, as much as
# both have room for. The players are made afresh whenever the stream's rate changes.
func _fill(radio: Heard) -> void:
	var rate := radio.stream.rate()
	if rate <= 0:
		return
	if rate != radio.rate:
		radio.playback = _generate(radio.sound, rate)
		radio.far_playback = _generate(radio.far, rate)
		radio.rate = rate
	if radio.playback == null or radio.far_playback == null:
		return
	var room := mini(radio.playback.get_frames_available(), radio.far_playback.get_frames_available())
	if room <= 0:
		return
	var sound := radio.stream.pull(radio.reader, room)
	radio.playback.push_buffer(sound)
	radio.far_playback.push_buffer(sound)
	# What hasn't come yet is silence at the end.
	var real := sound.size() - sound.count(Vector2.ZERO)
	if real > 0:
		var held := maxi(int(FILL_AHEAD * rate) - room, 0)
		radio.sounding_until = Time.get_ticks_msec() + int(1000.0 * (held + real) / rate)


# A player on a fresh generator at this rate, playing, and where to push its sound.
static func _generate(player: AudioStreamPlayer2D, rate: int) -> AudioStreamGeneratorPlayback:
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = rate
	generator.buffer_length = FILL_AHEAD
	player.stream = generator
	player.play()
	return player.get_stream_playback() as AudioStreamGeneratorPlayback


# Game music: the track the time of day calls for, at the same place as the music playing behind, so the two are heard
# as one. Both players play it, started together so they stay in step. Quiet while the music rests between plays.
func _play_track(radio: Heard) -> void:
	var track: AudioStream = music.current_stream() if music != null else null
	var at: float = music.current_position() if music != null else -1.0
	if track != radio.track:
		radio.track = track
		radio.sound.stream = track
		radio.far.stream = track
	if track == null:
		return
	var now := Time.get_ticks_msec()
	if at < 0.0:
		radio.sound.stop()
		radio.far.stop()
	elif not radio.sound.playing or not radio.far.playing:
		_play_both(radio, at)
		radio.stepped_at = now
	else:
		var apart := absf(radio.sound.get_playback_position() - at)
		if apart > IN_STEP and apart < AT_THE_LOOP and now - radio.stepped_at >= STEP_AGAIN_MSEC:
			_play_both(radio, at)
			radio.stepped_at = now


# A song picked on Game music: from the top when it's picked or first heard here, round and round, on both players.
# One with a rest between plays starts again straight away.
func _play_song(radio: Heard, song: String) -> void:
	var track := Music.song_stream(song)
	if track != radio.track:
		radio.track = track
		radio.sound.stream = track
		radio.far.stream = track
		_play_both(radio, 0.0)
	elif not radio.sound.playing or not radio.far.playing:
		_play_both(radio, 0.0)


func _play_both(radio: Heard, at: float) -> void:
	radio.sound.play(at)
	radio.far.play(at)


# Lets go of the stream or track, and goes quiet.
func _detach(radio: Heard) -> void:
	if radio.stream == null and radio.track == null and radio.sound.stream == null and radio.far.stream == null:
		return
	if radio.stream != null:
		radio.stream.drop_reader(radio.reader)
	radio.stream = null
	radio.reader = 0
	radio.rate = 0
	radio.playback = null
	radio.far_playback = null
	radio.track = null
	radio.chosen = ""
	radio.sounding_until = 0
	for player: AudioStreamPlayer2D in [radio.sound, radio.far]:
		player.stop()
		player.stream = null


func _drop(id: int) -> void:
	var radio: Heard = _players[id]
	_detach(radio)
	radio.sound.queue_free()
	radio.far.queue_free()
	radio.crackle.queue_free()
	_players.erase(id)


func _new_heard() -> Heard:
	var radio := Heard.new()
	radio.sound = _player(BUS)
	radio.far = _player(FAR_BUS)
	radio.crackle = _player(BUS)
	radio.crackle.stream = _static()
	return radio


func _player(bus: String) -> AudioStreamPlayer2D:
	var out := AudioStreamPlayer2D.new()
	out.bus = bus
	out.max_distance = 100000.0
	out.attenuation = 0.0
	out.panning_strength = 1.0
	add_child(out)
	return out


# Left or right of the screen's middle by which side of me it's on: see ears.
func _place(player: AudioStreamPlayer2D, side: float) -> void:
	var screen := get_viewport().get_visible_rect().size
	player.position = Vector2(screen.x / 2.0 + side * spread() * screen.x, screen.y / 2.0)


# Soft hiss that swells and fades, with the odd crackle, going round and round.
static func _static() -> AudioStreamWAV:
	if _hiss != null:
		return _hiss
	var luck := RandomNumberGenerator.new()
	luck.seed = 1949
	var frames := int(STATIC_SECONDS * STATIC_RATE)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var soft := 0.0
	for i in frames:
		soft = lerpf(soft, luck.randf_range(-1.0, 1.0), 0.35)
		# Three whole swells to a loop, so it goes round without a seam.
		var swell := 0.75 + 0.25 * sin(TAU * 3.0 * i / frames)
		var pop := luck.randf_range(-1.0, 1.0) if luck.randf() < 0.0004 else 0.0
		data.encode_s16(i * 2, int(clampf(soft * 0.5 * swell + pop * 0.6, -1.0, 1.0) * 32767.0))
	_hiss = AudioStreamWAV.new()
	_hiss.format = AudioStreamWAV.FORMAT_16_BITS
	_hiss.mix_rate = STATIC_RATE
	_hiss.stereo = false
	_hiss.data = data
	_hiss.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_hiss.loop_begin = 0
	_hiss.loop_end = frames
	return _hiss
