class_name Weather
extends RefCounted

# Each day's weather, worked out from the save's number and the day, so every PC agrees and nothing is sent or saved.
# Change the recipe and RECIPE has to change with it, or old saves get different weather.
# Recipe 2 goes by the season. began is the first day it's used, from Seasons.began: every day before that keeps recipe 1's weather,
# so rain that's already fallen on an old save stays as it was.

const RECIPE := 2
const WEATHER_SALT := 52361
# How many days in a hundred get each kind.
const KINDS := {"clear": 78, "showers": 10, "wet": 6, "storm": 6}
const IN_SEASON := {
	Seasons.AUTUMN: {"clear": 76, "showers": 13, "wet": 7, "storm": 4},
	Seasons.WINTER: {"clear": 87, "showers": 10, "wet": 3, "storm": 0},
	Seasons.SPRING: {"clear": 76, "showers": 8, "wet": 3, "storm": 13},
	Seasons.SUMMER: {"clear": 84, "showers": 4, "wet": 0, "storm": 12},
}
# Summer once the rain's broken.
const THE_WET := {"clear": 52, "showers": 14, "wet": 13, "storm": 21}
const FIRST_CLEAR_DAYS := 2
const SHORTEST := 2.0
const LONGEST := 4.0
const CLEARING_HOURS := 2.0
# Rain that stops by this hour is followed by a clearing.
const CLEARING_BY := 17.0
# Hours over which rain and cloud rise and fall.
const EDGE := 0.5
# Rain this strong is easily seen falling. Any lighter, the sun still looks to be out.
const SEEN := 0.4
# Hours run from 6.0 to 27.0 and all belong to the same day.
const DAY_START := 6.0
const DAY_END := 27.0
const WET_END_FROM := 18.0
const WET_END_TO := 22.0
const STORM_START_FROM := 14.0
const STORM_START_TO := 15.0
# The sky starts to grey this many hours before a storm's first drops.
const STORM_GREYS_FROM := 13.0
# The cloud left over when rain stops, before it clears.
const CLOUD_LEFT := 0.5
# What the host can set the rest of today to, from the console: how the sky is then.
const FORCED := {
	"clear": {"what": "clear", "kind": "clear"},
	"showers": {"what": "light", "kind": "showers"},
	"rain": {"what": "heavy", "kind": "wet"},
	"storm": {"what": "storm", "kind": "storm"},
}

static var _cache := {}


static func clear_cache() -> void:
	_cache.clear()


# {kind, spells: [{from, to, heavy}]}. Callers mustn't change what this returns.
static func day_of(number: int, day: int, began := Seasons.NEVER) -> Dictionary:
	var has_seasons := day >= began
	var key := [number, day, has_seasons]
	if _cache.has(key):
		return _cache[key]
	var made := _make(number, day, has_seasons)
	_cache[key] = made
	return made


# How many days in a hundred get each kind, around that day.
static func kinds_on(day: int, has_seasons: bool) -> Dictionary:
	if not has_seasons:
		return KINDS
	return THE_WET if Seasons.is_the_wet(day) else IN_SEASON[Seasons.of(day)]


# The weather on any day of this land's.
static func on(state: Dictionary, day: int) -> Dictionary:
	return day_of(state.number, day, Seasons.began(state))


static func _make(number: int, day: int, has_seasons: bool) -> Dictionary:
	if day <= FIRST_CLEAR_DAYS:
		return {"kind": "clear", "spells": []}
	var rng := RandomNumberGenerator.new()
	rng.seed = number * 1000003 + day * 7919 + WEATHER_SALT
	var roll := rng.randi_range(0, 99)
	var kind := "clear"
	var total := 0
	var kinds := kinds_on(day, has_seasons)
	for k: String in kinds:
		total += kinds[k]
		if roll < total:
			kind = k
			break
	var spells: Array = []
	match kind:
		"showers":
			var count := rng.randi_range(1, 2)
			var lengths: Array[float] = []
			for i in count:
				lengths.append(rng.randf_range(SHORTEST, LONGEST))
			if count == 1:
				var from := rng.randf_range(DAY_START, DAY_END - lengths[0])
				spells.append({"from": from, "to": from + lengths[0], "heavy": false})
			else:
				var from := rng.randf_range(DAY_START, DAY_END - lengths[0] - SHORTEST - lengths[1])
				var first_to: float = from + lengths[0]
				spells.append({"from": from, "to": first_to, "heavy": false})
				var gap := rng.randf_range(SHORTEST, DAY_END - first_to - lengths[1])
				var second_from: float = first_to + gap
				spells.append({"from": second_from, "to": second_from + lengths[1], "heavy": false})
		"wet":
			var end := rng.randf_range(WET_END_FROM, WET_END_TO)
			var cursor := DAY_START
			var heavy := rng.randi_range(0, 1) == 1
			while cursor < end - 0.0001:
				var left_over := end - cursor
				var length := rng.randf_range(SHORTEST, LONGEST)
				if left_over - length < SHORTEST:
					# The rest goes to this stretch if it fits, else this one is cut so the next gets two hours.
					length = left_over if left_over <= LONGEST else left_over - SHORTEST
				spells.append({"from": cursor, "to": cursor + length, "heavy": heavy})
				cursor += length
				heavy = not heavy
		"storm":
			var from := rng.randf_range(STORM_START_FROM, STORM_START_TO)
			var length := rng.randf_range(SHORTEST, CLEARING_BY - from)
			spells.append({"from": from, "to": from + length, "heavy": true})
	return {"kind": kind, "spells": spells}


