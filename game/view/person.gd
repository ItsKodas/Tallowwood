class_name Person
extends Node3D

# Someone dressed the way they picked, who walks, swings tools, carries goods and lies down.

const BOOTS := Color("3d1f26")
const EYES := Color("2f2848")
const STRAW := Color("ecca72")
const NAVY := Color("40508a")
const SHINY := Color("f2f5ee")
const BUCKET := Color("b9bba0")
# From the hips to the neck, as in Blocks.loft.
const TORSO := {
	"male": [[0.48, 0.215, 0.155], [0.62, 0.215, 0.155], [0.8, 0.255, 0.17], [0.87, 0.245, 0.15], [0.92, 0.16, 0.12]],
	"female": [[0.48, 0.2, 0.15], [0.58, 0.16, 0.13], [0.74, 0.2, 0.17], [0.85, 0.2, 0.14], [0.9, 0.13, 0.11]],
}
const HIPS := {"male": [0.22, 0.16], "female": [0.225, 0.165]}
const SHOULDERS := {"male": 0.3, "female": 0.245}
# The land's light and paint turn colors deeper. This undoes most of that for skin and hair, so people look like they did
# when they were made.
const LIGHTER := 0.62
# Less for shirts, which have to stay the colors people know each other by.
const SHIRT_LIGHTER := 0.75
const HIP := 0.42
const SHOULDER := 0.84
const HEAD := 1.06
const STRIDE := 9.0
const SWING := 0.65
# What's carried, in front of them.
const IN_HAND := Vector3(0.0, 0.66, 0.3)
const HOLDING := -1.2
const TOOL_READY := -0.75
const LYING_LOW := 0.16
# Above this many cells a second they're walking.
const WALKING_FROM := 0.4
var _body := Node3D.new()
var _torso := MeshInstance3D.new()
var _legs: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _held := MeshInstance3D.new()
var _tool := MeshInstance3D.new()
var _holding := ""
var _work := ""
# How far through a swing, from 0 to 1, and how long one takes.
var _swing := 0.0
var _pace := 0.4
var _stride := 0.0
var _walking := 0.0
var _lies := -1.0


func _init() -> void:
	# Hidden until we know where they are.
	visible = false
	add_child(_body)
	_body.add_child(_torso)
	for side in [-1.0, 1.0]:
		_legs.append(_limb(Vector3(side * 0.12, HIP, 0.0)))
		_arms.append(_limb(Vector3(side * 0.29, SHOULDER, 0.0)))
	_tool.material_override = Blocks.person()
	_arms[1].add_child(_tool)
	_held.material_override = Blocks.person()
	_body.add_child(_held)


# look is from Looks. Strangers have shirts of their own.
func wear(look: Dictionary, shirt: Variant = null) -> void:
	var color: Color = _lighter(PlainLook.PEOPLE[look.color], SHIRT_LIGHTER) if shirt == null else shirt
	_torso.mesh = Blocks.keep("torso %s %s" % [look.values(), color], _make_torso.bind(look, color))
	for i in 2:
		_arms[i].position.x = [-1.0, 1.0][i] * SHOULDERS[look.gender]
		_arms[i].mesh = Blocks.keep("arm %s" % [[look.gender, look.skin, look.top, color]], _make_arm.bind(look, color))
		_legs[i].mesh = Blocks.keep("leg %s" % [[i, look.gender, look.skin, look.pants, look.pants_color]], _make_leg.bind(look, [-1.0, 1.0][i]))
	for part in [_torso, _held, _tool] + _arms + _legs:
		part.material_overlay = Blocks.covered()


# The map's y is z here. Facing is an angle on the map.
func stand_at(spot: Vector2, facing: float, seconds: float) -> void:
	var moved := Vector2(position.x, position.z).distance_to(spot) if visible else 0.0
	visible = true
	position = Vector3(spot.x, 0.0, spot.y)
	_body.rotation.y = PI / 2.0 - facing
	_stride += moved * STRIDE
	var is_walking := seconds > 0.0 and moved / seconds > WALKING_FROM
	_walking = move_toward(_walking, 1.0 if is_walking else 0.0, seconds * 8.0)
	_swing = fposmod(_swing + seconds / _pace, 1.0) if _work != "" else 0.0
	_pose()


