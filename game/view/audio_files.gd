class_name AudioFiles

# The songs and sounds, as open files anyone can look at: the music and sounds folders beside Tallowwood.exe, or the
# project's own two while it's being made. They're opened the same way in both, so what's tested is what's played. The
# export leaves them out of the game's pack, and tools/build.ps1 puts them beside it.
# One that's missing or won't open is silent, and the title screen says so.

# How long a silence goes on in place of a song, and in place of a sound that's over in a moment.
const SONG_SECONDS := 60.0
const SOUND_SECONDS := 0.1
const QUIET_RATE := 1000

# Where the two folders are. Tests point it somewhere else.
static var folder := OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("res://")

# {[seconds, loops]: AudioStreamWAV}, and those that were there but wouldn't open: {file: true}.
static var _quiet := {}
static var _broken := {}


# file is as in the project, like "res://music/day.ogg". The same one each time while anyone still has it, so whatever
# plays it can stay in step. null if it's missing or won't open.
static func open(file: String) -> AudioStreamOggVorbis:
	if ResourceLoader.has_cached(file):
		return ResourceLoader.get_cached_ref(file)
	var path := path_of(file)
	if _broken.has(file) or not FileAccess.file_exists(path):
		return null
	var out := AudioStreamOggVorbis.load_from_file(path)
	if out == null:
		_broken[file] = true
		return null
	out.resource_path = file
	return out


static func path_of(file: String) -> String:
	return folder.path_join(file.trim_prefix("res://"))


# Nothing at all, for as long as it says, to play in place of one that's missing. The same one each time.
static func quiet(seconds: float, loops: bool) -> AudioStreamWAV:
	var key := [seconds, loops]
	if not _quiet.has(key):
		var out := AudioStreamWAV.new()
		out.format = AudioStreamWAV.FORMAT_8_BITS
		out.mix_rate = QUIET_RATE
		var data := PackedByteArray()
		data.resize(int(seconds * QUIET_RATE))
		out.data = data
		out.loop_mode = AudioStreamWAV.LOOP_FORWARD if loops else AudioStreamWAV.LOOP_DISABLED
		out.loop_end = data.size()
		_quiet[key] = out
	return _quiet[key]


# Every song and sound that isn't there, or wouldn't open when it was wanted.
static func missing() -> Array:
	return (Music.files() + Sounds.files()).filter(func(file): return _broken.has(file) or not FileAccess.file_exists(path_of(file)))
