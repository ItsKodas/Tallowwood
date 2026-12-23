class_name Sharpening
extends RefCounted

# Putting the edge on a rough bronze tool at an anvil, by hand. Nothing here ticks or writes: see Anvils for the host's side and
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
const HAVE_ONE := "You've got a bronze %s already. This one's for a friend."
const CLICK := "Click to sharpen the bronze %s"
const NEXT := "Sharpen it at an anvil"
const BUILD_ONE := "Sharpen it at an anvil. Build one first: it's under Making in build mode"
const DONE := "%s has a bronze %s now"


static func is_anvil(build: Variant) -> bool:
	return build is Dictionary and build.what == ANVIL and build.get("left", 0) <= 0


# How many taps have landed on this rough tool of theirs.
static func taps(person: Dictionary, item: String) -> int:
	return person.get("sharpened", {}).get(item, 0)


# Why someone can't sharpen this one, or "".
static func why_not(person: Dictionary, item: String) -> String:
	if not item in Things.ROUGH or Carry.count(person, item) <= 0:
		return NOT_ON_YOU
	var kind := Bronze.kind_of(item)
	return HAVE_ONE % kind if Carry.count(person, Bronze.done(kind)) > 0 else ""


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
static func words(state: Dictionary, id: int, me: String, held: String) -> String:
	var by := Homestead.hands_on_by(state, id)
	if by not in ["", me]:
		return ON_IT % by
	var item := next_for(state.people[me], held)
	if item == "":
		return NEEDS_ROUGH
	var why := why_not(state.people[me], item)
	return why if why != "" else CLICK % Bronze.kind_of(item)


# What to do with a rough tool that's just come out of its mould.
static func after(state: Dictionary, me: String, item: String) -> String:
	var why := why_not(state.people[me], item)
	if why != "":
		return why
	return NEXT if state.builds.values().any(is_anvil) else BUILD_ONE


# As a save opens: taps that make no sense go.
static func drop_bad(state: Dictionary) -> void:
	for person: Dictionary in state.people.values():
		if person.has("sharpened"):
			var was: Variant = person.sharpened
			if not was is Dictionary or not was.keys().all(func(item): return item in Things.ROUGH and was[item] is int and was[item] >= 0 and was[item] < TAPS):
				person.erase("sharpened")
