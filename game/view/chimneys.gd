class_name Chimneys
extends RefCounted

# A stone chimney on the roof, right above each thing under it that smokes (Things.BUILDS says which do). It's worked out from what's
# built, so it comes and goes with the oven and nothing's saved. Houses stands each one on its roof.

# How far it comes up from the roof there, and how far down in it, so there's no gap on the downhill side.
const UP := 0.85
const DOWN := 0.35
const ROW := 0.19
const WIDE := 0.32
# Two this near each other share one, so it's never more than half a tile from either.
const SHARES_WITHIN := 1.05
const POT := Color("a5523f")
# Those with a flue of their own that isn't over their middle, and where it is.
static var FLUES := {Smelting.FURNACE: MetalLook.CHIMNEY, Forging.FORGE: MetalLook.FORGE_CHIMNEY}
# Over the roof, where the smoke comes out.
const MOUTH := UP + 0.24


# Every chimney there is, as [{at, ids}]: where it is on the map, and what's under it. gone has the ids of any that are being moved.
static func where(state: Dictionary, gone: Array) -> Array:
	var roofs: Dictionary = state.get("roofs", {})
	if roofs.is_empty():
		return []
	var ids := []
	var builds: Dictionary = state.get("builds", {})
	for id in builds:
		var build: Dictionary = builds[id]
		if Things.BUILDS[build.what].get("smokes", false) and build.get("left", 0) <= 0 and not id in gone and roofs.has(Vector2i(_over(build).floor())):
			ids.append(id)
	# Lowest first, so everyone's pair up the same.
	ids.sort()
	var rooms := Houses.rooms(state) if ids.size() > 1 else {}
	var out := []
	while not ids.is_empty():
		var id: int = ids.pop_front()
		var at := _over(builds[id])
		var beside: int = -1 if FLUES.has(builds[id].what) else ids.find_custom(func(other): return not FLUES.has(builds[other].what) and _can_share(state, rooms, at, _over(builds[other])))
		if beside < 0:
			out.append({"at": at, "ids": [id]})
		else:
			out.append({"at": (at + _over(builds[ids[beside]])) / 2.0, "ids": [id, ids.pop_at(beside)]})
	return out


# Over its middle, or over its flue if that's at one end.
static func _over(build: Dictionary) -> Vector2:
	var middle := Plot.middle_of(build)
	if not FLUES.has(build.what):
		return middle
	var flue: Vector3 = FLUES[build.what]
	return middle + Vector2(flue.x, flue.z).rotated(Plot.angle_of(build))


static func _can_share(state: Dictionary, rooms: Dictionary, one: Vector2, other: Vector2) -> bool:
	if one.distance_to(other) > SHARES_WITHIN:
		return false
	var cells := [Vector2i(one.floor()), Vector2i(other.floor())]
	return cells[0] == cells[1] or rooms.get(cells[0], 0) == rooms.get(cells[1], 0) and not state.get("walls", {}).has(Edges.between(cells[0], cells[1]))


# With the roof at 0.
static func mesh() -> Mesh:
	return Blocks.keep("chimney", func():
		var blocks := Blocks.new()
		var rows := roundi((UP + DOWN) / ROW)
		for row in rows:
			for i in 4:
				# Each row's stones meet somewhere else.
				var cut := 0.06 if row % 2 == 0 else -0.06
				var wide := Vector2(WIDE + (cut if i % 2 == 0 else -cut), WIDE + (cut if i < 2 else -cut))
				var from := Vector2(-WIDE if i % 2 == 0 else cut, -WIDE if i < 2 else cut)
				blocks.box(Vector3(from.x + wide.x / 2.0, -DOWN + (row + 0.5) * ROW, from.y + wide.y / 2.0), Vector3(wide.x - 0.015, ROW - 0.02, wide.y - 0.015),
					StoneLook.STONES[(hash(Vector2i(row, i)) >> 3) & 3])
		blocks.box(Vector3(0.0, (UP - DOWN) / 2.0, 0.0), Vector3(WIDE * 2.0 - 0.06, UP + DOWN, WIDE * 2.0 - 0.06), StoneLook.GAP)
		blocks.box(Vector3(0.0, UP + 0.03, 0.0), Vector3(0.78, 0.1, 0.78), StoneLook.CAP)
		blocks.box(Vector3(0.0, UP + 0.13, 0.0), Vector3(0.36, 0.14, 0.36), POT)
		return blocks.mesh(Blocks.eaves()))
