class_name Wind
extends RefCounted

# How hard the wind blows and which way, worked out from the land's number, the day, the hour and the weather, so every PC has the same and
# nothing's sent or saved. It's only for looking at and listening to: nothing's easier or harder in it. Breeze shows it.

const SALT := 33391
# How many days in a hundred are each kind.
const KINDS := {
	Seasons.AUTUMN: {"still": 12, "breeze": 60, "windy": 20, "hard": 8},
	Seasons.WINTER: {"still": 20, "breeze": 60, "windy": 15, "hard": 5},
	Seasons.SPRING: {"still": 5, "breeze": 50, "windy": 28, "hard": 17},
	Seasons.SUMMER: {"still": 6, "breeze": 54, "windy": 28, "hard": 12},
}
# How hard each blows at its hardest, from 0 to 1.
const FORCES := {"still": Vector2(0.02, 0.1), "breeze": Vector2(0.22, 0.42), "windy": Vector2(0.54, 0.74), "hard": Vector2(0.82, 1.0)}
# The least it gets to on a day with rain, or with Extreme fire danger.
const BREEZY := 0.26
# Every way it can blow from: each goes across the screen, whichever corner it's seen from. It keeps to one all day.
const WAYS := [Vector2(0.94, 0.34), Vector2(0.34, 0.94), Vector2(-0.94, 0.34), Vector2(-0.34, 0.94)]
# How much of the day's wind there is at dawn and through the night, and when it's picked up: not till winter's morning mist has gone.
const QUIET := 0.3
const PICKS_UP_FROM := 8.0
const PICKS_UP_BY := 11.0
# How far a lull takes it down.
const LULLS := 0.34
# It eases off from 4 till it's this at most, so the dusk rush is easy to see, and then dies away.
const EASES_FROM := 16.0
const EASES_BY := 17.5
const EVENING := 0.3
const NIGHT := 20.5
# Before a storm it goes still as the sky greys, till the first gust gets here just ahead of the rain.
const STILLS_IN := 0.5
const STILL := 0.04
const GUST_FRONT := 0.2
const STORM := 1.0
# How long it takes to go back to the day's own once a storm's gone.
const BLOWS_OVER := 0.5


# {force, way} for an hour of today, which runs past 24 till everyone's in bed.
static func at(state: Dictionary, hour: float) -> Dictionary:
	var day: int = state.day
	var luck := _luck(state, day)
	var way: Vector2 = WAYS[luck.randi_range(0, WAYS.size() - 1)]
	var range_of: Vector2 = FORCES[_kind(state, day, luck.randi_range(0, 99))]
	var most := luck.randf_range(range_of.x, range_of.y)
	var own := luck.randf() * TAU
	var sky := Weather.now(state, hour)
	if sky.kind != "clear" or FireDanger.level(state, day) == FireDanger.EXTREME:
		most = maxf(most, BREEZY)
	var up := lerpf(QUIET, 1.0, smoothstep(PICKS_UP_FROM, PICKS_UP_BY, hour))
	# Two waves that never fall in step, so no two hours are alike.
	var lull := LULLS * (0.5 + 0.3 * sin(hour * 2.3 + own) + 0.2 * sin(hour * 5.1 + own * 2.0))
	var force := most * up * (1.0 - lull)
	force = lerpf(force, minf(force, EVENING), smoothstep(EASES_FROM, EASES_BY, hour))
	force *= lerpf(1.0, QUIET, smoothstep(EASES_BY, NIGHT, hour))
	return {"force": clampf(_with_storm(state, day, hour, sky, force), 0.0, 1.0), "way": way.normalized()}


# Whether a day's one of the few that blow hard, storm or no storm.
static func blows_hard(state: Dictionary, day: int) -> bool:
	var luck := _luck(state, day)
	luck.randi_range(0, WAYS.size() - 1)
	return _kind(state, day, luck.randi_range(0, 99)) == "hard"


static func _luck(state: Dictionary, day: int) -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	out.seed = int(state.number) * 1000003 + day * 7919 + SALT
	return out


# The wind with today's storm in it, if there is one.
static func _with_storm(state: Dictionary, day: int, hour: float, sky: Dictionary, force: float) -> float:
	var forced: Variant = Weather.forced_in(state)
	if forced != null and hour >= forced.from:
		return STORM if sky.what == "storm" else force
	var today := Weather.on(state, day)
	if today.kind != "storm":
		return force
	var from: float = today.spells[0].from
	var to: float = today.spells[-1].to
	if hour < from - GUST_FRONT:
		return lerpf(force, STILL, smoothstep(Weather.STORM_GREYS_FROM, Weather.STORM_GREYS_FROM + STILLS_IN, hour))
	if hour < to:
		return STORM
	return lerpf(STORM, force, smoothstep(to, to + BLOWS_OVER, hour))


# On land with no seasons yet it's always autumn's.
static func _kind(state: Dictionary, day: int, roll: int) -> String:
	var kinds: Dictionary = KINDS[Seasons.of(day) if day >= Seasons.began(state) else Seasons.AUTUMN]
	var total := 0
	for kind: String in kinds:
		total += kinds[kind]
		if roll < total:
			return kind
	return "breeze"
