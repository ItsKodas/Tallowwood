class_name LanternLook
extends Node3D

# The lanterns people have hung in the mine, in its own cells, as state.mine.lanterns has them. One on a wall hangs from a hook, or sits on
# what's left of the wall when that's cut low, so it's never left in the air.

const HANGS_AT := 0.85
# A light's this high whatever its wall's cut to, so turning the camera never changes what's lit.
const LIGHT_HIGH := 0.9
const COLOR := Color(6.4, 4.2, 1.9)
const FRAME := Color("4a4450")
# Its iron with its own light on it, so its shape shows against the dark.
const FRAME_LIT := Color("6b6880")
const HOOK := Color("6b6470")
const GLASS := Color("ffb347")
const FLAME := Color("fff2c0")
const DIM := Color("5a3d22")
const DEAD := Color("5f6468")
# What shows on an old one's glass with some light on it, or it'd only be a black shape: a band all round, as the flame is, so it's never a
# pair of eyes.
const GLINT := Color("dfeaf0")
# Faint, or its iron would be lost in the glow.
const HALO := Color("ff9a40") * 0.16
const HALO_WIDE := 1.6
# How much bigger one's drawn hung up than in someone's hands, to be made out from up here.
const HUNG := 1.25
# How big one is.
const SIZE := Vector3(0.32, 0.56, 0.32)
# How far one drops onto its hook as it's hung.
const DROPS := 0.25
const DROPS_IN := 0.16

# A dig this near one may have cut its wall lower.
const CUTS_NEAR := 6.0

# With less of its light than this handed over (see LampList), its glass goes dim, so it never glows over ground that's black.
const DIM_UNDER := 0.35

# {tile: Node3D}
var _lanterns := {}
# {tile: [its iron, its glass, its halo, whether it's bright]} for the ones that are lit.
var _flames := {}

static var _frame: Mesh
static var _frame_lit: Mesh
static var _flame: Mesh
static var _dim: Mesh
static var _dead: Mesh
static var _glint: Mesh


# Every one of them, as it is now and as the rock's cut now.
func arrive(hill: HillLook) -> void:
	for i: int in _lanterns:
		_lanterns[i].queue_free()
	_lanterns.clear()
	_flames.clear()
	var all := Lanterns.all(Session.state)
	for i: int in all:
		_show(i, all[i], hill)


