class_name IronSteps
extends RefCounted

# What to do about the red rock that's too hard for bronze, a step at a time, for the Taxi page, as NextSteps does for the rocks across the mine. It's
# there from when anyone's been up to it, or there's any iron home. Till the stop's made its first iron pickaxe everyone's on the one list, and what anyone who's here has
# counts. After that it's each person's own, till they've got one, for whoever was away or came along later. It's all worked out from what's
# at the stop now, the same on every PC, so nothing's kept but what Metals does. Anything further on has everything before it done.

const HEAD := "To get through the red rock:"
const ALL: Array[String] = ["find", "build", "mould", "pour", "fuel", "hammer"]
const WORDS := {
	"find": "Bring %d lumps of iron home. It's the red ore, from about %d m into the mine, and bronze gets to it" % [Bronze.IRON_NEEDS, Layers.IRON_FROM],
	"build": "Build a furnace, and an anvil with a forge beside it",
	"mould": "Buy an iron pickaxe mould from Bert in Tallowwood ($%d)",
	"pour": "Melt the iron in the furnace and pour the pickaxe",
	"fuel": "Burn some wood down to charcoal at the forge",
	"hammer": "Heat it at the anvil, and hammer it out while it's hot",
}


# Whether there's any of it to say to someone.
static func shows(state: Dictionary, me: String) -> bool:
	if not MineState.is_open(state):
		return false
	if Metals.has(state, Metals.PICKAXE):
		return state.get("people", {}).has(me) and Picks.own(state.people[me]) < Picks.IRON
	return Metals.has(state, Metals.RUST) or Metals.is_home(state)


# Whose bags count for it.
static func _who(state: Dictionary, me: String) -> Array:
	if Metals.has(state, Metals.PICKAXE):
		return [me]
	return state.get("people", {}).keys().filter(func(name: String) -> bool: return state.people[name].get("here", false))


static func words(state: Dictionary, step: String) -> String:
	return WORDS.mould % Bronze.price(state, Bronze.IRON_MOULD) if step == "mould" else WORDS[step]


# {step: true} for what's done.
static func done(state: Dictionary, me: String) -> Dictionary:
	var out := {}
	var who := _who(state, me)
	var has := NextSteps.everything(state, who)
	var rough := Bronze.rough_of(Bronze.IRON_MOULD)
	var is_poured: bool = has.get(rough, 0) > 0
	var is_in: bool = is_poured
	# One in the furnace is whoever's put the mould in, so once everyone's on their own it's only theirs that counts.
	var is_ours := func(one: Dictionary) -> bool:
		return one.get("item") == rough and (not Metals.has(state, Metals.PICKAXE) or one.get("by") in who)
	for build: Dictionary in state.get("builds", {}).values():
		if Smelting.is_furnace(build):
			is_in = is_in or is_ours.call(Smelting.pot(build))
			is_poured = is_poured or is_ours.call(Smelting.casting(build))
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
			or who.any(func(name: String) -> bool: return Forging.left(state.people[name], rough) > 0):
		out.fuel = true
	return out


# Whether the stop's still to pour its first, so its ore's best kept for that.
static func wants_pickaxe(state: Dictionary, me: String) -> bool:
	return not Metals.has(state, Metals.PICKAXE) and shows(state, me) and not done(state, me).has("pour")


# The first that's still to do.
static func next(state: Dictionary, me: String) -> String:
	var so_far := done(state, me)
	for step in ALL:
		if not so_far.has(step):
			return step
	return ALL[-1]
