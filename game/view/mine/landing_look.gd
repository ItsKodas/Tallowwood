class_name LandingLook
extends Node3D

# The ore cart and everywhere it stops, in the mine's own cells (see Landings): the one at the mouth, each landing's deck with its lamp, its bench and
# a cart on a bit of line, and the old winding house, with its wheel over the shaft and the lamps that have come up it (see Winding). Only what's where
# HillLook's drawing is here. It's all low enough to see over, but for the wheel.

const PLANKS: Array[Color] = [Color("a98a62"), Color("977a55"), Color("b99a70")]
const EDGE := Color("6b4a33")
const POST := Color("8a6240")
const IRON := Color("5f5a68")
const IRON_WORN := Color("8b8698")
const CART: Array[Color] = [Color("8f5a40"), Color("744634")]
const CART_RIM := Color("b9785a")
const WHEEL := Color("2b2f3c")
const BULB := Color("ffe3a0")
const HALO := Color("ff9a40") * 0.3
const HALO_WIDE := 1.5
const LAMP := Color(6.0, 4.0, 1.9)
const LAMP_HIGH := 1.3
# There are eight of these in the one room, so each is a good bit softer and whiter.
const WINDING_LAMP := Color(1.9, 1.55, 1.1)
# The winding house: its old timber, its wheel, the rope and the hole.
const OLD: Array[Color] = [Color("8d8a86"), Color("74726f"), Color("a19d97")]
# Bare grey iron, or it's lost against The Rust.
const RIM: Array[Color] = [Color("949ea9"), Color("6f7883")]
const ROPE := Color("b8a07a")
const HOLE := Color("0c0a10")
const AXLE_HIGH := 1.28
const WIDE := 0.98
const SPOKES := 6
const BEAM_HIGH := 1.62
# Where the lamps that come up are hung, each on a post of its own, from its first tile: four along the back and four along the front.
const HANGS: Array[Vector2] = [Vector2(1.0, 0.7), Vector2(8.0, 6.3), Vector2(8.0, 0.7), Vector2(1.0, 6.3), Vector2(3.35, 0.7), Vector2(5.65, 6.3), Vector2(5.65, 0.7), Vector2(3.35, 6.3)]
# How far round one push takes the wheel, and how long that and a lamp coming up take to see, in seconds.
const PUSH := TAU / 14.0
const PUSH_IN := 0.45
const RISES_IN := 1.0
const SWINGS_IN := 0.6
# How long the outline of where one would go has its arms, and what draws it.
const ARMS := 0.55

var _hill: HillLook
# {its first tile: its Node3D}
var _landings := {}
var _winding: Node3D
var _wheel: MeshInstance3D
# As far as the wheel's come round, and the lamps that hang there now.
var _turned := 0
var _lamps: Array[Node3D] = []
var _ghost := MeshInstance3D.new()
var _ghosts := {}


func _init(hill: HillLook) -> void:
	_hill = hill
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/mine/mark.gdshader")
	paint.set_shader_parameter("over", DigLook.MARK_OVER)
	# It's there for good, so all of where it goes shows, lit or not.
	paint.set_shader_parameter("least", 0.35)
	_ghost.material_override = paint
	_ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ghost.visible = false
	add_child(_ghost)
	var mouth := MeshInstance3D.new()
	mouth.mesh = _cart_on_rails()
	var at := Rect2(Landings.MOUTH_CART).get_center()
	mouth.position = Vector3(at.x, 0.0, at.y)
	add_child(mouth)


# All of it afresh: I've come to the mine, or somewhere else in it.
func arrive() -> void:
	for first: Vector2i in _landings.keys():
		_landings[first].queue_free()
	_landings.clear()
	_drop_winding()
	catch_up()


# There's more of the hill to see and less behind, or one's been built.
func catch_up() -> void:
	var all := Landings.all(Session.state)
	for first: Vector2i in _landings.keys():
		if not all.has(first) or not _shows(first, all[first]):
			_landings[first].queue_free()
			_landings.erase(first)
	for first: Vector2i in all:
		if not _landings.has(first) and _shows(first, all[first]):
			_landings[first] = _landing(first, all[first])
			add_child(_landings[first])
	var winding := Winding.of(Session.state)
	var is_there := winding.has("at") and _shows(winding.at, Landings.WINDING)
	if not is_there:
		_drop_winding()
	elif _winding == null:
		_put_winding(winding)


