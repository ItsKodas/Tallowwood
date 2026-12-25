class_name LanternLook
extends Node3D

# The lanterns people have hung in the mine, in its own cells, as state.mine.lanterns has them. One on a wall hangs from a post stood by
# it, so it stays where it is, with something to hold it up, when the wall's cut low. There can be a thousand, so only those where
# HillLook's drawing are here.

const HANGS_AT := 0.85
const LIGHT_HIGH := 0.9
const COLOR := Color(6.4, 4.2, 1.9)
# In someone's hands it reaches this far, and is this much as bright.
const IN_HAND_REACH := 2.4
const IN_HAND := 0.4
const TIN := Color("946a57")
const TANK := Color("8a5a3a")
# Its tin with its own light on it, so its shape shows against the dark: brightest right by the glass.
const TIN_LIT := Color("4a2f2c")
const TANK_LIT := Color("6e3f2b")
const RIM := Color("d98a45")
const WIRE := Color("8a5f4a")
const POST := Color("7d5a40")
# How thick its post is, how far along the wall and out from it, and how much higher than its handle. It's to one side, and between any two
# of the ways the camera looks, so it never stands across the flame.
const POST_WIDE := 0.09
const POST_ALONG := 0.37
const POST_OUT := 0.15
const POST_OVER := 0.12
const HOOK := Color("6b5148")
const GLASS := Color("f59a3a")
const GLOWS := Color("ffcf6e")
const FLAME := Color("fff4cc")
const DIM := Color("5a3d22")
const DEAD := Color("5f6468")
# What shows on an old one's glass with some light on it, or it'd only be a black shape: a band all round, so it's never a pair of eyes.
const GLINT := Color("a3968a")
# Wide and faint, and a small bright one round the flame.
const HALO := Color("ff9a40") * 0.17
const HALO_WIDE := 1.7
const SHINE := Color("ffb85c") * 0.2
const SHINE_WIDE := 0.62
# How much bigger one's drawn hung up than in someone's hands, to be made out from up here.
const HUNG := 1.2
# How big one is, to the top of its handle.
const SIZE := Vector3(0.26, 0.56, 0.26)
# How high the middle of its flame is.
const FLAME_HIGH := 0.2
# How far one drops onto its hook as it's hung.
const DROPS := 0.25
const DROPS_IN := 0.16

# With less of its light than this handed over (see LampList), its glass goes dim, so it never glows over ground that's black.
const DIM_UNDER := 0.35
# How far apart along the way to the camera a flame's looked for behind rock.
const LOOK_STEP := 0.1

var _hill: HillLook
# {tile: Node3D}
var _lanterns := {}
# {tile: [its iron, its glass, its halo, whether it's bright]} for the ones that are lit.
var _flames := {}
# {tile: {rock: how high it can be before it hides the flame}} for those, and {tile: true} for the ones that are hidden. A halo's drawn over
# everything, so without this it would hang in the dark in front of a wall.
var _in_front := {}
var _hidden := {}

# {which side: the post for one on that wall}
static var _posts := {}
static var _frame: Mesh
static var _frame_lit: Mesh
static var _flame: Mesh
static var _dim: Mesh
static var _dead: Mesh
static var _glint: Mesh


func _init(hill: HillLook) -> void:
	_hill = hill


# Every one of them that's round me, as it is now.
func arrive() -> void:
	for cell: Vector2i in _lanterns.keys():
		_drop(cell)
	catch_up()


# There's more of the hill to see, and less behind.
func catch_up() -> void:
	for cell: Vector2i in _lanterns.keys():
		if not _hill.shows(cell):
			_drop(cell)
	var all := Lanterns.all(Session.state)
	for cell: Vector2i in all:
		if _hill.shows(cell) and not _lanterns.has(cell):
			_show(cell, all[cell])


func _drop(cell: Vector2i) -> void:
	if _lanterns.has(cell):
		_lanterns[cell].queue_free()
		_lanterns.erase(cell)
		_flames.erase(cell)
		_in_front.erase(cell)
		_hidden.erase(cell)


