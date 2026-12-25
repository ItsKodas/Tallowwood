class_name Person
extends Node3D

# Someone who walks, swings tools, carries goods and lies down. Their hands reach for what they hold and their feet for the
# ground, so arms and legs bend by themselves. See Moves for what each swing looks like, and PersonLook for the parts.

# How high the hips are in Moves. Everything there goes up or down with the real ones.
const HIP := 0.42
# Bending the knees takes them down this much further than Moves says, because their legs are longer than that.
const DROPS := 1.5
const FEET_APART := 0.1
# Which way elbows go: out to the sides when both hands are busy, and back when the arms just hang.
const ELBOWS := Vector3(0.6, -0.5, -0.6)
const ELBOWS_HANGING := Vector3(0.12, -0.2, -1.0)
# How far out from the shoulder a hanging hand is, and how much of the arm's length it's down.
const HANGS_OUT := 0.02
const HANGS := 0.975
# What's carried, in front of them, with a hand under each side.
const IN_HAND := Vector3(0.0, 0.66, 0.26)
# Steam off a hot plate: from just over the top of it, as off a hotbox but narrower.
const STEAM_AT := Vector3(0.0, 0.12, -0.07)
const STEAM_WIDE := 0.1
# Where the left hand holds a flashlight.
const HOLDS_OUT := Vector3(0.17, 0.6, 0.24)
const UNDER := Vector3(0.19, -0.12, 0.02)
const LYING_LOW := 0.13
# From their feet to their middle.
const HALF := 0.68
const LIES_DOWN_IN := 0.45
# Above this many cells a second they're walking.
const WALKING_FROM := 0.4
const GETS_GOING := 8.0
# How quickly they're thought to change speed, and how far they lean into it, back from it, and into a turn.
const CHANGES_SPEED := 9.0
const LEANS_INTO := 0.02
const LEANS_MOST := 0.05
const BANKS := 0.003
const BANKS_MOST := 0.05
# Going sideways or backwards, as they do facing what they're working at, their steps are this much shorter, and sideways
# their feet are this much further apart, so one never goes through the other.
const SIDE_STEPS := 0.45
const BACK_STEPS := 0.6
const SIDE_APART := 0.07
# Going backwards as quick as they go, the steps are longer, or they'd be a scramble.
const BACK_STEPS_QUICK := 0.8
# And their feet come up this much of what they do going forwards.
const BACK_LIFTS := 0.6
# How much a hand with a tool in it swings.
const WITH_TOOL := 0.55
# How quickly they get into a pose. Faster in a swing, or it would look soft.
const SETTLES := 13.0
const SWINGS := 60.0
# The first swing comes out of however they were standing. With nothing to hurry for, they take their time.
const GETS_SWINGING := 0.22
const EASY := 6.5
# How far round they look at a friend, and how quickly.
const LOOKS_ROUND := 0.85
const SEES_TO := 1.5
# The furthest round their head ever goes, and how much of the way round to where a foot points its knee goes.
const NECK_TURNS := 1.1
const KNEES_TURN := 0.6
# Which way the head goes, and how far the hips are over to the left.
const HEAD_UP := {"nod": 0.0, "look": 0.0, "tilt": 0.0, "sway": 0.0}
const REACHES_FOR := 0.34
# How far their hips are over what they sit on, how far out their feet go, and where a hand rests on a knee.
const SITS_OVER := 0.09
const SITS_OUT := 0.29
const ON_KNEE := Vector3(0.12, 0.5, 0.2)
# Something to eat stays on their lap while they sit, held either side, and now and then a bite goes up to the mouth: one in
# BITES_EVERY seconds, taking BITE_TAKES. LAP is where the plate is from the hips, MOUTH is from the shoulders.
const LAP := Vector3(0.0, 0.17, 0.24)
const LAP_HANDS := Vector3(0.13, 0.5, 0.26)
const MOUTH := Vector3(-0.03, 0.12, 0.16)
const BITES_EVERY := 4.5
const BITE_TAKES := 1.4
const CRAFT_PACE := 0.5
# Where the hands go with a friend overhead: how far out, how much of the arm it takes, and how far forward. OVER_HANDS is how
# far over the hands the friend's back is. FLAILS is how fast the friend's arms and legs go.
const OVERHEAD := Vector3(0.15, 0.94, 0.02)
const OVER_HANDS := 0.06
const FLAILS := 13.0
# What every pose has unless it says otherwise: hips over their feet, soles flat and knees bending forward. See Lying.
const UNBENT := {"back": 0.0, "toes": [0.0, 0.0], "knees": [Lying.KNEES_FORWARD, Lying.KNEES_FORWARD]}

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
var _boots: Array[MeshInstance3D] = []
var _held := MeshInstance3D.new()
var _tool := MeshInstance3D.new()
# The flashlight in the left hand.
var _off := MeshInstance3D.new()
var _off_item := ""
# Off a hot plate in their hands, or null till there's been one.
var _steam: CPUParticles3D = null
var _face := MeshInstance3D.new()
var _sweat := MeshInstance3D.new()
var _look := {}
# The look's part of their face's name.
var _face_key := ""
# How many times they've been posed, for the tests.
var posed := 0
# The face last shown, so it's only looked up when it changes.
var _face_shown := ""
var _shoulders := Vector2.ZERO
var _arm_long := 0.0
var _hips := 0.0
# How much wider each part is than a regular build, how tall they are, and how much further apart that puts their feet.
var _wide: Dictionary = PersonLook.REGULAR
var _tall := 1.0
var _spread := 0.0
var _holding := ""
var _work := ""
# How far through a swing, from 0 to 1, and how long one takes.
var _swing := 0.0
var _pace := 0.4
# At a barbecue, what they're doing with the tongs, or null.
var _cooking: Cooking = null
# What they're doing at a bench, and for how much longer.
var _craft := ""
var _craft_left := 0.0
# As in Gait, and how many times a foot has landed.
var _phase := 0.0
var _landed := 0
var _walking := 0.0
var _speed := 0.0
# How much faster they're going than they were, and how far over they are in a turn.
var _push := 0.0
var _bank := 0.0
# Which way their feet, hips, shoulders and head are turned.
var _footing := Footing.new()
# Which way they're going, from where their hips face: x across, y ahead.
var _way := Vector2(0.0, 1.0)
# Since they started or stopped working, and since they last did anything at all.
var _since := 1.0
var _still_for := 0.0
var _was_idle := false
var _lies := -1.0
var _lying := 0.0
# How they lie down: "ground" and "bed" are as in Lying, and "fall" is knocked flat all at once.
var _lie_how := "ground"
# How high what they lie on is, kept while they get up off it.
var _lie_on := 0.0
# How high off the ground they're sitting, or less than 0.
var _sits := -1.0
# How far off the ground all of them is, over a friend's head or in the air. See Larks.
var high := 0.0
# Arms up, with a friend over their head, and kicking about over someone else's.
var lifts := false
var flails := false
# How much they stumble, from 0 to 1. See Unsteady.
var unsteady := 0.0
var _reaching := 0.0
var _time := randf() * 10.0
var manner := Manner.new()
# How they walk. Strangers each have their own.
var walk_style: WalkStyle = WalkStyle.PLAIN
# Seconds walking since they last stood a while, for a walk that's stiff at first.
var _walked_for := 0.0
var _stopped_for := 0.0
# Standing this long, they've loosened up for good or will be stiff again.
const STIFF_AGAIN_AFTER := 2.0
# Where a friend is who's near enough to look at, or null.
var friend: Variant = null
# Something they've glanced at, or null.
var _glance: Variant = null
# Whether a plate they sit down with is theirs to eat, as it is for a visitor. One of us only carries plates for others.
var eats := false
# As in Moves, with where each hand and foot is, and how much the left hand is on the tool.
var _pose := {}


