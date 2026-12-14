class_name Here
extends RefCounted

# What to show beside the station I'm at: {icon, words, is_warning}. icon is what E does, or "" if it does nothing
# useful. words are the few that help, such as how ripe the tomatoes are. Both go by StationWords.prompt, where a line
# that starts with "E: " means there's something to do.

const NOTHING := {"icon": "", "words": "", "is_warning": false}
const WARNINGS := {Lines.CATCHING: "Catching!"}


# deed is what E does here, from StationUse. mine is what only this PC knows. See Hands.mine().
static func at(station: String, deed: Dictionary, view: Dictionary, me: String, mine := {}) -> Dictionary:
	if station == "":
		return NOTHING
	var all := Array(StationWords.prompt(station, view, me, mine).split("\n", false))
	var lines := all.filter(func(line): return not line.begins_with("E: "))
	var warning: Array = lines.filter(func(line): return WARNINGS.has(line))
	return {
		"icon": "" if lines.size() == all.size() else Icons.for_deed(deed, station, view),
		"words": " ".join(lines) if warning.is_empty() else WARNINGS[warning[0]],
		"is_warning": not warning.is_empty(),
	}
