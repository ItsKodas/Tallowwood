class_name FireDanger
extends RefCounted

# How bad the fire danger is each day, for the sign by the highway and the haze: from the first of Spring till the rain breaks in Summer,
# and at its worst from the middle of Spring. It's worked out from the land's number, the day and its weather, so every PC has the same and
# nothing's sent. The host can switch all of it off for the land (state.fire), and then there's no sign, haze or word of it anywhere.
# Real signs go one higher than Extreme. Ours never does, and nothing here burns.

const NONE := 0
const MODERATE := 1
const HIGH := 2
const EXTREME := 3
const NAMES := {MODERATE: "Moderate", HIGH: "High", EXTREME: "Extreme"}
# Its words over the sign. The paint's its own, in FireSign.
const COLORS := {MODERATE: Color("6fae4e"), HIGH: Color("f6dc4a"), EXTREME: Color("f0802a")}
# Which day of the year it starts, and the one it's as bad as it gets from.
const FROM := Seasons.LONG * 2 + 1
const WORST_FROM := FROM + 14
const LAST := Seasons.LONG * 3 + Seasons.WET_FROM - 1
# How bad it is from 0 to 1, by the time of year, by luck, and by how wet that day and the one before it are. A storm comes late, so the day
# starts out bad all the same.
const AT_FIRST := 0.12
const AT_WORST := 0.38
const LUCK := 0.46
const WET := {"clear": 0.0, "showers": 0.25, "wet": 0.5, "storm": 0.05}
const WET_BEFORE := {"clear": 0.0, "showers": 0.1, "wet": 0.25, "storm": 0.2}
# From how bad each is on the sign, as thirds of it.
const FROMS := {MODERATE: 0.0, HIGH: 1.0 / 3.0, EXTREME: 2.0 / 3.0}
const SALT := 90173
# Where the sign stands: across the highway, in the land's tiles. Nothing grows on CLEAR, or it'd stand in front of it.
const AT := Vector2(39.0, -10.9)
const CLEAR := Rect2(34.0, -17.0, 10.0, 7.0)

const TODAY := "Fire danger today"
const NO_RATING := "No fire danger rating today"
const STARTS := "The fire danger sign across the highway starts moving. It changes each morning till the rain breaks."
const SPRING_LINE := "The fire danger sign across the highway changes each morning now, till the rain breaks."


static func is_on(state: Dictionary) -> bool:
	return state.get("fire", true) != false


# How bad it is on a day of this land's, from 0 to 1, or -1 on one with no rating.
static func how_bad(state: Dictionary, day: int) -> float:
	var at := posmod(day - 1, Seasons.YEAR) + 1
	if not is_on(state) or day < Seasons.began(state) or at < FROM or at > LAST:
		return -1.0
	var luck := RandomNumberGenerator.new()
	luck.seed = int(state.number) * 1000003 + day * 7919 + SALT
	var out := lerpf(AT_FIRST, AT_WORST, clampf(float(at - FROM) / (WORST_FROM - FROM), 0.0, 1.0)) + luck.randf() * LUCK
	return clampf(out - WET[Weather.on(state, day).kind] - WET_BEFORE[Weather.on(state, day - 1).kind], 0.02, 0.98)


static func level(state: Dictionary, day: int) -> int:
	var bad := how_bad(state, day)
	return NONE if bad < 0.0 else EXTREME if bad >= FROMS[EXTREME] else HIGH if bad >= FROMS[HIGH] else MODERATE


# How hazy that day is, from 0 to 1: hardly at all while it's Moderate, and as thick as it gets once it's well into Extreme.
static func haze(state: Dictionary, day: int) -> float:
	return smoothstep(0.2, 0.75, how_bad(state, day))
