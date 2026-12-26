class_name ItemWords
extends RefCounted

# What an item's for, in up to three short lines under its name, for the mouse resting on one in the hotbar, the backpack, storage and
# crafting, and for what the phone and Ray's, Col's and Dot's sell. The Storage app's buttons for choosing what goes where say only the
# name. Every number comes from the rules the game itself goes by, so none of them is ever typed here, and nothing's named that the stop
# hasn't opened yet (see Unlocks). Food says how long it keeps instead (see Ages), and what its name says already is left out.

const NEEDS_WATER := "Water it daily. A dry day sets it back, and %d kill it." % Water.DIES_AT
const WEARS := "Drag it to your Backpack box to wear it."
# On a mould that nothing here can use yet, so nobody buys one without knowing.
const NOT_YET := "No use until your Research gets that far."
const FILLS := "Fill it at the tank, or at a tap or a sink joined to it."
# Words from Things.BUILDS any longer than this go on two lines.
const LONG := 52

# What says what it's used for, worked out from the recipes and what's built (_uses).
const MATERIALS := ["sticks", "gravel", "grass", "flowers", "glass", "copper_bars", "copper_sheets", "iron_bars", "asphalt"]
const MOST_USES := 3
# The uses worth saying first. The rest go in the order they're earned.
const _BEST := ["timber_glass_window", "fridge", "copper_can", "tall_shelves", "shelves", "fence", "flashlight"]

# What's been worked out already, for as long as what's open stays the same.
static var _said := {}
static var _open := []


# The lines for an item, or "". state is the land's, for what's open in it, and me is who's looking: some of what they've got on them
# makes a tool do more (_is_better). Without them everything's open.
static func about(item: String, state := {}, me := "") -> String:
	var open := [state.get("open"), MineState.is_open(state)]
	if _open != open:
		_open = open.duplicate(true)
		_said.clear()
	var is_better := _is_better(item, state, me)
	var tier := Picks.in_hand(state, me, item)
	var key := "%s%s%d" % [item, "+" if is_better else "", tier]
	if not _said.has(key):
		_said[key] = "\n".join(_lines(item, state, is_better, tier))
	return _said[key]


# Whether what someone has makes this do more than it would alone: a copper can, for a plain one (see Water.can_holds).
static func _is_better(item: String, state: Dictionary, me: String) -> bool:
	return item == Things.WATERING_CAN and Water.can_holds(state.get("people", {}).get(me, {})) > Water.CAN_HOLDS


# The same on one line, for the shops, which wrap their own.
static func in_a_line(item: String, state := {}) -> String:
	return about(item, state).replace("\n", " ")


# A name, with its lines under it.
static func under(name: String, item: String, state := {}, me := "") -> String:
	var words := about(item, state, me)
	return name if words == "" else name + "\n" + words


static func _lines(item: String, state: Dictionary, is_better: bool, tier: int) -> Array:
	match Things.kind_of(item):
		Things.AXE:
			return ["Fells a gum in %s, a wattle in %d." % [_swings("gum", item), Things.swings("wattle", item)],
				"A stump takes %d, a sapling %d." % [Things.swings("gum_stump", item), Things.swings("sapling", item)]]
		Things.PICKAXE:
			var out := ["Breaks rocks in %s, a boulder in %d." % [_swings("rock", item), Things.swings("boulder", item)]]
			if tier <= Picks.COPPER:
				return out + ["Too soft to dig the mine. That takes bronze."]
			if tier == Picks.BRONZE:
				return out + ["Digs the mine: rock in %d, crumbly rock in %d." % [Picks.swings(Layers.OLD, tier), Picks.WHOLE / Picks.CRUMBLY], "Ore has to be split with wedges."]
			return out + ["Digs the mine: rock in %d, and the red rock further in in %d." % [Picks.swings(Layers.OLD, tier), Picks.swings(Layers.RUST, tier)]]
		Things.SCYTHE:
			return ["Cuts up to %d tiles of grass or flowers a swing." % Things.sweep_of(item).many,
				"A bush takes %s, a sapling %d." % [_swings("bush", item), Things.swings("sapling", item)]]
	if item in Things.CANS:
		if is_better:
			return ["Waters %d tiles a fill, with your copper can on you." % Water.COPPER_CAN_HOLDS, FILLS]
		return ["Waters %d tiles a fill." % Water.can_holds({"bar": [{"item": item, "count": 1}]}), FILLS]
	if item in Things.PACKS:
		return _pack(item)
	if Garden.crop_of(item) != "":
		return [grows(item), NEEDS_WATER]
	var has := func(what: String) -> bool: return Unlocks.is_open(state, what)
	if item in Things.MOULDS:
		var after := ", to hammer out hot at an anvil" if Bronze.metal_of(item) == "iron" else ", to sharpen at an anvil"
		return ["Makes one %s%s." % [Bronze.called(item), after if has.call("anvil") else ""]] + [Bronze.goes_in(item) + "." if has.call("furnace") else NOT_YET]
	if item in Things.ROUGH and Bronze.metal_of(item) == "iron":
		return ["No use till it's hammered out.", "Heat it at an anvil with a forge near it, and hammer it while it's hot."]
	if item in Things.ROUGH:
		return ["No use till it's sharp."] + (["%d good taps at an anvil will do it." % Sharpening.TAPS] if has.call("anvil") else [])
	if item in MATERIALS:
		var uses := _uses(item, state)
		return [] if uses.is_empty() else ["For %s." % (uses[0] if uses.size() == 1 else "%s and %s" % [", ".join(uses.slice(0, -1)), uses[-1]])]
	if item in Smelting.MELTS:
		return ["%d make a copper bar in a furnace." % Smelting.NEEDS] if has.call("furnace") else []
	match item:
		Metals.ORE:
			return ["%d and a mould make an iron pickaxe, or %d make a bar in a furnace." % [Bronze.IRON_NEEDS, Smelting.NEEDS]] if has.call("furnace") else []
		Metals.BITS:
			return ["%d make an iron bar in a furnace." % Smelting.NEEDS, "Too old and rusty for a pickaxe."] if has.call("furnace") else []
		"charcoal", "coal":
			var out := ["Heats iron %d times at a forge." % Forging.FUEL[item]] if has.call("forge") else []
			return out + (["One melts a whole pot in a furnace."] if item == Smelting.COAL and has.call("furnace") else [])
		Bronze.TIN:
			return ["%d of them, %d copper and a mould make a bronze tool." % [Bronze.TIN_NEEDS, Bronze.COPPER_NEEDS]] if has.call("furnace") else []
		Lanterns.ITEM:
			return ["Hang it in the mine's tunnels.", "Lights %d tiles around it, and never goes out." % int(Lanterns.REACH), "Stand by it to clear your head after too long in the dark."]
		Things.HOE:
			return ["Turns clear ground into soil for seeds."]
		Things.BOTTLE:
			return ["Holds %d drinks. One's all you need." % Water.BOTTLE_HOLDS, FILLS, "Have a drink anywhere, even with it in your backpack."]
		"flashlight":
			return ["Goes in your Off hand and lights up the dark.", "Finds the crack in a lump of ore, too."]
		"wheat":
			return ["%d make a bag of flour at a hand mill." % Baking.MILL_TAKES.wheat] if has.call("hand_mill") else []
		"flour":
			var bake: Dictionary = Baking.BAKES.flour
			return ["%d bake into %s in an oven." % [bake.needs, Things.some(bake.makes, bake.gives)]] if has.call("oven") else []
		# Food, so only the phone says these.
		"butter":
			return ["For butter dough, at a prep table."] if has.call("prep_table") else []
		Pastries.FRUIT:
			return ["A jar and a ball of dough make %d mince pies, at a prep table." % Pastries.MINCE_TRAY] if has.call("oven") else []
		"wraps":
			return ["For pumpkin and tomato wraps."] if has.call("prep_table") else []
	# What's set down says what it does there.
	if Things.BUILDS.has(item) and Things.BUILDS[item].has("item"):
		return _folded(Things.BUILDS[item].about)
	return []


