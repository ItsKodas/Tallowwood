class_name ConsoleCommands
extends RefCounted

# What the host can type in the console, and what each does to the world. Only the host's PC runs these: what they change
# goes out to everyone as usual.
# To add one, give it an entry in LIST and a line in run()'s match. run() has checked every word by then, so what each
# does gets them already sorted, written as in the choices. A word that can be anything, such as a name, needs choices()
# to give them. Each choice is one word, and typing it in small letters is fine.

# {name: {says: what it's for, takes: one list for each word that follows, of what it can be}}
const LIST := {
	"help": {"says": "Lists what you can type", "takes": []},
	"weather": {"says": "Sets the weather until morning", "takes": [["clear", "showers", "rain", "storm", "auto"]]},
}

const UNKNOWN := "No command called %s. Type help."
const WHICH := "%s what? %s"
const TOO_MANY := "%s only needs %s."
const WEATHER_SET := {
	"clear": "Clear skies until morning.",
	"showers": "Showers until morning.",
	"rain": "Rain until morning.",
	"storm": "A storm until morning.",
	"auto": "The weather's back to the day's own.",
}


# What the host typed, run on the world. Gives what to say back, a line at a time.
static func run(world: Homestead, line: String) -> String:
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
	return UNKNOWN % name


# What the word after a command's first `at` words can be.
static func choices(_world: Homestead, name: String, at: int) -> Array:
	var takes: Array = LIST[name].takes
	return takes[at] if at < takes.size() else []


static func _how_many(many: int) -> String:
	return "its name" if many == 0 else "one more word" if many == 1 else "%d more words" % many


static func _help_line(world: Homestead, name: String) -> String:
	var line := name
	for i in LIST[name].takes.size():
		line += " " + "/".join(choices(world, name, i))
	return "%s: %s" % [line, LIST[name].says]


# The words in a line, in small letters.
static func split(line: String) -> PackedStringArray:
	return line.strip_edges().to_lower().split(" ", false)


# A whole command that's waiting for more words after it.
static func takes_more(line: String) -> bool:
	var words := split(line)
	return not words.is_empty() and LIST.has(words[0]) and words.size() <= LIST[words[0]].takes.size()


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
