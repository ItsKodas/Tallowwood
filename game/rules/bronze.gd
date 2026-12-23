class_name Bronze
extends RefCounted

# Making bronze tools: a mould from Bert's goes in the furnace with copper and tin (see Smelting), what comes out is rough, and an
# anvil puts the edge on it (see Sharpening). Nothing outside the mine needs one: they're only quicker (Things.swings, Things.sweep_of).
#
# There's a mould and a rough tool for each kind of starting tool, all named after it: "axe_mould", "rough_axe", "bronze_axe".

const TIN := "tin_bits"
# What goes in the furnace with a mould. The copper can be bits or ore, in any mix.
const COPPER_NEEDS := 6
const TIN_NEEDS := 2

# What Bert asks. The mine's what bronze is for, so pickaxes cost the first of the crew the most: once the stop's bought this many, he
# asks less. How many it's bought is state.town.moulds.
const PRICES := {"pickaxe_mould": 500, "axe_mould": 400, "scythe_mould": 400}
const PICKAXES_BEFORE_LESS := 4
const LESS := 250
# What Bert says of each, and what the card says to do with it.
const STORIES := {
	"pickaxe_mould": "Out of an old foundry that shut. Makes one bronze pickaxe, then it's broken clay.",
	"axe_mould": "Same foundry, same clay. Makes one bronze axe, then it's done.",
	"scythe_mould": "The biggest one they ever did. Makes one bronze scythe, and only one.",
}
const GOES_IN := "Goes in a furnace with %d copper and %d tin" % [COPPER_NEEDS, TIN_NEEDS]


# Which kind of tool a mould or a rough one is for, or "" for anything else.
static func kind_of(item: String) -> String:
	return item.trim_suffix("_mould") if item in Things.MOULDS else item.trim_prefix("rough_") if item in Things.ROUGH else ""


static func rough(kind: String) -> String:
	return "rough_" + kind


static func done(kind: String) -> String:
	return "bronze_" + kind


static func mould(kind: String) -> String:
	return kind + "_mould"


# Whether the way into the mine's open. For now that's having the lease.
static func is_mine_open(state: Dictionary) -> bool:
	return Lease.is_held(state)


# Whether Bert has this mould in. The pickaxe's always there, so nobody's ever stuck, and the others wait for the mine, so the
# first of the metal goes where it matters.
static func is_in(state: Dictionary, item: String) -> bool:
	return item == Bronze.mould(Things.PICKAXE) or is_mine_open(state)


static func price(state: Dictionary, item: String) -> int:
	if item == Bronze.mould(Things.PICKAXE) and state.get("town", {}).get("moulds", 0) >= PICKAXES_BEFORE_LESS:
		return LESS
	return PRICES[item]
