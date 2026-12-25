extends RefCounted

# The trailer's music: "Busy Roadhouse at Dusk" (Rush Hour in the game), cut in two pieces that overlap in the song. The first plays
# from bar 35 to the end of bar 45, then the second goes back to bar 42 and plays to the song's own end. So four quiet bars are
# heard twice, to give the middle of the trailer room, and nothing else is changed.
#
# How it was measured (numpy, on music/originals/Busy Roadhouse at Dusk.wav):
# - Tempo: an onset strength scored against a beat comb at tempos in 0.005 BPM steps peaks at exactly 100.000 BPM, with a beat
#   at 0.1161 s that's also the downbeat, going by the low band.
# - The song's shape, by loudness a bar: full energy to bar 38, everything stops at 39, quiet to 41, a light groove from 42 to
#   49, a breath at 50, the loudest from 51 to 57, hits from 58 to 61, and the last note rings from 62.
# - The join: bars 42 and 46 are the same music (they correlate at 0.93, with no shift), so going from the end of 45 back to 42
#   carries straight on. The two are so alike that the crossfade is equal-gain, and it's short, so the beat on the bar line
#   is only heard once.
# - The trailer plays the original WAV (outside game/, so never copied into the public repo), not the game's ogg.
const BPM := 100.0
# The song time of the first downbeat.
const FIRST_BEAT := 0.1161
# A bar is four beats: 240 / BPM seconds.
const BAR := 240.0 / BPM
# The trailer's t=0 plays the song from here, where it's at full energy.
const FIRST_FROM := FIRST_BEAT + 35.0 * BAR
const FIRST_END := FIRST_BEAT + 46.0 * BAR
const SECOND_FROM := FIRST_BEAT + 42.0 * BAR
# It ends just before the join, so the second piece's downbeat is whole.
const CROSSFADE := 0.06
const FADE_OUT := 2.4

# The song's length.
const SONG_LENGTH := 152.32


# Where the song is: the original WAV, in the music folder beside game/. It is built at run time, so a constant can't hold it.
static func song() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../music/originals/Busy Roadhouse at Dusk.wav").simplify_path()


static func bar() -> float:
	return BAR


static func seconds(bars: float) -> float:
	return bars * BAR


# The trailer time of the join, where the first piece's last bar ends.
static func join() -> float:
	return FIRST_END - FIRST_FROM


# How far into the song each piece is ahead of the trailer's clock, the first piece's and the second's.
static func ahead() -> Array[float]:
	return [FIRST_FROM, SECOND_FROM - join()]


# How loud each piece is at trailer time `t`, 0 to 1, in a trailer `length` seconds long. They always add up to the same across
# the join.
static func volumes(t: float, length: float) -> Array[float]:
	var end := clampf((length - t) / FADE_OUT, 0.0, 1.0)
	var second := clampf((t - (join() - CROSSFADE)) / CROSSFADE, 0.0, 1.0)
	return [(1.0 - second) * end, second * end]
