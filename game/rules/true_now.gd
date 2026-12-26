class_name TrueNow
extends RefCounted

# What's true where someone's standing, for whatever people say. Every line about something that's happening has what has to be
# true written beside it, as a few words from KNOWS: "night clear campfire". fits is the one check, whoever's speaking.
#
# Every word has to be true. "!rain" is when it isn't raining, "car|ute" is either, and "9-16" is between those hours of the
# day, round midnight too. "has:pond" is one that's finished anywhere at the stop, "grows:pumpkins" is in the ground and at least half grown, and
# "sells:loaves" is on a till's list. "" is always true, for a line about nothing in particular.
#
# Something new to go by is a word in KNOWS and a line in facts.

const KNOWS := {
	# The sky. In the first and last few minutes of rain it's neither dry nor raining, so nobody's caught out by the change.
	"clear": "no cloud to speak of", "grey": "clouded over, and dry", "dry": "nothing falling", "rain": "raining", "drizzle": "light rain",
	"pouring": "heavy rain, or a storm", "storm": "a storm overhead", "after_rain": "it stopped in the last two hours", "rain_soon": "dry, with rain within two hours",
	# The time.
	"dawn": "before 7", "morning": "up to noon", "midday": "11 to 2", "afternoon": "noon to 5", "dusk": "5 to 7", "day": "6 to 7 at night", "night": "7 at night to 6",
	"late": "10 at night to 5",
	# Both, for what's mostly said.
	"sunny": "the sun's out", "hot": "the sun's out in the middle of the day, and it isn't winter", "stars": "a clear night, out from under any roof",
	"autumn": "", "winter": "", "spring": "", "summer": "",
	# Where they are.
	"stop": "at the stop", "town": "in Tallowwood", "cab": "in Wal's cab", "indoors": "shut in by walls", "covered": "the rain can't reach them",
	"open": "nothing over them",
	# How many are here, us and customers.
	"alone": "only one of us is in this place", "crew": "more than one is", "quiet": "two customers or fewer", "busy": "six customers or more", "named": "the stop has a name",
	# Near them, and made by one of us (Rest.around).
	"campfire": "", "lantern": "", "string_lights": "", "planter": "", "birdbath": "", "pond": "", "bbq": "", "flowers": "", "shade": "",
	# Who they are, and what they came in.
	"local": "", "farmer": "", "tradie": "", "trucker": "", "traveller": "", "car": "", "ute": "", "caravan": "", "semi": "",
	"first": "nobody here's met them", "back": "they've been before", "old": "they look it", "couple": "in town, with each other", "mates": "the same",
	# What they're up to.
	"arriving": "", "shopping": "", "queueing": "", "waiting": "for food", "sitting": "", "eating": "", "leaving": "", "food": "it's food they're here for",
	# And staff, by Doings.
	"serving": "", "till": "", "restocking": "", "tidying": "", "binning": "", "watering": "", "picking": "", "planting": "", "digging": "", "cooking": "", "nothing": "",
	# Where Wal's going.
	"to_town": "", "to_home": "", "to_mine": "",
}
# About who's speaking, not about now, so a line with only these comes up no more often for it.
const WHO := ["local", "farmer", "tradie", "trucker", "traveller", "car", "ute", "caravan", "semi", "stop", "town", "cab", "alone", "crew", "named", "first", "back", "old", "couple", "mates", "food"]
# Words with a thing after them.
const OF := ["has", "grows", "sells"]
const HOUR := "hour"
const STATE := "state"
# Hours of the day the sun's high enough to talk about, and the ones it's hot.
const SUN := Vector2(7.0, 17.5)
const HEAT := Vector2(10.0, 16.0)
const RAIN_WITHIN := 2.0
# This much cloud is noticed, and any less than the other isn't.
const GREY := 0.4
const CLEAR := 0.15
# A talk goes on for a while, so what's said in one is still true this much later, in game hours.
const TALKS_FOR := 0.5

static var _words := {}


# Everything true at a spot, as {word: true}. at is in the stop's cells or the town's, or null for nowhere in particular. more is
# what only whoever asks knows: who they are, what they're doing and how busy it is. later is that many game hours from now.
static func facts(state: Dictionary, at: Variant, more := [], place := Town.STOP, later := 0.0) -> Dictionary:
	var hour: float = state.hour + later
	var out := {HOUR: fposmod(hour, 24.0), STATE: state, place: true}
	for word: String in more:
		out[word] = true
	out[Seasons.of(state.day)] = true
	_put_sky(out, state, hour)
	_put_time(out, out[HOUR])
	var is_covered := true
	if place == Town.IN_TOWN and at != null:
		is_covered = Townsfolk.is_covered(at)
		out.indoors = Town.shop_at(at) != ""
	elif place == Town.STOP and at != null:
		var cell := Vector2i(at.floor())
		var building := Roofs.building(state, cell)
		out.indoors = not building.is_empty()
		is_covered = out.indoors or state.get("roofs", {}).has(cell) or Rest.is_under_awning(state, at)
		for one in Rest.around(state, at, hour, null, building):
			# Someone made it, so it's never a town thing.
			if not Rest.is_from_town(state, one):
				out[one.kind] = true
	out.covered = is_covered
	out.open = not is_covered
	out.stars = out.clear and not is_covered and (out[HOUR] >= 19.5 or out[HOUR] < 5.0)
	if not out.has("crew") and not out.has("alone"):
		var here: int = state.people.keys().filter(func(one): return state.people[one].get("here", false) and Homestead.where_of(state, one) == place).size()
		out["crew" if here > 1 else "alone"] = true
	out.named = state.get("place_name", "") != ""
	return out