func _shows(first: Vector2i, way: int) -> bool:
	var rect := Landings.rect_of(first, way)
	return _hill.shows(rect.position) or _hill.shows(rect.end - Vector2i.ONE) or _hill.shows(rect.get_center())


# Something in state.mine changed.
func heard(change: Dictionary) -> void:
	if change.field == "ride" and change.get("did", "") == "sets_off":
		var cart := Landings.cart_at(Session.state, change.key)
		for side: float in [-0.7, 0.7]:
			_burst(Sparks.dust(DigLook.DUST[Hill.CRUMBLY], 8, 0.5), Vector3(cart.x + side, 0.15, cart.y))
	# A whole new hill has none of them.
	if change.field == "hill" and not change.has("key") and not change.has("gone") and not change.has("block"):
		arrive()
	if not change.field in ["landings", "winding"]:
		return
	catch_up()
	match change.get("did", ""):
		"landing":
			if _landings.has(change.key):
				var middle := Rect2(Landings.rect_of(change.key, change.value)).get_center()
				for i in 5:
					_burst(Sparks.dust(DigLook.DUST[Hill.CRUMBLY], 8, 0.5), Vector3(middle.x + (i - 2) * 0.7, 0.2, middle.y + (i % 2) - 0.5))
				Sounds.hear_at("put_wood", middle, 1.1, 0.8)
				Sounds.hear_at("hammer", middle, 0.9)
		"wheel":
			if _winding != null:
				_turn_to(change.value.turned)
				Sounds.hear_at("wheel", Winding.middle_of(change.value.at), 1.0, randf_range(0.9, 1.08))
				if change.get("lamp", false):
					_bring_up(Winding.lamps_up(change.value) - 1)


# Where a landing would go, as Landings.fit has it, or {} for nothing.
func show_ghost(one: Dictionary, is_off := false) -> void:
	_ghost.visible = not one.is_empty()
	if one.is_empty():
		return
	if not _ghosts.has(one.way):
		var blocks := Blocks.new()
		var half := Vector2(Landings.SIZES[one.way]) / 2.0 - Vector2.ONE * 0.06
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				blocks.box(Vector3(x * (half.x - ARMS / 2.0), 0.0, z * half.y), Vector3(ARMS, 0.03, 0.08), Color.WHITE)
				blocks.box(Vector3(x * half.x, 0.0, z * (half.y - ARMS / 2.0)), Vector3(0.08, 0.03, ARMS), Color.WHITE)
		_ghosts[one.way] = blocks.mesh()
	_ghost.mesh = _ghosts[one.way]
	(_ghost.material_override as ShaderMaterial).set_shader_parameter("paint", Hands.MARK_OFF if is_off else DigLook.MARK)
	var middle := Rect2(Landings.rect_of(one.first, one.way)).get_center()
	_ghost.position = Vector3(middle.x, 0.09, middle.y)


# The lights they give, as LampList wants them.
func lights() -> Array:
	var out := []
	var all := Landings.all(Session.state)
	for first: Vector2i in _landings:
		if all.has(first) and all[first] != Landings.WINDING:
			var at := Landings.lamp_on(first, all[first])
			out.append({"at": Vector3(at.x, LAMP_HIGH, at.y), "reach": Landings.LAMP_REACH, "color": LAMP})
	if _winding != null:
		for i in _lamps.size():
			var at := _winding.position + _lamps[i].position
			out.append({"at": Vector3(at.x, minf(at.y, LAMP_HIGH), at.z), "reach": Winding.LAMP_REACH, "color": WINDING_LAMP})
	return out


# [mesh, transform, where on the ground] for whatever could stand in front of someone, as MineLook.before wants them.
func covers() -> Array:
	if _winding == null:
		return []
	var out := []
	var middle := Vector2(_winding.position.x, _winding.position.z) + Vector2(Winding.SHAFT.get_center())
	for off: Vector2 in [Vector2(-1.0, 0.0), Vector2.ZERO, Vector2(1.0, 0.0)]:
		out.append([_wheel.mesh, _wheel.global_transform, middle + off])
	return out


