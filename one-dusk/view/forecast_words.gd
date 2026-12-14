class_name ForecastWords
extends RefCounted

# Tonight's weather and who we expect, for whoever is choosing the board and the Sign. It's about the crowd, never about
# one person. It uses the radio's way of putting things, because the radio's news is about what has changed since.

const WEATHER := {"clear": "Clear skies", "storm": "A storm coming", "hot": "A scorcher"}
const AFTER := {"smoky": "a campfire taste", "hearty": "a big feed", "mild": "something gentle", "light": "something fresh"}


# None if nobody has a guess, such as once the evening is over.
static func lines(view: Dictionary) -> Array:
	var guess: Dictionary = view.forecast.get("guess", {})
	var crowd := PackedStringArray()
	for want in guess:
		if guess[want] > 0:
			crowd.append("%d after %s" % [guess[want], AFTER[want]])
	if crowd.is_empty():
		return []
	return ["%s. Maybe %s." % [WEATHER[view.forecast.weather], ", ".join(crowd)]]
