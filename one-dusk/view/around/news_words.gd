class_name NewsWords
extends RefCounted

# Who came and who went, and what the host changed about me on the way in, a line each.


# In the lobby, where people really leave. before and after are lists of names. Nothing about myself or whoever was
# here already.
static func came_and_went(before: Array, after: Array, me: String) -> Array:
	if not before.has(me):
		return []
	return (after.filter(func(player): return not before.has(player)).map(func(player): return "%s's here." % player)
		+ before.filter(func(player): return not after.has(player)).map(func(player): return "%s's gone." % player))


# During a day, where their place is kept. before and after are view.players.
static func dropped_and_back(before: Dictionary, after: Dictionary) -> Array:
	var changed := after.keys().filter(func(player): return before.has(player) and before[player].connected != after[player].connected)
	return changed.map(func(player): return "%s's back." % player if after[player].connected else "%s dropped out. They can come back any time." % player)


# asked is the look I came with, and given is the one I got.
static func about_me(asked: Dictionary, given: Dictionary) -> Array:
	var out := []
	if asked.is_empty():
		return out
	if given.name != asked.name:
		out.append("There's a %s here already, so you're %s." % [asked.name, given.name])
	if given.color != asked.color:
		out.append("Someone's in %s already, so you're in %s." % [asked.color, given.color])
	return out