# Their face key is counted while they're here, so FarFace.let_go keeps their faces.
func _enter_tree() -> void:
	FarFace.wore("", _face_key)


func _exit_tree() -> void:
	FarFace.wore(_face_key, "")


func _init() -> void:
	# Hidden until we know where they are.
	visible = false
	add_child(_body)
	_body.add_child(_chest)
	_chest.position.y = PersonLook.HIP
	for part in [_torso, _neck, _tool, _held, _off]:
		_chest.add_child(part)
	_neck.add_child(_head)
	for part in [_face, _sweat]:
		_head.add_child(part)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.extra_cull_margin = 0.2
	_torso.position.y = -PersonLook.HIP
	_head.position.z = 0.01
	for i in 2:
		_arms.append(Limb.new(_chest, 0.0, 0.0))
		_legs.append(Limb.new(_body, PersonLook.THIGH, PersonLook.SHIN))
		_boots.append(MeshInstance3D.new())
		_body.add_child(_boots[i])


func wear(look: Dictionary) -> void:
	look = Looks.filled(look)
	_look = look
	var was := _face_key
	_face_key = FarFace.key_of(look)
	if is_inside_tree():
		FarFace.wore(was, _face_key)
	_face_shown = ""
	var parts := PersonLook.body(look)
	_torso.mesh = parts.chest
	_head.mesh = parts.head
	_arm_long = parts.long.x + parts.long.y
	_neck.position.y = parts.neck
	_shoulders = parts.shoulders
	_hips = parts.hips
	_wide = parts.wide
	_tall = parts.tall
	_spread = _hips - Figure.LEGS_OUT[look.gender] * PersonLook.TRUNK.x
	# Everything in the body is measured at middle height, so where their feet go on the ground is measured at that height too.
	_body.scale = Vector3.ONE * _tall
	_torso.scale = Vector3(_wide.torso, 1.0, _wide.torso)
	for i in 2:
		_arms[i].resize(parts.long.x, parts.long.y)
		_arms[i].upper.mesh = parts.arms[0]
		_arms[i].lower.mesh = parts.arms[1]
		_legs[i].upper.mesh = parts.legs[i][0]
		_legs[i].lower.mesh = parts.legs[i][1]
		_arms[i].thick = _wide.limbs
		_legs[i].thick = _wide.limbs
		_boots[i].mesh = parts.legs[i][2]
	var palette := PersonLook.palette(look)
	for part: MeshInstance3D in [_torso, _head, _arms[0].upper, _arms[0].lower, _arms[1].upper, _arms[1].lower, _legs[0].upper, _legs[0].lower, _legs[1].upper, _legs[1].lower, _boots[0], _boots[1]]:
		for colour: String in palette:
			var paint: Color = palette[colour]
			part.set_instance_shader_parameter(colour, Vector3(paint.r, paint.g, paint.b))


