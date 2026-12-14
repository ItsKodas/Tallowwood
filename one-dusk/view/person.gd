class_name Person
extends Node3D

# Someone with a colored shirt and a hat, who walks, sits, and holds what they carry up high where everyone can see it.

const SKIN := Color("d9a074")
const PANTS := Color("40375f")
const BOOTS := Color("3d1f26")
const EYES := Color("2f2848")
const STRAW := Color("ecca72")
const HIP := 0.42
const SHOULDER := 0.84
const HEAD := 1.06
const HANDS_UP := -2.75
const PLATE_HAND := -2.3
# A little bigger than on the shelf, to be seen from across the yard.
const HELD_SIZE := 1.2
const STRIDE := 9.0
const SWING := 0.65
const CRATE_SPOT := Vector3(0.0, 1.42, 0.06)
const PLATE_SPOT := Vector3(-0.3, 1.34, 0.22)
# Above this many cells a second they're walking.
const WALKING_FROM := 0.4
# While chopping, what they hold goes down on the board in front of them.
const ON_THE_BOARD := Vector3(0.0, 0.8, 0.68)
const ARM_FORWARD := -1.25
const LEAN := 0.16
# How fast the arms go at each job, and how far.
const BEAT := {"chop": 13.0, "plate": 6.0, "build": 8.0, "patch": 8.0}
const REACH := {"chop": 0.4, "plate": 0.35, "build": 0.95, "patch": 0.95}

# Dropped out: nodding off until they come back.
var is_away := false

var _body := Node3D.new()
var _torso := MeshInstance3D.new()
var _legs: Array[MeshInstance3D] = []
var _arms: Array[MeshInstance3D] = []
var _held := MeshInstance3D.new()
var _steam := Sparks.steam()
var _tool := MeshInstance3D.new()
var _holding := ""
var _work := ""
var _beat := 0.0
var _stride := 0.0
var _walking := 0.0
var _is_sitting := false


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
	_steam.position = Vector3.UP * 0.5
	_held.add_child(_steam)


func wear(shirt: Color, hat: String) -> void:
	_torso.mesh = Blocks.keep("torso %s %s" % [shirt, hat], _make_torso.bind(shirt, hat))
	for arm in _arms:
		arm.mesh = Blocks.keep("arm %s" % shirt, _make_arm.bind(shirt))
	for leg in _legs:
		leg.mesh = Blocks.keep("leg", _make_leg)
	for part in [_torso, _held, _tool] + _arms + _legs:
		part.material_overlay = Blocks.covered(shirt)


# The map's y is z here. Facing is an angle on the map.
func stand_at(spot: Vector2, facing: float, seconds: float) -> void:
	var moved := Vector2(position.x, position.z).distance_to(spot) if visible else 0.0
	visible = true
	position = Vector3(spot.x, 0.0, spot.y)
	_body.rotation.y = PI / 2.0 - facing
	_stride += moved * STRIDE
	var is_walking := seconds > 0.0 and moved / seconds > WALKING_FROM
	_walking = move_toward(_walking, 1.0 if is_walking else 0.0, seconds * 8.0)
	_beat += seconds * BEAT.get(_work, 0.0)
	_pose()


func sit(is_sitting: bool) -> void:
	_is_sitting = is_sitting


# What they're busy at, one of Messages.BUSY.
func work(word: String) -> void:
	if word == _work:
		return
	_work = word
	_beat = 0.0
	_tool.mesh = null
	if word == "chop":
		_tool.mesh = Blocks.keep("knife", _make_knife)
	elif word in ["build", "patch"]:
		_tool.mesh = Blocks.keep("hammer", _make_hammer)


# What's in their hands: a crate, a plate, or null. is_crate says which.
func hold(mesh: Mesh, is_crate: bool, is_hot: bool) -> void:
	_holding = "" if mesh == null else ("crate" if is_crate else "plate")
	_held.mesh = mesh
	_held.scale = Vector3.ONE * HELD_SIZE
	_held.position = CRATE_SPOT if is_crate else PLATE_SPOT
	_steam.emitting = mesh != null and is_hot


# Where to write their name.
func above_head() -> Vector3:
	return position + Vector3.UP * (2.1 if _holding == "crate" and _work != "chop" else 1.38)


func _pose() -> void:
	var swing := sin(_stride) * SWING * _walking
	_torso.rotation.x = 0.35 if is_away else 0.0
	_body.position.y = absf(cos(_stride)) * 0.05 * _walking - (0.16 if _is_sitting else 0.0)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = -1.35 if _is_sitting else swing * side
		_arms[i].rotation.x = -swing * side
	if _holding == "crate":
		for arm in _arms:
			arm.rotation.x = HANDS_UP
	elif _holding == "plate":
		_arms[0].rotation.x = PLATE_HAND
	if _holding == "crate":
		_held.position = ON_THE_BOARD if _work == "chop" else CRATE_SPOT
	if _work != "" and not is_away:
		_pose_at_work()


