class_name NextSteps
extends RefCounted

# What to do about the rocks across the mine, a step at a time, for the Taxi page: the same for the whole stop, and gone once the mine's open.
#
# state.mine.done is {step: true}. A step that's been done stays done, whatever's happened to it since, and anything further on that needed it ticks it
# too. Only the metal can come undone: till there's a pickaxe poured, it's ticked just while there's enough of it. The host works it out (see Digging), and an older save has it worked out once it's opened.

const ALL: Array[String] = ["copper", "build", "metal", "mould", "pour", "sharpen"]
const COPPER := "metal_1"
const HEAD := "To get into the mine:"
# What each is, but for "copper" and "mould", which are said with what's in the way of them: see words.
const WORDS := {
	"copper": "Research Copper",
	"build": "Build a scrap bay and a furnace",
	"metal": "Get %d copper and %d tin. Drivers leave both at the scrap bay: tin's in old mugs and plates" % [Bronze.COPPER_NEEDS, Bronze.TIN_NEEDS],
	"mould": "Buy a pickaxe mould from Bert in Tallowwood ($%d)",
	"pour": "Melt it all in the furnace and pour the pickaxe",
	"sharpen": "Build an anvil and sharpen it",
}
const CHAPTER := "chapter %d"
const AFTER := "after %s"
const AFTER_WAL := "after hearing Wal out at the mine"
# With all of it done.
const LAST := "Break up the rocks at the mine. Bronze cracks them, then any pickaxe helps"
# What each can't have been done without.
const NEEDS := {"build": ["copper"], "pour": ["copper", "build", "metal", "mould"], "sharpen": ["copper", "build", "metal", "mould", "pour"]}


# What a step says to do, or what's left after them all. What's in the way of the research, and what the mould costs, are as they stand now.
static func words(state: Dictionary, step: String) -> String:
	if step == "mould":
		return WORDS.mould % Bronze.price(state, Bronze.mould(Things.PICKAXE))
	if step != "copper" or not Unlocks.is_on(state) or state.nodes.has(COPPER):
		return WORDS.get(step, LAST)
	var node: Dictionary = Unlocks.NODES[COPPER]
	var waits: Array[String] = []
	if node.chapter > int(state.get("chapter", 1)):
		waits.append(CHAPTER % node.chapter)
	var missing: Array = node.after.filter(func(one: String) -> bool: return not state.nodes.has(one))
	if not missing.is_empty():
		waits.append(AFTER % Things.names(missing.map(Unlocks.node_name)))
	if Unlocks.waits_for_mine(state, COPPER):
		waits.append(AFTER_WAL)
	return WORDS.copper if waits.is_empty() else "%s (%s)" % [WORDS.copper, ", ".join(waits)]


# Whether the stop's still to make its first bronze pickaxe, so a furnace minds the copper for it.
static func wants_pickaxe(state: Dictionary) -> bool:
	return not MineState.is_open(state) and not done(state).has("pour")


static func done(state: Dictionary) -> Dictionary:
	return state.get("mine", {}).get("done", {})


# What's done by now, with what was before.
static func now_done(state: Dictionary) -> Dictionary:
	var out: Dictionary = done(state).duplicate()
	if out.size() >= ALL.size():
		return out
	var has := everything(state)
	if not out.has("pour"):
		out.erase("metal")
	var pickaxe := Things.PICKAXE
	if not Unlocks.is_on(state) or state.nodes.has(COPPER):
		out.copper = true
	var builds: Array = state.get("builds", {}).values()
	var is_built := func(what: String) -> bool: return builds.any(func(build: Dictionary) -> bool: return build.get("what") == what and build.get("left", 0) <= 0)
	if is_built.call("scrap_bay") and is_built.call("furnace"):
		out.build = true
	if has.get("copper_bits", 0) + has.get(MineState.ORE, 0) >= Bronze.COPPER_NEEDS and has.get(Bronze.TIN, 0) >= Bronze.TIN_NEEDS:
		out.metal = true
	if has.get(Bronze.mould(pickaxe), 0) > 0:
		out.mould = true
	for build: Dictionary in builds:
		if Smelting.is_furnace(build):
			if Smelting.pot(build).get("item") == Bronze.rough(pickaxe):
				out.mould = true
				out.metal = true
			if Smelting.casting(build).get("item") == Bronze.rough(pickaxe):
				out.pour = true
	if has.get(Bronze.rough(pickaxe), 0) > 0:
		out.pour = true
	if has.get(Bronze.done(pickaxe), 0) > 0:
		out.sharpen = true
	for step: String in out.keys():
		for needed: String in NEEDS.get(step, []):
			out[needed] = true
	return out


# {item: how many} of what these steps are about, on everyone who plays here, or only on these, and in all the storage.
static func everything(state: Dictionary, names: Variant = null) -> Dictionary:
	var out := {}
	var add := func(stack: Variant) -> void:
		if stack is Dictionary and stack.has("item"):
			out[stack.item] = out.get(stack.item, 0) + stack.get("count", 0)
	var people: Dictionary = state.get("people", {})
	for name: String in people:
		if names != null and not name in names:
			continue
		var person: Dictionary = people[name]
		for row: Variant in [person.get("bar"), person.get("pack")]:
			if row is Array:
				row.map(add)
	for build: Dictionary in state.get("builds", {}).values():
		if build.get("slots") is Array:
			build.slots.map(add)
	return out


# The first that's still to do, or "" with only the rocks left.
static func next(state: Dictionary) -> String:
	var so_far := done(state)
	for step in ALL:
		if not so_far.has(step):
			return step
	return ""


# On opening a save.
static func good(saved: Variant) -> Dictionary:
	var out := {}
	for step in ALL:
		if saved is Dictionary and saved.get(step) is bool and saved[step]:
			out[step] = true
	return out