# The map's y is z here. Facing is an angle on the map.
func stand_at(spot: Vector2, facing: float, seconds: float) -> void:
	var went := spot - Vector2(position.x, position.z) if visible else Vector2.ZERO
	var moved := went.length()
	var is_walking := seconds > 0.0 and moved / seconds > WALKING_FROM and _sits < 0.0 and high <= 0.0
	var hips := _footing.hips
	var to := PI / 2.0 - facing
	if not visible or seconds <= 0.0:
		_footing.put(to)
		hips = to
	elif _sits >= 0.0 or high > 0.0 or flails or _lies >= 0.0 or _lying > 0.0:
		_footing.turn_whole(to, seconds)
	elif is_walking:
		_footing.walk(to, atan2(went.x, went.y), _work != "", _is_lit(), seconds)
	else:
		_footing.stand(to, _work != "", _is_lit(), seconds)
	visible = true
	position = Vector3(spot.x, high, spot.y)
	var turned := _footing.hips - hips
	_body.rotation.y = _footing.hips
	# Turning the hips doesn't change where they're going.
	_way = _way.rotated(turned)
	_time += seconds
	var way := Basis(Vector3.UP, _body.rotation.y).inverse() * Vector3(went.x, 0.0, went.y)
	_walk(moved, turned, Vector2(way.x, way.z).normalized(), is_walking, seconds)
	_swing = fposmod(_swing + seconds / _pace, 1.0) if _work != "" else 0.0
	if _cooking != null:
		_cooking.step(seconds)
	if _craft_left > 0.0:
		_craft_left -= seconds
		if _craft_left <= 0.0 or is_walking:
			_craft_left = 0.0
			_start("")
	_reaching = maxf(_reaching - seconds, 0.0)
	var is_down := _lies >= 0.0
	_lying = move_toward(_lying, 1.0 if is_down else 0.0, seconds / (LIES_DOWN_IN if _lie_how == "fall" else Lying.takes(_lie_how, is_down)))
	_since += seconds
	var is_still := not is_walking and not _footing.is_stepping() and _work == "" and _reaching <= 0.0 and _lies < 0.0 and _lying == 0.0
	_still_for = _still_for + seconds if is_still else 0.0
	# Looking about at the barbecue, their face isn't on the work, and turning sausages is no strain.
	var is_looking_about := _cooking != null and _cooking.beat == "look"
	manner.step(seconds, "" if is_looking_about else _work, 0.0 if _cooking != null else _swing, is_still, _hands_have(), _lying == 1.0)
	_take_pose(seconds)


# Their arm swing now: less while they're stiff from the drive.
func _swing_now() -> float:
	return walk_style.swing * lerpf(1.0, WalkStyle.STIFF_SWING, walk_style.stiffness(_walked_for))


func _walk(moved: float, turned: float, way: Vector2, is_walking: bool, seconds: float) -> void:
	if seconds <= 0.0:
		return
	var now := moved / seconds if is_walking else 0.0
	var soon := 1.0 - exp(-CHANGES_SPEED * seconds)
	# The right foot's the first to go.
	if is_walking and _walking == 0.0:
		_speed = maxf(now * 0.5, Gait.STROLLS)
		_phase = Gait.down_for(walk_style.looked(_speed))
		_way = way
	elif is_walking:
		# Round by the angle, so even going straight back the other way they come round to it.
		_way = _way.rotated(angle_difference(_way.angle(), way.angle()) * soon)
	_push = now - _speed
	_speed = lerpf(_speed, now, soon)
	_bank = lerpf(_bank, clampf(-turned / seconds * now * BANKS, -BANKS_MOST, BANKS_MOST), soon)
	_walking = move_toward(_walking, 1.0 if is_walking else 0.0, seconds * GETS_GOING)
	if is_walking:
		_walked_for += seconds
		_stopped_for = 0.0
	else:
		_stopped_for += seconds
		if _stopped_for > STIFF_AGAIN_AFTER:
			_walked_for = 0.0
	var was := floori(_phase * 2.0)
	_phase += moved / Gait.long(walk_style.looked(_speed), _stride()) if is_walking else 0.0
	_landed += floori(_phase * 2.0) - was
	_phase = fposmod(_phase, 1.0)


