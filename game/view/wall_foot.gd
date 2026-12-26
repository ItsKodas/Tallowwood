class_name WallFoot
extends Node3D

# What's at the foot of the outside walls: a flat stone outside each door, and tufts of grass and small stones here and there. Only on
# bare grass, so never on a path, a road, soil or a floor, or under anything that's been built. Nobody bumps into any of it.

const TUFTS := 4
const STONES := 2
const STEP := "step"
# Out of this many walls, how many have tufts, and then how many have stones as well.
const OUT_OF := 10
const TUFTED := 7
const STONY := 2

# What's drawn now, as where() has it, and {look: MultiMeshInstance3D}.
var _stands := {}
var _drawn := {}


# {look: [Transform3D]}, where each one's middle is the middle of its wall and its own z goes out from the wall. is_clear is whether
# there's nothing built on a tile.
static func where(state: Dictionary, is_clear: Callable) -> Dictionary:
	var out := {}
	# Town's walls stand on the footpath.
	if not state.has("people"):
		return out
	var soil: Dictionary = state.get("soil", {})
	for edge: Vector2i in state.get("walls", {}):
		var both := Edges.sides(edge)
		var is_low_in: bool = state.floors.has(both[0])
		if is_low_in == state.floors.has(both[1]):
			continue
		var cell := both[1] if is_low_in else both[0]
		if not Plot.is_land(cell) or soil.has(cell) or not is_clear.call(cell):
			continue
		var way := Vector2(both[1] - both[0]) * (1.0 if is_low_in else -1.0)
		var middle := Edges.middle(edge)
		var stands := Transform3D(Basis(Vector3.UP, atan2(way.x, way.y)), Vector3(middle.x, 0.0, middle.y))
		var what: String = state.walls[edge].what
		if what == "door":
			out.get_or_add(STEP, []).append(stands)
		if what in ["door", "serving_window"]:
			continue
		var luck := absi(hash(edge))
		if luck % OUT_OF < TUFTED:
			out.get_or_add("tufts %d" % (luck / OUT_OF % TUFTS), []).append(stands)
		if luck / 100 % OUT_OF < STONY:
			out.get_or_add("stones %d" % (luck / 1000 % STONES), []).append(stands)
	return out


func change(state: Dictionary, is_clear: Callable) -> void:
	var stands := where(state, is_clear)
	if stands == _stands:
		return
	_stands = stands
	for look in _drawn.keys() + stands.keys():
		if not _drawn.has(look):
			_drawn[look] = Houses.many(mesh(look), self)
			_drawn[look].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Houses.stand(_drawn[look], stands.get(look, []))


static func mesh(look: String) -> Mesh:
	return Blocks.keep("wall foot " + look, func():
		var on := Blocks.new()
		if look == STEP:
			on.box(Vector3(0.0, 0.02, 0.32), Vector3(0.94, 0.04, 0.46), StoneLook.JOINTS)
			on.box(Vector3(0.0, 0.045, 0.32), Vector3(0.88, 0.03, 0.4), StoneLook.SLABS[1])
			return on.mesh(Blocks.matte())
		var luck := RandomNumberGenerator.new()
		luck.seed = hash(look)
		if look.begins_with("stones"):
			for i in 2:
				var wide := luck.randf_range(0.13, 0.22)
				on.lump(Vector3(luck.randf_range(-0.4, 0.4), wide * 0.25, luck.randf_range(0.18, 0.28)), Vector3(wide, wide * 0.7, wide), Paint.STONES[i % 3], 6)
			return on.mesh(Blocks.matte())
		var blades := Blades.new()
		for i in luck.randi_range(1, 3):
			var along := luck.randf_range(-0.42, 0.42)
			for blade in luck.randi_range(3, 5):
				var foot := Vector2(along + luck.randf_range(-0.09, 0.09), luck.randf_range(0.13, 0.24))
				# Out from the wall and to either side, never back into it.
				var lean := Vector2(luck.randf_range(-1.0, 1.0), 1.0).normalized() * luck.randf_range(0.01, 0.1)
				blades.blade(foot, luck.randf_range(0.16, 0.34), lean, 0.065, WildLook.ROOT, WildLook.GRASS_BLADES[luck.randi() % 3], 2)
		return blades.mesh())
