class_name WildBody
extends RefCounted

# Where each wild thing stands in its tile, and how much of it anyone bumps into: a trunk, not the whole tile. The same on
# every PC, since it all comes from the tile.

const VARIANTS := 3
# Someone this near a bush's middle is pushing through it.
const SLOW_REACH := 0.45

# What each one is worked out to, kept because they hardly ever change. {[cell, what]: {variant, foot, turn, size, body}}
const MOST_KNOWN := 4000
static var _known := {}


# {variant, foot, turn, size}: which shape it is, where its foot is on the map, how far it's turned, and how big it is.
static func placed(cell: Vector2i, what: String) -> Dictionary:
	return _of(cell, what)


# [Box, round] for what anyone bumps into: everything within round of the box. [] if nothing.
static func of(cell: Vector2i, what: String) -> Array:
	return _of(cell, what).body


static func _of(cell: Vector2i, what: String) -> Dictionary:
	var key := [cell, what]
	if _known.has(key):
		return _known[key]
	if _known.size() >= MOST_KNOWN:
		_known.clear()
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(cell)
	var loose := 0.1 if Things.WILD.get(what, {}).get("is_solid", true) else 0.22
	var size := luck.randf_range(0.88, 1.14)
	var turn := luck.randf() * TAU
	var foot := Vector2(cell.x + 0.5 + luck.randf_range(-loose, loose), cell.y + 0.5 + luck.randf_range(-loose, loose))
	var out := {"variant": luck.randi() % VARIANTS, "foot": foot, "turn": turn, "size": size, "body": []}
	var body: Dictionary = Things.WILD.get(what, {}).get("body", {})
	if not body.is_empty():
		# A turn on the map goes the other way round from one in the world.
		var middle: Vector2 = foot + (body.at[out.variant] * size).rotated(-turn) if body.has("at") else foot
		out.body = [Box.of(middle, Vector2(0.0, body.get("long", 0.0)) * size, -turn), body.round * size]
	_known[key] = out
	return out