func _drop_winding() -> void:
	if _winding != null:
		_winding.queue_free()
	_winding = null
	_wheel = null
	_lamps.clear()


func _landing(first: Vector2i, way: int) -> Node3D:
	var out := Node3D.new()
	out.position = Vector3(first.x, 0.0, first.y)
	var cart := MeshInstance3D.new()
	cart.mesh = _cart_on_rails()
	var at := Landings.cart_on(first, way) - Vector2(first)
	cart.position = Vector3(at.x, 0.0 if way == Landings.WINDING else 0.07, at.y)
	if way == 1:
		cart.rotation.y = PI / 2.0
	out.add_child(cart)
	if way != Landings.WINDING:
		var deck := MeshInstance3D.new()
		deck.mesh = _deck(way)
		out.add_child(deck)
		var lamp := Landings.lamp_on(first, way) - Vector2(first)
		out.add_child(_glow_at(Vector3(lamp.x, LAMP_HIGH, lamp.y)))
	return out


static func _glow_at(at: Vector3) -> Node3D:
	var out := Node3D.new()
	out.position = at
	var bulb := MeshInstance3D.new()
	bulb.mesh = Blocks.keep("landing bulb", func() -> Mesh:
		var lit := StandardMaterial3D.new()
		lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lit.vertex_color_use_as_albedo = true
		lit.vertex_color_is_srgb = true
		return Blocks.new().box(Vector3.ZERO, Vector3(0.16, 0.22, 0.16), BULB).mesh(lit))
	out.add_child(bulb)
	var tin := MeshInstance3D.new()
	tin.mesh = Blocks.keep("landing lamp", func() -> Mesh:
		var blocks := Blocks.new()
		blocks.box(Vector3(0.0, 0.15, 0.0), Vector3(0.26, 0.07, 0.26), IRON)
		blocks.box(Vector3(0.0, -0.13, 0.0), Vector3(0.2, 0.05, 0.2), IRON)
		blocks.box(Vector3(0.0, 0.22, 0.0), Vector3(0.06, 0.08, 0.06), IRON_WORN)
		return blocks.mesh())
	out.add_child(tin)
	out.add_child(Sparks.glow(HALO, HALO_WIDE))
	return out


# From its first tile. Its planks go across it, with a beam down each long side, a post for the lamp in one corner, and the bench along the back.
static func _deck(way: int) -> Mesh:
	return Blocks.keep("landing deck %d" % way, func() -> Mesh:
		var blocks := Blocks.new()
		var is_long := way == 0
		# Made lying along x, and turned for the other.
		var put := func(at: Vector3, size: Vector3, color: Color) -> void:
			blocks.box(at if is_long else Vector3(at.z, at.y, at.x), size if is_long else Vector3(size.z, size.y, size.x), color)
		var luck := RandomNumberGenerator.new()
		luck.seed = 7
		for i in 10:
			put.call(Vector3(0.2 + i * 0.4, 0.035, 1.5), Vector3(0.37, 0.05, 2.84 + luck.randf_range(-0.08, 0.08)), PLANKS[i * 7 % 3].darkened(luck.randf() * 0.08))
		for z: float in [0.06, 2.94]:
			put.call(Vector3(2.0, 0.045, z), Vector3(4.0, 0.08, 0.11), EDGE)
		# Nail heads, or it's one pale slab from up here.
		for i in 10:
			for z: float in [0.35, 2.65]:
				put.call(Vector3(0.2 + i * 0.4, 0.064, z), Vector3(0.06, 0.012, 0.06), EDGE)
		# The bench.
		put.call(Vector3(1.9, 0.36, 0.34), Vector3(1.5, 0.07, 0.36), PLANKS[2])
		put.call(Vector3(1.9, 0.325, 0.52), Vector3(1.5, 0.05, 0.04), EDGE)
		for x: float in [1.3, 2.5]:
			put.call(Vector3(x, 0.18, 0.34), Vector3(0.1, 0.3, 0.3), POST)
		# The lamp's post, with an arm it hangs from.
		var lamp := Vector3(3.7, 0.0, 0.3) if is_long else Vector3(0.3, 0.0, 0.3)
		blocks.box(lamp + Vector3(0.0 if is_long else -0.14, 0.8, -0.14 if is_long else 0.0), Vector3(0.12, 1.6, 0.12), POST)
		blocks.box(lamp + Vector3(0.0 if is_long else -0.03, 1.58, -0.03 if is_long else 0.0), Vector3(0.1, 0.09, 0.36) if is_long else Vector3(0.36, 0.09, 0.1), POST)
		return blocks.mesh())


