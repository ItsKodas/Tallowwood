class_name ItemWords
extends RefCounted

# What an item's for, in up to three short lines under its name wherever the mouse rests on one: the hotbar, the backpack, storage
# and crafting. The phone and the card in Ray's, Col's and Dot's use them too. Every number comes from the rules the game itself goes
# by, so none of them is ever typed here. Food says how long it keeps instead (see Ages), and what its name says already is left out.

const NEEDS_WATER := "A day without water sets it back a day."
const WEARS := "Drag it to your Backpack box to wear it."
const FILLS := "Fill it at a rainwater tank."
# Words from Things.BUILDS any longer than this go on two lines.
const LONG := 52

# What a few materials are for, where the name doesn't say.
const _FOR := {
	"sticks": "For fences, shelves and flashlights.",
	"gravel": "For paths, driveways and parking.",
	"grass": "For beds, swags and string lights.",
	"flowers": "For flower boxes.",
	"glass": "For windows, lights, fridges and fryers.",
	"copper_bars": "For copper sheets, lamps and wide sprinklers.",
	"copper_sheets": "For copper roofs.",
	Things.HOE: "Turns clear ground into soil for seeds.",
	"flashlight": "Goes in your Off hand and lights up the dark.\nFinds the crack in a lump of ore, too.",
	# Food, so only the phone says these.
	"butter": "For butter dough, at a prep table.",
	"wraps": "For pumpkin and tomato wraps.",
}

# What's been worked out already, as none of it changes while the game's open.
static var _said := {}


# The lines for an item, or "". is_lent is for someone with a friend's pickaxe off the crew's hook, whose copper one digs like it.
static func about(item: String, is_lent := false) -> String:
	var key := item + ("+" if is_lent else "")
	if not _said.has(key):
		_said[key] = "\n".join(_lines(item, is_lent))
	return _said[key]


# The same on one line, for the shops, which wrap their own.
static func in_a_line(item: String) -> String:
	return about(item).replace("\n", " ")


# A name, with its lines under it.
static func under(name: String, item: String, is_lent := false) -> String:
	var words := about(item, is_lent)
	return name if words == "" else name + "\n" + words


static func _lines(item: String, is_lent: bool) -> Array:
	match Things.kind_of(item):
		Things.AXE:
			return ["Fells a gum in %s, a wattle in %d." % [_swings("gum", item), Things.swings("wattle", item)],
				"A stump takes %d, a sapling %d." % [Things.swings("gum_stump", item), Things.swings("sapling", item)]]
		Things.PICKAXE:
			var out := ["Breaks rocks in %s, a boulder in %d." % [_swings("rock", item), Things.swings("boulder", item)]]
			if Things.BRONZE.has(item) or is_lent:
				return out + ["Digs the mine: rock in %d, crumbly rock in %d." % [Hill.SWINGS[Hill.ROCK], Hill.SWINGS[Hill.CRUMBLY]], "Ore has to be split with wedges."]
			return out + ["Too soft to dig the mine. That takes bronze."]
		Things.SCYTHE:
			return ["Cuts up to %d tiles of grass or flowers a swing." % Things.sweep_of(item).many,
				"A bush takes %s, a sapling %d." % [_swings("bush", item), Things.swings("sapling", item)]]
	if item in Things.CANS:
		return ["Waters %d tiles a fill." % Water.can_holds({"bar": [{"item": item, "count": 1}]}), FILLS]
	if item in Things.PACKS:
		return _pack(item)
	if Garden.crop_of(item) != "":
		return [grows(item), NEEDS_WATER]
	if item in Things.MOULDS:
		return ["Makes one bronze %s, to sharpen at an anvil." % Bronze.kind_of(item), Bronze.GOES_IN + "."]
	if item in Things.ROUGH:
		return ["No use till it's sharp.", "%d good taps at an anvil will do it." % Sharpening.TAPS]
	if item in Smelting.MELTS:
		return ["%d make a copper bar in a furnace." % Smelting.NEEDS]
	if Baking.is_baking_food(item):
		var bake: Dictionary = Baking.BAKES[item]
		return ["A tray of %d goes in an oven." % bake.needs if bake.needs == bake.gives else "%d bake into %s in an oven." % [bake.needs, Things.some(bake.makes, bake.gives)]]
	match item:
		Bronze.TIN:
			return ["%d of them, %d copper and a mould make a bronze tool." % [Bronze.TIN_NEEDS, Bronze.COPPER_NEEDS]]
		Lanterns.ITEM:
			return ["Hang it in the mine's tunnels.", "Lights %d tiles around it, and never goes out." % int(Lanterns.REACH)]
		"wheat":
			return ["%d make a bag of flour at a hand mill." % Baking.MILL_TAKES.wheat]
	if _FOR.has(item):
		return [_FOR[item]]
	# What's set down says what it does there.
	if Things.BUILDS.has(item) and Things.BUILDS[item].has("item"):
		return _folded(Things.BUILDS[item].about)
	return []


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
	if crop.has("again"):
		return "Ready in %d days. Pick %d every %d days, %d times." % [crop.days, crop.gives, crop.again, crop.times]
	return "Ready in %d days. Gives %s." % [crop.days, Things.some(what, crop.gives)]
