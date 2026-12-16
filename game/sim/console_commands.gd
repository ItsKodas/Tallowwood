class_name ConsoleCommands
extends RefCounted

# What the host can type in the console, and what each does to the world. Only the host's PC runs these: what they change
# goes out to everyone as usual.
# To add one, give it a line in LIST and a line in run()'s match.

# {name: {says: what it's for, takes: what can follow it, in order}}
const LIST := {
	"help": {"says": "Lists what you can type", "takes": []},
	"weather": {"says": "Sets the weather until morning", "takes": ["clear", "showers", "rain", "storm", "auto"]},
}

const UNKNOWN := "No command called %s. Type help."
const WEATHER_SET := {
	"clear": "Clear skies until morning.",
	"showers": "Showers until morning.",
	"rain": "Rain until morning.",
	"storm": "A storm until morning.",
	"auto": "The weather's back to the day's own.",
}
const WHICH := "%s what? %s"


# What the host typed, run on the world. Gives what to say back, a line at a time.
static func run(world: Homestead, line: String) -> String:
	var words := split(line)
	if words.is_empty():
		return ""
	var name: String = words[0]
	if not LIST.has(name):
		return UNKNOWN % name
	var takes: Array = LIST[name].takes
	if not takes.is_empty() and (words.size() < 2 or not words[1] in takes):
		return WHICH % [name, ", ".join(takes)]
	match name:
		"help":
			return "\n".join(LIST.keys().map(func(one): return _help_line(one)))
		"weather":
			var what: String = words[1]
			world.force_weather("" if what == "auto" else what)
			return WEATHER_SET[what]
	return UNKNOWN % name


static func _help_line(name: String) -> String:
	var takes: Array = LIST[name].takes
	return "%s%s: %s" % [name, "" if takes.is_empty() else " " + "/".join(takes), LIST[name].says]


# The words in a line, in small letters.
static func split(line: String) -> PackedStringArray:
	return line.strip_edges().to_lower().split(" ", false)


# The whole lines Tab can make of what's typed so far, in order.
static func completions(line: String) -> Array[String]:
	var out: Array[String] = []
	var typed := line.to_lower().lstrip(" ")
	var words := typed.split(" ", false)
	var is_new_word := typed.ends_with(" ") or typed == ""
	if words.size() == 0 or words.size() == 1 and not is_new_word:
		var start: String = words[0] if words.size() > 0 else ""
		for name in LIST:
			if name.begins_with(start):
				out.append(name)
		return out
	if not LIST.has(words[0]) or words.size() > 2 or words.size() == 2 and is_new_word:
		return out
	var part: String = "" if is_new_word else words[1]
	for one in LIST[words[0]].takes:
		if one.begins_with(part):
			out.append("%s %s" % [words[0], one])
	return out
