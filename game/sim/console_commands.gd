class_name ConsoleCommands
extends RefCounted

# What the host can type in the console, and what each does to the world. Only the host's PC runs these: what they change
# goes out to everyone as usual.
# To add one, give it an entry in LIST and a line in run()'s match. run() has checked every word by then, so what each
# does gets them already sorted, written as in the choices. A word that can be anything, such as a name, needs choices()
# to give them. Each choice is one word, and typing it in small letters is fine. COUNT in place of a list takes any whole
# number from 1 to MOST.

# A word that's any whole number.
const COUNT := "count"
const MOST := 999

# {name: {says: what it's for, takes: one list for each word that follows, of what it can be, needs: how many of those
# have to be there (all of them if it's not said), hint: what help shows for them, if not the lists}}
const LIST := {
	"help": {"says": "Lists what you can type", "takes": []},
	"weather": {"says": "Sets the weather until morning", "takes": [["clear", "showers", "rain", "storm", "auto"]]},
	"time": {"says": "Sets the clock for everyone", "takes": [[]], "hint": "morning/noon/dusk/night or an hour"},
	"give": {"says": "Puts things in your bag", "takes": [[], COUNT], "needs": 1, "hint": "<thing> <how many>"},
	"unlock": {"says": "Opens everything to build, for good", "takes": []},
}

const UNKNOWN := "No command called %s. Type help."
const WHICH := "%s what? %s"
const TOO_MANY := "%s only needs %s."
const NOT_A_COUNT := "%s needs a number from 1 to %d."
# Named times of day, and the whole hours that can be typed. The clock runs past midnight until someone sleeps, so 1 is 25.
const TIMES := {"morning": 7.0, "noon": 12.0, "afternoon": 15.0, "dusk": 18.0, "night": 21.0, "midnight": 24.0}
const FIRST_HOUR := 6
const LAST_HOUR := 26
const TIME_SET := "It's %s."
const GAVE := "Put %s in your bag."
const GAVE_SOME := "Put %s in your bag. No room for %d more."
const NO_ROOM := "No room in your bag."
const NOBODY := "You need to be in the game for that."
const ALL_OPEN := "Everything's open to build."
# Other words for things, as players know them.
const CALLED := {"radio": "wireless"}
const WEATHER_SET := {
	"clear": "Clear skies until morning.",
	"showers": "Showers until morning.",
	"rain": "Rain until morning.",
	"storm": "A storm until morning.",
	"auto": "The weather's back to the day's own.",
}


# What the host, me, typed, run on the world. Gives what to say back, a line at a time.
static func run(world: Homestead, line: String, me := "") -> String:
	var words := split(line)
	if words.is_empty():
		return ""
	var name: String = words[0]
	if not LIST.has(name):
		return UNKNOWN % name
	var takes: Array = LIST[name].takes
	if words.size() > takes.size() + 1:
		return TOO_MANY % [name, _how_many(takes.size())]
	for i in takes.size():
		if i >= LIST[name].get("needs", takes.size()) and words.size() <= i + 1:
			break
		if takes[i] is String:
			var number := "" if words.size() <= i + 1 else words[i + 1]
			if not number.is_valid_int() or int(number) < 1 or int(number) > MOST:
				return NOT_A_COUNT % [" ".join(words.slice(0, i + 1)), MOST]
			continue
		var can_be := choices(world, name, i)
		var found := -1 if words.size() <= i + 1 else can_be.map(func(one): return one.to_lower()).find(words[i + 1])
		if found == -1:
			return WHICH % [" ".join(words.slice(0, i + 1)), ", ".join(can_be)]
		# As it's written in the choices, such as a name.
		words[i + 1] = can_be[found]
	match name:
		"help":
			return "\n".join(LIST.keys().map(func(one): return _help_line(world, one)))
		"weather":
			var what: String = words[1]
			world.force_weather("" if what == "auto" else what)
			return WEATHER_SET[what]
		"time":
			var hour := hour_of(words[1])
			var forced: Dictionary = world.state.get("forced_weather", {})
			world.change({"do": "clock", "hour": hour})
			# Weather set from here goes on from the new time too, even if that's earlier.
			if not forced.is_empty() and forced.from > hour:
				world.force_weather(forced.what)
			return TIME_SET % Day.words(hour)
		"give":
			if not world.state.people.has(me):
				return NOBODY
			var item: String = CALLED.get(words[1], words[1])
			var many := int(words[2]) if words.size() > 2 else Bag.stack_of(item)
			var bag := world.carried(me)
			var left := Carry.put(bag, item, many)
			if left == many:
				return NO_ROOM
			world.set_carried(me, bag)
			return GAVE % Things.some(item, many - left) if left == 0 else GAVE_SOME % [Things.some(item, many - left), left]
		"unlock":
			world.progress.open_all()
			return ALL_OPEN
	return UNKNOWN % name


# The clock's hour for a time typed into time: a name or a whole hour, with 0 to 2 after midnight.
static func hour_of(word: String) -> float:
	if TIMES.has(word):
		return TIMES[word]
	var hour := int(word)
	return float(hour + 24 if hour < FIRST_HOUR else hour)


# What the word after a command's first `at` words can be.
static func choices(_world: Homestead, name: String, at: int) -> Array:
	var takes: Array = LIST[name].takes
	if at >= takes.size() or takes[at] is String:
		return []
	match name:
		"time":
			var out: Array = TIMES.keys()
			for hour in range(FIRST_HOUR, LAST_HOUR + 1):
				out.append(str(hour % 24))
			return out
		"give":
			var items: Array = Things.ITEMS.keys() + CALLED.keys()
			items.sort()
			return items
	return takes[at]


static func _how_many(many: int) -> String:
	return "its name" if many == 0 else "one more word" if many == 1 else "%d more words" % many


static func _help_line(world: Homestead, name: String) -> String:
	var line := name
	if LIST[name].has("hint"):
		return "%s %s: %s" % [line, LIST[name].hint, LIST[name].says]
	for i in LIST[name].takes.size():
		line += " " + "/".join(choices(world, name, i))
	return "%s: %s" % [line, LIST[name].says]


# The words in a line, in small letters.
static func split(line: String) -> PackedStringArray:
	return line.strip_edges().to_lower().split(" ", false)


# A whole command that's waiting for more words after it.
static func takes_more(line: String) -> bool:
	var words := split(line)
	return not words.is_empty() and LIST.has(words[0]) and words.size() <= LIST[words[0]].get("needs", LIST[words[0]].takes.size())


# The whole lines Tab can make of what's typed so far, in order.
static func completions(line: String, world: Homestead = null) -> Array[String]:
	var out: Array[String] = []
	var typed := line.to_lower().lstrip(" ")
	var words := typed.split(" ", false)
	# The word being typed, and the whole ones before it.
	var part := ""
	if not typed.ends_with(" ") and not words.is_empty():
		part = words[-1]
		words.remove_at(words.size() - 1)
	if words.is_empty():
		for name in LIST:
			if name.begins_with(part):
				out.append(name)
		return out
	if not LIST.has(words[0]):
		return out
	var before := " ".join(words)
	for one in choices(world, words[0], words.size() - 1):
		if one.to_lower().begins_with(part):
			out.append("%s %s" % [before, one])
	return out
