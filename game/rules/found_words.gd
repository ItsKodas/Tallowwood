class_name FoundWords
extends RefCounted

# What's said when someone's still in town or at the mine at three in the morning, and a local finds them: see Finding.

const SAYS := {
	"Glenys": [
		"Come on, up you get. The hill's not going anywhere.",
		"Three in the morning. The rock'll still be here tomorrow.",
		"There's softer places to sleep than that.",
		"I'm only next door. My dog heard you snoring.",
		"There's a bed with your name on it, and this isn't it.",
		"Even the wombats have knocked off.",
		"I saw a light from my place. Nobody's had one on out here in years.",
		"There's a thermos in the ute. Mind your head.",
	],
	"Bert": [
		"We shut at five, you know.",
		"Thought someone had dropped a swag. Come on, home.",
		"Thought someone had left me another bag of old clothes.",
		"If you're after a bed, I've only got the one, and it's mine.",
		"I've had couches come in looking better than you.",
		"I've seen better beds than that, and sold most of them.",
		"The ute's round the back. Mind the lamp on the seat.",
		"Even the magpies are in bed.",
	],
}
# In the black: who found whom, and where, then the rest under it.
const FOUND := {Town.IN_TOWN: "%s found %s in town", Mine.IN_MINE: "%s found %s at the mine"}
const AND_THEN: Array[String] = ["and drove them home.", "and gave them a lift home.", "and got them home to bed."]
# On the morning's card, and to everyone else as it happens.
const ON_CARD := {Town.IN_TOWN: "%s found %s in town.", Mine.IN_MINE: "%s found %s at the mine."}
const STAYED_UP := "%s stayed up too late and passed out."
const BRINGING := {Town.IN_TOWN: "%s is bringing %s home from town.", Mine.IN_MINE: "%s is bringing %s home from the mine."}


static func says(scene: Dictionary) -> String:
	return SAYS[scene.by][scene.says]


static func in_the_black(scene: Dictionary) -> Array[String]:
	return [FOUND[scene.place] % [scene.by, TownWords.names(scene.who)], AND_THEN[scene.then]]


# For everyone who isn't being found: one line for each place.
static func bringing(scenes: Array) -> Array[String]:
	var out: Array[String] = []
	for scene: Dictionary in scenes:
		var line: String = BRINGING[scene.place] % [scene.by, TownWords.names(scene.who)]
		if not line in out:
			out.append(line)
	return out


# Everyone who passed out, on the morning's card: who was found by whom, then the rest.
static func on_card(report: Dictionary) -> String:
	var out := []
	var rest: Array = report.passed_out
	for one: Dictionary in report.get("found", []):
		out.append(ON_CARD[one.place] % [one.by, _everyone(one.who)])
		rest = rest.filter(func(name): return not name in one.who)
	if not rest.is_empty():
		out.append(STAYED_UP % _everyone(rest))
	return " ".join(out)


# Every one of them, by name.
static func _everyone(list: Array) -> String:
	return list[0] if list.size() == 1 else "%s and %s" % [", ".join(list.slice(0, -1)), list[-1]]