# One of Messages.WORK, over and over until it's "". pace is how long each swing takes.
func work(word: String, pace := 0.4) -> void:
	_pace = pace
	if word != _work:
		_work = word
		_swing = 0.0
		_show_tool()


# What's in their hands, from Things.ITEMS, or "".
func carry(item: String, count := 1) -> void:
	_holding = item
	_held.mesh = null
	if item != "" and not _is_tool(item):
		_held.mesh = Blocks.keep("held %s %d" % [item, count], _make_handful.bind(item, count))
		_held.position = IN_HAND
	_show_tool()


# On their back this high off the ground, or up again for less than 0.
func lie(high: float) -> void:
	_lies = high


# Where to write their name.
func above_head() -> Vector3:
	return position + Vector3.UP * (1.38 if _lies < 0.0 else _lies + 0.5)


static func _is_tool(item: String) -> bool:
	return Things.is_a_tool(item) or item == Things.HAMMER


func _show_tool() -> void:
	var tool := _work if _work != "" else _holding if _is_tool(_holding) else ""
	_tool.mesh = Blocks.keep("tool " + tool, _make_tool.bind(tool)) if tool != "" else null
	_held.visible = _work == ""


func _pose() -> void:
	var swing := sin(_stride) * SWING * _walking
	_torso.rotation = Vector3.ZERO
	_body.rotation.x = 0.0
	_body.position = Vector3(0.0, absf(cos(_stride)) * 0.05 * _walking, 0.0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = swing * side
		_arms[i].rotation = Vector3(-swing * side, 0.0, 0.0)
	if _lies >= 0.0:
		# Their feet stay towards where they faced, with their middle where they stand.
		_body.rotation.x = -PI / 2.0
		_body.position = Vector3(0.0, _lies + LYING_LOW, 0.0) + Vector3(sin(_body.rotation.y), 0.0, cos(_body.rotation.y)) * 0.6
		_tool.visible = false
		return
	_tool.visible = true
	if _work != "":
		_pose_at_work()
	elif _held.mesh != null:
		for arm in _arms:
			arm.rotation.x = HOLDING
	elif _tool.mesh != null:
		_arms[1].rotation.x = TOOL_READY


# Up, down hard, and back. The scythe goes round instead.
func _pose_at_work() -> void:
	var up := smoothstep(0.0, 0.35, _swing) * (1.0 - smoothstep(0.35, 0.52, _swing))
	if _work == "scythe":
		_body.rotation.y += lerpf(0.9, -0.9, smoothstep(0.2, 0.55, _swing)) * (1.0 - smoothstep(0.75, 1.0, _swing)) + 0.9 * smoothstep(0.75, 1.0, _swing)
		for arm in _arms:
			arm.rotation.x = -0.95
		return
	_torso.rotation.x = 0.2 * (1.0 - up)
	_arms[1].rotation.x = lerpf(-0.95, -2.8, up)
	_arms[0].rotation.x = lerpf(-0.95, -2.8, up) if _work != "hammer" else -0.9


static func _make_handful(item: String, count: int) -> Mesh:
	var blocks := Blocks.new()
	GoodsLook.pile(blocks, item, mini(count, 6), AABB(Vector3(-0.26, -0.1, -0.14), Vector3(0.52, 0.8, 0.34)))
	return blocks.mesh(Blocks.person())


# Held along the arm, with the working end past the hand and its edge facing down when it lands.
static func _make_tool(tool: String) -> Mesh:
	var blocks := Blocks.new()
	var long := 0.4 if tool == "hammer" else 0.62
	blocks.box(Vector3(0.0, -0.36 - long / 2.0, 0.0), Vector3(0.075, long, 0.075), Paint.SLATS)
	var end := -0.36 - long
	match tool:
		"hammer":
			blocks.box(Vector3(0.0, end, -0.02), Vector3(0.15, 0.15, 0.34), Paint.STEEL)
		"axe":
			blocks.box(Vector3(0.0, end + 0.06, -0.1), Vector3(0.07, 0.2, 0.26), Paint.STEEL)
			blocks.box(Vector3(0.0, end + 0.06, -0.24), Vector3(0.05, 0.28, 0.08), Paint.CHINA)
			blocks.box(Vector3(0.0, end + 0.06, 0.05), Vector3(0.09, 0.14, 0.1), Paint.BLANKET)
		"pickaxe":
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(0.0, end + 0.08, side * 0.16), Vector3(0.08, 0.1, 0.24), Paint.STEEL, Basis(Vector3.RIGHT, side * 0.25))
				blocks.box(Vector3(0.0, end + 0.14, side * 0.32), Vector3(0.06, 0.07, 0.14), Paint.CHINA, Basis(Vector3.RIGHT, side * 0.55))
		"scythe":
			blocks.box(Vector3(-0.2, end + 0.02, -0.03), Vector3(0.42, 0.11, 0.05), Paint.STEEL)
			blocks.box(Vector3(-0.5, end + 0.08, -0.03), Vector3(0.26, 0.08, 0.05), Paint.CHINA, Basis(Vector3.BACK, -0.45))
	return blocks.mesh(Blocks.person())


