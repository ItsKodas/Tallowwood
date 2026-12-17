class_name StringsLook
extends Node3D

# Strings of lights as drawn: a wire through its bulbs from hook to hook, and a soft halo at the middle. See Strings.

const WIRE := Color("2b2622")
const WIRE_THICK := 0.015
# The wire runs along the tops of the bulbs.
const WIRE_ABOVE := 0.03
const BULB := 0.08
const BULB_BELOW := 0.05
# Red, green, blue and yellow, from the palette.
const XMAS := [Color("d94a3d"), Color("4fa75a"), Color("3f7fd1"), Color("f4d03f")]
const KIND_NUMBERS := {"string_lights": 0, "christmas_lights": 1}
const HALO_SIZE := 2.5
# Each bulb twinkles this far round from the one before. night.gdshaderinc does the same.
const TWINKLE_STEP := 0.37

var _state := {}
# {id: {node, glow}}
var _drawn := {}
var _lit := 0.0


func show_all(state: Dictionary) -> void:
	for one in _drawn.values():
		one.node.queue_free()
	_drawn.clear()
	_state = state
	for id in state.get("strings", {}):
		change(id)


func drawn() -> Array:
	return _drawn.keys()


# One has been hung, or taken down. One whose hook has gone isn't drawn.
func change(id: int) -> void:
	if _drawn.has(id):
		_drawn[id].node.queue_free()
		_drawn.erase(id)
	var string: Variant = _state.get("strings", {}).get(id)
	if not string is Dictionary or not Strings.is_hook(_state, string.from) or not Strings.is_hook(_state, string.to):
		return
	_drawn[id] = _make(id, string)


# A post has been put up, moved, finished or taken down.
func post_changed(post: int) -> void:
	for id in _drawn.keys() + Strings.on_hook(_state, post):
		var string: Dictionary = _state.get("strings", {}).get(id, {})
		if string.is_empty() or Strings.is_same(string.from, post) or Strings.is_same(string.to, post):
			change(id)


func walls_changed() -> void:
	for id in _drawn.keys():
		var string: Dictionary = _state.get("strings", {}).get(id, {})
		if string.is_empty() or typeof(string.from) == TYPE_VECTOR2I or typeof(string.to) == TYPE_VECTOR2I:
			change(id)


static func seed_of(id: int) -> float:
	return fposmod(id * 0.618034, 1.0)


static func phase_of(seed: float, bulb: int) -> float:
	return fposmod(seed + bulb * TWINKLE_STEP, 1.0)


func _make(id: int, string: Dictionary) -> Dictionary:
	var bulbs := Strings.bulbs(_state, string)
	var is_xmas: bool = string.what == "christmas_lights"
	var wire := Blocks.new()
	var lamps := Blocks.new()
	for i in bulbs.size() - 1:
		var along: Vector3 = bulbs[i + 1] - bulbs[i]
		var x := along.normalized()
		var z := x.cross(Vector3.UP).normalized()
		wire.box((bulbs[i] + bulbs[i + 1]) / 2.0 + Vector3.UP * WIRE_ABOVE, Vector3(along.length() + WIRE_THICK, WIRE_THICK, WIRE_THICK), WIRE, Basis(x, z.cross(x), z))
	var seed := seed_of(id)
	for i in bulbs.size():
		var color: Color = Color(XMAS[i % 4], phase_of(seed, i) * 0.99) if is_xmas else Blocks.lamp(Paint.FLOWERS[i % 4].lerp(Paint.LAMP, 0.5))
		lamps.lump(bulbs[i] + Vector3.DOWN * BULB_BELOW, Vector3.ONE * BULB, color, 5)
	var node := Node3D.new()
	node.add_child(wire.node())
	node.add_child(lamps.node(Blocks.bulbs() if is_xmas else Blocks.matte()))
	var glow := Sparks.glow(Builds.HALO, HALO_SIZE)
	glow.position = bulbs[bulbs.size() / 2]
	glow.visible = false
	node.add_child(glow)
	add_child(node)
	return {"node": node, "glow": glow}


# lamps is how bright lamps are, and dark how far the night has closed in, as Builds.step has them.
func step(_seconds: float, lamps: float, dark: float) -> void:
	_lit = lamps if lamps > 0.1 else 0.0
	for one in _drawn.values():
		one.glow.visible = _lit > 0.0
	# Halos glow softly until the night closes in. They share Builds' material.
	if not _drawn.is_empty():
		var share := lerpf(Builds.HALO_DUSK, 1.0, dark)
		var halo: StandardMaterial3D = _drawn.values()[0].glow.material_override
		halo.albedo_color = Color(Builds.HALO.r * share, Builds.HALO.g * share, Builds.HALO.b * share, Builds.HALO.a)


# Every string that's lit, for StringList: {a, b, sag, bulbs, kind, seed, lit}.
func lit_strings() -> Array:
	var out := []
	if _lit <= 0.0:
		return out
	for id in _drawn:
		var string: Dictionary = _state.strings[id]
		var ends := Strings.ends_of(_state, string)
		var length := Vector2(ends[0].x, ends[0].z).distance_to(Vector2(ends[1].x, ends[1].z))
		out.append({"a": ends[0], "b": ends[1], "sag": Strings.sag(length), "bulbs": Strings.bulb_count(length), "kind": KIND_NUMBERS[string.what], "seed": seed_of(id), "lit": _lit})
	return out
