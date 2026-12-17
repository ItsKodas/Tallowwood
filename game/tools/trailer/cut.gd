extends RefCounted

# The trailer's music: "Storms Rolling In", cut in two pieces. The opening piece plays from the first bar line to FIRST_END, and
# the second piece picks up at SECOND_FROM, on the cut to the time-lapse.
#
# How it was measured (numpy, on music/originals/Storms Rolling In.wav, mono at 22 kHz):
# - Tempo: the log-magnitude spectral flux (an onset strength) at 5.8 ms steps, scored against a beat comb at tempos from 91.2 to
#   91.8 BPM in 0.005 steps and every phase. It peaks sharply at 91.495 BPM. The first and second halves of the song alone
#   give 91.60 and 91.48, so it holds steady. (A rough autocorrelation had said 92.2; the comb is the better number.)
# - First bar line: the comb's best phase puts a beat at 0.0711 s. Which of the four beats is the downbeat: the low band (40 to
#   180 Hz) is 1.5 times its average on that beat and about 0.8 on the others, and its big hits fall on every eighth beat
#   from beat 8 (bar 2). So that beat is the one, and the bars run from there.
# - The opening ends after 15 bars, at 39.42 s, which is near 40 s.
# - The second piece: the bar lines from 36 to 44 bars in, with the loudness (RMS) of a bar and the next compared to the
#   opening's last two bars (14 and 15). The song's loudest stretch is about 2:00 to 2:30, so the second piece has to start
#   near 105 s to carry it. Bar 40 (104.995 s) is the start of the section after the breakdown at bar 39: its RMS
#   (0.180 and 0.164) is close to bars 14 and 15 (0.175 and 0.170). The second piece then plays about 52.3 s, to about 157.3 s,
#   which is inside the loud stretch and ends more than FADE_OUT before the WAV's end at 185.2 s.
# - The trailer plays the original WAV (outside game/, so never copied into the public repo), not the game's ogg, which is
#   trimmed to 137.74 s for looping. Godot loads it at runtime with AudioStreamWAV.load_from_file.
const BPM := 91.495
# The song time of the first downbeat. The trailer's t=0 plays the song from here.
const FIRST_BEAT := 0.0711
# A bar is four beats: 240 / BPM seconds.
const BAR := 240.0 / BPM
const FIRST_END := FIRST_BEAT + 15.0 * BAR
const SECOND_FROM := FIRST_BEAT + 40.0 * BAR
# The pieces cross over for CROSSFADE seconds, centred on the join: the first keeps playing past FIRST_END while it fades out,
# and the second comes in from just before SECOND_FROM. Both are on the same bar lines, so they stay in time.
const CROSSFADE := 0.25
const FADE_OUT := 2.5

# The song's length.
const SONG_LENGTH := 185.2


# Where the song is: the original WAV, in the music folder beside game/. It is built at run time, so a constant can't hold it.
static func song() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../music/originals/Storms Rolling In.wav").simplify_path()


static func bar() -> float:
	return BAR


static func seconds(bars: float) -> float:
	return bars * BAR


# The trailer time of the join, where the first piece's last bar ends.
static func join() -> float:
	return FIRST_END - FIRST_BEAT


# What the song should be doing at trailer time `t`, in a trailer `length` seconds long: one piece, or two while they
# cross over. Each is {"position": seconds into the song, "volume": 0 to 1}. The fades are equal-power, so the loudness
# holds across the join.
static func pieces_at(t: float, length: float) -> Array:
	var end := clampf((length - t) / FADE_OUT, 0.0, 1.0)
	var at := join()
	var first := {"position": FIRST_BEAT + t, "volume": 1.0}
	var second := {"position": SECOND_FROM + (t - at), "volume": 1.0}
	var from := at - CROSSFADE * 0.5
	var pieces := []
	if t < from:
		pieces = [first]
	elif t >= from + CROSSFADE:
		pieces = [second]
	else:
		var along := (t - from) / CROSSFADE * PI * 0.5
		first.volume = cos(along)
		second.volume = sin(along)
		pieces = [first, second]
	for piece in pieces:
		piece.volume = minf(piece.volume * end, 1.0)
	return pieces
