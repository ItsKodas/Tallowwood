class_name CrewJobs
extends RefCounted

# Sharing out the jobs before the evening starts, so that everyone has one and no job is left undone. There's a card for
# each badge in Tuning.BADGES_BY_CREW, and only a sixth player shares one.
# wanted is {player: job}, whoever asked first coming first. badges is what that comes to for this crew: {player: badge}.
# Asking for a job survives people coming and going, when the cards change.

const EVERYTHING := "grower+cook+fire+builder+yard_boss"


static func cards(crew_size: int) -> Array:
	var out := []
	for badge in Tuning.BADGES_BY_CREW.get(crew_size, [EVERYTHING]):
		if not out.has(badge):
			out.append(badge)
	return out


# badge is the card they took, or "" to give theirs up.
static func want(wanted: Dictionary, player: String, badge: String) -> Dictionary:
	var out := wanted.duplicate()
	out.erase(player)
	if badge != "":
		out[player] = badge.get_slice("+", 0)
	return out


# In the order of players. Anyone who can't have what they asked for is left out. Alone, you do the lot.
static func shared_out(wanted: Dictionary, players: Array) -> Dictionary:
	var given := {}
	for player in wanted:
		var badge := _card_with(wanted[player], players.size())
		if players.has(player) and _has_room(given, players.size(), badge):
			given[player] = badge
	var out := {}
	for player in players:
		if players.size() == 1 or given.has(player):
			out[player] = given.get(player, EVERYTHING)
	return out


# A job for everyone who hasn't picked.
static func fill_in(wanted: Dictionary, players: Array) -> Dictionary:
	var badges := shared_out(wanted, players)
	var left: Array = Tuning.BADGES_BY_CREW.get(players.size(), [EVERYTHING]).duplicate()
	for badge in badges.values():
		if left.has(badge):
			left.erase(badge)
		else:
			# Two people share this one, so nobody needs to share the last.
			left.pop_back()
	var out := wanted
	for player in still_picking(badges, players):
		out = want(out, player, left.pop_front())
	return out


static func can_take(badges: Dictionary, players: Array, player: String, badge: String) -> bool:
	var others := badges.duplicate()
	others.erase(player)
	return cards(players.size()).has(badge) and _has_room(others, players.size(), badge)


# Once there's nobody here, every job is covered too.
static func still_picking(badges: Dictionary, players: Array) -> Array:
	return players.filter(func(player): return not badges.has(player))


# The card that's mostly about this job, or any that has it.
static func _card_with(job: String, crew_size: int) -> String:
	var with_it := cards(crew_size).filter(func(badge): return badge.split("+").has(job))
	var mostly := with_it.filter(func(badge): return badge.begins_with(job))
	return (mostly + with_it + [""])[0]


static func _has_room(badges: Dictionary, crew_size: int, badge: String) -> bool:
	var given := badges.values()
	if given.count(badge) == 0:
		return badge != ""
	var to_share := crew_size - cards(crew_size).size()
	return given.count(badge) == 1 and given.all(func(other): return given.count(other) == 1) and to_share > 0
