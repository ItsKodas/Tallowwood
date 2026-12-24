class_name Metals
extends RefCounted

# The metals the stop's brought up out of the mine, and what each opens. The first lump of one that anyone brings home opens the pickaxe it makes, and
# what that takes to make, for everyone, whatever chapter they're in. So the mine goes at its own pace. Everything else that's made of it waits for the research.
#
# state.mine.metals is {RUST: true} once anyone's been up to rock that's too hard for bronze, {"iron": true} once some iron's home, and
# {PICKAXE: true} once the stop's made an iron pickaxe. None of it's ever undone. The host works it out: see Digging and Anvils.

const IRON := "iron"
const RUST := "rust"
const PICKAXE := "iron_pickaxe"
const ORE := "iron_ore"
const BITS := "iron_bits"
const BARS := "iron_bars"
const ALL: Array[String] = [RUST, IRON, PICKAXE]
# {what: the metal that opens it}, whether or not it's been researched. The furnace and the anvil are Copper's, but nobody should be stuck
# with iron and no way to work it.
const OPENS := {"furnace": IRON, "anvil": IRON, "forge": IRON, "charcoal": IRON}
# As it first comes home, and as the first of it's been made into something.
const HOME := "%s brought iron home. Wal's Cabs on your phone says how to make a pickaxe of it"
const MADE := "The stop's first iron pickaxe! It'll get through the red rock in the mine"


static func has(state: Dictionary, what: String) -> bool:
	return state.get("mine", {}).get("metals", {}).get(what, false)


static func is_home(state: Dictionary, metal := IRON) -> bool:
	return has(state, metal)


# On opening a save.
static func good(saved: Variant) -> Dictionary:
	var out := {}
	for what in ALL:
		if saved is Dictionary and saved.get(what) is bool and saved[what]:
			out[what] = true
	return out
