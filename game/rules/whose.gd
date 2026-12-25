class_name Whose
extends RefCounted

# Whose work something is. Food carries by, a player's id (see Unlocks.player_of) or staff:<name>, and nothing at all when nobody
# knows. Buildings, trays, baskets and soil keep a character's name instead, which id_of turns into one of these.
# state.played_as is {player's id: the character they played last}, and state.was_player {an id a player had: theirs now}, for
# food marked before it changed.

const STAFF := "staff:"


# The id of whoever goes by this name here, or "" for nobody known. A name that's a player's and staff's is the player's.
static func id_of(state: Dictionary, name: String) -> String:
	if state.get("people", {}).has(name):
		return Unlocks.player_of(state, name)
	return STAFF + name if name != "" and state.get("staff", {}).has(name) else ""


static func is_staff(by: String) -> bool:
	return by.begins_with(STAFF)


# The id someone with this one goes by now.
static func now(state: Dictionary, by: String) -> String:
	return state.get("was_player", {}).get(by, by)


# What to call them: the character that player played last, by its name now, or staff who are still here. "" for nobody to name.
static func name_of(state: Dictionary, by: String) -> String:
	if is_staff(by):
		var name := by.trim_prefix(STAFF)
		return name if state.get("staff", {}).has(name) else ""
	var id := now(state, by)
	if id == "":
		return ""
	var last: String = state.get("played_as", {}).get(id, "")
	if last != "" and Unlocks.player_of(state, last) == id:
		return last
	for name: String in state.get("people", {}):
		if Unlocks.player_of(state, name) == id:
			return name
	return ""


# A stamp for food made by whoever goes by this name: {by}, or {} for nobody known.
static func mark(state: Dictionary, name: String) -> Dictionary:
	var id := id_of(state, name)
	return {"by": id} if id != "" else {}


# A player's known by a new id, on every PC. Each old one leads straight to the newest, and never round in a circle.
static func changed(to: Dictionary, from: String, player: String) -> void:
	var was: Dictionary = to.get_or_add("was_player", {})
	for old: String in was:
		if was[old] == from:
			was[old] = player
	was[from] = player
	was.erase(player)
	to.get_or_add("played_as", {}).erase(from)


# A broken save's are mended.
static func drop_bad(state: Dictionary) -> void:
	for field in ["played_as", "was_player"]:
		if not state.has(field):
			continue
		var all: Variant = state[field]
		state[field] = {}
		if all is Dictionary:
			for key in all:
				if key is String and all[key] is String:
					state[field][key] = all[key]
