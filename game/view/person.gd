class_name Person
extends Node3D

# Someone who walks, swings tools, carries goods and lies down. Their hands reach for what they hold and their feet for the
# ground, so arms and legs bend by themselves. See Moves for what each swing looks like, and PersonLook for the parts.

const HIP := 0.42
const SHOULDER := 0.84
const FEET_APART := 0.12
# How far their legs get through a step for each cell they walk, in radians.
const STRIDE := 5.7
const STEP := 0.27
# Their arms bend to swing, because they're always in a bit of a hurry.
const ARMS_SWING := Vector3(0.0, 0.09, 0.26)
const STEP_HIGH := 0.12
const ELBOWS := Vector3(0.75, -0.5, -0.6)
# What's carried, in front of them, with a hand under each side.
const IN_HAND := Vector3(0.0, 0.66, 0.29)
const UNDER := Vector3(0.19, -0.12, 0.02)
const LYING_LOW := 0.16
const LIES_DOWN_IN := 0.45
# Above this many cells a second they're walking.
const WALKING_FROM := 0.4
# How quickly they get into a pose. Faster in a swing, or it would look soft.
const SETTLES := 13.0
const SWINGS := 60.0
const REACHES_FOR := 0.34
const BREATHES := 2.1
const CRAFT_PACE := 0.5

var _body := Node3D.new()
# Everything from the hips up, which is what bends.
var _chest := Node3D.new()
var _torso := MeshInstance3D.new()
# The neck, which the head turns on.
var _neck := Node3D.new()
var _head := MeshInstance3D.new()
# The right first.
var _arms: Array[Limb] = []
var _legs: Array[Limb] = []
var _held := MeshInstance3D.new()
var _tool := MeshInstance3D.new()
var _shoulders := 0.3
var _holding := ""
var _work := ""
# How far through a swing, from 0 to 1, and how long one takes.
var _swing := 0.0
var _pace := 0.4
# What they're doing at a bench, and for how much longer.
var _craft := ""
var _craft_left := 0.0
var _stride := 0.0
var _walking := 0.0
var _lies := -1.0
var _lying := 0.0
var _reaching := 0.0
var _time := randf() * 10.0
# As in Moves, with where each hand and foot is, and how much the left hand is on the tool.
var _pose := {}


func _init() -> void:
	# Hidden until we know where they are.
	visible = false
	add_child(_body)
	_body.add_child(_chest)
	_chest.position.y = HIP
	for part in [_torso, _neck, _tool, _held]:
		_chest.add_child(part)
	_neck.add_child(_head)
	_torso.position.y = -HIP
	_neck.position.y = PersonLook.NECK - HIP
	_head.position.y = -PersonLook.NECK
	for i in 2:
		_arms.append(Limb.new(_chest, PersonLook.UPPER_ARM, PersonLook.LOWER_ARM))
		_legs.append(Limb.new(_body, PersonLook.THIGH, PersonLook.SHIN))


# look is from Looks. Strangers have shirts of their own.
func wear(look: Dictionary, shirt: Variant = null) -> void:
	var parts := PersonLook.body(look, shirt)
	_torso.mesh = parts.chest
	_head.mesh = parts.head
	_shoulders = parts.shoulders
	for i in 2:
		_arms[i].upper.mesh = parts.arm
		_arms[i].lower.mesh = parts.hand
		_legs[i].upper.mesh = parts.legs[i]
		_legs[i].lower.mesh = parts.feet[i]


# The map's y is z here. Facing is an angle on the map.
func stand_at(spot: Vector2, facing: float, seconds: float) -> void:
	var moved := Vector2(position.x, position.z).distance_to(spot) if visible else 0.0
	visible = true
	position = Vector3(spot.x, 0.0, spot.y)
	_body.rotation.y = PI / 2.0 - facing
	_stride += moved * STRIDE
	_time += seconds
	var is_walking := seconds > 0.0 and moved / seconds > WALKING_FROM
	_walking = move_toward(_walking, 1.0 if is_walking else 0.0, seconds * 7.0)
	_swing = fposmod(_swing + seconds / _pace, 1.0) if _work != "" else 0.0
	if _craft_left > 0.0:
		_craft_left -= seconds
		if _craft_left <= 0.0 or is_walking:
			_craft_left = 0.0
			_start("")
	_reaching = maxf(_reaching - seconds, 0.0)
	_lying = move_toward(_lying, 1.0 if _lies >= 0.0 else 0.0, seconds / LIES_DOWN_IN)
	_take_pose(seconds)


