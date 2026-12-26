class_name Seasons
extends RefCounted

# The date, worked out from state.day, which counts up from 1. Four seasons of 30 days make a year, which starts with autumn, so
# Christmas and New Year's Eve come at its end. Every PC works it out for itself, so nothing's sent.

const AUTUMN := "autumn"
const WINTER := "winter"
const SPRING := "spring"
const SUMMER := "summer"
# In the order they come.
const ALL := [AUTUMN, WINTER, SPRING, SUMMER]
const NAMES := {AUTUMN: "Autumn", WINTER: "Winter", SPRING: "Spring", SUMMER: "Summer"}
const LONG := 30
const YEAR := 120
# Summer's hot and dry till this day of it, and then the rain breaks.
const WET_FROM := 11
# state.seasons_from on land with no seasons: no day's ever this late.
const NEVER := 1 << 40


static func of(day: int) -> String:
	return ALL[posmod(day - 1, YEAR) / LONG]


# Which day of its season it is, from 1.
static func day_in(day: int) -> int:
	return posmod(day - 1, LONG) + 1


# From 1.
static func year(day: int) -> int:
	return floori((day - 1) / float(YEAR)) + 1


# The day it was, or will be: the day-th of that season, that year.
static func day_on(in_year: int, season: String, day: int) -> int:
	return (in_year - 1) * YEAR + ALL.find(season) * LONG + day


static func is_first(day: int) -> bool:
	return day_in(day) == 1


static func after(season: String) -> String:
	return ALL[(ALL.find(season) + 1) % ALL.size()]


# Whether the rain's broken: from Summer 11 to the end of it.
static func is_the_wet(day: int) -> bool:
	return of(day) == SUMMER and day_in(day) >= WET_FROM


# "Autumn 12".
static func words(day: int) -> String:
	return "%s %d" % [NAMES[of(day)], day_in(day)]


# "Year 1, Autumn 12".
static func in_full(day: int) -> String:
	return "Year %d, %s" % [year(day), words(day)]


# "Year 1, Autumn, day 12", for the corner of the screen.
static func on_screen(day: int) -> String:
	return "Year %d, %s, day %d" % [year(day), NAMES[of(day)], day_in(day)]


# Whether a crop can go in the ground that day.
static func can_plant(crop: String, day: int) -> bool:
	return of(day) in Things.CROPS[crop].in


# The same, with land from before there were seasons taking anything till they begin.
static func can_plant_now(state: Dictionary, crop: String, day := -1) -> bool:
	var on: int = day if day > 0 else int(state.get("day", 1))
	return on < began(state) or can_plant(crop, on)


# The season it is, or "" on land from before there were any, till they begin.
static func now(state: Dictionary) -> String:
	return of(int(state.day)) if int(state.day) >= began(state) else ""


# Whether it's something we grow that can't go in now.
static func is_waiting(state: Dictionary, item: String) -> bool:
	return Things.CROPS.has(item) and not can_plant_now(state, item)


# "Spring and Summer", or "every season", for when a crop goes in.
static func when(crop: String) -> String:
	var seasons: Array = Things.CROPS[crop].in
	if seasons.size() == ALL.size():
		return "every season"
	var names := seasons.map(func(season: String) -> String: return NAMES[season])
	return names[0] if names.size() == 1 else ", ".join(names.slice(0, -1)) + " and " + names[-1]


# "Sweet corn grows in Spring and Summer." For seeds that can't go in now.
static func not_now(crop: String) -> String:
	var name: String = Things.ITEMS[crop].name
	return "%s %s in %s." % [name, "grow" if name.ends_with("s") else "grows", when(crop)]


# The next season any of these can go in, after this day's.
static func next_for(crops: Array, day: int) -> String:
	var season := after(of(day))
	while season != of(day) and not crops.any(func(crop: String) -> bool: return season in Things.CROPS[crop].in):
		season = after(season)
	return season


# Every crop that can go in that season, in Things.CROPS' order.
static func crops_in(season: String) -> Array:
	return Things.CROPS.keys().filter(func(crop: String) -> bool: return season in Things.CROPS[crop].in)


# The first day this land has seasons. Before that, or on a state without it, the weather's as it was before there were any.
static func began(state: Dictionary) -> int:
	return state.get("seasons_from", NEVER)
