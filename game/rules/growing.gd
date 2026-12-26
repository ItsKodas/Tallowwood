class_name Growing
extends RefCounted

# Grass and weeds that come up overnight start as shoots, and are longer each morning until they're full grown. It's only how they look:
# cutting them gives the same at any length. state.sprouted is {cell: the day it came up}, for as long as it's growing. Anything that isn't
# in there is full grown, as everything is on new land and in a save from before there was any of this.

const GROWS := ["grass", "weeds"]
# How many mornings it takes, counting the first it's there.
const MORNINGS := 6


# For Homestead.apply(), with a "wild" change.
static func came_up(state: Dictionary, cell: Vector2i, what: String) -> void:
	if what in GROWS:
		state.get_or_add("sprouted", {})[cell] = state.day
	else:
		state.get("sprouted", {}).erase(cell)


# Once the day's turned.
static func grew(state: Dictionary) -> void:
	var sprouted: Dictionary = state.get("sprouted", {})
	for cell in sprouted.keys():
		if state.day - sprouted[cell] >= MORNINGS:
			sprouted.erase(cell)


# A save that's been changed by hand might have anything in there. It's only looks, so what's no good is full grown.
static func drop_bad(state: Dictionary) -> void:
	var sprouted: Dictionary = state.get("sprouted", {})
	for cell in sprouted.keys():
		if not cell is Vector2i or not sprouted[cell] is int or sprouted[cell] > state.day:
			sprouted.erase(cell)


# How far what's there has grown, from 0 to 1.
static func share(state: Dictionary, cell: Vector2i) -> float:
	var sprouted: Dictionary = state.get("sprouted", {})
	return clampf(float(state.day - sprouted[cell]) / MORNINGS, 1.0 / MORNINGS, 1.0) if sprouted.has(cell) else 1.0
