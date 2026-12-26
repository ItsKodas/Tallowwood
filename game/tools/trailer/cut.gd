extends RefCounted

# The trailer's music: "Busy Roadhouse at Dusk" (Rush Hour in the game), cut in two pieces that overlap in the song. The first plays
# from halfway through bar 32 to the end of bar 45, then the second goes back to bar 42 and plays to the song's own end. So four quiet
# bars are heard twice, to give the middle of the trailer room.
#
# Over the opening the band's already playing, but far off: muffled and quiet, as if from the highway, and it opens up steadily until
# it's all there on the cut to the kitchen. An earlier cut opened on the song's own quiet first bars and then went to bar 35, and the
# owner heard the band jump in.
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
# How long the opening is, in bars.
const OPENING_BARS := 2.5
# The trailer's t=0 plays the song from here, so the opening ends on bar 35, where it's at full energy.
const FIRST_FROM := FIRST_BEAT + (35.0 - OPENING_BARS) * BAR
# How far off the band starts: how many dB down, and how low the muffling cuts, in Hz. It ends at the top of what the filter goes to.
const FAR_DB := -24.0
const FAR_HZ := 220.0
const NEAR_HZ := 20000.0
# In seconds: how long before the band starts getting nearer, and how long it takes to fade in from nothing, both from t=0.
const STAYS_FAR := 0.3
const BAND_IN := 0.8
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


# The trailer time the opening ends, where the full band comes in.
static func lands() -> float:
	return seconds(OPENING_BARS)


# How near the band is at trailer time `t`: 0 far off, 1 all there.
static func nearness(t: float) -> float:
	return clampf((t - STAYS_FAR) / (lands() - STAYS_FAR), 0.0, 1.0)


# Nothing over this is heard of the band, in Hz.
static func muffled_at(t: float) -> float:
	return FAR_HZ * pow(NEAR_HZ / FAR_HZ, pow(nearness(t), 1.25))


# How loud the band is for being far off, 0 to 1.
static func distance_volume(t: float) -> float:
	return db_to_linear(FAR_DB * pow(1.0 - nearness(t), 1.15)) * clampf(t / BAND_IN, 0.0, 1.0)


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
