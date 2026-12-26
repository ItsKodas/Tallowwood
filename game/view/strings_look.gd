class_name StringsLook
extends Node3D

# Strings of lights as drawn: a wire through its bulbs from hook to hook, and a soft glow round each bulb in its own colour.
# Each bulb also lights the ground round it (night.gdshaderinc). See Strings.

const WIRE := Color("2b2622")
const WIRE_THICK := 0.015
# The wire runs along the tops of the bulbs.
const WIRE_ABOVE := 0.03
const BULB := 0.08
const BULB_BELOW := 0.05
# Red, green, blue and yellow, from the palette.
const XMAS := [Color("d94a3d"), Color("4fa75a"), Color("3f7fd1"), Color("f4d03f")]
# How wide each bulb's glow is, and how much of the bulb's colour it has, at full dark. At dusk it's HALO_DUSK of that.
const GLOW_SIZE := 1.4
const GLOW := 0.3
# Coloured bulbs are darker than warm ones, so their glow is lifted to show as much.
const XMAS_GLOW := 0.6
const HALO_DUSK := 0.35
const KIND_NUMBERS := {"string_lights": 0, "christmas_lights": 1}
# Each bulb twinkles this far round from the one before. night.gdshaderinc does the same.
const TWINKLE_STEP := 0.37

var _state := {}
# {id: {node, glows}}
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


func glows_of(id: int) -> MultiMeshInstance3D:
	return _drawn[id].glows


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
	var glows := MultiMesh.new()
	glows.transform_format = MultiMesh.TRANSFORM_3D
	glows.use_colors = true
	glows.mesh = _glow_shape()
	glows.instance_count = bulbs.size()
	for i in bulbs.size():
		var color := bulb_color(string.what, i)
		var at: Vector3 = bulbs[i] + Vector3.DOWN * BULB_BELOW
		lamps.lump(at, Vector3.ONE * BULB, Color(color, phase_of(seed, i)) if is_xmas else Blocks.lamp(color), 5)
		glows.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		glows.set_instance_color(i, Color(color.srgb_to_linear() * (XMAS_GLOW if is_xmas else GLOW), phase_of(seed, i)))
	var glowing := MultiMeshInstance3D.new()
	glowing.multimesh = glows
	glowing.material_override = _glow(is_xmas)
	glowing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glowing.layers = 1 << (StopPicture.NOT_AT_MIDDAY - 1)
	glowing.visible = _lit > 0.0
	var node := Node3D.new()
	node.add_child(wire.node())
	node.add_child(lamps.node(Blocks.bulbs() if is_xmas else Blocks.matte()))
	node.add_child(glowing)
	add_child(node)
	return {"node": node, "glows": glowing}


static func bulb_color(what: String, bulb: int) -> Color:
	return XMAS[bulb % 4] if what == "christmas_lights" else Paint.FLOWERS[bulb % 4].lerp(Paint.LAMP, 0.5)


static func _glow_shape() -> QuadMesh:
	var out := QuadMesh.new()
	out.size = Vector2.ONE * GLOW_SIZE
	return out


# Every string of one kind shares a material.
static func _glow(twinkles: bool) -> ShaderMaterial:
	return Blocks.keep("bulb glow %s" % twinkles, func() -> ShaderMaterial:
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/bulb_glow.gdshader")
		out.set_shader_parameter("twinkles", twinkles)
		return out)


# lamps is how bright lamps are, and dark how far the night has closed in, as Builds.step has them.
func step(_seconds: float, lamps: float, dark: float) -> void:
	_lit = lamps if lamps > 0.1 else 0.0
	for one in _drawn.values():
		one.glows.visible = _lit > 0.0
	light_glows(_lit, dark)


static func light_glows(lit: float, dark: float) -> void:
	for twinkles in [false, true]:
		_glow(twinkles).set_shader_parameter("bright", lit * lerpf(HALO_DUSK, 1.0, dark))


# Coloured bulbs at these places, twinkling, for the main street at Christmas. Its child Glows is only for the dark.
static func row(at: PackedVector3Array, seed: float) -> Node3D:
	var lamps := Blocks.new()
	var glows := MultiMesh.new()
	glows.transform_format = MultiMesh.TRANSFORM_3D
	glows.use_colors = true
	glows.mesh = _glow_shape()
	glows.instance_count = at.size()
	for i in at.size():
		var color: Color = XMAS[i % XMAS.size()]
		lamps.lump(at[i], Vector3.ONE * BULB * 1.35, Color(color, phase_of(seed, i)), 5)
		glows.set_instance_transform(i, Transform3D(Basis.IDENTITY, at[i]))
		glows.set_instance_color(i, Color(color.srgb_to_linear() * XMAS_GLOW, phase_of(seed, i)))
	var out := lamps.node(Blocks.bulbs())
	var glowing := MultiMeshInstance3D.new()
	glowing.name = "Glows"
	glowing.multimesh = glows
	glowing.material_override = _glow(true)
	glowing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glowing.visible = false
	out.add_child(glowing)
	return out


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
