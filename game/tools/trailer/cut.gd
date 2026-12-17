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
# - The second piece: the bar lines from 17 to 32 bars in, scored for how close the loudness (RMS, and the 2 to 8 kHz
#   band) of a bar and the next is to the opening's last two bars (14 and 15). Bar 22 (57.78 s) fits best and bar 27
#   (70.89 s) is second, at 0.086 against 0.080. Bar 27 is the one used, being later in the song and so more built up for the
#   storm and the end. The brief asked for a bar line near 105 s, but the game's ogg stops at 137.74 s (the WAV runs to
#   185.2 s; the ogg matches the WAV's timing exactly from the start but is about 5.6 dB quieter and cut off), and the second
#   piece plays about 52.3 s. From 105 s it would run out of song at 137.7 s, about 20 s short. Bar 27 ends at about 123 s.
const SONG := "res://music/storms-rolling-in.ogg"
const BPM := 91.495
# The song time of the first downbeat. The trailer's t=0 plays the song from here.
const FIRST_BEAT := 0.0711
# A bar is four beats: 240 / BPM seconds.
const BAR := 240.0 / BPM
const FIRST_END := FIRST_BEAT + 15.0 * BAR
const SECOND_FROM := FIRST_BEAT + 27.0 * BAR
# The join is one player and one position, so the crossfade is a dip: down for half of it before the join and back up for half
# after, with the song switching at the lowest point.
const CROSSFADE := 0.25
const FADE_OUT := 2.5


static func bar() -> float:
	return BAR


static func seconds(bars: float) -> float:
	return bars * BAR


# What the song should be doing at trailer time `t`, in a trailer `length` seconds long.
static func song_at(t: float, length: float) -> Dictionary:
	var join := FIRST_END - FIRST_BEAT
	var second := t >= join
	var position := FIRST_BEAT + t
	if second:
		position = SECOND_FROM + (t - join)
	var volume := clampf(absf(t - join) / (CROSSFADE * 0.5), 0.0, 1.0)
	volume = minf(volume, clampf((length - t) / FADE_OUT, 0.0, 1.0))
	return {"position": position, "volume": volume, "second": second}