func heard(change: Dictionary) -> void:
	if not change.has("key"):
		arrive()
		return
	if not _hill.shows(change.key):
		return
	if change.value == null:
		_drop(change.key)
	else:
		_show(change.key, change.value)
		if change.get("did", "") == "found":
			# It's been there all along.
			return
		var hung: Node3D = _lanterns[change.key].get_child(0)
		var there := hung.position.y
		hung.position.y = there + DROPS
		hung.create_tween().tween_property(hung, "position:y", there, DROPS_IN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	Sounds.hear_at("put_wood", Lanterns.spot_of(change.key, 0), 0.8, 1.3)


# The lights they give, as LampList wants them, each with whose it is for show_lit.
func lights() -> Array:
	var out := []
	var all := Lanterns.all(Session.state)
	for cell: Vector2i in _flames:
		var at := Lanterns.spot_of(cell, all[cell])
		out.append({"at": Vector3(at.x, LIGHT_HIGH, at.y), "reach": Lanterns.REACH, "color": COLOR, "lantern": cell})
	return out


# The little one gives in someone's hands down here, before it's hung.
static func in_hand(spot: Vector2, dark: float) -> Dictionary:
	return {"at": Vector3(spot.x, LIGHT_HIGH, spot.y), "reach": IN_HAND_REACH, "color": COLOR * IN_HAND * dark, "comes_first": true}


# The rock's changed: which flames are behind a wall that's standing.
func look_in_front() -> void:
	for cell: Vector2i in _in_front:
		_look_in_front(cell)


func _look_in_front(cell: Vector2i) -> void:
	_hidden.erase(cell)
	for rock: Vector2i in _in_front[cell]:
		if Mine.is_rock(rock) and _hill.high_at(rock) > _in_front[cell][rock]:
			_hidden[cell] = true
	_flames[cell][2].visible = _flames[cell][3] and not _hidden.has(cell)


# Each tile between a flame and the camera, as _in_front has them.
static func _between(flame: Vector3) -> Dictionary:
	var out := {}
	var step := Iso.camera_basis().z * LOOK_STEP
	var at := flame + step
	while at.y < MineLook.HIGH:
		out.get_or_add(Vector2i(floori(at.x), floori(at.z)), at.y)
		at += step
	return out


# There's only so many lights at once. Any of mine that isn't among these, or hardly, has its glass dimmed to match.
func show_lit(shown: Array) -> void:
	if not is_visible_in_tree():
		return
	var bright := {}
	for light: Dictionary in shown:
		if light.has("lantern") and light.share >= DIM_UNDER:
			bright[light.lantern] = true
	for cell: Vector2i in _flames:
		var one: Array = _flames[cell]
		if one[3] != bright.has(cell):
			one[3] = bright.has(cell)
			one[0].mesh = _frame_lit if one[3] else _frame
			one[1].mesh = _flame if one[3] else _dim
			one[2].visible = one[3] and not _hidden.has(cell)


func _show(cell: Vector2i, way: int) -> void:
	_drop(cell)
	if _frame == null:
		_make()
	var node := Node3D.new()
	var hung := Node3D.new()
	node.add_child(hung)
	var at := Lanterns.spot_of(cell, way)
	if way % Lanterns.DARK != Lanterns.STANDS:
		var side := way % Lanterns.DARK - 1
		if not _posts.has(side):
			_posts[side] = _post(-Vector2(Plot.SIDES[side]))
		var post := MeshInstance3D.new()
		post.mesh = _posts[side]
		node.add_child(post)
		hung.position.y = HANGS_AT
	node.position = Vector3(at.x, 0.0, at.y)
	# Its handle and the wires either side of the glass face the camera, so they're never across the flame.
	var faces := Basis(Vector3.UP, atan2(-Iso.up().x, -Iso.up().y))
	var parts := []
	for mesh: Mesh in [_frame_lit, _flame] if Lanterns.is_lit(way) else [_frame, _dead, _glint]:
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.basis = faces
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		hung.add_child(part)
		parts.append(part)
	if Lanterns.is_lit(way):
		var halo := Node3D.new()
		halo.position.y = FLAME_HIGH * HUNG
		for one: Array in [[HALO, HALO_WIDE], [SHINE, SHINE_WIDE]]:
			halo.add_child(Sparks.glow(one[0], one[1]))
		hung.add_child(halo)
		_flames[cell] = [parts[0], parts[1], halo, true]
		_in_front[cell] = _between(node.position + hung.position + halo.position)
		_look_in_front(cell)
	add_child(node)
	_lanterns[cell] = node


# What one on a wall hangs from, with out the way the wall faces.
static func _post(out: Vector2) -> Mesh:
	var foot := Vector3(out.x, 0.0, out.y) * POST_OUT + Vector3(-out.y, 0.0, out.x) * POST_ALONG
	var hook_high := HANGS_AT + SIZE.y * HUNG
	var tall := hook_high + POST_OVER
	var blocks := Blocks.new()
	blocks.box(foot + Vector3.UP * tall / 2.0, Vector3(POST_WIDE, tall, POST_WIDE), POST)
	blocks.box(foot / 2.0 + Vector3.UP * hook_high, Vector3(0.05, 0.05, foot.length() + 0.05), HOOK, Basis(Vector3.UP, atan2(foot.x, foot.z)))
	return blocks.mesh()


# A little iron lantern on its foot, and the lit glass inside it.
static func _make() -> void:
	_frame = body(Blocks.new(), Vector3.ZERO, HUNG).mesh(Blocks.matte())
	var lit := StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.vertex_color_use_as_albedo = true
	lit.vertex_color_is_srgb = true
	_frame_lit = body(Blocks.new(), Vector3.ZERO, HUNG, true).mesh(lit)
	_flame = _glass(Blocks.new(), Vector3.ZERO, HUNG).mesh(lit)
	_dim = _glass(Blocks.new(), Vector3.ZERO, HUNG).tint(DIM, 1.0).mesh(lit)
	_dead = _glass(Blocks.new(), Vector3.ZERO, HUNG).tint(DEAD, 1.0).mesh(Blocks.matte())
	var shines := ShaderMaterial.new()
	shines.shader = preload("res://view/mine/mark.gdshader")
	shines.set_shader_parameter("paint", GLINT)
	_glint = Blocks.new().tube(Vector3(0.0, 0.2, 0.0) * HUNG, 0.045 * HUNG, 0.1 * HUNG, 0.095 * HUNG, Color.WHITE).mesh(shines)


# One in someone's hands or a pile, standing at foot and by times as big.
static func whole(blocks: Blocks, foot: Vector3, by: float) -> void:
	body(blocks, foot, by)
	_glass(blocks, foot, by)


# Its glass, round, and brightest in the middle where the flame is. It's the same all round, as a flame on each side looked like a pair of eyes.
static func _glass(blocks: Blocks, foot: Vector3, by: float) -> Blocks:
	blocks.tube(foot + Vector3(0.0, 0.1, 0.0) * by, 0.05 * by, 0.066 * by, 0.092 * by, GLOWS)
	blocks.tube(foot + Vector3(0.0, 0.15, 0.0) * by, 0.09 * by, 0.092 * by, 0.092 * by, FLAME)
	return blocks.tube(foot + Vector3(0.0, 0.24, 0.0) * by, 0.07 * by, 0.092 * by, 0.058 * by, GLASS)


# All but its glass: the tank of oil it stands on, a cap with a little chimney, a wire up either side, and its handle.
static func body(blocks: Blocks, foot: Vector3, by: float, is_lit := false) -> Blocks:
	var tin := TIN_LIT if is_lit else TIN
	var tank := TANK_LIT if is_lit else TANK
	blocks.tube(foot, 0.03 * by, 0.12 * by, 0.12 * by, tank.darkened(0.3))
	blocks.tube(foot + Vector3(0.0, 0.03, 0.0) * by, 0.05 * by, 0.112 * by, 0.08 * by, tank)
	# The brass round the foot of the glass catches it.
	blocks.tube(foot + Vector3(0.0, 0.08, 0.0) * by, 0.022 * by, 0.086 * by, 0.076 * by, RIM if is_lit else TANK)
	blocks.tube(foot + Vector3(0.0, 0.31, 0.0) * by, 0.05 * by, 0.098 * by, 0.06 * by, tin)
	blocks.tube(foot + Vector3(0.0, 0.36, 0.0) * by, 0.05 * by, 0.045 * by, 0.052 * by, tin.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		blocks.box(foot + Vector3(side * 0.128, 0.21, 0.0) * by, Vector3(0.022, 0.34, 0.03) * by, tin)
		blocks.box(foot + Vector3(side * 0.105, 0.44, 0.0) * by, Vector3(0.022, 0.15, 0.022) * by, WIRE, Basis(Vector3.BACK, side * 0.42))
		blocks.box(foot + Vector3(side * 0.04, 0.53, 0.0) * by, Vector3(0.09, 0.022, 0.022) * by, WIRE, Basis(Vector3.BACK, -side * 0.42))
	return blocks
