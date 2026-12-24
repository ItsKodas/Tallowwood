class_name IronSteps
extends RefCounted

# What to do about the red rock that's too hard for bronze, a step at a time, for the Taxi page, as NextSteps does for the rocks across the mine. It's
# there from when anyone's been up to it, or there's any iron home, till the stop's made an iron pickaxe. It's all worked out from what's
# at the stop now, the same on every PC, so nothing's kept but what Metals does. Anything further on has everything before it done.

const HEAD := "To get through the red rock:"
const ALL: Array[String] = ["find", "build", "mould", "pour", "fuel", "hammer"]
const WORDS := {
	"find": "Bring %d lumps of iron home. It's the red ore, from about %d steps into the mine, and bronze gets to it" % [Bronze.IRON_NEEDS, Layers.IRON_FROM],
	"build": "Build a furnace, an anvil and a forge beside it",
	"mould": "Buy an iron pickaxe mould from Bert in Tallowwood ($%d)",
	"pour": "Melt the iron in the furnace and pour the pickaxe",
	"fuel": "Burn some wood down to charcoal at the forge",
	"hammer": "Heat it at the anvil, and hammer it out while it's hot",
}


# Whether there's any of it to say.
static func shows(state: Dictionary) -> bool:
	return MineState.is_open(state) and not Metals.has(state, Metals.PICKAXE) and (Metals.has(state, Metals.RUST) or Metals.is_home(state))


static func words(state: Dictionary, step: String) -> String:
	return WORDS.mould % Bronze.price(state, Bronze.IRON_MOULD) if step == "mould" else WORDS[step]


# {step: true} for what's done.
static func done(state: Dictionary) -> Dictionary:
	var out := {}
	var has := NextSteps.everything(state)
	var rough := Bronze.rough_of(Bronze.IRON_MOULD)
	var is_poured: bool = has.get(rough, 0) > 0
	var is_in: bool = is_poured
	for build: Dictionary in state.get("builds", {}).values():
		if Smelting.is_furnace(build):
			is_in = is_in or Smelting.pot(build).get("item") == rough
			is_poured = is_poured or Smelting.casting(build).get("item") == rough
	if is_in or is_poured or has.get(Metals.ORE, 0) >= Bronze.IRON_NEEDS:
		out.find = true
	if is_in or is_poured or has.get(Bronze.IRON_MOULD, 0) > 0:
		out.mould = true
	if is_poured:
		out.pour = true
	var builds: Array = state.get("builds", {}).keys()
	if builds.any(func(id: int) -> bool: return Smelting.is_furnace(state.builds[id])) \
			and builds.any(func(id: int) -> bool: return Sharpening.is_anvil(state.builds[id]) and Forging.by(state, id) != 0):
		out.build = true
	if Forging.FUEL.keys().any(func(item: String) -> bool: return has.get(item, 0) > 0) or builds.any(func(id: int) -> bool: return Forging.fire(state.builds[id]) > 0) \
			or state.get("people", {}).values().any(func(person: Dictionary) -> bool: return Forging.left(person, rough) > 0):
		out.fuel = true
	return out


# Whether the stop's still to pour its first, so its ore's best kept for that.
static func wants_pickaxe(state: Dictionary) -> bool:
	return shows(state) and not done(state).has("pour")


# The first that's still to do.
static func next(state: Dictionary) -> String:
	var so_far := done(state)
	for step in ALL:
		if not so_far.has(step):
			return step
	return ALL[-1]
