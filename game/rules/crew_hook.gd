class_name CrewHook
extends RefCounted

# The crew's hook, by the mouth of the mine. While friends who've made a pickaxe aren't playing, the best of theirs hangs there, and somebody whose own
# isn't as good can borrow it, so nobody being away stops the digging. It's a loan and never an item: the friend's own stays in their bag, and
# whoever's borrowed it digs as if their own were as good (see Picks).
#
# An old pickaxe that somebody's made a better one than can hang there too, for whoever wants it, and that's theirs for good. state.mine.spare is those, [item].
#
# state.mine.hook is {"by": who's borrowing, "of": whose it is}, or {}. Whose is hanging there is only worked out. One's lent at a time. It's never
# saved: see Digging for when it goes back.

# On the hill's face, left of the mouth, and how high.
const AT := Vector2(41.3, 50.2)
const HIGH := 1.15

const TAKE := "Borrow %s's pickaxe"
const PUT_BACK := "Hang %s's pickaxe back up"
const HAS_ONE := "Yours is as good as the one on the hook."
# What it's for, as it's clicked with nothing on it.
const NONE_THERE := "That's the crew's hook. A friend's pickaxe hangs here while they're away, so anyone whose own isn't as good can borrow it."
const LENT := "%s has the pickaxe off the hook. One's lent at a time."
const TOOK := "You've borrowed %s's pickaxe. It goes back on the hook when you leave the mine."
const FRIEND_TOOK := "%s has borrowed %s's pickaxe."
const BACK_HOME := "%s's back, so they've got their pickaxe again. You've only got your own now."
const IS_BACK := "%s's pickaxe is back on the hook."
# How many old ones there's room for.
const PEGS := 4
const LEAVE := "Hang up your old %s pickaxe for a friend"
const HAVE_IT := "Take the old %s pickaxe, for good"
const LEFT := "%s's old %s pickaxe is on the hook by the mine, for whoever wants it."
const YOU_LEFT := "It's there for whoever wants it. They'll have it for good."
const IS_YOURS := "It's yours now. No need to bring it back."
# What the hook does for someone now.
const GIVES_BACK := "back"
const LEAVES := "leave"
const TAKES := "spare"
const BORROWS := "borrow"


static func loan(state: Dictionary) -> Dictionary:
	var hook: Variant = state.get("mine", {}).get("hook", {})
	return hook if hook is Dictionary else {}


static func is_lent_to(state: Dictionary, name: String) -> bool:
	return loan(state).get("by", "") == name and name != ""


static func spare(state: Dictionary) -> Array:
	return state.get("mine", {}).get("spare", [])


# The best of the old ones hanging there, or "".
static func best_spare(state: Dictionary) -> String:
	return spare(state).reduce(func(best: String, item: String) -> String: return item if best == "" or Picks.tier(item) > Picks.tier(best) else best, "")


# One of someone's own that they've a better one than, bronze or up, or "".
static func outgrown(person: Dictionary) -> String:
	for item: String in Picks.TIERS:
		if Picks.TIERS[item] >= Picks.BRONZE and Picks.TIERS[item] < Picks.own(person) and Carry.count(person, item) > 0:
			return item
	return ""


# What the hook does for someone now, or "" for nothing.
static func does(state: Dictionary, name: String) -> String:
	if is_lent_to(state, name):
		return GIVES_BACK
	var person: Dictionary = state.people[name]
	if outgrown(person) != "" and spare(state).size() < PEGS:
		return LEAVES
	if Picks.tier(best_spare(state)) > Picks.own(person):
		return TAKES
	return BORROWS if whose(state) != "" and why_not(state, name) == "" else ""


# The hint for that.
static func words(state: Dictionary, name: String) -> String:
	match does(state, name):
		GIVES_BACK:
			return PUT_BACK % loan(state).of
		LEAVES:
			return LEAVE % Picks.metal(outgrown(state.people[name]))
		TAKES:
			return HAVE_IT % Picks.metal(best_spare(state))
		BORROWS:
			return TAKE % whose(state)
	return ""


# How good the best one that's seen hanging there is, a friend's or an old one, or Picks.NONE.
static func shows(state: Dictionary) -> int:
	var owner := whose(state)
	return maxi(Picks.tier(best_spare(state)), Picks.own(state.people[owner]) if owner != "" else Picks.NONE)


# On opening a save.
static func good_spare(saved: Variant) -> Array:
	return saved.filter(func(item: Variant) -> bool: return item is String and Picks.tier(item) >= Picks.BRONZE).slice(0, PEGS) if saved is Array else []


# How good the pickaxe someone has off the hook is (see Picks), or NONE.
static func lent(state: Dictionary, name: String) -> int:
	return Picks.own(state.get("people", {}).get(loan(state).of, {})) if is_lent_to(state, name) else Picks.NONE


# Whose pickaxe is hanging there, or "": whoever's is best of all those who've one to lend and aren't playing, unless one's lent.
static func whose(state: Dictionary) -> String:
	if not loan(state).is_empty():
		return ""
	var best := ""
	for name: String in state.get("people", {}):
		if lends(state, name) and (best == "" or Picks.own(state.people[name]) > Picks.own(state.people[best])):
			best = name
	return best


static func lends(state: Dictionary, name: String) -> bool:
	var person: Dictionary = state.people.get(name, {})
	return not person.is_empty() and not person.get("here", false) and Picks.own(person) >= Picks.BRONZE


# What someone's seen holding: a borrowed one looks like what it is.
static func seen_as(state: Dictionary, name: String, item: String) -> String:
	var tier := lent(state, name)
	return Picks.TIERS.find_key(tier) if Things.kind_of(item) == Things.PICKAXE and tier > Picks.tier(item) else item


# Why someone can't borrow one now, or "".
static func why_not(state: Dictionary, name: String) -> String:
	var out := loan(state)
	if not out.is_empty():
		return LENT % out.by
	var owner := whose(state)
	if owner == "":
		return NONE_THERE
	return HAS_ONE if Picks.own(state.people[name]) >= Picks.own(state.people[owner]) else ""
