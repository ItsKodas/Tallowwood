extends Node

# The trailer: plays the shots of shots.gd in order, each from its scene in scenes/, with its camera move and its line of
# text, over the song as cut.gd cuts it. Everything goes by the frames' own time (_process's delta), never the clock on the
# wall, so movie mode records it in step with the music however slowly each frame is drawn.
#
# Options, after "--":
#   --from <scene>   start at that shot, with the music where it is then
#   --only <scene>   just that shot
#   --cut-only       the music over black, for listening to the cut
# It quits when the trailer ends. While it's being filmed (movie mode), the first error anywhere stops it with exit code 1,
# so a film with something broken in it never passes for a good one.

const Cut := preload("res://tools/trailer/cut.gd")
const Shots := preload("res://tools/trailer/shots.gd")
const Stage := preload("res://tools/trailer/stage.gd")
const Scene := preload("res://tools/trailer/scene.gd")
const Words := preload("res://tools/trailer/words.gd")

const SCENES := "res://tools/trailer/scenes/%s.gd"
# Where the trailer is filmed: the land the game grows for this number.
const LAND := 7
# Seconds of the song past the furthest the trailer plays, so it never runs off its end.
const SONG_SPARE := 0.2
# The song's own way out, so the opening can muffle it and nothing else.
const SONG_BUS := "Trailer song"

# Read from the command line in _ready unless set before then: {from, only, cut_only}, and silent for tests (no song).
var options := {}
# The trailer's time, in seconds from its start.
var clock := 0.0

var stage := Stage.new()
var words := Words.new()
var _end := 0.0
var _shot := -1
var _scene: RefCounted = null
# Where the camera started this shot, and how far it drifts over it, on the land.
var _from := Vector2.ZERO
var _drift := Vector2.ZERO
var _players: Array[AudioStreamPlayer] = []
var _muffle := AudioEffectLowPassFilter.new()
var _is_done := false
var _errors: ErrorCatcher = null


# Every error Godot logs, from any thread, kept until the runner looks at them on its own.
class ErrorCatcher extends Logger:
	var _messages: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		_lock.lock()
		_messages.append("%s (%s:%d in %s)" % [rationale if rationale != "" else code, file, line, function])
		_lock.unlock()

	func first() -> String:
		_lock.lock()
		var out := "" if _messages.is_empty() else _messages[0]
		_lock.unlock()
		return out


static func read_options(args: PackedStringArray) -> Dictionary:
	var out := {}
	for i in args.size():
		match args[i]:
			"--from", "--only":
				if i + 1 < args.size():
					out[args[i].trim_prefix("--")] = args[i + 1]
			"--cut-only":
				out.cut_only = true
	return out


func _ready() -> void:
	# Before Main, which is in here, so the camera and the scenes have moved before the frame is drawn.
	process_priority = -10
	if options.is_empty():
		options = read_options(OS.get_cmdline_user_args())
	if is_filming():
		_errors = ErrorCatcher.new()
		OS.add_logger(_errors)
	var first := 0
	var last := Shots.SHOTS.size() - 1
	for option in ["from", "only"]:
		if options.has(option):
			first = _shot_named(options[option])
			if first < 0:
				_fail("There's no shot called %s in shots.gd." % options[option])
				return
	if options.has("only"):
		last = first
	clock = _start_of(first)
	_end = Shots.length() if last == Shots.SHOTS.size() - 1 else _start_of(last + 1)
	words.visible = not options.get("cut_only", false)
	add_child(words)
	stage.words = words
	if options.get("cut_only", false):
		var black := CanvasLayer.new()
		var dark := ColorRect.new()
		dark.color = Color.BLACK
		dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		black.add_child(dark)
		add_child(black)
	if not options.get("silent", false):
		_load_song()


func _process(delta: float) -> void:
	advance(delta)


# Shows the trailer at the clock's time, then moves the clock on by the frame's time.
func advance(seconds: float) -> void:
	if _is_done:
		return
	if _has_failed():
		return
	if clock >= _end - 0.0001:
		_finish()
		return
	var at := Shots.shot_at(clock)
	if not options.get("cut_only", false):
		var is_new: bool = at.index != _shot
		if is_new:
			_start_shot(at.index)
		_film(at.index, at.into)
		# The new game hasn't had a frame of its own yet, and this one is drawn.
		if is_new:
			stage.settle()
	_sound()
	clock += seconds
	words.step(seconds)


func _start_shot(index: int) -> void:
	_shot = index
	var shot: Dictionary = Shots.SHOTS[index]
	var camera: Dictionary = shot.camera
	# A fresh game starts at the turn kept in the trailer's settings, so the cut is straight to it, with no glide.
	ViewSettings.save_turn(camera.turn, Stage.SETTINGS)
	var path := SCENES % shot.scene
	_scene = load(path).new() if ResourceLoader.exists(path) else Scene.new()
	stage.open(self, LAND, _scene.stop)
	stage.quiet_music()
	stage.look(Plot.START, camera.turn, camera.zoom)
	if not ResourceLoader.exists(path):
		push_warning("The trailer has no scene for %s yet (%s)." % [shot.scene, path])
	_scene.setup(stage)
	_from = stage.main.folks.spot
	# Across and down the screen, as the view starts.
	_drift = Iso.map_direction(camera.drift)
	var text := Shots.text_of(index)
	if not text.carries_on or words.line.text != text.text:
		words.show_line(text.text, text.seconds)