func _limb(joint: Vector3) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.position = joint
	_body.add_child(out)
	return out


static func _lighter(color: Color, by := LIGHTER) -> Color:
	return Color(pow(color.r, by), pow(color.g, by), pow(color.b, by))


static func _make_leg(look: Dictionary, side: float) -> Mesh:
	var blocks := Blocks.new()
	var pants := _lighter(PlainLook.PANTS[look.pants_color])
	var wide := 0.19 if look.gender == "male" else 0.17
	if look.pants == "shorts":
		blocks.box(Vector3(0.0, -0.08, 0.0), Vector3(wide + 0.02, 0.18, 0.23), pants)
		blocks.box(Vector3(0.0, -0.24, 0.0), Vector3(wide - 0.03, 0.18, 0.17), _lighter(PlainLook.SKINS[look.skin]))
	else:
		blocks.box(Vector3(0.0, -0.16, 0.0), Vector3(wide, 0.34, 0.22), pants)
	match look.pants:
		"cargo":
			blocks.box(Vector3(side * wide / 2.0, -0.15, 0.0), Vector3(0.05, 0.13, 0.15), pants.darkened(0.2))
		"track":
			blocks.box(Vector3(side * wide / 2.0, -0.15, 0.0), Vector3(0.03, 0.32, 0.07), Paint.CHINA)
	blocks.box(Vector3(0.0, -0.36, 0.03), Vector3(wide + 0.01, 0.12, 0.3), BOOTS)
	return blocks.mesh(Blocks.person())


static func _make_arm(look: Dictionary, shirt: Color) -> Mesh:
	var blocks := Blocks.new()
	var skin := _lighter(PlainLook.SKINS[look.skin])
	var wide := 0.14 if look.gender == "male" else 0.115
	var is_bare: bool = look.top == "singlet"
	blocks.box(Vector3(0.0, -0.09, 0.0), Vector3(wide, 0.22, wide + 0.04), skin if is_bare else shirt.darkened(0.1))
	if look.top in ["work", "tee"] or is_bare:
		blocks.box(Vector3(0.0, -0.3, 0.0), Vector3(wide - 0.02, 0.22, wide), skin)
	else:
		blocks.box(Vector3(0.0, -0.265, 0.0), Vector3(wide - 0.01, 0.15, wide + 0.02), NAVY if look.top == "hivis" else shirt.darkened(0.2))
		blocks.box(Vector3(0.0, -0.37, 0.0), Vector3(wide - 0.03, 0.08, wide - 0.01), skin)
	if look.top == "hivis":
		blocks.box(Vector3(0.0, -0.22, 0.0), Vector3(wide + 0.01, 0.05, wide + 0.05), SHINY)
	return blocks.mesh(Blocks.person())


