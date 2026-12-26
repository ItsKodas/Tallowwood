class_name Bronze
extends RefCounted

# Making bronze tools: a mould from Bert's goes in the furnace with copper and tin (see Smelting), what comes out is rough, and an
# anvil puts the edge on it (see Sharpening). Nothing outside the mine needs one: they're only quicker (Things.swings, Things.sweep_of).
#
# There's a mould and a rough tool for each kind of starting tool, all named after it: "axe_mould", "rough_axe", "bronze_axe".
#
# An iron pickaxe is made the same way, from ore alone, but it's hammered hot (see Forging). Only a pickaxe is, so far: "iron_pickaxe_mould",
# "rough_iron_pickaxe", "iron_pickaxe".

const TIN := "tin_bits"
# What goes in the furnace with a mould. The copper can be bits or ore, in any mix.
const COPPER_NEEDS := 6
const TIN_NEEDS := 2
# For an iron pickaxe, which only ore makes. The bits drivers leave are too old and rusty for one.
const IRON_NEEDS := 5
const IRON_MOULD := "iron_pickaxe_mould"

# What Bert asks. The mine's what they're for, so the stop's first pickaxe of each metal costs the most, and after that he asks a third, or it'd
# always be best to buy one and have everyone else never dig. How many it's bought is state.town.moulds, and iron_moulds.
const PRICES := {"pickaxe_mould": 500, "axe_mould": 400, "scythe_mould": 400, "iron_pickaxe_mould": 900}
const LESS := {"pickaxe_mould": 170, "iron_pickaxe_mould": 300}
const COUNTED := {"pickaxe_mould": "moulds", "iron_pickaxe_mould": "iron_moulds"}
# What Bert says of each, and what the card says to do with it.
const STORIES := {
	"pickaxe_mould": "Out of an old foundry that shut. Makes one bronze pickaxe, then it's broken clay.",
	"axe_mould": "Same foundry, same clay. Makes one bronze axe, then it's done.",
	"scythe_mould": "The biggest one they ever did. Makes one bronze scythe, and only one.",
	"iron_pickaxe_mould": "Thick as a doorstep, for iron. I've had this one out the back for years. Makes one iron pickaxe.",
}
const GOES_IN := "Goes in a furnace with %d copper and %d tin" % [COPPER_NEEDS, TIN_NEEDS]
const IRON_GOES_IN := "Goes in a furnace with %d lumps of iron ore" % IRON_NEEDS


# Which kind of tool a mould or a rough one is for, or "" for anything else.
static func kind_of(item: String) -> String:
	return Things.kind_of(made_into(item)) if item in Things.MOULDS or item in Things.ROUGH else ""


# "bronze" or "iron", for a mould, a rough tool or a finished one.
static func metal_of(item: String) -> String:
	return "iron" if "iron_" in item else "bronze"


# The finished tool a mould or a rough one ends up as.
static func made_into(item: String) -> String:
	var called := item.trim_suffix("_mould").trim_prefix("rough_")
	return called if called.begins_with("iron_") else done(called)


# The rough one that comes out of a mould.
static func rough_of(item: String) -> String:
	return "rough_" + item.trim_suffix("_mould")


# "bronze pickaxe", for a mould or a rough one, and "a bronze pickaxe".
static func called(item: String) -> String:
	return "%s %s" % [metal_of(item), kind_of(item)]


static func a_called(item: String) -> String:
	return a_tool(made_into(item))


# The same for a finished one.
static func a_tool(item: String) -> String:
	return ("an " if metal_of(item) == "iron" else "a ") + Things.ITEMS[item].name.to_lower()


# What the furnace takes with a mould: [[the items that do, in the order Smelting uses them], how many of them].
static func needs(item: String) -> Array:
	return [[[Metals.ORE], IRON_NEEDS]] if metal_of(item) == "iron" else [[Smelting.MELTS, COPPER_NEEDS], [[TIN], TIN_NEEDS]]


static func goes_in(item: String) -> String:
	return IRON_GOES_IN if metal_of(item) == "iron" else GOES_IN


static func rough(kind: String) -> String:
	return "rough_" + kind


static func done(kind: String) -> String:
	return "bronze_" + kind


static func mould(kind: String) -> String:
	return kind + "_mould"


# Whether Bert has this mould in. The pickaxe's always there, so nobody's ever stuck, and the others wait for the mine, so the
# first of the metal goes where it matters. The iron one's in once there's any iron home.
static func is_in(state: Dictionary, item: String) -> bool:
	if metal_of(item) == "iron":
		return Metals.is_home(state)
	return item == Bronze.mould(Things.PICKAXE) or MineState.is_open(state)


static func price(state: Dictionary, item: String) -> int:
	return LESS[item] if COUNTED.has(item) and state.get("town", {}).get(COUNTED[item], 0) > 0 else PRICES[item]
