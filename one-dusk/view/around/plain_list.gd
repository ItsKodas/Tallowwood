class_name PlainList
extends RefCounted

# Names or things in a sentence: "Alex, Jo and Kit".


static func of(things: Array, joined_by := "and") -> String:
	if things.size() < 2:
		return "".join(things)
	return "%s %s %s" % [", ".join(things.slice(0, -1)), joined_by, things.back()]
