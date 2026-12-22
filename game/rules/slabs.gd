class_name Slabs
extends RefCounted

# The slabs of rock at the ends of the mine, which people split for copper ore. Nothing here ticks: see Digging for the host's side,
# and SlabLook, WedgeStrip and MineHands for what's seen and done.
#
# state.mine is {"slabs": {face: slab}, "took": {player: {"day", "lumps"}}, "owed": {name: lumps}, "on": {name: face}}. A face is its place
# in Mine.FACES. took is the lumps each player's had on which day, by Unlocks.player_of, or their name when that's empty. owed is what
# didn't fit in someone's bag, and on is who's working at which face, which is never saved.
#
# A slab is {"n", "loose", "chalked", "wedges", "groans", "is_down", "is_short", "left", "by", "back_at"}. n is its number, which no other
# slab ever has. Its by is everyone who's helped.

const ORE := "copper_ore"
# How many lumps each player gets in a day.
const A_DAY := 12
# How many lumps a slab gives if it splits clean, or if it snaps short. Either way there's a stone too.
const CLEAN := 3
const SHORT := 2
const STONES := 1
const FIELDS: Array[String] = ["slabs", "took", "owed", "on"]


static func none() -> Dictionary:
	return {"slabs": {}, "took": {}, "owed": {}, "on": {}}


# A slab nobody's touched.
static func fresh(n: int) -> Dictionary:
	return {"n": n, "loose": 0, "chalked": {}, "wedges": [], "groans": 0, "is_down": false, "is_short": false, "left": 0, "by": [], "back_at": 0.0}


# A number no slab here has had.
static func next_n(state: Dictionary) -> int:
	var most := 0
	for slab: Dictionary in state.mine.slabs.values():
		most = maxi(most, slab.n)
	return most + 1


# On opening a save: an old one has no mine, and anything in it that makes no sense goes. Nobody's at a slab yet, and only today's lumps
# count.
static func drop_bad(state: Dictionary) -> void:
	var mine: Variant = state.get("mine")
	var out := none()
	if mine is Dictionary:
		if mine.get("slabs") is Dictionary:
			for face: Variant in mine.slabs:
				if face is int and face >= 0 and face < Mine.FACES.size() and _is_slab(mine.slabs[face]):
					out.slabs[face] = mine.slabs[face]
		if mine.get("took") is Dictionary:
			for player: Variant in mine.took:
				var took: Variant = mine.took[player]
				if player is String and took is Dictionary and took.get("day") is int and took.day == state.get("day") and took.get("lumps") is int and took.lumps > 0:
					out.took[player] = took
		if mine.get("owed") is Dictionary:
			for name: Variant in mine.owed:
				if name is String and mine.owed[name] is int and mine.owed[name] > 0:
					out.owed[name] = mine.owed[name]
	state.mine = out


static func _is_slab(slab: Variant) -> bool:
	if not slab is Dictionary:
		return false
	var whole := fresh(1)
	return whole.keys().all(func(field): return typeof(slab.get(field)) == typeof(whole[field])) and slab.n > 0


# The one change for everything in state.mine, on every PC: {"do": "mine", "field": one of FIELDS, "key", "value"}. A null value takes
# that key out. With no key, value is the whole field.
static func apply(state: Dictionary, change: Dictionary) -> void:
	var mine: Dictionary = state.get_or_add("mine", none())
	if not change.has("key"):
		mine[change.field] = change.value.duplicate(true)
	elif change.value == null:
		mine[change.field].erase(change.key)
	else:
		mine[change.field][change.key] = change.value.duplicate(true) if change.value is Dictionary else change.value
