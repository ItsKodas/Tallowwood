class_name Sounds
extends Volume

# Plays every sound that isn't music. They're all made by sounds/make-sounds.py in the project's folder, apart from the rain,
# wind and thunder, which sounds/rain-sounds.py makes. Most have several takes, so nothing's heard the same twice running.
# LandSounds says what happens where.

const SETTINGS_FILE := "user://sounds.json"
const BUS := "Sounds"
# How many takes there are of each. One that goes round and round has none.
const TAKES := {
	"chop": 7, "timber": 3, "pick": 7, "crumble": 3, "wedge": 5, "hollow": 4, "groan": 3, "split": 3, "scythe": 6, "brush": 5, "hammer": 8, "finished": 3,
	"put_wood": 5, "put_stone": 5, "put_leafy": 5, "piece_timber": 5, "piece_stone": 5, "pulled_down": 4, "moved": 4, "lifted": 4,
	"step_grass": 8, "step_gravel": 8, "step_boards": 8, "step_stone": 8,
	"door_open": 3, "door_close": 3, "store_open": 3, "store_close": 3, "sign": 3, "cloth": 3, "ca_ching": 4, "bell": 3, "chirp": 3,
	"saw": 8, "mallet": 5, "chisel": 6, "break_stick": 6, "crush": 6, "stacked": 3, "air_brake": 3, "car_door": 4, "train_horn": 2,
	"marsh_frog": 3, "banjo_frog": 3, "boobook": 2, "whipbird": 2,
	"tick": 6, "press": 5, "back": 4, "open_up": 4, "shut": 4, "cant": 3, "pencil": 6, "rub_out": 3, "knock": 3, "buzz": 3, "toot": 4, "thud": 3,
	"thunder": 3, "basket": 3, "plunge": 3, "drip": 4, "wheel": 4, "ore_cart": 2, "grind": 3, "rocket": 3, "firework": 5,
}
const LOOPS := ["engine_ute", "engine_truck", "tyres", "siren", "train", "freight", "fire", "leaves", "crickets", "cicadas", "sizzle", "rain_light", "rain_heavy", "wind", "fry", "smoke_alarm"]
# At once. Past this, the oldest makes way.
const MOST := 28
# The same thing from lots of places in one moment is one sound.
const APART_MSEC := 45
# Half as loud this far off, and not worth playing past the last.
const HALF_AT := 7.0
const GONE_AT := 34.0
# Each one a little higher or lower.
const UNEVEN := 0.04
const MOST_GAIN := 1.6
const LOOPS_FADE := 3.5

# The one that's playing, for whatever has no other way to ask.
static var here: Sounds = null

# Where I'm listening from, and where a place is on the screen. Main says.
var ears := Vector2.ZERO
var on_screen := Callable()

var _streams := {}
var _last := {}
var _when := {}
var _voices: Array[AudioStreamPlayer2D] = []
# {what it's called: {player, loud, wants}}
var _loops := {}
var _luck := RandomNumberGenerator.new()


func _init() -> void:
	settings_path = SETTINGS_FILE
	_luck.randomize()


func _enter_tree() -> void:
	here = self
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
		# However much happens at once, it never crackles.
		AudioServer.add_bus_effect(AudioServer.bus_count - 1, AudioEffectHardLimiter.new())
	get_tree().node_added.connect(_hear_button)


func _exit_tree() -> void:
	here = null
	get_tree().node_added.disconnect(_hear_button)


func _ready() -> void:
	load_settings()
	for name in TAKES:
		_streams[name] = range(TAKES[name]).map(func(i): return _take(take_file(name, i)))
	for name in LOOPS:
		_streams[name] = _loop(loop_file(name))


func _process(delta: float) -> void:
	for key in _loops.keys():
		var one: Dictionary = _loops[key]
		one.loud = lerpf(one.loud, one.wants, 1.0 - exp(-LOOPS_FADE * delta))
		one.wants = 0.0
		if one.loud < 0.001:
			one.player.queue_free()
			_loops.erase(key)
		else:
			one.player.volume_db = to_db(one.loud)


# Where the takes of one are, from 0, and where one that goes round and round is.
static func take_file(name: String, take: int) -> String:
	return "res://sounds/%s-%d.ogg" % [name, take + 1]


static func loop_file(name: String) -> String:
	return "res://sounds/%s.ogg" % name


# Every file the sounds are in.
static func files() -> Array:
	var out := LOOPS.map(loop_file)
	for name in TAKES:
		out.append_array(range(TAKES[name]).map(func(i): return take_file(name, i)))
	return out


static func _take(file: String) -> AudioStream:
	var stream := AudioFiles.open(file)
	return stream if stream != null else AudioFiles.quiet(AudioFiles.SOUND_SECONDS, false)