# What a material goes into that's open now, the most useful first: what's made of it, then what's built of it.
static func _uses(item: String, state: Dictionary) -> Array:
	var found := Things.RECIPES.keys().filter(func(what): return Things.RECIPES[what].takes.has(item) and Unlocks.is_item_open(state, what))
	found += Unlocks.THINGS.keys().filter(func(what): return _costs(what).has(item) and Unlocks.is_open(state, what))
	var best := _BEST.filter(func(what): return what in found)
	var out := []
	for what: String in best + found:
		var word := _many(what)
		if not word in out:
			out.append(word)
	if Roofs.COVERS.has(item) and Unlocks.is_open(state, item):
		out.append("%s roofs" % Roofs.COVERS[item].to_lower())
	if item in Landings.METALS and MineState.is_open(state):
		out.append("landings in the mine")
	return out.slice(0, MOST_USES)


static func _costs(what: String) -> Dictionary:
	return Things.PIECES[what].cost if Things.PIECES.has(what) else Things.BUILDS.get(what, {}).get("cost", {})


# "rail fences". Every kind of window is only "windows".
static func _many(what: String) -> String:
	if Things.PIECES.has(what):
		return Things.PIECES[what].name.get_slice(" ", Things.PIECES[what].name.get_slice_count(" ") - 1) + "s"
	var kind: Dictionary = Things.ITEMS[what] if Things.RECIPES.has(what) else Things.BUILDS[what]
	var word: String = kind.get("many", kind.name.to_lower())
	return word if word.ends_with("s") else word + ("es" if word.ends_with("x") else "s")


# On two lines if it's long: the first sentence and the rest, or a bit more than half on the first.
static func _folded(words: String) -> Array:
	if words.length() <= LONG:
		return [words]
	var at := words.find(". ") + 1
	if at == 0:
		at = words.rfind(" ", words.length() / 2 + 6)
	return [words.left(at), words.substr(at + 1)]


static func _swings(what: String, tool: String) -> String:
	var many := Things.swings(what, tool)
	return "%d swing%s" % [many, "" if many == 1 else "s"]


# How much a backpack holds, and how much more than the next one down.
static func _pack(item: String) -> Array:
	var holds := Carry.slots_of(item)
	var smaller := Things.PACKS.find(item) - 1
	if smaller < 0:
		return ["Holds %d stacks." % holds, WEARS]
	var less: String = Things.PACKS[smaller]
	return ["Holds %d stacks, %d more than a %s." % [holds, holds - Carry.slots_of(less), Things.ITEMS[less].name.to_lower()], WEARS]


# How long seeds take and what comes of them.
static func grows(seeds: String) -> String:
	var what := Garden.crop_of(seeds)
	var crop: Dictionary = Things.CROPS[what]
	var season := "" if crop.in.size() == Seasons.ALL.size() else "Plant in %s. " % Seasons.when(what)
	if crop.has("again"):
		return season + "Ready in %d days. Pick %d every %d days, %d times." % [crop.days, crop.gives, crop.again, crop.times]
	return season + "Ready in %d days. Gives %s." % [crop.days, Things.some(what, crop.gives)]