# A long skirt takes shorter steps, so its two halves don't part like trousers.
const LONG_SKIRT_STRIDE := 0.65


# How long their steps are, going the way they are, and shorter while they're stiff from the drive.
func _stride() -> float:
	# Squared, so a little way off ahead, as on every turn, hardly shortens them.
	var back := maxf(-_way.y, 0.0)
	var stiff := lerpf(1.0, WalkStyle.STIFF_STRIDE, walk_style.stiffness(_walked_for))
	var skirt := LONG_SKIRT_STRIDE if _look.get("pants") == "long_skirt" else 1.0
	return walk_style.stride * stiff * skirt * minf(lerpf(1.0, SIDE_STEPS, _way.x * _way.x), lerpf(1.0, lerpf(BACK_STEPS, BACK_STEPS_QUICK, Gait.pace(_speed)), back * back))


# One of Moves.SWINGS, or "", over and over until it's "". Players only send those in Messages.WORK. pace is how long each
# swing takes.
func work(word: String, pace := 0.4) -> void:
	_pace = pace
	if _craft_left > 0.0 and word == "":
		return
	_craft_left = 0.0
	_start(word)


# At a barbecue with the tongs, turning the food now and then. seed is who they are, so every PC sees the same.
func cook(seed: int) -> void:
	work("tongs")
	_cooking = Cooking.new(seed)


# A moment at a bench, with a saw or a hammer. More of the same carries on.
func craft(word: String, seconds: float) -> void:
	_pace = CRAFT_PACE
	_craft_left = seconds
	_start(word)


func _start(word: String) -> void:
	if word != "tongs":
		_cooking = null
	if word != _work:
		_work = word
		_swing = 0.0
		_since = 0.0
		_show_tool()


# Their swing just landed, so it looks like it, whatever the connection's like.
func land() -> void:
	if _work != "":
		_swing = Moves.LANDS


# Bends down to put something there, or pick it up.
func reach_for() -> void:
	_reaching = REACHES_FOR


# What's in their hands, from Things.ITEMS, or "". Plates they carry go in both hands in front, and hide any goods; a tool
# stays in the right hand.
func carry(item: String, count := 1, plates := []) -> void:
	if not plates.is_empty() and not _is_tool(item):
		item = ""
	var is_new := item != _holding
	_holding = item
	if not plates.is_empty():
		# A hot dish shows when there's one, as the HUD's plates box does.
		var hot := plates.filter(func(dish): return Dishes.is_hot(dish))
		_held.mesh = PersonLook.handful(hot[0] if not hot.is_empty() else plates[0], plates.size())
	else:
		_held.mesh = PersonLook.handful(item, count) if item != "" and not _is_tool(item) else null
	_show_tool()
	# It comes up from beside them instead of out of nowhere.
	if is_new and item != "" and not _pose.is_empty():
		_pose.at = Vector3(-0.3, 0.42, -0.08)
		_pose.lift = -0.22


# The Off hand: {item, lit} or {} for nothing.
func hold_off(off: Dictionary) -> void:
	var item: String = off.get("item", "")
	var key := "%s %s" % [item, off.get("lit", false)]
	if key == _off_item:
		return
	_off_item = key
	_off.mesh = PersonLook.flashlight(off.lit) if item == "flashlight" else null


func _is_lit() -> bool:
	return _off_item == "flashlight true"


func off_hand_item() -> String:
	return "" if _off.mesh == null else _off_item.get_slice(" ", 0)


# Which way they face on the land, as an angle: their shoulders, and whatever they hold.
func aim() -> float:
	return wrapf(PI / 2.0 - _footing.shoulders, -PI, PI)


# On their back this high off the ground, or up again for less than 0. how is "ground", "bed" or "fall": see _lie_how.
# is_quiet is for getting in and out of bed, which has its own moves.
func lie(high: float, is_quiet := false, how := "ground") -> void:
	# Whoever's asleep as I arrive is lying down already.
	if high >= 0.0 and not visible:
		_lying = 1.0
	if high < 0.0 and _lies >= 0.0 and not is_quiet:
		manner.then("stretch")
	# Knocked flat, they stay that way until they're up again, even falling asleep there.
	if high >= 0.0 and not (_lie_how == "fall" and _lying > 0.0) or _lying == 0.0:
		_lie_how = how
	if high >= 0.0:
		_lie_on = high
	_lies = high