# One of Messages.WORK, over and over until it's "". pace is how long each swing takes.
func work(word: String, pace := 0.4) -> void:
	_pace = pace
	if _craft_left > 0.0 and word == "":
		return
	_craft_left = 0.0
	_start(word)


# A moment at a bench, with a saw or a hammer. More of the same carries on.
func craft(word: String, seconds: float) -> void:
	_pace = CRAFT_PACE
	_craft_left = seconds
	_start(word)


func _start(word: String) -> void:
	if word != _work:
		_work = word
		_swing = 0.0
		_show_tool()


# Their swing just landed, so it looks like it, whatever the connection's like.
func land() -> void:
	if _work != "":
		_swing = Moves.LANDS


# Bends down to put something there, or pick it up.
func reach_for() -> void:
	_reaching = REACHES_FOR


# What's in their hands, from Things.ITEMS, or "".
func carry(item: String, count := 1) -> void:
	var is_new := item != _holding
	_holding = item
	_held.mesh = PersonLook.handful(item, count) if item != "" and not _is_tool(item) else null
	_show_tool()
	# It comes up from beside them instead of out of nowhere.
	if is_new and item != "" and not _pose.is_empty():
		_pose.at = Vector3(-0.3, 0.42, -0.08)
		_pose.lift = -0.22


# On their back this high off the ground, or up again for less than 0.
func lie(high: float) -> void:
	# Whoever's asleep as I arrive is lying down already.
	if high >= 0.0 and not visible:
		_lying = 1.0
	_lies = high


# The spots on them that Hiding looks for.
func spots() -> Array:
	return Hiding.spots_on(Vector2(position.x, position.z), _lies)


# How many steps they've taken.
func steps() -> int:
	return floori(_stride / PI)


# Where to write their name.
func above_head() -> Vector3:
	return position + Vector3.UP * (1.38 if _lies < 0.0 else _lies + 0.5)


static func _is_tool(item: String) -> bool:
	return Things.is_a_tool(item) or item == Things.HAMMER


func _in_use() -> String:
	return _work if _work != "" else _holding if _is_tool(_holding) else ""


func _show_tool() -> void:
	var tool := _in_use()
	_tool.mesh = PersonLook.tool(tool) if tool != "" else null
	_held.visible = _work == ""


# Goes some of the way from how they are to how they should be.
func _take_pose(seconds: float) -> void:
	var wanted := _wanted_pose()
	if _pose.is_empty() or seconds <= 0.0:
		_pose = wanted
	else:
		_pose = Moves.between(_pose, wanted, 1.0 - exp(-(SWINGS if _work != "" else SETTLES) * seconds))
	_show_pose()