# Right way up, on two rails and a few sleepers, along x.
static func _cart_on_rails() -> Mesh:
	return Blocks.keep("ore cart on rails", func() -> Mesh:
		var blocks := Blocks.new()
		for i in 4:
			blocks.box(Vector3(-0.72 + i * 0.48, 0.02, 0.0), Vector3(0.16, 0.05, 0.84), EDGE)
		for side: float in [-1.0, 1.0]:
			blocks.box(Vector3(0.0, 0.07, side * MineLook.GAUGE), Vector3(1.9, 0.06, 0.07), IRON_WORN)
			for end: float in [-1.0, 1.0]:
				blocks.box(Vector3(end * 0.32, 0.19, side * 0.28), Vector3(0.24, 0.24, 0.06), WHEEL)
				blocks.box(Vector3(end * 0.32, 0.19, side * 0.32), Vector3(0.1, 0.1, 0.03), IRON_WORN)
		blocks.box(Vector3(0.0, 0.3, 0.0), Vector3(1.2, 0.08, 0.6), IRON)
		for side: float in [-1.0, 1.0]:
			blocks.box(Vector3(0.0, 0.55, side * 0.32), Vector3(1.16, 0.44, 0.06), CART[0])
			blocks.box(Vector3(side * 0.56, 0.55, 0.0), Vector3(0.06, 0.44, 0.64), CART[1])
			blocks.box(Vector3(0.0, 0.79, side * 0.34), Vector3(1.24, 0.07, 0.09), CART_RIM)
			blocks.box(Vector3(side * 0.6, 0.79, 0.0), Vector3(0.09, 0.07, 0.72), CART_RIM)
			for end: float in [-0.3, 0.3]:
				blocks.box(Vector3(end, 0.55, side * 0.36), Vector3(0.07, 0.44, 0.03), IRON)
		# A plank across it to sit on.
		blocks.box(Vector3(0.0, 0.42, 0.0), Vector3(1.06, 0.05, 0.58), CART[1].darkened(0.35))
		blocks.box(Vector3(-0.16, 0.62, 0.0), Vector3(0.26, 0.05, 0.6), PLANKS[2])
		return blocks.mesh())


# The winding house.

func _put_winding(winding: Dictionary) -> void:
	_winding = Node3D.new()
	_winding.position = Vector3(winding.at.x, 0.0, winding.at.y)
	var frame := MeshInstance3D.new()
	frame.mesh = _frame()
	_winding.add_child(frame)
	_wheel = MeshInstance3D.new()
	_wheel.mesh = _wheel_mesh()
	var middle := Rect2(Winding.SHAFT).get_center()
	_wheel.position = Vector3(middle.x, AXLE_HIGH, middle.y)
	_wheel.rotation.x = winding.turned * PUSH
	_turned = winding.turned
	_winding.add_child(_wheel)
	add_child(_winding)
	for i in Winding.lamps_up(winding):
		_hang(i, _hangs_at(i))


static func _hangs_at(i: int) -> Vector3:
	return Vector3(HANGS[i].x, BEAM_HIGH - 0.34, HANGS[i].y)


func _hang(i: int, at: Vector3) -> void:
	var lamp := _glow_at(at)
	lamp.set_meta("which", i)
	_lamps.append(lamp)
	_winding.add_child(lamp)