# Leaning over it. One hand works while the other holds it steady. For a plate, both work in turn.
func _pose_at_work() -> void:
	var stroke: float = sin(_beat) * REACH[_work]
	_torso.rotation.x = LEAN
	_arms[1].rotation.x = ARM_FORWARD + stroke if _work == "plate" else ARM_FORWARD - absf(stroke)
	if _holding != "crate" or _work == "chop":
		_arms[0].rotation.x = ARM_FORWARD - stroke if _work == "plate" else ARM_FORWARD


func _limb(joint: Vector3) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.position = joint
	_body.add_child(out)
	return out


static func _make_leg() -> Mesh:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, -0.16, 0.0), Vector3(0.19, 0.34, 0.22), PANTS)
	blocks.box(Vector3(0.0, -0.36, 0.03), Vector3(0.2, 0.12, 0.3), BOOTS)
	return blocks.mesh(Blocks.person())


static func _make_arm(shirt: Color) -> Mesh:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, -0.09, 0.0), Vector3(0.14, 0.22, 0.18), shirt.darkened(0.1))
	blocks.box(Vector3(0.0, -0.3, 0.0), Vector3(0.12, 0.22, 0.14), SKIN)
	return blocks.mesh(Blocks.person())


static func _make_knife() -> Mesh:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, -0.46, 0.0), Vector3(0.08, 0.14, 0.08), BOOTS)
	blocks.box(Vector3(0.0, -0.66, 0.05), Vector3(0.05, 0.3, 0.18), Carry.STEEL)
	return blocks.mesh(Blocks.person())


static func _make_hammer() -> Mesh:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, -0.58, 0.0), Vector3(0.08, 0.4, 0.08), Carry.SLATS)
	blocks.box(Vector3(0.0, -0.76, 0.04), Vector3(0.16, 0.16, 0.36), Carry.STEEL)
	return blocks.mesh(Blocks.person())


static func _make_torso(shirt: Color, hat: String) -> Mesh:
	var blocks := Blocks.new()
	blocks.box(Vector3(0.0, 0.66, 0.0), Vector3(0.46, 0.5, 0.32), shirt)
	blocks.box(Vector3(0.0, 0.45, 0.0), Vector3(0.47, 0.1, 0.33), PANTS)
	blocks.box(Vector3(0.0, HEAD, 0.0), Vector3(0.36, 0.32, 0.34), SKIN)
	for side in [-0.09, 0.09]:
		blocks.box(Vector3(side, HEAD + 0.02, 0.17), Vector3(0.07, 0.1, 0.03), EYES)
	_hat(blocks, hat, shirt)
	return blocks.mesh(Blocks.person())


static func _hat(blocks: Blocks, hat: String, shirt: Color) -> void:
	var top := HEAD + 0.16
	match hat:
		"none":
			blocks.box(Vector3(0.0, top + 0.01, -0.04), Vector3(0.39, 0.1, 0.34), Color("5e3a30"))
			blocks.box(Vector3(0.0, HEAD + 0.04, -0.16), Vector3(0.39, 0.24, 0.08), Color("5e3a30"))
		"cap":
			blocks.box(Vector3(0.0, top + 0.06, -0.02), Vector3(0.4, 0.16, 0.38), shirt.darkened(0.25))
			blocks.box(Vector3(0.0, top + 0.01, 0.28), Vector3(0.36, 0.05, 0.26), shirt.darkened(0.25))
		"beanie":
			blocks.lump(Vector3(0.0, top + 0.07, 0.0), Vector3(0.46, 0.32, 0.44), shirt.darkened(0.2), 8)
			blocks.box(Vector3(0.0, top - 0.01, 0.0), Vector3(0.41, 0.09, 0.39), Carry.CHINA)
			blocks.lump(Vector3(0.0, top + 0.27, 0.0), Vector3(0.16, 0.16, 0.16), Carry.CHINA, 6)
		"bucket":
			blocks.tube(Vector3(0.0, top - 0.03, 0.0), 0.1, 0.36, 0.25, Color("b9bba0"), 10)
			blocks.tube(Vector3(0.0, top + 0.07, 0.0), 0.15, 0.24, 0.2, Color("b9bba0"), 10)
		"straw":
			blocks.tube(Vector3(0.0, top - 0.02, 0.0), 0.05, 0.46, 0.44, STRAW, 12)
			blocks.tube(Vector3(0.0, top + 0.03, 0.0), 0.08, 0.25, 0.25, Color("8f2a36"), 10)
			blocks.tube(Vector3(0.0, top + 0.1, 0.0), 0.12, 0.24, 0.18, STRAW, 10)