func _film(index: int, into: float) -> void:
	var length := Cut.seconds(Shots.SHOTS[index].bars)
	if Session.is_in():
		stage.look(_from + _drift * clampf(into / length, 0.0, 1.0), stage.turn, stage.zoom)
	_scene.step(stage, into, length)
	if Session.is_in():
		stage.let_camera_through()


# Both players play from the trailer's first frame to its last, each where its piece of the song is, and are only heard
# while their piece is. A player started partway through comes in a little late (about 18 ms in movie mode), out of step
# with the other. A piece moves with the clock and never jumps, so neither player ever seeks.
func _sound() -> void:
	if _players.is_empty():
		return
	_put_band(clock)
	var loud := Cut.volumes(clock, Shots.length())
	for i in _players.size():
		var player := _players[i]
		player.volume_db = maxf(linear_to_db(loud[i]), Volume.SILENT_DB)
		var at: float = clock + Cut.ahead()[i]
		# The first piece's player gets to the end of the song long after it was last heard.
		if not player.playing and at < player.stream.get_length():
			player.play(at)


# How far off the band sounds. Once it's all there, nothing's done to the song.
func _put_band(at: float) -> void:
	var bus := AudioServer.get_bus_index(SONG_BUS)
	_muffle.cutoff_hz = Cut.muffled_at(at)
	AudioServer.set_bus_effect_enabled(bus, 0, Cut.nearness(at) < 1.0)
	AudioServer.set_bus_volume_db(bus, maxf(linear_to_db(Cut.distance_volume(at)), Volume.SILENT_DB))


func _load_song() -> void:
	var path := Cut.song()
	var problem := song_problem(path)
	if problem != "":
		_fail(problem)
		return
	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, SONG_BUS)
	_muffle.db = AudioEffectFilter.FILTER_24DB
	AudioServer.add_bus_effect(AudioServer.bus_count - 1, _muffle)
	var song := AudioStreamWAV.load_from_file(path)
	for i in Cut.ahead().size():
		var player := AudioStreamPlayer.new()
		player.stream = song
		player.bus = SONG_BUS
		add_child(player)
		_players.append(player)


# How far into the song the trailer gets, at the end of the second piece, plus a little to spare.
static func song_needed() -> float:
	return Cut.ahead()[-1] + Shots.length() + SONG_SPARE


# What's wrong with the song at path for the trailer, in words, or "" if nothing.
static func song_problem(path: String) -> String:
	if not FileAccess.file_exists(path):
		return "The trailer's song isn't there: %s. It's the original WAV of Busy Roadhouse at Dusk, kept outside game/ in the project's music/originals folder." % path
	var song := AudioStreamWAV.load_from_file(path)
	if song == null:
		return "The trailer's song at %s couldn't be read as a WAV." % path
	if song.get_length() < song_needed():
		return "The trailer's song at %s should be at least %.1f seconds long for the cut, and is %.1f." % [path, song_needed(), song.get_length()]
	return ""


func _finish() -> void:
	_is_done = true
	for player in _players:
		player.stop()
	_hold_picture()
	stage.close()
	Stage.clean_up()
	if _has_failed():
		return
	_stop_catching()
	get_tree().quit()


# Whether it's being recorded, in movie mode.
static func is_filming() -> bool:
	return OS.has_feature("movie")


# Stops the film at the first error logged while filming.
func _has_failed() -> bool:
	if _errors == null:
		return false
	var error := _errors.first()
	if error == "":
		return false
	_fail("The film stopped at an error, so it isn't a good take: %s" % error)
	return true


func _stop_catching() -> void:
	if _errors != null:
		OS.remove_logger(_errors)
		_errors = null


# The picture as it was last drawn, over everything, so the game closing under it never shows: this frame is drawn too, and
# movie mode records it, as the trailer's last. Without a screen there's no picture to hold.
func _hold_picture() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var picture := get_viewport().get_texture().get_image()
	if picture == null:
		return
	var over := CanvasLayer.new()
	over.layer = words.layer + 1
	var shown := TextureRect.new()
	shown.texture = ImageTexture.create_from_image(picture)
	shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shown.stretch_mode = TextureRect.STRETCH_SCALE
	shown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shown.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over.add_child(shown)
	add_child(over)


func _fail(why: String) -> void:
	_stop_catching()
	push_error(why)
	printerr(why)
	_is_done = true
	stage.close()
	Stage.clean_up()
	get_tree().quit(1)


static func _shot_named(scene: String) -> int:
	for i in Shots.SHOTS.size():
		if Shots.SHOTS[i].scene == scene:
			return i
	return -1


static func _start_of(index: int) -> float:
	var at := 0.0
	for i in index:
		at += Cut.seconds(Shots.SHOTS[i].bars)
	return at