static func _make_torso(look: Dictionary, shirt: Color) -> Mesh:
	var blocks := Blocks.new()
	var skin := _lighter(PlainLook.SKINS[look.skin])
	var pants := _lighter(PlainLook.PANTS[look.pants_color])
	var rings: Array = TORSO[look.gender]
	var hips: Array = HIPS[look.gender]
	blocks.loft([[0.38, hips[0], hips[1]], [0.5, hips[0], hips[1]]], pants)
	_dress(blocks, look, rings, shirt, skin)
	if look.pants == "overalls":
		for face in [1.0, -1.0]:
			blocks.box(Vector3(0.0, 0.62, face * 0.155), Vector3(0.25, 0.28, 0.05), pants)
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.095, 0.82, face * 0.145), Vector3(0.055, 0.16, 0.06), pants)
	blocks.box(Vector3(0.0, HEAD, 0.0), Vector3(0.36, 0.32, 0.34) if look.gender == "male" else Vector3(0.33, 0.31, 0.33), skin)
	for side in [-0.09, 0.09]:
		blocks.box(Vector3(side, HEAD + 0.02, 0.17), Vector3(0.07, 0.1, 0.03), EYES)
	var hair := _lighter(PlainLook.hair(look))
	match look.beard:
		"full":
			blocks.box(Vector3(0.0, HEAD - 0.13, 0.04), Vector3(0.38, 0.13, 0.32), hair)
		"stubble":
			blocks.box(Vector3(0.0, HEAD - 0.13, 0.03), Vector3(0.365, 0.09, 0.31), skin.lerp(hair, 0.4))
		"mustache":
			blocks.box(Vector3(0.0, HEAD - 0.065, 0.18), Vector3(0.18, 0.045, 0.04), hair)
	_hair(blocks, look.hair, hair, look.hat != "none")
	_hat(blocks, look.hat, shirt)
	return blocks.mesh(Blocks.person())


static func _dress(blocks: Blocks, look: Dictionary, rings: Array, shirt: Color, skin: Color) -> void:
	var band := func(from: float, to: float, color: Color) -> void: blocks.loft([Figure.ring_at(rings, from, 0.006), Figure.ring_at(rings, to, 0.006)], color)
	blocks.loft(rings, shirt)
	match look.top:
		"work":
			blocks.box(Vector3(0.1, 0.76, 0.165), Vector3(0.1, 0.08, 0.03), Paint.CHINA)
		"tee":
			band.call(0.69, 0.76, Paint.CHINA)
		"singlet":
			blocks.loft([Figure.ring_at(rings, 0.81, 0.008)] + rings.filter(func(ring): return ring[0] > 0.81).map(func(ring): return Figure.ring_at(rings, ring[0], 0.008)), skin)
			for side in [-0.11, 0.11]:
				blocks.box(Vector3(side, 0.86, 0.0), Vector3(0.06, 0.12, 0.33), shirt)
		"flannel":
			for at in [0.53, 0.65, 0.77]:
				band.call(at, at + 0.045, shirt.darkened(0.35))
			for side in [-0.09, 0.09]:
				blocks.box(Vector3(side, 0.68, 0.0), Vector3(0.04, 0.4, 0.345), shirt.darkened(0.35))
		"hivis":
			band.call(0.49, 0.68, NAVY)
			for at in [0.54, 0.65]:
				blocks.loft([Figure.ring_at(rings, at, 0.012), Figure.ring_at(rings, at + 0.05, 0.012)], SHINY)
			for side in [-0.11, 0.11]:
				blocks.box(Vector3(side, 0.79, 0.0), Vector3(0.05, 0.2, 0.35), SHINY)
		"hoodie":
			blocks.box(Vector3(0.0, 0.9, -0.13), Vector3(0.3, 0.13, 0.14), shirt.darkened(0.25))
			band.call(0.48, 0.53, shirt.darkened(0.25))
			blocks.box(Vector3(0.0, 0.6, 0.15), Vector3(0.2, 0.09, 0.04), shirt.darkened(0.2))


