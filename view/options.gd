class_name Options
extends RefCounted

# What the game was started with, after "--" on the command line.


# {"join": "127.0.0.1", "alone": ""} from "--join=127.0.0.1 --alone" or "--join 127.0.0.1 --alone".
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
