class_name Options
extends RefCounted

# What the game was started with, after "--" on the command line.


# {"join": "26.1.2.3", "alone": ""} from "--join=26.1.2.3 --alone" or "--join 26.1.2.3 --alone".
static func read(words: PackedStringArray) -> Dictionary:
	var out := {}
	var waiting := ""
	for word in words:
		if word.begins_with("--"):
			waiting = word.trim_prefix("--").get_slice("=", 0)
			out[waiting] = word.substr(word.find("=") + 1) if word.contains("=") else ""
		elif waiting != "":
			out[waiting] = word
			waiting = ""
	return out