# Under a hat only what hangs below it shows.
static func _hair(blocks: Blocks, hair: String, color: Color, under_hat: bool) -> void:
	var top := HEAD + 0.16
	if hair == "none":
		return
	var low := {"buzz": HEAD + 0.08, "short": HEAD + 0.04}.get(hair, HEAD - 0.02) as float
	blocks.box(Vector3(0.0, (low - 0.08 + top) / 2.0, -0.16), Vector3(0.39, top - low + 0.08, 0.08), color)
	if not under_hat:
		blocks.box(Vector3(0.0, top + (0.0 if hair == "buzz" else 0.01), -0.01 if hair == "buzz" else -0.02), Vector3(0.38, 0.07, 0.36) if hair == "buzz" else Vector3(0.39, 0.1, 0.38), color)
	match hair:
		"curly":
			for side in [-1.0, 1.0]:
				blocks.lump(Vector3(side * 0.19, HEAD + 0.06, -0.06), Vector3(0.14, 0.24, 0.26), color, 6)
			if not under_hat:
				blocks.lump(Vector3(0.0, top + 0.05, -0.02), Vector3(0.46, 0.22, 0.42), color, 8)
		"ponytail":
			blocks.box(Vector3(0.0, HEAD - 0.07, -0.25), Vector3(0.13, 0.34, 0.12), color)
		"long":
			blocks.box(Vector3(0.0, HEAD - 0.1, -0.18), Vector3(0.4, 0.4, 0.1), color)
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.185, HEAD - 0.04, -0.04), Vector3(0.06, 0.36, 0.2), color)
		"bun":
			blocks.lump(Vector3(0.0, HEAD + 0.02 if under_hat else top + 0.13, -0.24 if under_hat else -0.07), Vector3(0.2, 0.18, 0.2), color, 7)


static func _hat(blocks: Blocks, hat: String, shirt: Color) -> void:
	var top := HEAD + 0.16
	match hat:
		"cap":
			blocks.box(Vector3(0.0, top + 0.06, -0.02), Vector3(0.4, 0.16, 0.38), shirt.darkened(0.25))
			blocks.box(Vector3(0.0, top + 0.01, 0.28), Vector3(0.36, 0.05, 0.26), shirt.darkened(0.25))
		"beanie":
			blocks.lump(Vector3(0.0, top + 0.07, 0.0), Vector3(0.46, 0.32, 0.44), shirt.darkened(0.2), 8)
			blocks.box(Vector3(0.0, top - 0.01, 0.0), Vector3(0.41, 0.09, 0.39), Paint.CHINA)
			blocks.lump(Vector3(0.0, top + 0.27, 0.0), Vector3(0.16, 0.16, 0.16), Paint.CHINA, 6)
		"bucket":
			blocks.tube(Vector3(0.0, top - 0.03, 0.0), 0.1, 0.36, 0.25, BUCKET, 10)
			blocks.tube(Vector3(0.0, top + 0.07, 0.0), 0.15, 0.24, 0.2, BUCKET, 10)
		"straw":
			blocks.tube(Vector3(0.0, top - 0.02, 0.0), 0.05, 0.46, 0.44, STRAW, 12)
			blocks.tube(Vector3(0.0, top + 0.03, 0.0), 0.08, 0.25, 0.25, Color("8f2a36"), 10)
			blocks.tube(Vector3(0.0, top + 0.1, 0.0), 0.12, 0.24, 0.18, STRAW, 10)