func heard(change: Dictionary, hill: HillLook) -> void:
	if change.field == "hill" and change.has("key"):
		# The wall one's on may have been cut lower by the dig.
		var cell := Hill.cell_of(change.key)
		var all := Lanterns.all(Session.state)
		for i: int in all:
			if Vector2(Hill.cell_of(i) - cell).length() < CUTS_NEAR or change.get("breaks_in", 0) > 0:
				_show(i, all[i], hill)
		return
	if not change.has("key"):
		arrive(hill)
		return
	if change.value == null:
		if _lanterns.has(change.key):
			_lanterns[change.key].queue_free()
			_lanterns.erase(change.key)
			_flames.erase(change.key)
	else:
		_show(change.key, change.value, hill)
		if change.get("did", "") == "found":
			# It's been there all along.
			return
		var node: Node3D = _lanterns[change.key]
		var there := node.position.y
		node.position.y = there + DROPS
		node.create_tween().tween_property(node, "position:y", there, DROPS_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	SlabLook._hear("put_wood", Lanterns.spot_of(change.key, 0), 0.8, 1.3)


# The lights they give, as LampList wants them, each with whose it is for show_lit.
func lights() -> Array:
	var out := []
	var all := Lanterns.all(Session.state)
	for i: int in all:
		if not Lanterns.is_lit(all[i]):
			continue
		var at := Lanterns.spot_of(i, all[i])
		out.append({"at": Vector3(at.x, LIGHT_HIGH, at.y), "reach": Lanterns.REACH, "color": COLOR, "lantern": i})
	return out


# There's only so many lights at once. Any of mine that isn't among these, or hardly, has its glass dimmed to match.
func show_lit(shown: Array) -> void:
	if not is_visible_in_tree():
		return
	var bright := {}
	for light: Dictionary in shown:
		if light.has("lantern") and light.share >= DIM_UNDER:
			bright[light.lantern] = true
	for i: int in _flames:
		var one: Array = _flames[i]
		if one[3] != bright.has(i):
			one[3] = bright.has(i)
			one[0].mesh = _frame_lit if one[3] else _frame
			one[1].mesh = _flame if one[3] else _dim
			one[2].visible = one[3]


func _show(i: int, way: int, hill: HillLook) -> void:
	if _lanterns.has(i):
		_lanterns[i].queue_free()
	if _frame == null:
		_make()
	var node := Node3D.new()
	var at := Lanterns.spot_of(i, way)
	var high := 0.0
	if way % Lanterns.DARK != Lanterns.STANDS:
		var out := -Vector2(Plot.SIDES[way % Lanterns.DARK - 1])
		var cut := hill.high_at(Lanterns.hangs_on(i, way))
		high = HANGS_AT
		if cut < HANGS_AT + 0.7:
			# On top of what's left of the wall.
			high = cut
			at -= out * 0.42
		else:
			var hook := Blocks.new()
			hook.box(Vector3(-out.x * 0.1, 0.7, -out.y * 0.1), Vector3(0.05 + absf(out.x) * 0.24, 0.05, 0.05 + absf(out.y) * 0.24), HOOK)
			node.add_child(hook.node())
	node.position = Vector3(at.x, high, at.y)
	var parts := []
	for mesh: Mesh in [_frame_lit, _flame] if Lanterns.is_lit(way) else [_frame, _dead, _glint]:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(part)
		parts.append(part)
	_flames.erase(i)
	if Lanterns.is_lit(way):
		var halo := Sparks.glow(HALO, HALO_WIDE)
		halo.position.y = 0.3
		node.add_child(halo)
		_flames[i] = [parts[0], parts[1], halo, true]
	add_child(node)
	_lanterns[i] = node


# A little iron lantern on its foot, and the lit glass inside it.
static func _make() -> void:
	_frame = body(Blocks.new(), Vector3.ZERO, HUNG).mesh(Blocks.matte())
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	_frame_lit = body(Blocks.new(), Vector3.ZERO, HUNG, FRAME_LIT).mesh(lit)
	_flame = _glass(Blocks.new(), Vector3.ZERO, HUNG).mesh(lit)
	_dim = _glass(Blocks.new(), Vector3.ZERO, HUNG).tint(DIM, 1.0).mesh(lit)
	_dead = _glass(Blocks.new(), Vector3.ZERO, HUNG).tint(DEAD, 1.0).mesh(Blocks.matte())
	var shines := ShaderMaterial.new()
	shines.shader = preload("res://view/mine/mark.gdshader")
	shines.set_shader_parameter("paint", GLINT)
	_glint = Blocks.new().box(Vector3(0.0, 0.29, 0.0) * HUNG, Vector3(0.22, 0.07, 0.22) * HUNG, Color.WHITE).mesh(shines)


# One in someone's hands or a pile, standing at foot and by times as big.
static func whole(blocks: Blocks, foot: Vector3, by: float) -> void:
	body(blocks, foot, by)
	_glass(blocks, foot, by)


# Amber glass, brightest low down where the flame is. It's the same all round, as a flame on each side looked like a pair of eyes.
static func _glass(blocks: Blocks, foot: Vector3, by: float) -> Blocks:
	blocks.box(foot + Vector3(0.0, 0.29, 0.0) * by, Vector3(0.2, 0.2, 0.2) * by, GLASS)
	return blocks.box(foot + Vector3(0.0, 0.15, 0.0) * by, Vector3(0.21, 0.12, 0.21) * by, FLAME)


# Only its iron: a wide foot, a peaked cap and a ring, with nothing in front of the glass, as bars there only made it look like a pair of
# eyes.
static func body(blocks: Blocks, foot: Vector3, by: float, iron := FRAME) -> Blocks:
	blocks.box(foot + Vector3(0.0, 0.045, 0.0) * by, Vector3(0.32, 0.09, 0.32) * by, iron)
	blocks.box(foot + Vector3(0.0, 0.41, 0.0) * by, Vector3(0.32, 0.07, 0.32) * by, iron)
	blocks.box(foot + Vector3(0.0, 0.47, 0.0) * by, Vector3(0.2, 0.06, 0.2) * by, iron.darkened(0.15))
	blocks.box(foot + Vector3(0.0, 0.53, 0.0) * by, Vector3(0.09, 0.06, 0.09) * by, HOOK if iron == FRAME else iron)
	return blocks
