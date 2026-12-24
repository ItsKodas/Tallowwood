class_name Sharpening
extends RefCounted

# Putting the edge on a rough bronze tool at an anvil, by hand, or hammering an iron one out while it's hot (see Forging). Nothing here ticks or writes: see Anvils for the host's side and
# AnvilStrip for the work itself.
#
# The rough tool never leaves the bag of whoever's sharpening it, so nobody can pick it up off the anvil. The last tap swaps it for
# their copper one. A person carries sharpened, {rough tool: how many taps have landed}, which stays as it is whenever they stop, so
# it carries on at any anvil. While they're at one, state.hands_on says which tool they have on it, for everyone to see.

const ANVIL := "anvil"
# How many good taps it takes. They go along the edge twice: once to knock it flat, and again to bring it up sharp.
const TAPS := 24
const ALONG := 12
# The host has no more than this many land at once, and gives this many a second on the cook clock, a little quicker than anyone can
# tap. Any more wait to be told again.
const MOST_AT_ONCE := 6
const A_SECOND := 5.0

const ON_IT := "%s is at the anvil"
const NEEDS_ROUGH := "Pour a tool at the furnace first, then sharpen it here"
const NOT_ON_YOU := "The rough tool has to be in your bag."
const HAVE_ONE := "You've got %s already. This one's for a friend."
const CLICK := {"bronze": "Click to sharpen the bronze %s", "iron": "Click to hammer out the iron %s"}
const NEXT := {"bronze": "Sharpen it at an anvil", "iron": "Hammer it out hot, at an anvil by a forge"}
const BUILD_ONE := "Sharpen it at an anvil. Build one first: it's under Making in build mode"
const BUILD_FORGE := "Hammer it out hot, at an anvil by a forge. Both are under Making in build mode"
const DONE := "%s has %s now"


static func is_anvil(build: Variant) -> bool:
	return build is Dictionary and build.what == ANVIL and build.get("left", 0) <= 0


# How many taps have landed on this rough tool of theirs.
static func taps(person: Dictionary, item: String) -> int:
	return person.get("sharpened", {}).get(item, 0)


# Why someone can't sharpen this one, or "".
static func why_not(person: Dictionary, item: String) -> String:
	if not item in Things.ROUGH or Carry.count(person, item) <= 0:
		return NOT_ON_YOU
	return HAVE_ONE % Bronze.a_called(item) if Carry.count(person, Bronze.made_into(item)) > 0 else ""


# The same at one anvil: iron needs a fire near it too. count is how many of an item there are to hand.
static func why_not_at(state: Dictionary, id: int, name: String, item: String, count: Callable) -> String:
	var why := why_not(state.people[name], item)
	if why != "" or Bronze.metal_of(item) != "iron" or Forging.left(state.people[name], item) > 0:
		return why
	return Forging.why_not(state, id, count)


# The rough tool someone would sharpen next, or "" with none on them: the one in their hand, then one that's started, then any,
# and one they've got already only if there's no other.
static func next_for(person: Dictionary, held := "") -> String:
	var mine := Things.ROUGH.filter(func(item): return Carry.count(person, item) > 0)
	if mine.is_empty():
		return ""
	var can := mine.filter(func(item): return why_not(person, item) == "")
	if can.is_empty():
		return held if held in mine else mine[0]
	if held in can:
		return held
	can.sort_custom(func(a, b): return taps(person, a) > taps(person, b))
	return can[0]


# What the hint over an anvil says, for someone holding this.
static func words(state: Dictionary, id: int, me: String, held: String, count: Callable) -> String:
	var by := Homestead.hands_on_by(state, id)
	if by not in ["", me]:
		return ON_IT % by
	var item := next_for(state.people[me], held)
	if item == "":
		return NEEDS_ROUGH
	var why := why_not_at(state, id, me, item, count)
	return why if why != "" else CLICK[Bronze.metal_of(item)] % Bronze.kind_of(item)


# What to do with a rough tool that's just come out of its mould.
static func after(state: Dictionary, me: String, item: String) -> String:
	var why := why_not(state.people[me], item)
	if why != "":
		return why
	var has_anvil: bool = state.builds.values().any(is_anvil)
	if Bronze.metal_of(item) == "iron":
		return NEXT.iron if has_anvil and state.builds.values().any(Forging.is_forge) else BUILD_FORGE
	return NEXT.bronze if has_anvil else BUILD_ONE


# As a save opens: taps that make no sense go.
static func drop_bad(state: Dictionary) -> void:
	for person: Dictionary in state.people.values():
		if person.has("sharpened"):
			var was: Variant = person.sharpened
			if not was is Dictionary or not was.keys().all(func(item): return item in Things.ROUGH and was[item] is int and was[item] >= 0 and was[item] < TAPS):
				person.erase("sharpened")