func _wanted_pose() -> Dictionary:
	# Whatever was in their hands is put away while they sleep.
	if _lies >= 0.0:
		return Moves.resting("").merged({"lift": 0.0, "grip": 0.0, "left": Vector3(0.31, 0.46, 0.04), "feet": [Vector3(-FEET_APART, 0.0, 0.0), Vector3(FEET_APART, 0.0, 0.0)], "nod": 0.0, "look": 0.0})
	var out := Moves.swinging(_work, _swing) if _work != "" else Moves.resting(_in_use())
	var step := sin(_stride) * _walking
	var bob := absf(cos(_stride)) * _walking
	var breath := sin(_time * BREATHES) * (1.0 - _walking)
	out.lift = bob * 0.045
	out.grip = 1.0 if _work in Moves.TWO_HANDED else 0.0
	out.feet = [Vector3(-FEET_APART, 0.0, 0.0), Vector3(FEET_APART, 0.0, 0.0)]
	for i in 2:
		# One foot goes back along the ground while the other swings through the air.
		var phase := _stride + PI * i
		out.feet[i] += Vector3(0.0, maxf(cos(phase), 0.0) * STEP_HIGH, sin(phase) * STEP) * _walking
	if _work != "":
		out.feet[0] += Vector3(-0.04, 0.0, -0.13) * (1.0 - _walking)
		out.feet[1] += Vector3(0.03, 0.0, 0.11) * (1.0 - _walking)
	else:
		out.lean += 0.07 * _walking
		# The shoulders go the other way to the hips.
		out.twist += step * 0.16
		out.at += Vector3(0.0, bob * 0.02 + breath * 0.008, 0.0)
		if _in_use() != "scythe":
			out.at += _arm_swing(-step)
	if not out.has("left"):
		out.left = Vector3(0.31, 0.46 + breath * 0.008, 0.04) + _arm_swing(step)
	if _held.mesh != null and _work == "":
		var under := IN_HAND + Vector3(0.0, bob * 0.02 + breath * 0.01, 0.0)
		out.at = under + UNDER * Vector3(-1.0, 1.0, 1.0)
		out.left = under + UNDER
		out.lean -= 0.06
		out.twist *= 0.4
	if _reaching > 0.0:
		var down := sin(_reaching / REACHES_FOR * PI)
		out.lean += 0.5 * down
		out.drop += 0.1 * down
		out.left = out.left.lerp(Vector3(0.12, 0.5, 0.36), down)
		if _in_use() == "":
			out.at = out.at.lerp(Vector3(-0.12, 0.5, 0.36), down)
	# Their eyes stay on what they're doing.
	out.nod = -out.lean * 0.55
	out.look = -out.twist * 0.75
	return out


# From 1 all the way forward to -1 all the way back.
func _arm_swing(far: float) -> Vector3:
	return Vector3(0.0, ARMS_SWING.y * (_walking + maxf(far, 0.0)), ARMS_SWING.z * far + 0.06 * _walking)


func _show_pose() -> void:
	var up := smoothstep(0.0, 1.0, _lying)
	var facing := _body.rotation.y
	_body.rotation = Vector3(-PI / 2.0 * up, facing, 0.0)
	# Their feet stay towards where they faced, with their middle where they stand.
	_body.position = (Vector3(0.0, maxf(_lies, 0.0) + LYING_LOW, 0.0) + Vector3(sin(facing), 0.0, cos(facing)) * 0.6) * up
	_tool.visible = _lying == 0.0
	_held.visible = _lying == 0.0 and _work == ""
	var hips := Vector3(0.0, HIP + maxf(_pose.lift, 0.0) - _pose.drop, 0.0)
	_chest.position = hips
	_chest.rotation = Vector3(_pose.lean, _pose.twist, 0.0)
	_neck.rotation = Vector3(_pose.nod, _pose.look, 0.0)
	# The chest's own spots are measured from the hips.
	var low := Vector3.DOWN * HIP
	var along: Vector3 = _pose.along.normalized()
	var edge: Vector3 = (_pose.edge - along * _pose.edge.dot(along)).normalized()
	var right: Vector3 = _pose.at + low
	var left: Vector3 = _pose.left + low
	var is_two_handed: bool = _in_use() in Moves.TWO_HANDED and _work != ""
	var butt: Vector3 = right - along * (Moves.BUTT if is_two_handed else _pose.slide)
	_tool.transform = Transform3D(Basis(along.cross(edge), along, edge), butt)
	if is_two_handed:
		left = left.lerp(right, _pose.grip)
		right = butt + along * _pose.slide
	_held.position = IN_HAND + low + Vector3.UP * minf(_pose.lift, 0.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms[i].reach(Vector3(side * _shoulders, SHOULDER, 0.0) + low, [right, left][i], ELBOWS * Vector3(side, 1.0, 1.0))
		_legs[i].reach(hips + Vector3(side * FEET_APART, 0.0, 0.0), _pose.feet[i], Vector3(side * 0.15, 0.0, 1.0))
