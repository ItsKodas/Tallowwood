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


# Only whoever answered the radio knows what it said. The two people it could matter to hear that there's news, while it
# can still change what they do. before and after are views.
static func heard_the_news(before: Dictionary, after: Dictionary, me: String) -> Array:
	var who: String = after.forecast.heard_by
	if before.is_empty() or before.forecast.heard_by != "" or who in ["", me] or not after.players.has(me):
		return []
	var jobs: PackedStringArray = after.players[me].badge.split("+")
	var out := []
	if jobs.has("cook") and Allowed.now("set_board", after):
		out.append("%s's heard tonight's news. You can still change the board." % who)
	var meat: Dictionary = after.pots.meat
	if jobs.has("fire") and (meat.crate == null or meat.fire.heat == ""):
		out.append("%s's heard tonight's news. It might change your fire." % who)
	return out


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
