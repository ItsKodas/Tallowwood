class_name CrewHook
extends RefCounted

# The crew's hook, by the mouth of the mine. While a friend who has a bronze pickaxe isn't playing, theirs hangs there, and somebody with only
# copper can borrow it, so nobody being away stops the digging. It's a loan and never an item: the friend's own stays in their bag, and
# whoever's borrowed it digs as if their copper one were bronze (see MineState.digs).
#
# state.mine.hook is {"by": who's borrowing, "of": whose it is}, or {}. Whose is hanging there is only worked out. One's lent at a time. It's never
# saved: see Digging for when it goes back.

# On the hill's face, left of the mouth, and how high.
const AT := Vector2(41.3, 50.2)
const HIGH := 1.15

const TAKE := "Borrow %s's pickaxe"
const PUT_BACK := "Hang %s's pickaxe back up"
const HAS_ONE := "You've got a bronze pickaxe already."
# What it's for, as it's clicked with nothing on it.
const NONE_THERE := "That's the crew's hook. A friend's bronze pickaxe hangs here while they're away, so anyone with copper can borrow it."
const LENT := "%s has the pickaxe off the hook. One's lent at a time."
const TOOK := "You've borrowed %s's pickaxe. It goes back on the hook when you leave the mine."
const FRIEND_TOOK := "%s has borrowed %s's pickaxe."
const BACK_HOME := "%s's back, so they've got their pickaxe again. You've only got copper now."
const IS_BACK := "%s's pickaxe is back on the hook."


static func loan(state: Dictionary) -> Dictionary:
	var hook: Variant = state.get("mine", {}).get("hook", {})
	return hook if hook is Dictionary else {}


static func is_lent_to(state: Dictionary, name: String) -> bool:
	return loan(state).get("by", "") == name and name != ""


# Whose pickaxe is hanging there, or "": the first of whoever has bronze and isn't playing, unless one's lent.
static func whose(state: Dictionary) -> String:
	if not loan(state).is_empty():
		return ""
	for name: String in state.get("people", {}):
		if lends(state, name):
			return name
	return ""


static func lends(state: Dictionary, name: String) -> bool:
	var person: Dictionary = state.people.get(name, {})
	return not person.is_empty() and not person.get("here", false) and Carry.count(person, Bronze.done(Things.PICKAXE)) > 0


# What someone's seen holding: a borrowed one looks like what it is.
static func seen_as(state: Dictionary, name: String, item: String) -> String:
	return Bronze.done(Things.PICKAXE) if item == Things.PICKAXE and is_lent_to(state, name) else item


# Why someone can't borrow one now, or "".
static func why_not(state: Dictionary, name: String) -> String:
	if Carry.count(state.people[name], Bronze.done(Things.PICKAXE)) > 0:
		return HAS_ONE
	var lent := loan(state)
	if not lent.is_empty():
		return LENT % lent.by
	return "" if whose(state) != "" else NONE_THERE
