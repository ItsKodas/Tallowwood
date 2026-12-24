class_name CoalCart
extends RefCounted

# The cart that everyone fills between them at a coal seam. Any pickaxe digs coal, so whoever comes along can help, and once it's full everyone who's put
# some in gets the same. There's the one cart, which turns up beside whoever starts on a seam, with whatever was in it before.
#
# state.mine.coal is {"at": the tile it's in, "in": how many tiles of coal are in it, "by": [everyone who swung at them]}, or {} before there's been any. It
# stands in a tile that's been dug and nobody bumps into it, so it's never in the way.

const ITEM := "coal"
# How many tiles fill it, and how many lumps everyone gets.
const HOLDS := 12
const LUMPS := 4
# It stays put while the digging's within this many tiles, so it isn't always jumping about.
const STAYS_WITHIN := 7.0

const HAS := "Coal cart: %d of %d"
const IS_FULL := "The coal cart's full! %d lumps each"


static func of(state: Dictionary) -> Dictionary:
	var coal: Variant = state.get("mine", {}).get("coal", {})
	return coal if coal is Dictionary else {}


# As it is once a tile more's been dug, by whoever swung at it. was is as it was.
static func with_one(was: Dictionary, cell: Vector2i, names: Array) -> Dictionary:
	var by: Array = was.get("by", []).duplicate()
	for name: String in names:
		if not name in by:
			by.append(name)
	var is_far: bool = was.is_empty() or Vector2(was.at - cell).length() > STAYS_WITHIN
	return {"at": cell if is_far else was.at, "in": was.get("in", 0) + 1, "by": by}


# On opening a save. One in a tile that isn't floor has nowhere to be.
static func good(saved: Variant, hill: Dictionary) -> Dictionary:
	if not saved is Dictionary or not saved.get("at") is Vector2i or not saved.get("in") is int or not saved.get("by") is Array \
			or saved.in < 0 or saved.in >= HOLDS or not saved.by.all(func(name: Variant) -> bool: return name is String) or Hill.kind_at(hill, saved.at) != Hill.FLOOR:
		return {}
	return {"at": saved.at, "in": saved.in, "by": saved.by}