# Like at(), for the world as it is. The host may have set today's weather from an hour on, in state.forced_weather:
# {day, what, from}, where what is one of FORCED. It's gone the next morning.
static func now(state: Dictionary, hour: float) -> Dictionary:
	var forced: Variant = forced_in(state)
	if forced != null and hour >= forced.from:
		var how: Dictionary = FORCED[forced.what]
		var wet := 0.0 if how.what == "clear" else 1.0
		return {"what": how.what, "strength": wet, "cloud": wet, "kind": how.kind, "spell": -1 if wet == 0.0 else 0}
	return at(state.number, state.day, hour, Seasons.began(state))


# Today's forced weather, or null if there's none or it's from another day.
static func forced_in(state: Dictionary) -> Variant:
	var forced: Variant = state.get("forced_weather")
	if not forced is Dictionary or not FORCED.has(forced.get("what")) or not forced.get("from") is float:
		return null
	if not forced.get("day") is int or forced.day != state.day:
		return null
	return forced


# When rain can be seen falling that day: [{from, to}], in hours, earliest first. forced is from forced_in: from its hour on, that's
# the weather instead.
static func rains(number: int, day: int, forced: Variant = null, began := Seasons.NEVER) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spell: Dictionary in day_of(number, day, began).spells:
		if not out.is_empty() and spell.from <= out[-1].to + 0.0001:
			out[-1].to = spell.to
		else:
			out.append({"from": spell.from, "to": spell.to})
	for rain in out:
		rain.from += EDGE * SEEN
		rain.to -= EDGE * SEEN
	if forced != null:
		out = out.filter(func(rain: Dictionary) -> bool: return rain.from < forced.from)
		if not out.is_empty():
			out[-1].to = minf(out[-1].to, forced.from)
		if FORCED[forced.what].what != "clear":
			out.append({"from": forced.from, "to": INF})
	return out


# How the sky is at an hour: {what, strength (the rain), cloud, kind, spell}
static func at(number: int, day: int, hour: float, began := Seasons.NEVER) -> Dictionary:
	var today := day_of(number, day, began)
	var spells: Array = today.spells
	var out := {"what": "clear", "strength": 0.0, "cloud": 0.0, "kind": today.kind, "spell": -1}
	if spells.is_empty():
		return out
	var last: Dictionary = spells[spells.size() - 1]
	var clearing: bool = last.to <= CLEARING_BY
	for i in spells.size():
		var spell: Dictionary = spells[i]
		if hour >= spell.from and hour < spell.to:
			out.spell = i
			out.what = "storm" if today.kind == "storm" else ("heavy" if spell.heavy else "light")
	if out.spell == -1 and clearing and hour >= last.to and hour < last.to + CLEARING_HOURS:
		out.what = "clearing"
		out.spell = spells.size() - 1
	# The run of touching spells this hour is in.
	var run_from := 0.0
	var run_to := 0.0
	var in_run := false
	var i := 0
	while i < spells.size():
		var j := i
		while j + 1 < spells.size() and spells[j + 1].from <= spells[j].to + 0.0001:
			j += 1
		if hour >= spells[i].from and hour <= spells[j].to:
			run_from = spells[i].from
			run_to = spells[j].to
			in_run = true
		i = j + 1
	if in_run:
		var up := clampf((hour - run_from) / EDGE, 0.0, 1.0)
		var down := clampf((run_to - hour) / EDGE, 0.0, 1.0)
		out.strength = minf(up, down)
		# A storm's sky is already grey when its rain starts.
		var cloud_up := 1.0 if today.kind == "storm" else up
		if clearing and run_to == last.to:
			out.cloud = minf(cloud_up, CLOUD_LEFT + CLOUD_LEFT * down)
		else:
			out.cloud = minf(cloud_up, down)
	elif clearing and hour >= last.to and hour < last.to + CLEARING_HOURS:
		out.cloud = CLOUD_LEFT * (1.0 - (hour - last.to) / CLEARING_HOURS)
	elif today.kind == "storm" and hour >= STORM_GREYS_FROM and hour < spells[0].from:
		out.cloud = (hour - STORM_GREYS_FROM) / (spells[0].from - STORM_GREYS_FROM)
	return out