# Up the shaft on the rope, and across to where it hangs.
func _bring_up(i: int) -> void:
	if i < 0 or i >= HANGS.size() or _lamps.size() > i:
		return
	var middle := Rect2(Winding.SHAFT).get_center()
	_hang(i, Vector3(middle.x, -0.6, middle.y))
	var tween := _lamps[-1].create_tween()
	tween.tween_property(_lamps[-1], "position:y", AXLE_HIGH + 0.2, RISES_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_lamps[-1], "position", _hangs_at(i), SWINGS_IN).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: Sounds.hear_at("put_wood", Vector2(_winding.position.x, _winding.position.z) + HANGS[i], 0.7, 1.3))


func _turn_to(turned: int) -> void:
	_turned = turned
	_wheel.create_tween().tween_property(_wheel, "rotation:x", turned * PUSH, PUSH_IN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


# From its first tile: the shaft with timber round it, a frame either side of it that the wheel's axle sits on, and a post for each
# lamp along the back and the front.
static func _frame() -> Mesh:
	return Blocks.keep("winding house", func() -> Mesh:
		var blocks := Blocks.new()
		var shaft := Rect2(Winding.SHAFT)
		var middle := shaft.get_center()
		blocks.box(Vector3(middle.x, 0.012, middle.y), Vector3(shaft.size.x, 0.02, shaft.size.y), HOLE)
		for side: float in [-1.0, 1.0]:
			blocks.box(Vector3(middle.x + side * 0.95, 0.12, middle.y), Vector3(0.2, 0.24, 2.1), OLD[0])
			blocks.box(Vector3(middle.x, 0.1, middle.y + side * 0.95), Vector3(1.9, 0.2, 0.2), OLD[1])
			# Two legs that lean in to the axle.
			for lean: float in [-1.0, 1.0]:
				blocks.box(Vector3(middle.x + side * 0.72, AXLE_HIGH * 0.5, middle.y + lean * 0.42), Vector3(0.16, AXLE_HIGH * 1.2, 0.16), OLD[0] if lean < 0.0 else OLD[2], Basis(Vector3.RIGHT, -lean * 0.58))
			blocks.box(Vector3(middle.x + side * 0.72, AXLE_HIGH, middle.y), Vector3(0.22, 0.24, 0.26), IRON)
		blocks.box(Vector3(middle.x, 0.5, middle.y + 0.2), Vector3(0.06, 1.1, 0.06), ROPE)
		for at in HANGS:
			# The post's on the wall's side of its lamp.
			var out := -0.3 if at.y < middle.y else 0.3
			blocks.box(Vector3(at.x, BEAM_HIGH / 2.0, at.y + out), Vector3(0.14, BEAM_HIGH, 0.14), OLD[0])
			blocks.box(Vector3(at.x, BEAM_HIGH - 0.04, at.y + out * 0.4), Vector3(0.12, 0.12, 0.62), OLD[1])
			blocks.box(Vector3(at.x, BEAM_HIGH - 0.14, at.y), Vector3(0.05, 0.12, 0.05), IRON_WORN)
		return blocks.mesh())


# Round its axle, which goes along x.
static func _wheel_mesh() -> Mesh:
	return Blocks.keep("winding wheel", func() -> Mesh:
		var blocks := Blocks.new()
		blocks.box(Vector3.ZERO, Vector3(1.5, 0.12, 0.12), IRON_WORN)
		blocks.box(Vector3.ZERO, Vector3(0.36, 0.3, 0.3), RIM[1])
		var parts := 14
		for i in parts:
			var turn := Basis(Vector3.RIGHT, i * TAU / parts)
			blocks.box(turn * Vector3(0.0, WIDE - 0.06, 0.0), Vector3(0.2, 0.14, TAU * WIDE / parts), RIM[i % 2], turn)
			# What it's pushed by.
			blocks.box(turn * Vector3(0.0, WIDE + 0.05, 0.0), Vector3(0.34, 0.07, 0.07), IRON_WORN, turn)
		for i in SPOKES:
			var turn := Basis(Vector3.RIGHT, i * PI * 2.0 / SPOKES)
			blocks.box(turn * Vector3(0.0, WIDE / 2.0, 0.0), Vector3(0.08, WIDE - 0.1, 0.1), RIM[0], turn)
		return blocks.mesh())


func _burst(out: CPUParticles3D, at: Vector3) -> void:
	out.position = at
	add_child(out)
	out.finished.connect(out.queue_free)
	out.emitting = true