# How far over they are: 0 up, 1 flat.
func lying() -> float:
	return _lying


# On something this high, or up again for less than 0.
func sit(high: float) -> void:
	_sits = high


# The spots on them that Hiding looks for.
func spots() -> Array:
	return Hiding.spots_on(Vector2(position.x, position.z), _lies)


# Out of sight, they're only moved, not posed. Seen again, they walk on from there.
func move_unseen(spot: Vector2) -> void:
	position = Vector3(spot.x, 0.0, spot.y)
	visible = false


# A look at something, walking or standing, or back to where they're going with null.
func glance(spot: Variant) -> void:
	_glance = spot


# How many steps they've taken.
func steps() -> int:
	return _landed


# Where to write their name.
func above_head() -> Vector3:
	return position + Vector3.UP * (_lies + (0.9 if high > 0.0 else 0.5) if _lies >= 0.0 else (1.4 if _sits >= 0.0 else 1.55) * _tall)


static func _is_tool(item: String) -> bool:
	return Things.is_a_tool(item) or item == Things.HAMMER


# What they're using, whatever it's made of: what they hold a tool like, and how they swing it, go by this.
func _in_use() -> String:
	return _work if _work != "" else Things.kind_of(_holding) if _is_tool(_holding) else ""


# The tool that's seen in their hands. What they're doing only says which kind, so it's the one they hold if it's that kind.
func _seen_tool() -> String:
	return _holding if Things.kind_of(_holding) == _in_use() else _in_use()


# As in Idles.
func _hands_have() -> String:
	if _sits >= 0.0:
		return "seat"
	return "goods" if _held.mesh != null else "tool" if _in_use() != "" else ""


# Standing there putting something together, with whatever tool they had put away.
func _is_making() -> bool:
	return manner.is_making and _still_for > 0.15 and (_held.mesh == null or _sits >= 0.0) and not manner.is_spent


func _show_tool() -> void:
	var tool := _seen_tool()
	_tool.mesh = PersonLook.tool(tool) if tool != "" else null
	_held.visible = _work == ""


# Goes some of the way from how they are to how they should be.
func _take_pose(seconds: float) -> void:
	var wanted := _wanted_pose()
	wanted.merge(UNBENT)
	if not _pose.is_empty():
		_pose.merge(UNBENT)
	if _pose.is_empty() or seconds <= 0.0:
		_pose = wanted
	else:
		_pose = Moves.between(_pose, wanted, 1.0 - exp(-_settles() * seconds))
	_show_pose()


func _settles() -> float:
	# Into standing still at a barbecue at an easy pace, and back into the tongs the way a swing starts.
	if _cooking != null:
		return SETTLES if not _cooking.is_moving() else lerpf(SETTLES, SWINGS, smoothstep(0.0, GETS_SWINGING, _cooking.since))
	if _work != "":
		return lerpf(SETTLES, SWINGS, smoothstep(0.0, GETS_SWINGING, _since))
	var is_idle := manner.idle != "" or manner.is_spent or manner.is_thinking
	# However they were standing, they're quick to be off.
	if _still_for <= 0.0 or _lies >= 0.0:
		_was_idle = false
		return SETTLES
	_was_idle = _was_idle or is_idle
	return EASY if _was_idle else SETTLES


# Where a hand is with nothing to do. Measured like everything in Moves.
func _hanging(side: float) -> Vector3:
	return Vector3(side * (_shoulders.x + HANGS_OUT), HIP + _shoulders.y - _arm_long * HANGS, 0.03)