static func _put_sky(out: Dictionary, state: Dictionary, hour: float) -> void:
	var sky := Weather.now(state, hour)
	var is_raining: bool = sky.strength >= Weather.SEEN
	out.rain = is_raining
	out.drizzle = is_raining and sky.what == "light"
	out.pouring = is_raining and sky.what in ["heavy", "storm"]
	out.storm = is_raining and sky.what == "storm"
	out.dry = sky.strength <= 0.0
	out.clear = out.dry and sky.cloud < CLEAR
	out.grey = out.dry and sky.cloud >= GREY
	if out.dry:
		for rain in Weather.rains(state.number, state.day, Weather.forced_in(state), Seasons.began(state)):
			if rain.to <= hour and hour - rain.to < RAIN_WITHIN:
				out.after_rain = true
			elif rain.from > hour and rain.from - hour < RAIN_WITHIN:
				out.rain_soon = true


static func _put_time(out: Dictionary, hour: float) -> void:
	var is_night := Rest.is_night(hour)
	out.night = is_night
	out.day = not is_night
	out.dawn = _is_between(hour, 4.0, 7.0)
	out.morning = _is_between(hour, 5.0, 12.0)
	out.midday = _is_between(hour, 11.0, 14.0)
	out.afternoon = _is_between(hour, 12.0, 17.0)
	out.dusk = _is_between(hour, 17.0, 19.0)
	out.late = _is_between(hour, 22.0, 5.0)
	out.sunny = out.clear and _is_between(hour, SUN.x, SUN.y)
	out.hot = out.clear and not out.has(Seasons.WINTER) and _is_between(hour, HEAT.x, HEAT.y)


# Whether everything a line needs is true.
static func fits(when: String, are: Dictionary) -> bool:
	for any: Array in _split(when):
		if not any.any(func(word: String) -> bool: return not _is(word.substr(1), are) if word.begins_with("!") else _is(word, are)):
			return false
	return true


# Whether a line's about now, and not only about who's saying it.
static func is_about_now(when: String) -> bool:
	return _split(when).any(func(any: Array) -> bool: return not any.all(func(word: String) -> bool: return word.begins_with("!") or word in WHO))


# What's wrong with what's written beside a line, or "". A word nobody knows would never be true, or with ! always.
static func why_not(when: String) -> String:
	for any: Array in _split(when):
		for word: String in any:
			word = word.trim_prefix("!")
			var of := word.get_slice(":", 0)
			if ":" in word:
				var what := word.get_slice(":", 1)
				var is_known: bool = Things.BUILDS.has(what) if of == "has" else Things.CROPS.has(what) if of == "grows" else what == "dishes" or Things.ITEMS.has(what)
				if not of in OF or not is_known:
					return word
			elif _hours(word) == null and not KNOWS.has(word):
				return word
	return ""


static func _is(word: String, are: Dictionary) -> bool:
	if ":" in word:
		return _is_there(word.get_slice(":", 0), word.get_slice(":", 1), are)
	var hours: Variant = _hours(word)
	return _is_between(are[HOUR], hours.x, hours.y) if hours != null else are.get(word, false)


# Looked for once for each set of facts, and only when a line asks.
static func _is_there(of: String, what: String, are: Dictionary) -> bool:
	if not are.has(of):
		are[of] = _all_of(of, are[STATE])
	return are[of].has(what)


static func _all_of(of: String, state: Dictionary) -> Dictionary:
	var out := {}
	match of:
		"has":
			for build: Dictionary in state.builds.values():
				if build.left <= 0:
					out[build.what] = true
			for string: Dictionary in state.get("strings", {}).values():
				out[string.what] = true
		"grows":
			for soil: Dictionary in state.soil.values():
				if Garden.is_ripe(soil, state.day) or Garden.is_growing(soil, state.day) and (soil.ready - state.day) * 2 <= Things.CROPS[soil.what].days:
					out[soil.what] = true
		"sells":
			for id: int in state.builds:
				if Tills.is_till(state, state.builds[id]) and state.builds[id].left <= 0:
					for item: String in Tills.sells(state, id):
						out[item] = true
						if Dishes.is_dish(item):
							out.dishes = true
	return out


# "9-16" as (9, 16), or null when it isn't hours.
static func _hours(word: String) -> Variant:
	var ends := word.split("-")
	return Vector2(float(ends[0]), float(ends[1])) if ends.size() == 2 and ends[0].is_valid_float() and ends[1].is_valid_float() else null


static func _is_between(hour: float, from: float, to: float) -> bool:
	return hour >= from and hour < to if from <= to else hour >= from or hour < to


static func _split(when: String) -> Array:
	if not _words.has(when):
		_words[when] = Array(when.split(" ", false)).map(func(any: String) -> Array: return Array(any.split("|")))
	return _words[when]