static func _loop(file: String) -> AudioStream:
	var stream := AudioFiles.open(file)
	if stream == null:
		return AudioFiles.quiet(AudioFiles.SONG_SECONDS, true)
	stream.loop = true
	return stream


# From anywhere, if there's anyone to play it.
static func ui(name: String, loud := 1.0) -> void:
	if here != null:
		here.play(name, loud)


# In my ears, not anywhere on the land.
func play(name: String, loud := 1.0, high := 1.0) -> void:
	_start(name, loud, high, null)


# The same as play_at, from whatever has no way to ask for Sounds.
static func hear_at(name: String, at: Vector2, loud := 1.0, high := 1.0) -> void:
	if here != null:
		here.play_at(name, at, loud, high)


# On the land. least is how loud it still is from anywhere.
func play_at(name: String, at: Vector2, loud := 1.0, high := 1.0, least := 0.0) -> void:
	var heard := maxf(loudness(at), least)
	if heard > 0.0:
		_start(name, loud * heard, high, at)


func loudness(at: Vector2) -> float:
	return fades(ears.distance_to(at))


static func fades(far: float) -> float:
	return 0.0 if far >= GONE_AT else 1.0 / (1.0 + pow(far / HALF_AT, 2.0)) * (1.0 - smoothstep(GONE_AT * 0.7, GONE_AT, far))


# Keeps something going round and round. It has to be asked for every frame, and fades away once it isn't.
func keep(key: String, name: String, loud: float, high := 1.0, at: Variant = null) -> void:
	if not _loops.has(key):
		if loud <= 0.002:
			return
		var player := _player()
		player.stream = _streams[name]
		player.volume_db = SILENT_DB
		player.play(_luck.randf() * player.stream.get_length())
		_loops[key] = {"player": player, "loud": 0.0, "wants": 0.0}
	var one: Dictionary = _loops[key]
	one.wants = loud
	one.player.pitch_scale = high
	_place(one.player, at)


# What's playing now, for tests.
func sounding() -> Array:
	return _loops.keys()


func _start(name: String, loud: float, high: float, at: Variant) -> void:
	var now := Time.get_ticks_msec()
	if not _streams.has(name) or now - _when.get(name, -APART_MSEC) < APART_MSEC or muted:
		return
	_when[name] = now
	_voices = _voices.filter(func(one): return is_instance_valid(one) and not one.is_queued_for_deletion())
	if _voices.size() >= MOST:
		_voices.pop_front().queue_free()
	var player := _player()
	player.stream = _streams[name][_another(name)]
	player.volume_db = to_db(loud)
	player.pitch_scale = high * _luck.randf_range(1.0 - UNEVEN, 1.0 + UNEVEN)
	_place(player, at)
	player.finished.connect(player.queue_free)
	_voices.append(player)
	player.play()


# Never the same take twice running.
func _another(name: String) -> int:
	var many: int = TAKES[name]
	var out := _luck.randi() % many
	if out == _last.get(name, -1):
		out = (out + 1 + _luck.randi() % (many - 1)) % many
	_last[name] = out
	return out


# How loud it is comes from LandSounds, so the only thing left to these is which side it's on.
func _player() -> AudioStreamPlayer2D:
	var out := AudioStreamPlayer2D.new()
	out.bus = BUS
	out.max_distance = 100000.0
	out.attenuation = 0.0
	out.panning_strength = 0.7
	add_child(out)
	return out


func _place(player: AudioStreamPlayer2D, at: Variant) -> void:
	var middle := get_viewport().get_visible_rect().size / 2.0
	var spot: Vector2 = middle if at == null or not on_screen.is_valid() else on_screen.call(Vector3(at.x, 0.0, at.y))
	player.position = Vector2(clampf(spot.x, -middle.x, middle.x * 3.0), middle.y)


# The middle of the slider is how they were made. They're already close to as loud as a PC goes, so the top isn't much more.
func bus_gain() -> float:
	return gain() * 4.0 if volume <= 0.5 or muted else lerpf(1.0, MOST_GAIN, (volume - 0.5) * 2.0)


func _apply() -> void:
	var bus := AudioServer.get_bus_index(BUS)
	if bus >= 0:
		AudioServer.set_bus_volume_db(bus, to_db(bus_gain()))
		AudioServer.set_bus_mute(bus, gain() == 0.0)
	super()


# Every button there ever is ticks as the mouse comes onto it, and knocks when it's pressed.
func _hear_button(node: Node) -> void:
	if node is BaseButton and not node.mouse_entered.is_connected(_on_button_entered):
		node.mouse_entered.connect(_on_button_entered.bind(node))
		node.pressed.connect(play.bind("press"))


func _on_button_entered(button: BaseButton) -> void:
	if not button.disabled:
		play("tick")