func _wanted_pose() -> Dictionary:
	# Lying down or getting up, as Lying has it.
	if _lie_how != "fall" and (_lies >= 0.0 or _lying > 0.0):
		var body := {"shoulders": _shoulders, "arm_long": _arm_long, "breath": manner.breath}
		return Lying.pose(_lie_how, _lying, _lie_on / _tall, body)
	if flails:
		return _flailing()
	# Whatever was in their hands is put away while they sleep.
	if _lies >= 0.0:
		return Moves.resting("").merged({"lift": 0.0, "grip": 0.0, "at": _hanging(-1.0), "left": _hanging(1.0), "feet": _feet_apart(), "elbows": [ELBOWS_HANGING, ELBOWS_HANGING]}).merged(HEAD_UP)
	if _sits >= 0.0:
		return _sitting_pose()
	var out := _cooking.pose() if _cooking != null else Moves.swinging(_work, _swing) if _work != "" else Moves.resting(_in_use())
	if _work == "":
		out.at = _hanging(-1.0) + (Vector3(-0.03, 0.1, 0.1) if _in_use() == "scythe" else Vector3.ZERO)
	var breath := sin(manner.breath) * (1.0 - _walking) * (1.0 + manner.puff)
	var elbows := ELBOWS if _work != "" or _held.mesh != null else ELBOWS_HANGING
	out.merge(HEAD_UP)
	if _cooking != null:
		out.nod += _cooking.head().x
		out.look += _cooking.head().y
	out.elbows = [elbows, elbows]
	out.lift = 0.0
	out.grip = 1.0 if _work in Moves.TWO_HANDED else 0.0
	out.feet = _feet_apart()
	if _work != "":
		out.feet[0] += Vector3(-0.04, 0.0, -0.13)
		out.feet[1] += Vector3(0.03, 0.0, 0.11)
	else:
		out.at += Vector3(0.0, breath * 0.008, 0.0)
	if not out.has("left"):
		out.left = _hanging(1.0) + Vector3.UP * breath * 0.008
	if _held.mesh != null and _work == "":
		var under := IN_HAND + Vector3(0.0, breath * 0.01, 0.0)
		out.at = under + UNDER * Vector3(-1.0, 1.0, 1.0)
		out.left = under + UNDER
		out.lean -= 0.06
	if lifts:
		out.at = Vector3(-OVERHEAD.x, HIP + _shoulders.y + _arm_long * OVERHEAD.y, OVERHEAD.z)
		out.left = out.at * Vector3(-1.0, 1.0, 1.0)
		out.lean = 0.0
		return out
	if _still_for > 0.0:
		_stand_about(out, breath)
	if _glance != null and _lies < 0.0 and manner.idle == "":
		out.look += _towards(_glance)
	if _reaching > 0.0:
		var down := sin(_reaching / REACHES_FOR * PI)
		out.lean += 0.5 * down
		out.drop += 0.14 * down
		out.left = out.left.lerp(Vector3(0.12, 0.5, 0.36), down)
		if _in_use() == "":
			out.at = out.at.lerp(Vector3(-0.12, 0.5, 0.36), down)
	return out


# Standing, their feet are under their hips, so a larger build stands with them further apart.
func _feet_apart(more := 0.0, ahead := 0.0) -> Array:
	var apart := FEET_APART + _spread + more
	return [Vector3(-apart, 0.0, ahead), Vector3(apart, 0.0, ahead)]


# On their back in the air, arms and legs going everywhere.
func _flailing() -> Dictionary:
	var out := Moves.resting("")
	var beat := _time * FLAILS
	out.merge(HEAD_UP)
	out.merge({"lift": 0.0, "grip": 0.0, "elbows": [ELBOWS_HANGING, ELBOWS_HANGING]}, true)
	out.nod = -0.25
	out.look = sin(beat * 0.5) * 0.5
	out.at = _hanging(-1.0) + Vector3(-0.16 + 0.1 * sin(beat), 0.3 + 0.16 * cos(beat), 0.16)
	out.left = _hanging(1.0) + Vector3(0.16 + 0.1 * cos(beat), 0.3 + 0.16 * sin(beat), 0.16)
	out.feet = _feet_apart(0.04)
	out.feet[0] += Vector3(0.0, 0.14 + 0.12 * sin(beat), 0.14 + 0.12 * sin(beat))
	out.feet[1] += Vector3(0.0, 0.14 - 0.12 * sin(beat), 0.14 - 0.12 * sin(beat))
	return out


# How high whoever's over their head is.
func lifts_to() -> float:
	return (HIP + _shoulders.y + _arm_long * OVERHEAD.y) * _tall - LYING_LOW + OVER_HANDS


# Hands on their knees and feet on the ground, with whatever they were holding put away.
func _sitting_pose() -> Dictionary:
	var out := Moves.resting("")
	var breath := sin(manner.breath)
	out.merge(HEAD_UP)
	out.merge({"lift": 0.0, "grip": 0.0}, true)
	out.drop = (PersonLook.HIP - _sits / _tall - SITS_OVER) / DROPS
	out.lean = -0.04 + breath * 0.01
	out.twist = 0.0
	out.feet = _feet_apart(0.02, SITS_OUT)
	out.at = ON_KNEE * Vector3(-1.0, 1.0, 1.0)
	out.left = ON_KNEE
	out.elbows = [ELBOWS_HANGING, ELBOWS_HANGING]
	if _still_for > 0.0:
		_stand_about(out, breath)
	if _has_food():
		_eat(out)
	return out


# Whether what's in their hands is a plate of something to eat.
func _has_food() -> bool:
	return eats and (Dishes.is_dish(_holding) or _holding == Traffic.GRILLED)


