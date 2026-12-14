class_name PrivateAnswers
extends RefCounted

# What each player says after the last day, kept by the host. None of it is ever sent to anyone or signalled on the
# host's PC, not even how many have answered. Only whether there's another day comes out.

const ANOTHER_DAY := "another_day"
const QUESTIONS := "questions"
const NOTHING_TO_DO := ["no", "a bit", "a lot"]
const MOST_LETTERS := 500
# depended_on is a name, or "" for nobody.
const ANSWERS := {"remember": "", "depended_on": "", "what_they_did": "", "nothing_to_do": ""}

var is_vote_over := false

# By player: true for yes.
var _votes := {}
var _have_answered := {}


# What everyone's asked now: ANOTHER_DAY, QUESTIONS or "". Only evening 1 has a vote, and only once.
func due(state: Dictionary) -> String:
	if not state.over or state.phase != "pause":
		return ""
	return ANOTHER_DAY if state.evening == 1 and state.last_day == Tuning.LAST_DAY and not is_vote_over else QUESTIONS


# The same for one player, so "" once they've answered.
func due_from(player: String, state: Dictionary) -> String:
	var what := due(state)
	var done := _votes if what == ANOTHER_DAY else _have_answered
	return "" if done.has(player) else what


func vote(player: String, yes: bool) -> void:
	_votes[player] = yes


func note_answered(player: String) -> void:
	_have_answered[player] = true


func has_answered(player: String) -> bool:
	return _have_answered.has(player)


# Someone who has gone doesn't hold it up and isn't counted, even if they'd answered. If they're back in time, they are.
func has_voted(players: Array) -> bool:
	return players.all(func(player): return _votes.has(player))


func yes_among(players: Array) -> int:
	return players.filter(func(player): return _votes.get(player, false)).size()


# "yes", "no" or "".
func said(player: String) -> String:
	return "" if not _votes.has(player) else ("yes" if _votes[player] else "no")


# The answers tidied up, or {} if they don't make sense. Long text is cut, not refused.
static func clean(given: Variant, player: String, crew: Array) -> Dictionary:
	if not World.is_like(given, ANSWERS) or not given.nothing_to_do in NOTHING_TO_DO:
		return {}
	if given.depended_on != "" and (given.depended_on == player or not crew.has(given.depended_on)):
		return {}
	return {
		"remember": _tidy(given.remember), "depended_on": given.depended_on,
		"what_they_did": _tidy(given.what_they_did), "nothing_to_do": given.nothing_to_do,
	}


static func _tidy(text: String) -> String:
	var out := ""
	for letter in text.left(MOST_LETTERS):
		if letter in ["\n", "\r", "\t"]:
			out += " "
		elif not Looks._is_in(letter.unicode_at(0), Looks.INVISIBLE):
			out += letter
	return out.strip_edges()
