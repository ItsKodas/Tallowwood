class_name PauseWords
extends RefCounted

# How last night went, in three to five short lines. They say what happened and never who did it, even on the nights
# when the host does send names.

# What's worth a line when a few plates go wrong, worst first if two are as common. %s is how many.
const TROUBLE := {
	"refused": "%s came back.", "cold": "%s had gone cold.", "harsh": "%s tasted too bitter.", "heavy": "%s sat a bit heavy.",
	"watery": "%s came out watery.", "miss": "%s weren't what they were after.",
}
const ONE_MISS := "One wasn't what they were after."
const LEAST_LINES := 3
# A hint about tomorrow with more crowds than this in it says nothing.
const MOST_CROWDS := 2
# To fill up with on a night when there's little to say.
const KIND := ["The kettle's on.", "The lights are still up."]


static func lines(night: Dictionary) -> Array:
	var results: Array = night.plates.map(func(plate): return plate.flaw if plate.result == "flawed" else plate.result)
	var out := ["No plates went out." if results.is_empty() else "%s went out." % _count(results.size(), "plate", "plates")]
	if not results.is_empty():
		out.append(_hits(results.count("hit"), results.size()))
	out.append(_trouble(results))
	out.append(_missed(night.left_hungry.size(), night.drove_on.reduce(func(sum, vehicle): return sum + vehicle.diners, 0), not results.is_empty() and not results.has("refused")))
	if not night.patches.is_empty():
		out.append("%s fixed." % _count(night.patches.size(), "loose tray board", "loose tray boards"))
	out = out.filter(func(line): return line != "")
	return out + KIND.slice(0, maxi(LEAST_LINES - out.size(), 0))


# "" if nobody's guessing, such as once the evening is over.
static func tomorrow(view: Dictionary) -> String:
	var guess: Dictionary = view.forecast.get("guess", {})
	if guess.is_empty():
		return ""
	var wants := guess.keys().filter(func(want): return guess[want] == guess.values().max())
	var weather: String = ForecastWords.WEATHER[view.forecast.weather]
	weather = weather.left(1).to_lower() + weather.substr(1)
	if wants.size() > MOST_CROWDS:
		return "Tomorrow: %s." % weather
	return "Tomorrow: %s, and plenty after %s." % [weather, PlainList.of(wants.map(func(want): return ForecastWords.AFTER[want]), "or")]


static func _hits(hits: int, plates: int) -> String:
	if hits == plates:
		return "Every one hit the spot." if plates > 1 else "It hit the spot."
	return "None of them quite hit the spot." if hits == 0 else "%s hit the spot." % _number(hits)


# The most common one only.
static func _trouble(results: Array) -> String:
	var worst := ""
	for what in TROUBLE:
		if results.count(what) > (results.count(worst) if worst != "" else 0):
			worst = what
	if worst == "":
		return ""
	return ONE_MISS if worst == "miss" and results.count(worst) == 1 else TROUBLE[worst] % _number(results.count(worst))


# Whoever sends a plate back leaves without eating, so then it isn't true that everyone ate.
static func _missed(hungry: int, drove_on: int, everyone_ate: bool) -> String:
	if hungry > 0 and drove_on > 0:
		return "%s left hungry, and %d drove on without a park." % [_count(hungry, "person", "people"), drove_on]
	if hungry > 0:
		return "%s left hungry." % _count(hungry, "person", "people")
	if drove_on > 0:
		return "%s drove on without a park." % _count(drove_on, "person", "people")
	return "Nobody went hungry." if everyone_ate else ""


static func _count(how_many: int, one: String, more: String) -> String:
	return "%s %s" % [_number(how_many), one if how_many == 1 else more]


static func _number(how_many: int) -> String:
	return "One" if how_many == 1 else str(how_many)