# Sitting with the plate on their lap, a hand either side, and now and then a slow bite.
func _eat(out: Dictionary) -> void:
	out.at = LAP_HANDS * Vector3(-1.0, 1.0, 1.0)
	out.left = LAP_HANDS
	var through := fposmod(_time, BITES_EVERY)
	if through < BITE_TAKES:
		var up := sin(through / BITE_TAKES * PI)
		var mouth := MOUTH + Vector3(0.0, HIP + _shoulders.y, 0.0)
		out.at = out.at.lerp(mouth, smoothstep(0.0, 1.0, up))
		out.nod += 0.12 * up


# What they do with themselves while they aren't going anywhere.
func _stand_about(out: Dictionary, breath: float) -> void:
	var hands := _hands_have()
	var is_woman: bool = _look.get("gender", "") == "female"
	if manner.is_spent and _sits >= 0.0:
		out.lean += 0.12 + breath * 0.03
	elif manner.is_spent:
		Idles.get_breath(out, hands, breath)
	elif manner.is_thinking:
		Idles.think(out, hands, _time, is_woman)
	elif _is_making():
		Idles.make(out, _time, is_woman)
	elif manner.idle != "":
		Idles.pose(out, manner.idle, manner.through, _time, is_woman)
	# Whoever's aiming a light looks where it points.
	elif friend != null and not _is_lit():
		var off := angle_difference(_footing.shoulders, PI / 2.0 - (friend - Vector2(position.x, position.z)).angle())
		if absf(off) < SEES_TO:
			out.look += clampf(off, -LOOKS_ROUND, LOOKS_ROUND)


# How far round the head goes to look at a spot, no further than it can.
func _towards(spot: Vector2) -> float:
	var off := angle_difference(_footing.shoulders, PI / 2.0 - (spot - Vector2(position.x, position.z)).angle())
	return clampf(off, -LOOKS_ROUND, LOOKS_ROUND)


