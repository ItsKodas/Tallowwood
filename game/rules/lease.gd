class_name Lease
extends RefCounted

# The lease on the old mine at Hollow Hill: paid once, for the whole stop, from the shared money. Wal won't take anyone there without
# it. state.mine.lease is whether the stop has it. Friends who join later pay nothing.

# The Research node it needs, whose things are what the ore's for.
const NODE := "metal_1"
# What a full crew pays. A smaller one pays less, by the same share its days are asked for: half, for one.
const COST := 2000
const ROUND_TO := 50

const NEEDS := "The mine needs a lease first."
const NEEDS_NODE := "Needs %s in Research first."
const GOT_IT := "The stop has the lease already."
const OPENS := "And the lease on the old mine, in the Taxi app."
const UP_FOR_LEASE := "The old mine's up for lease, in the Taxi app."
const PAID := "%s paid for the lease. Wal runs to the mine now."
# In the news as a save opens, if its hill couldn't be kept.
const NEW_HILL := "The old tunnels in the mine are gone. There's a whole new hill to dig."
const LANTERNS_BACK := "The lanterns you'd hung in the mine are in a pile by where you start."


static func is_held(state: Dictionary) -> bool:
	return state.get("mine", {}).get("lease", false)


static func cost(state: Dictionary) -> int:
	return roundi(COST * Unlocks._share_of(state) / ROUND_TO) * ROUND_TO


# Whether the stop's got far enough to take it out.
static func is_open(state: Dictionary) -> bool:
	return not Unlocks.is_on(state) or state.nodes.has(NODE)


# Why it can't be paid for now, or "".
static func why_not(state: Dictionary) -> String:
	if is_held(state):
		return GOT_IT
	if not is_open(state):
		return NEEDS_NODE % Unlocks.node_name(NODE)
	return Orders.TOO_DEAR if state.money < cost(state) else ""