# The walk goes on top of the pose, because that's only got to bit by bit and steps are too quick for it.
func _with_steps(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	out.hips = Vector3(0.0, out.lift if out.lift > 0.0 else 0.0, 0.0)
	out.hips.x = out.sway
	out.roll = -out.sway
	# Their feet stay where they were put while the hips turn over them.
	out.soles = range(2).map(func(i):
		var turn: float = _footing.feet[i] - _footing.hips
		var at: Vector3 = out.feet[i].rotated(Vector3.UP, turn)
		return {"x": at.x, "z": at.z, "y": at.y + _footing.lifted[i], "toes": out.toes[i], "turn": turn})
	if _walking > 0.0:
		_add_steps(out, smoothstep(0.0, 1.0, _walking))
	if unsteady > 0.0 and _work == "" and _lies < 0.0 and _sits < 0.0:
		Unsteady.sway(out, unsteady, _walking, _time)
	# Their eyes stay on what they're doing.
	if _lies < 0.0:
		out.nod -= out.lean * 0.55
		out.look -= out.twist * 0.75
	return out


func _add_steps(out: Dictionary, much: float) -> void:
	# Their feet land by how fast they really go, and everything else looks as their own walk does.
	var looked := walk_style.looked(_speed)
	var body := Gait.body(_phase, looked)
	# How far forwards they're going, from 1 to 0 for straight back. Nobody pushes off from well behind them, or leans on, going backwards.
	var forwards := clampf(_way.y + 1.0, 0.0, 1.0)
	var is_carrying: bool = (_held.mesh != null or lifts) and _work == ""
	for i in 2:
		# Each step goes the way they're going, and a foot only rolls heel to toe going forwards.
		var sole := Gait.foot(_phase + 0.5 * i, looked, _stride())
		var was: Dictionary = out.soles[i]
		var x := (lerpf(Gait.APART.x, Gait.APART.y, Gait.pace(looked)) + SIDE_APART * absf(_way.x) + _spread) * (-1.0 if i == 0 else 1.0)
		# Where a foot comes down is always a little in front of their middle, whichever way they go.
		var ahead := lerpf(Gait.AHEAD.x, Gait.AHEAD.y, Gait.pace(looked))
		# Where a foot goes on the ground, measured at their height, so a foot that's down stays put however tall they are.
		var at: Vector2 = (Vector2(x, ahead * forwards) + _way * (sole.z - ahead)) / _tall
		out.soles[i] = {"x": lerpf(was.x, at.x, much), "z": lerpf(was.z, at.y, much), "y": lerpf(was.y, sole.y * lerpf(BACK_LIFTS, 1.0, forwards), much), "toes": sole.toes * _way.y * much, "turn": was.turn * (1.0 - much)}
	out.hips += Vector3(body.left, body.up * walk_style.bounce, 0.0) * much
	out.roll += (body.roll + _bank) * much
	if _work != "":
		return
	out.lean += (body.lean * forwards + walk_style.lean + clampf(_push * LEANS_INTO, -LEANS_MOST, LEANS_MOST)) * much * (0.4 if is_carrying else 1.0)
	out.twist += body.twist * much * (0.3 if is_carrying else 1.0)
	if is_carrying:
		return
	if _in_use() != "scythe":
		out.at += Gait.hand(body.arm * _swing_now(), looked) * much * (WITH_TOOL if _in_use() != "" else 1.0)
	out.left += Gait.hand(-body.arm * _swing_now(), looked) * Vector3(-1.0, 1.0, 1.0) * much


func _show_pose() -> void:
	posed += 1
	var pose := _with_steps(_pose)
	var up := smoothstep(0.0, 1.0, _lying) if _lie_how == "fall" else 0.0
	var facing := _body.rotation.y
	_body.rotation = Vector3(-PI / 2.0 * up, facing, 0.0)
	# Their feet stay towards where they faced, with their middle where they stand.
	_body.position = (Vector3(0.0, maxf(_lies, 0.0) + LYING_LOW, 0.0) + Vector3(sin(facing), 0.0, cos(facing)) * HALF * _tall) * up
	if not _look.is_empty():
		var face := manner.face() + (" shut" if manner.is_blinking() else "")
		if face != _face_shown:
			_face_shown = face
			_face.mesh = FarFace.of(_look, PersonLook.HEAD, manner.face(), manner.is_blinking(), _face_key)
		var drop := manner.drop() if _lies < 0.0 else -1
		_sweat.mesh = FarFace.drop(PersonLook.HEAD, drop) if drop >= 0 else null
	_tool.visible = _lying == 0.0 and _sits < 0.0 and not _is_making()
	_held.visible = _lying == 0.0 and (_sits < 0.0 or _has_food()) and _work == ""
	var hips: Vector3 = pose.hips + Vector3(0.0, PersonLook.HIP - pose.drop * DROPS, pose.back)
	_chest.position = hips
	_chest.rotation = Vector3(pose.lean, pose.twist + _footing.shoulders - _footing.hips, pose.roll)
	_neck.rotation = Vector3(pose.nod, clampf(pose.look + _footing.head(), -NECK_TURNS, NECK_TURNS), pose.tilt - pose.roll * 0.7)
	# The chest's own spots are measured from the hips.
	var low := Vector3.DOWN * HIP
	var along: Vector3 = pose.along.normalized()
	var size: float = PersonLook.TOOLS.get(_in_use(), 1.0)
	var edge: Vector3 = (pose.edge - along * pose.edge.dot(along)).normalized()
	var right: Vector3 = pose.at + low
	var left: Vector3 = pose.left + low
	# A flashlight's held out in front, unless the arms are full.
	if _off.mesh != null and _held.mesh == null:
		left = left.lerp(HOLDS_OUT + low, 1.0 - pose.grip)
	# grip is how much both hands are on it.
	var butt: Vector3 = right - along * lerpf(pose.slide, Moves.BUTT, pose.grip) * size
	_tool.transform = Transform3D(Basis(along.cross(edge), along, edge).scaled(Vector3.ONE * size), butt)
	left = left.lerp(right, pose.grip)
	right = butt + along * pose.slide * size
	_held.position = LAP if _sits >= 0.0 else IN_HAND + low + Vector3.UP * minf(pose.lift, 0.0)
	# Held out in the left hand, pointing the way they face.
	_off.position = left + Vector3(0.0, -0.03, 0.04)
	_off.visible = _lying == 0.0 and _sits < 0.0
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_arms[i].reach(Vector3(side * _shoulders.x, _shoulders.y, 0.0), [right, left][i], pose.elbows[i] * Vector3(side, 1.0, 1.0))
		var sole: Dictionary = pose.soles[i]
		var ankle := Gait.ankle(sole)
		var ahead: float = ankle.y - sole.z
		var at := Vector3(sole.x + ahead * sin(sole.turn), ankle.x, sole.z + ahead * cos(sole.turn))
		var knee: Vector3 = pose.knees[i] * Vector3(side, 1.0, 1.0)
		_legs[i].reach(hips + Vector3(side * _hips, 0.0, 0.0), at, knee.rotated(Vector3.UP, sole.turn * KNEES_TURN))
		_boots[i].transform = Transform3D(Basis(Vector3.UP, sole.turn) * Basis(Vector3.RIGHT, -sole.toes) * Basis.from_scale(Vector3(_wide.boots, 1.0, _wide.boots)), at)


# Steam rising off a hot plate in their hands, or not. Made the first time it's wanted.
func steam(on: bool) -> void:
	if on and _steam == null:
		_steam = Sparks.steam(STEAM_WIDE)
		_steam.position = STEAM_AT
		_held.add_child(_steam)
	if _steam != null and _steam.emitting != on:
		_steam.emitting = on


func is_steaming() -> bool:
	return _steam != null and _steam.emitting
