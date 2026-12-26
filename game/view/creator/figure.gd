class_name Figure
extends Node3D

# Someone up close, for the character screen. PersonLook makes the people out on the land from the same parts: a man's or a woman's build in the same work clothes, about 1.75 tall.
# What they wear is a look from Looks. Nothing but the build depends on the gender. They can also pull a face and hold a pose,
# for conversations: see Moods.

const NAVY := Color("2e3a5c")
const SHINY := Color("d5dcd8")
# Hi-vis tape: as light as SHINY, and less than solid, so the dusk lamps make it shine. See shine() in block.gdshaderinc.
const TAPE := Color("d5dcd899")
# A wide-brim hat's brown felt.
const FELT := Color("7a5538")
const BELT := Color("5c3b2e")
const SOLE := Color("3a2a2c")
const BUCKLE := Color("e3c56a")
const CREAM := Color("f3ead8")
const STRAW := Color("ecca72")
const SANTA := Color("c93a34")
const BUCKET := Color("b9bba0")
const INK := Color("2b2233")
# How high the neck starts, and where the arms hang from: out, then up.
const BUILDS := {
	"male": {"neck": 1.455, "arm": Vector2(0.262, 1.385)},
	"female": {"neck": 1.375, "arm": Vector2(0.203, 1.31)},
}

const TOOLS := 0.95
const ELBOW := -0.3
const HAND := -0.56
# How long an arm is bent for either side of the elbow, so there's no gap.
const ELBOW_OVER := 0.03
# How high the hips, knees and ankles bend, and how far out the legs are.
const HIP := 0.84
const KNEE := 0.47
const ANKLE := 0.139
const KNEE_OVER := 0.03
const LEGS_OUT := {"male": 0.112, "female": 0.092}
# Pants down to the boots. The rest leave the legs bare below them.
const LONG_PANTS := ["jeans", "cargo", "track", "overalls", "chinos"]
# How much looser than jeans each is round the leg.
const LOOSE := {"cargo": 0.012, "track": 0.012}
# What's worn round the waist instead of a belt and buckle. Drawstrings go on the first two.
# A flannel's check: how far apart its bands are, how tall each is, and where round the body its lines go, from the front.
const CHECK := 0.09
const CHECK_BAND := 0.026
const CHECK_LINES := [0.34, -0.34, 0.98, -0.98, PI / 2.0, -PI / 2.0, 2.2, -2.2, 2.8, -2.8]
# Long hair, from the bottom up: a height on the head, and how wide it is there.
const LONG_HAIR := [[-0.32, 0.09], [-0.29, 0.11], [-0.2, 0.13], [-0.12, 0.142], [-0.05, 0.148], [0.12, 0.15], [0.2, 0.15], [0.25, 0.144], [0.295, 0.122]]
# Where the middle of hair hanging down the back is (z, from the head's middle) and how thick it is, at each height, for a
# man's back and a woman's. ring_at reads these as [height, z, thick]. The top's tucked under the hair on the crown, so there's no
# edge where it starts.
const HANGS := [[-0.34, -0.168, 0.026], [-0.2, -0.165, 0.028], [-0.12, -0.152, 0.03], [-0.05, -0.135, 0.04], [0.04, -0.12, 0.05], [0.12, -0.1, 0.06], [0.2, -0.078, 0.078], [0.25, -0.066, 0.084], [0.295, -0.05, 0.076]]
const HANGS_F := [[-0.34, -0.15, 0.026], [-0.2, -0.147, 0.028], [-0.12, -0.14, 0.03], [-0.05, -0.135, 0.04], [0.04, -0.12, 0.05], [0.12, -0.1, 0.06], [0.2, -0.078, 0.078], [0.25, -0.066, 0.084], [0.295, -0.05, 0.076]]
# Where long hair starts under a hat.
const UNDER_HAT := 0.2
# A lock of long hair in front of each ear, over the shoulder and down onto the chest, for a man's chest and a woman's.
const FRONT_STRAND := [[-0.25, 0.024, 0.03, 0, 0.11], [-0.16, 0.028, 0.038, 0, 0.11], [-0.08, 0.03, 0.05, 0, 0.06], [0.0, 0.027, 0.056, 0, 0.012], [0.2, 0.02, 0.068, 0, 0.0], [0.27, 0.01, 0.055, 0, 0.0]]
const FRONT_STRAND_F := [[-0.25, 0.024, 0.03, 0, 0.095], [-0.16, 0.028, 0.036, 0, 0.085], [-0.08, 0.03, 0.046, 0, 0.05], [0.0, 0.027, 0.056, 0, 0.012], [0.2, 0.02, 0.068, 0, 0.0], [0.27, 0.01, 0.055, 0, 0.0]]
# A long sleeve's shape down the arm, from the cuff up.
const SLEEVE := [[-0.48, 0.054, 0.06], [-0.34, 0.064, 0.07], [-0.2, 0.066, 0.074], [-0.07, 0.07, 0.078], [0.0, 0.058, 0.066]]
const WAISTBANDS := ["track", "boardies", "overalls", "skirt", "long_skirt"]
const LID := 0.1
const MOUTH_DARK := Color("5a2430")
const TEETH := Color("fbf5ea")
const BLINKS_EVERY := Vector2(1.8, 5.0)
const BLINK_SECONDS := 0.11
const CHEWS_EVERY := 0.13
const SETTLES := 11.0

# From the waist to the neck.
const TORSO := {
	"male": [[0.95, 0.184, 0.118], [1.08, 0.188, 0.122], [1.24, 0.22, 0.138], [1.36, 0.248, 0.13], [1.4, 0.255, 0.118], [1.42, 0.225, 0.108], [1.46, 0.12, 0.08]],
	"female": [[0.905, 0.149, 0.106], [1.0, 0.134, 0.096], [1.12, 0.163, 0.118, 0, 0.004], [1.19, 0.174, 0.132, 0, 0.014], [1.28, 0.184, 0.112, 0, 0.002], [1.326, 0.202, 0.098], [1.34, 0.172, 0.094], [1.38, 0.098, 0.074]],
}

# One of Moods.ALL. Nothing changes until wear() or feel().
var mood := Moods.PLAIN
# Their mouth goes while they are.
var is_talking := false

var _parts := {}
var _time := 0.0
var _look := {}
# Holding a pose, with arms that bend. Otherwise they just hang.
var _is_posed := false
var _arms: Array[Limb] = []
# {mood: its heads}, from pull().
var _pulled := {}
# {face: mesh}, for the mood they're in: "", "talks" and "blinks".
var _heads := {}
var _face := ""
var _until_blink := 2.0
# Where each hand is now, the right first, and how the head's held.
var _hands := [Moods.REST, Moods.REST]
var _held := Vector3.ZERO
# Goes from 1 to 0 as a new feeling lands.
var _hop := 0.0
var _tool := MeshInstance3D.new()


func _init() -> void:
	for part in ["body", "head", "left", "right"]:
		_parts[part] = MeshInstance3D.new()
		add_child(_parts[part])
	# The one on the left of the picture is their right.
	_parts.left.add_child(_tool)


func wear(look: Dictionary) -> void:
	look = Looks.filled(look)
	_look = look
	# Height is the whole figure, so the head and arms stay where they join.
	scale = Vector3.ONE * PersonLook.tall_of(look)
	var limbs: float = PersonLook.wide_of(look).limbs
	_pulled.clear()
	var build: Dictionary = BUILDS[look.gender]
	if _parts.body.visible:
		_parts.body.mesh = _body(look)
	if _parts.head.visible:
		_heads = {"": head(look, mood)}
		_face = ""
		_parts.head.mesh = _heads[""]
	_parts.head.position = Vector3(0.0, build.neck + 0.055, 0.015)
	var arm: Mesh = _arm(look) if _parts.left.visible else null
	for side in [["left", -1.0], ["right", 1.0]]:
		_parts[side[0]].mesh = arm
		_parts[side[0]].position = Vector3(side[1] * build.arm.x * limbs, build.arm.y, 0.0)
		_parts[side[0]].scale = Vector3(limbs, 1.0, limbs)
	for limb in _arms:
		limb.thick = limbs
	if _is_posed:
		_dress_arms()


# Only the face, and how their head's held, for someone with their hands full. It changes behind a blink.
func pull(wanted: String) -> void:
	if wanted == mood and _heads.has("blinks") or _is_posed:
		return
	mood = wanted
	if not _pulled.has(mood):
		_pulled[mood] = {"": head(_look, mood), "blinks": head(_look, mood, "blinks")}
	_heads = _pulled[mood]
	_until_blink = 0.0


# From now on they pose. is_sudden is for the first one, and for pictures.
func feel(wanted: String, is_sudden := false) -> void:
	if not _is_posed:
		_is_posed = true
		_parts.left.visible = false
		_parts.right.visible = false
		for i in 2:
			var long: float = 1.0 if _look.gender == "male" else 0.93
			_arms.append(Limb.new(self, -ELBOW * long, (ELBOW - HAND) * long))
			_arms[i].thick = PersonLook.wide_of(_look).limbs
		_dress_arms()
	if wanted != mood:
		_hop = 1.0
	mood = wanted
	_heads = {"": head(_look, mood), "talks": head(_look, mood, "talks"), "blinks": head(_look, mood, "blinks")}
	_show_face("")
	if is_sudden:
		_hop = 0.0
		_hands = [_target("right"), _target("left")]
		_held = Moods.ALL[mood].head
		_pose(0.0)


# What's in their right hand, from PersonLook.tool, or "".
func carry(what: String) -> void:
	_tool.mesh = PersonLook.tool(what) if what != "" else null
	_tool.material_override = cloth()
	if what == "":
		return
	# The way it's carried about on the land.
	var long: float = 1.0 if _look.gender == "male" else 0.93
	var how := Moves.resting(Things.kind_of(what))
	var along: Vector3 = how.along.normalized()
	var edge: Vector3 = (how.edge - along * how.edge.dot(along)).normalized()
	_tool.transform = Transform3D(Basis(along.cross(edge), along, edge).scaled(Vector3.ONE * TOOLS), Vector3(0.0, HAND * long, 0.0) - along * how.slide * TOOLS)


func _dress_arms() -> void:
	for limb in _arms:
		limb.upper.mesh = _arm(_look, "upper")
		limb.lower.mesh = _arm(_look, "lower")


func _show_face(face: String) -> void:
	_face = face
	_parts.head.mesh = _heads[face]


# For the little pictures on the buttons: "head", "top", "pants" or "boots".
func show_only(part: String) -> void:
	set_process(false)
	_parts.head.visible = part == "head"
	_parts.body.visible = part != "head"
	for side in [["left", -1.0], ["right", 1.0]]:
		_parts[side[0]].visible = part == "top"
		_parts[side[0]].rotation.z = side[1] * 0.2


# Breathing, and looking about a little.
func _process(delta: float) -> void:
	_time += delta
	if _is_posed:
		_step_face(delta)
		_pose(delta)
		return
	if _heads.has("blinks"):
		_step_face(delta)
		_held = _held.lerp(Moods.ALL[mood].head, 1.0 - exp(-SETTLES * 0.5 * delta))
	var breath := sin(_time * 1.9)
	_parts.body.scale = Vector3(1.0, 1.0 + breath * 0.004, 1.0 + breath * 0.012)
	_parts.head.rotation = _held + Vector3(breath * 0.012, sin(_time * 0.6) * 0.07, 0.0)
	for side in [["left", -1.0], ["right", 1.0]]:
		_parts[side[0]].rotation = Vector3(-0.06 + breath * 0.02, 0.0, side[1] * (0.13 + breath * 0.012))


func _step_face(delta: float) -> void:
	_until_blink -= delta
	if _until_blink < -BLINK_SECONDS:
		_until_blink = randf_range(BLINKS_EVERY.x, BLINKS_EVERY.y)
	var wanted := "blinks" if _until_blink < 0.0 else "talks" if is_talking and fmod(_time, CHEWS_EVERY * 2.0) < CHEWS_EVERY else ""
	if wanted != _face:
		_show_face(wanted)


func _target(side: String) -> Vector3:
	var out: Vector3 = Moods.ALL[mood][side]
	var build: Dictionary = BUILDS[_look.gender]
	var man: Dictionary = BUILDS.male
	# Narrower shoulders, and everything that much lower. Wider ones for a larger build.
	return Vector3(out.x * lerpf(1.0, build.arm.x / man.arm.x, 0.6) * PersonLook.wide_of(_look).limbs, out.y + build.arm.y - man.arm.y, out.z)


# Goes some of the way to how they should be, so one feeling runs into the next.
func _pose(delta: float) -> void:
	var how: Dictionary = Moods.ALL[mood]
	var moves: String = how.get("moves", "")
	var share := 1.0 if delta == 0.0 else 1.0 - exp(-SETTLES * delta)
	var breath := sin(_time * (1.3 if moves == "sigh" else 1.9))
	_hop = move_toward(_hop, 0.0, delta * 4.5)
	var up := sin(_hop * PI) * 0.035 + breath * 0.004
	var head_at: Vector3 = how.head
	var wanted := [_target("right"), _target("left")]
	match moves:
		"wave":
			wanted[0] += Vector3(sin(_time * 8.0) * 0.07, absf(cos(_time * 8.0)) * 0.012, 0.0)
		"shake":
			up += absf(sin(_time * 11.0)) * 0.016
			head_at.x += sin(_time * 11.0) * 0.035
		"sigh":
			head_at.x += breath * 0.03
		"shrug":
			var high := maxf(sin(_time * 1.7), 0.0) * 0.05
			wanted = wanted.map(func(hand): return hand + Vector3.UP * high)
	if is_talking:
		head_at += Vector3(sin(_time * 7.0) * 0.022, sin(_time * 2.3) * 0.05, 0.0)
	_held = _held.lerp(head_at, share)
	var build: Dictionary = BUILDS[_look.gender]
	_parts.body.position.y = up
	_parts.body.scale = Vector3(1.0, 1.0 + breath * 0.004, 1.0 + breath * 0.012)
	_parts.head.position = Vector3(0.0, build.neck + 0.055 + up * 1.2, 0.015)
	_parts.head.rotation = _held + Vector3(breath * 0.012, sin(_time * 0.6) * 0.05, 0.0)
	var elbows: Vector3 = how.get("elbows", Vector3(0.6, 0.0, -1.0))
	for i in 2:
		_hands[i] = _hands[i].lerp(wanted[i], share)
		# Their right is on our left.
		var side := -1.0 if i == 0 else 1.0
		var across := Vector3(side, 1.0, 1.0)
		var bend := elbows if how[["right", "left"][i]] != Moods.REST else Vector3(0.6, 0.0, -1.0)
		_arms[i].reach(Vector3(side * build.arm.x * PersonLook.wide_of(_look).limbs, build.arm.y + up, 0.0), _hands[i] * across + Vector3.UP * up, bend * across)


static func cloth() -> ShaderMaterial:
	return Blocks.keep("figure", func():
		var out := ShaderMaterial.new()
		out.shader = preload("res://view/creator/figure.gdshader")
		return out)


# A larger build has each piece made wider about its own middle: the trunk, the legs and the boots, as Person does with them.
static func _body(look: Dictionary) -> Mesh:
	var wide := PersonLook.wide_of(look)
	var blocks := trunk(look)
	blocks.widen(0, Vector3.ZERO, wide.torso)
	for side in [-1.0, 1.0]:
		var foot := Vector3(side * LEGS_OUT[look.gender] * wide.limbs, 0.0, 0.0)
		# The boots come first, so how many corners they are says where the leg starts.
		var boots := Blocks.new()
		_leg(boots, look, side, "boot", foot)
		var from := blocks.size()
		_leg(blocks, look, side, "", foot)
		blocks.widen(from, foot, wide.boots, from + boots.size())
		blocks.widen(from + boots.size(), foot, wide.limbs)
	return blocks.mesh(cloth())


# From the hips to the neck.
static func trunk(look: Dictionary) -> Blocks:
	var blocks := Blocks.new()
	_hips(blocks, look)
	_torso(blocks, look)
	return blocks


# Part of one leg, for someone who walks: the "thigh" from the hip, the "shin" from the knee or the "boot" from the ankle.
static func leg(look: Dictionary, side: float, half: String) -> Blocks:
	var blocks := Blocks.new()
	_leg(blocks, look, side, half, Vector3.DOWN * {"thigh": HIP, "shin": KNEE, "boot": ANKLE}[half])
	return blocks


static func _leg(blocks: Blocks, look: Dictionary, side: float, half: String, foot: Vector3) -> void:
	var color: Color = PlainLook.pants(look)
	var skin: Color = PlainLook.skin(look)
	var is_man: bool = look.gender == "male"
	var thick := 1.0 if is_man else 0.9
	var loose: float = LOOSE.get(look.pants, 0.0)
	var ends: Vector2 = {"": Vector2(0.0, 1.0), "thigh": Vector2(KNEE - KNEE_OVER, 1.0), "shin": Vector2(0.0, KNEE + KNEE_OVER), "boot": Vector2.ZERO}[half]
	var add := _add_part.bind(blocks, ends, foot)
	if half in ["", "boot"]:
		_shoe(blocks, look, foot)
	if half == "boot":
		return
	if not look.pants in LONG_PANTS:
		# Bare legs, from the shoe up to under whatever's worn.
		add.call([[0.2, 0.054 * thick, 0.062 * thick, 0, -0.008], [0.36, 0.066 * thick, 0.08 * thick, 0, -0.014], [0.47, 0.06 * thick, 0.066 * thick], [0.6, 0.08 * thick, 0.09 * thick], [0.76, 0.09 * thick, 0.1 * thick]], skin)
	match look.pants:
		"shorts":
			add.call([[0.52, 0.101 * thick, 0.112 * thick], [0.555, 0.101 * thick, 0.112 * thick]], color.darkened(0.2))
			add.call([[0.555, 0.098 * thick, 0.11 * thick], [0.82, 0.1, 0.12, -side * 0.004]], color)
			return
		"stubbies":
			# Short work shorts, well above the knee.
			add.call([[0.645, 0.1 * thick, 0.112 * thick, side * 0.004], [0.67, 0.1 * thick, 0.112 * thick, side * 0.004]], color.darkened(0.2))
			add.call([[0.67, 0.097 * thick, 0.11 * thick, side * 0.003], [0.82, 0.1, 0.12, -side * 0.004]], color)
			return
		"boardies":
			# Loose to just below the knee, with a pale band round the hem and a stripe down the outside.
			add.call([[0.45, 0.106 * thick, 0.116 * thick], [0.52, 0.106 * thick, 0.116 * thick]], color.lightened(0.3))
			add.call([[0.52, 0.104 * thick, 0.115 * thick], [0.66, 0.104 * thick, 0.116 * thick], [0.82, 0.104, 0.122, -side * 0.004]], color)
			add.call([[0.452, 0.008, 0.03, side * (0.104 * thick - 0.005)], [0.66, 0.008, 0.03, side * (0.104 * thick - 0.005)], [0.8, 0.008, 0.03, side * 0.099]], CREAM)
			return
		"skirt", "long_skirt":
			# Half a skirt on each leg, flaring out and over to meet the other half, so it moves with the legs and lies on the lap
			# when they sit.
			var hem := 0.5 if look.pants == "skirt" else 0.2
			var rows := [[0.84, 0.104, 0.124, -side * 0.006], [0.7, 0.115, 0.13, -side * 0.02], [0.5, 0.13, 0.14, -side * 0.034]]
			if hem < 0.5:
				rows.append([0.2, 0.15, 0.155, -side * 0.05])
			rows.reverse()
			rows[0] = rows[0].duplicate()
			add.call([[hem, rows[0][1] + 0.003, rows[0][2] + 0.003, rows[0][3]], [hem + 0.03, rows[0][1] + 0.002, rows[0][2] + 0.002, rows[0][3]]], color.darkened(0.22))
			rows[0][0] = hem + 0.03
			add.call(rows, color)
			return
	if look.pants in ["jeans", "overalls"]:
		add.call([[0.19, 0.078, 0.088, 0, -0.01], [0.225, 0.08, 0.09, 0, -0.01]], color.lightened(0.4))
	else:
		add.call([[0.185, 0.074 + loose, 0.084 + loose, 0, -0.01], [0.23, 0.074 + loose, 0.084 + loose, 0, -0.01]], color.darkened(0.25))
	var leg: Array = [[0.2, 0.074 + loose, 0.084 + loose, 0, -0.005], [0.48, 0.082 + loose, 0.09 + loose], [0.84, 0.1, 0.118, -side * 0.006]]
	if not is_man:
		leg = [[0.2, 0.064 + loose, 0.074 + loose, 0, -0.005], [0.36, 0.07 + loose, 0.084 + loose, 0, -0.008], [0.48, 0.068 + loose, 0.078 + loose], [0.8, 0.1, 0.12, side * 0.002]]
	add.call(leg, color)
	match look.pants:
		"cargo" when half in ["", "thigh"]:
			var out := 0.1 * thick + 0.008
			blocks.box(foot + Vector3(side * out, 0.53, 0.005), Vector3(0.035, 0.15, 0.125), color.lightened(0.1))
			blocks.box(foot + Vector3(side * (out + 0.004), 0.595, 0.005), Vector3(0.04, 0.04, 0.135), color.darkened(0.25))
		"track":
			# A stripe down the outside of each leg, lying on it all the way.
			var rows := []
			for at in [0.23, 0.36, 0.48, 0.66, leg.back()[0]]:
				var ring := ring_at(leg, at)
				rows.append([at, 0.008, 0.03, side * (ring[1] - 0.003) + ring[3], ring[4]])
			add.call(rows, CREAM)
		"chinos":
			# A pressed crease down the front of each leg.
			var rows := []
			for at in [0.23, 0.36, 0.48, 0.66, leg.back()[0] - 0.04]:
				var ring := ring_at(leg, at)
				rows.append([at, 0.006, 0.01, ring[3], ring[4] + ring[2] - 0.006])
			add.call(rows, color.lightened(0.04))


# Boots, sneakers with socks, or thongs on bare feet, from the ground up.
static func _shoe(blocks: Blocks, look: Dictionary, foot: Vector3) -> void:
	var color := PlainLook.shoes(look)
	var thick := 1.0 if look.gender == "male" else 0.9
	match look.get("shoes", "boots"):
		"sneakers":
			blocks.loft([[0.0, 0.074, 0.142, 0, 0.035], [0.032, 0.076, 0.144, 0, 0.035]], CREAM, foot)
			blocks.loft([[0.032, 0.07, 0.134, 0, 0.035], [0.07, 0.066, 0.122, 0, 0.03], [0.1, 0.06, 0.082, 0, -0.004], [0.12, 0.058, 0.07, 0, -0.008]], color, foot)
			# Laces down the front, and a pale stripe along each side.
			blocks.box(foot + Vector3(0.0, 0.085, 0.085), Vector3(0.05, 0.016, 0.08), color.lightened(0.35) if color.get_luminance() < 0.6 else color.darkened(0.3), Basis(Vector3.RIGHT, 0.35))
			blocks.loft([[0.045, 0.072, 0.06, 0, 0.0], [0.065, 0.069, 0.06, 0, 0.0]], CREAM if color.get_luminance() < 0.6 else color.darkened(0.25), foot)
			blocks.loft([[0.1, 0.056 * thick, 0.064 * thick, 0, -0.008], [0.24, 0.06 * thick, 0.07 * thick, 0, -0.009]], CREAM, foot)
		"thongs":
			blocks.loft([[0.0, 0.07, 0.142, 0, 0.03], [0.022, 0.072, 0.144, 0, 0.03]], color, foot)
			blocks.loft([[0.022, 0.05, 0.11, 0, 0.035], [0.05, 0.052, 0.1, 0, 0.028], [0.09, 0.05, 0.07, 0, 0.0], [0.21, 0.054 * thick, 0.062 * thick, 0, -0.008]], PlainLook.skin(look), foot)
			# The strap, from between the toes back to either side.
			for side in [-1.0, 1.0]:
				blocks.box(foot + Vector3(side * 0.03, 0.05, 0.085), Vector3(0.022, 0.022, 0.09), color.darkened(0.25), Basis(Vector3.UP, -side * 0.6))
		_:
			blocks.loft([[0.0, 0.078, 0.145, 0, 0.035], [0.035, 0.08, 0.147, 0, 0.035]], SOLE, foot)
			blocks.loft([[0.035, 0.072, 0.135, 0, 0.035], [0.085, 0.07, 0.125, 0, 0.03], [0.125, 0.068, 0.085, 0, -0.01], [0.21, 0.07, 0.08, 0, -0.01]], color, foot)
			# Work socks, which only show above the boot under shorts or a skirt.
			# Inside even the slimmest pants, but over a bare leg.
			blocks.loft([[0.2, 0.064 * thick, 0.074 * thick, 0, -0.009], [0.27, 0.066 * thick, 0.076 * thick, 0, -0.01]], CREAM, foot)


static func _add_part(rings: Array, color: Color, blocks: Blocks, ends: Vector2, at: Vector3) -> void:
	var from := maxf(rings[0][0], ends.x)
	var to := minf(rings.back()[0], ends.y)
	if to - from > 0.002:
		blocks.loft(_part(rings, from, to), color, at)


static func _hips(blocks: Blocks, look: Dictionary) -> void:
	var color: Color = PlainLook.pants(look)
	var is_man: bool = look.gender == "male"
	if is_man:
		blocks.loft([[0.78, 0.19, 0.122], [0.88, 0.188, 0.12], [0.93, 0.182, 0.115]], color)
	else:
		blocks.loft([[0.74, 0.192, 0.126], [0.82, 0.192, 0.126], [0.9, 0.16, 0.11]], color)
	var belt := 0.935 if is_man else 0.893
	var around := [[belt - 0.02, 0.189, 0.122], [belt + 0.02, 0.189, 0.122]] if is_man else [[belt - 0.018, 0.164, 0.117], [belt + 0.019, 0.154, 0.11]]
	if look.pants in WAISTBANDS:
		blocks.loft(around, color.darkened(0.15))
		if look.pants in ["track", "boardies"]:
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.014, belt - 0.03, 0.124), Vector3(0.01, 0.07, 0.014), CREAM)
	else:
		blocks.loft(around, BELT)
		blocks.box(Vector3(0.0, belt, 0.122 if is_man else 0.116), Vector3(0.06, 0.044, 0.02), BUCKLE)


static func _torso(blocks: Blocks, look: Dictionary) -> void:
	var shirt: Color = PlainLook.shirt(look)
	var skin: Color = PlainLook.skin(look)
	var is_man: bool = look.gender == "male"
	var rings: Array = TORSO[look.gender]
	var neck: float = BUILDS[look.gender].neck
	var chest := 1.25 if is_man else 1.17
	var wide := 0.066 if is_man else 0.05
	blocks.loft([[neck - 0.05, wide, wide], [neck + 0.1, wide * 0.94, wide * 0.94]], skin)
	match look.top:
		"singlet":
			# Bare shoulders, with a strap over each.
			var edge := chest + 0.085
			blocks.loft(_part(rings, rings[0][0], edge), shirt)
			blocks.loft(_part(rings, edge, rings.back()[0]), skin)
			# A scooped neck, stepped down to its lowest in the middle.
			_down_front(blocks, rings, 0.0, edge - 0.035, edge + 0.004, 0.13 if is_man else 0.1, skin, 0.006)
			_down_front(blocks, rings, 0.0, edge - 0.06, edge + 0.004, 0.075 if is_man else 0.058, skin, 0.006)
			for side in [-1.0, 1.0]:
				_strap(blocks, rings, side * (0.098 if is_man else 0.076), edge - 0.01, 0.04 if is_man else 0.034, shirt)
			blocks.loft([ring_at(rings, chest - 0.2, 0.004), ring_at(rings, chest - 0.17, 0.004)], shirt.darkened(0.3))
		"hivis":
			var split := chest - 0.06
			blocks.loft(_part(rings, rings[0][0], split), NAVY)
			blocks.loft(_part(rings, split, rings.back()[0]), shirt)
			for at in [chest - 0.205, chest - 0.1]:
				blocks.loft([ring_at(rings, at, 0.005), ring_at(rings, at + 0.042, 0.005)], TAPE)
			for side in [-1.0, 1.0]:
				_strap(blocks, rings, side * (0.12 if is_man else 0.092), chest - 0.06, 0.036, TAPE)
		"hivis_polo":
			# Hi-vis on top, navy below, and one band of tape across.
			var split := chest - 0.12
			blocks.loft(_part(rings, rings[0][0], split), NAVY)
			blocks.loft(_part(rings, split, rings.back()[0]), shirt)
			blocks.loft([ring_at(rings, chest - 0.06, 0.005), ring_at(rings, chest - 0.018, 0.005)], TAPE)
		_:
			blocks.loft(rings, shirt)
	match look.top:
		"work", "flannel", "hivis", "button", "longsleeve":
			# A collar standing round the neck, with its points lying on the chest.
			var collar := shirt.darkened(0.2)
			blocks.loft([[neck - 0.04, wide + 0.034, wide + 0.03, 0, -0.004], [neck + 0.008, wide + 0.022, wide + 0.02, 0, -0.008]], collar)
			# The open neck, narrowing down to the top button, and a thin point either side of it that never meet.
			for step in [[0.09, 0.03], [0.058, 0.055], [0.026, 0.075]]:
				_down_front(blocks, rings, 0.0, neck - step[1], neck + 0.004, step[0], skin, 0.003)
			for side in [-1.0, 1.0]:
				var at := neck - 0.035
				blocks.box(Vector3(side * 0.055, at, _front(rings, at) + 0.005), Vector3(0.02, 0.07, 0.014), collar, Basis(Vector3.BACK, -side * 0.5))
		"tee":
			blocks.loft([[neck - 0.02, wide + 0.022, wide + 0.02], [neck + 0.012, wide + 0.012, wide + 0.012]], shirt.darkened(0.36))
			blocks.loft([ring_at(rings, chest - 0.03, 0.004), ring_at(rings, chest + 0.035, 0.004)], CREAM)
		"hoodie":
			blocks.loft([[neck - 0.045, 0.14 if is_man else 0.115, 0.1, 0, -0.03], [neck + 0.02, 0.125 if is_man else 0.105, 0.105, 0, -0.04], [neck + 0.05, 0.1 if is_man else 0.088, 0.07, 0, -0.07]], shirt.darkened(0.25))
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.035, chest + 0.06, _front(rings, chest + 0.06)), Vector3(0.013, 0.12, 0.02), CREAM)
			blocks.box(Vector3(0.0, chest - 0.2, _front(rings, chest - 0.2) - 0.002), Vector3(0.2 if is_man else 0.17, 0.1, 0.03), shirt.darkened(0.25))
			blocks.loft([ring_at(rings, rings[0][0] - 0.01, 0.012), ring_at(rings, rings[0][0] + 0.035, 0.01)], shirt.darkened(0.25))
	match look.top:
		"polo", "hivis_polo":
			# A soft collar lying flat, and a short placket with two buttons.
			var collar := shirt.darkened(0.2 if look.top == "hivis_polo" else 0.15)
			blocks.loft([[neck - 0.035, wide + 0.036, wide + 0.032], [neck + 0.0, wide + 0.026, wide + 0.024]], collar)
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.04, neck - 0.03, 0.074), Vector3(0.06, 0.03, 0.03), collar, Basis(Vector3.BACK, side * 0.35))
			_down_front(blocks, rings, 0.0, chest + 0.03, neck - 0.04, 0.028, shirt.darkened(0.1) if look.top == "hivis_polo" else collar)
			for i in 2:
				var at := chest + 0.05 + i * 0.045
				blocks.box(Vector3(0.0, at, _front(rings, at) + 0.004), Vector3(0.012, 0.012, 0.012), CREAM)
		"cardigan":
			# Hanging open over a cream top, buttoned down one edge, with a ribbed hem.
			# The opening runs right up to the neck, and on over the top of the shoulders to meet it, so it shows from above.
			var top: float = rings.back()[0]
			var cap: float = rings.back()[2] + rings.back()[4] if rings.back().size() > 4 else rings.back()[2]
			_down_front(blocks, rings, 0.0, rings[0][0] + 0.03, top, 0.07, CREAM)
			blocks.box(Vector3(0.0, top + 0.002, (wide + cap) / 2.0), Vector3(0.07, 0.012, cap - wide + 0.012), CREAM)
			for side in [-1.0, 1.0]:
				_down_front(blocks, rings, side * 0.043, rings[0][0] + 0.03, top, 0.016, shirt.darkened(0.25), 0.007)
				blocks.box(Vector3(side * 0.043, top + 0.004, (wide + cap) / 2.0 + 0.002), Vector3(0.016, 0.012, cap - wide + 0.016), shirt.darkened(0.25))
			for i in 4:
				var at: float = rings[0][0] + 0.08 + i * 0.075
				blocks.box(Vector3(-0.043, at, _front(rings, at) + 0.008), Vector3(0.016, 0.016, 0.012), CREAM.darkened(0.3))
			blocks.loft([ring_at(rings, rings[0][0] - 0.005, 0.008), ring_at(rings, rings[0][0] + 0.03, 0.008)], shirt.darkened(0.25))
		"button":
			# A placket from the hem to the collar, with a button every so often, and no pocket.
			_down_front(blocks, rings, 0.0, rings[0][0] + 0.01, neck - 0.075, 0.032, shirt.lightened(0.1))
			for i in 5:
				var at: float = rings[0][0] + 0.06 + i * 0.075
				blocks.box(Vector3(0.0, at, _front(rings, at) + 0.006), Vector3(0.013, 0.013, 0.012), CREAM)
		"longsleeve":
			# Two pockets with flaps buttoned down.
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.09, chest - 0.01, _front(rings, chest - 0.01) - 0.004), Vector3(0.072, 0.08, 0.016), shirt.darkened(0.22))
				blocks.box(Vector3(side * 0.09, chest + 0.04, _front(rings, chest + 0.04) - 0.001), Vector3(0.078, 0.026, 0.02), shirt.darkened(0.4))
				blocks.box(Vector3(side * 0.09, chest + 0.03, _front(rings, chest + 0.03) + 0.01), Vector3(0.012, 0.012, 0.01), CREAM)
	if look.top == "flannel":
		# A check: dark bands round the body, each with a thin pale line above it, crossed by dark lines that go all the way
		# round. The sleeves' bands are at the same heights. See checks().
		var dark := shirt.darkened(0.4)
		for at: float in checks(look):
			blocks.loft([ring_at(rings, at, 0.003), ring_at(rings, at + CHECK_BAND, 0.003)], dark)
			blocks.loft([ring_at(rings, at + CHECK_BAND + 0.022, 0.002), ring_at(rings, at + CHECK_BAND + 0.036, 0.002)], shirt.lightened(0.2))
		var top: float = rings[-2][0] - 0.01
		for around: float in CHECK_LINES:
			var rows := []
			for at in [rings[0][0] + 0.005] + rings.map(func(ring): return ring[0]).filter(func(high): return high > rings[0][0] + 0.006 and high < top) + [top]:
				var ring := ring_at(rings, at, 0.002)
				rows.append([at, CHECK_BAND / 2.0, CHECK_BAND / 2.0, sin(around) * ring[1], ring[4] + cos(around) * ring[2]])
			blocks.loft(rows, dark)
	if look.top in ["work", "flannel", "longsleeve"]:
		for i in 3:
			var at := chest + 0.06 - i * 0.085
			blocks.box(Vector3(0.0, at, _front(rings, at)), Vector3(0.018, 0.018, 0.02), shirt.darkened(0.6))
	if look.top == "work":
		blocks.box(Vector3(0.095, chest, _front(rings, chest) - 0.004), Vector3(0.078, 0.075, 0.016), shirt.darkened(0.3))
		blocks.box(Vector3(0.095, chest + 0.05, _front(rings, chest + 0.05) - 0.002), Vector3(0.07, 0.026, 0.022), CREAM)
	if look.pants == "overalls":
		var color: Color = PlainLook.pants(look)
		var half := 0.115 if is_man else 0.095
		var top := chest + 0.04
		for face in [1.0, -1.0]:
			var rows := []
			for at in [rings[0][0] - 0.02, chest - 0.16, chest - 0.06, top]:
				var ring := ring_at(rings, at, 0.012)
				rows.append([at, half, 0.02, 0, ring[4] + face * (ring[2] - 0.016)])
			blocks.loft(rows, color)
		for side in [-1.0, 1.0]:
			_strap(blocks, rings, side * (half - 0.022), top - 0.02, 0.034, color.darkened(0.12), 0.012)
			blocks.box(Vector3(side * (half - 0.022), top - 0.015, _front(rings, top) + 0.014), Vector3(0.03, 0.03, 0.02), BUCKLE)
		blocks.box(Vector3(0.0, chest - 0.05, _front(rings, chest - 0.05) + 0.016), Vector3(0.1, 0.075, 0.014), color.darkened(0.2))


# The heights of a flannel's bands, from just above the hem to the shoulders, for the body and the sleeves alike.
static func checks(look: Dictionary) -> Array:
	var rings: Array = TORSO[look.gender]
	var out := []
	var at: float = rings[0][0] + 0.035
	while at + CHECK_BAND < rings[-2][0] - 0.01:
		out.append(at)
		at += CHECK
	return out


# The body's shape at this height, a little bigger all round.
static func ring_at(rings: Array, high: float, more := 0.0) -> Array:
	var full := func(ring: Array) -> Array: return ring + [0.0, 0.0].slice(ring.size() - 3)
	var above := 1
	while above < rings.size() - 1 and rings[above][0] < high:
		above += 1
	var low: Array = full.call(rings[above - 1])
	var top: Array = full.call(rings[above])
	var share := clampf((high - low[0]) / (top[0] - low[0]), 0.0, 1.0)
	return [high, lerpf(low[1], top[1], share) + more, lerpf(low[2], top[2], share) + more, lerpf(low[3], top[3], share), lerpf(low[4], top[4], share)]


static func _part(rings: Array, from: float, to: float) -> Array:
	return [ring_at(rings, from)] + rings.filter(func(ring): return ring[0] > from + 0.001 and ring[0] < to - 0.001) + [ring_at(rings, to)]


# How far forward the chest is at this height.
static func _front(rings: Array, high: float) -> float:
	var ring := ring_at(rings, high)
	return ring[2] + ring[4]


# A strip down the front only, from one height up to another.
static func _down_front(blocks: Blocks, rings: Array, x: float, from: float, to: float, wide: float, color: Color, out := 0.004) -> void:
	var rows := []
	for at in [from] + rings.map(func(ring): return ring[0]).filter(func(high): return high > from + 0.001 and high < to - 0.001) + [to]:
		var ring := ring_at(rings, at, out)
		rows.append([at, wide / 2.0, 0.012, x, ring[4] + ring[2] - 0.01])
	blocks.loft(rows, color)


# A strip up the front, over the shoulder and down the back.
static func _strap(blocks: Blocks, rings: Array, x: float, from: float, wide: float, color: Color, out := 0.004) -> void:
	# It climbs to where the shoulder's top is under its inner edge, and crosses over on top of it, so it shows from above.
	var top := _top_at(rings, absf(x) - wide / 2.0)
	for face in [1.0, -1.0]:
		var rows := []
		for at in [from] + rings.map(func(ring): return ring[0]).filter(func(high): return high > from + 0.001 and high < top - 0.001) + [top]:
			var ring := ring_at(rings, at, out)
			rows.append([at, wide / 2.0, 0.012, x, ring[4] + face * (ring[2] - 0.01)])
		blocks.loft(rows, color)
	var peak := ring_at(rings, top, out)
	blocks.box(Vector3(x, top + 0.002, peak[4]), Vector3(wide, 0.012, (peak[2] + 0.002) * 2.0), color)


# How high the body's top surface is this far out from the middle: the last ring's flat top, or down the slope beyond it.
static func _top_at(rings: Array, across: float) -> float:
	if rings.back()[1] >= across:
		return rings.back()[0]
	for i in range(rings.size() - 1, 0, -1):
		var high: Array = rings[i]
		var low: Array = rings[i - 1]
		if low[1] >= across:
			return lerpf(low[0], high[0], (low[1] - across) / (low[1] - high[1]))
	return rings[0][0]


# The whole of one, or only the "upper" or the "lower" half, which hangs from its own joint.
static func _arm(look: Dictionary, half := "") -> Mesh:
	return arm(look, half).mesh(cloth())


static func arm(look: Dictionary, half := "") -> Blocks:
	var blocks := Blocks.new()
	var elbow := ELBOW * (1.0 if look.gender == "male" else 0.93)
	var add := _add_to_arm.bind(blocks, half, elbow)
	var shirt: Color = PlainLook.shirt(look)
	var skin: Color = PlainLook.skin(look)
	var thick := 1.0 if look.gender == "male" else 0.76
	var long := 1.0 if look.gender == "male" else 0.93
	var ring := func(y: float, wide: float, deep: float) -> Array: return [y * long, wide * thick, deep * thick]
	add.call([ring.call(-0.62, 0.032, 0.046), ring.call(-0.55, 0.04, 0.056), ring.call(-0.49, 0.036, 0.042)], skin)
	# The flannel's sleeves are the same as its body, so the check lines up.
	var sleeve := shirt if look.top == "flannel" else shirt.darkened(0.14)
	var trim := shirt.darkened(0.36)
	var is_short: bool = look.top in ["work", "tee", "singlet", "polo", "hivis_polo"]
	if is_short:
		add.call([ring.call(-0.5, 0.04, 0.044), ring.call(-0.34, 0.054, 0.058), ring.call(-0.2, 0.056, 0.06)], skin)
	if look.top == "singlet":
		# The same skin as the shoulders it meets.
		add.call([ring.call(-0.21, 0.056, 0.06), ring.call(-0.07, 0.064, 0.07), ring.call(-0.04, 0.062, 0.068), ring.call(-0.012, 0.052, 0.058), ring.call(0.005, 0.038, 0.044), ring.call(0.015, 0.015, 0.018)], skin)
		return blocks
	if is_short:
		add.call([ring.call(-0.25, 0.07, 0.078), ring.call(-0.21, 0.07, 0.078)], NAVY if look.top == "hivis_polo" else trim)
	else:
		var cuff := NAVY if look.top == "hivis" else trim
		add.call([ring.call(-0.52, 0.05, 0.056), ring.call(-0.47, 0.052, 0.058)], cuff)
		add.call([ring.call(-0.48, 0.054, 0.06), ring.call(-0.34, 0.064, 0.07), ring.call(-0.2, 0.066, 0.074)], NAVY if look.top == "hivis" else sleeve)
		if look.top == "hivis":
			add.call([ring.call(-0.35, 0.068, 0.074), ring.call(-0.3, 0.069, 0.076)], TAPE)
	# The cap stays under the shoulder's line, so it never sticks up above it.
	add.call([ring.call(-0.21, 0.066, 0.074), ring.call(-0.07, 0.07, 0.078), ring.call(-0.04, 0.068, 0.076), ring.call(-0.012, 0.056, 0.064), ring.call(0.005, 0.04, 0.046), ring.call(0.015, 0.016, 0.02)], sleeve)
	if look.top == "flannel":
		# The body's bands at the same heights, and lines down the front, back and both sides.
		var dark := shirt.darkened(0.4)
		var root: float = BUILDS[look.gender].arm.y
		var reach := func(y: float, more: float) -> Array:
			var r := ring_at(SLEEVE, y, more)
			return ring.call(y, r[1], r[2])
		for at: float in checks(look):
			var y := (at - root) / long
			if y > -0.46 and y < -0.07:
				add.call([reach.call(y, 0.004), reach.call(y + CHECK_BAND / long, 0.004)], dark)
				add.call([reach.call(y + (CHECK_BAND + 0.022) / long, 0.003), reach.call(y + (CHECK_BAND + 0.036) / long, 0.003)], shirt.lightened(0.2))
		for around in [0.0, PI / 2.0, PI, -PI / 2.0]:
			var rows := []
			for y in [-0.46, -0.34, -0.2, -0.07]:
				var r: Array = reach.call(y, 0.002)
				rows.append([r[0], CHECK_BAND / 2.0, CHECK_BAND / 2.0, sin(around) * r[1], cos(around) * r[2]])
			add.call(rows, dark)
	return blocks


static func _add_to_arm(rings: Array, color: Color, blocks: Blocks, half: String, elbow: float) -> void:
	if half == "":
		blocks.loft(rings, color)
		return
	var from: float = rings[0][0] if half == "lower" else maxf(rings[0][0], elbow - ELBOW_OVER)
	var to: float = rings.back()[0] if half == "upper" else minf(rings.back()[0], elbow + ELBOW_OVER)
	if to - from > 0.002:
		blocks.loft(_part(rings, from, to), color, Vector3.ZERO if half == "upper" else Vector3.DOWN * elbow)


# From the chin at 0 up to about 0.3.
# is_now is "talks" or "blinks", which change the mouth or the eyes for a moment.
static func head(look: Dictionary, mood := Moods.PLAIN, is_now := "") -> Mesh:
	return face(look, mood, is_now).mesh(cloth())


# is_far_off leaves out what FarFace draws.
static func face(look: Dictionary, mood := Moods.PLAIN, is_now := "", is_far_off := false) -> Blocks:
	var blocks := Blocks.new()
	var skin: Color = PlainLook.skin(look)
	var hair: Color = PlainLook.hair(look)
	var is_man: bool = look.gender == "male"
	if is_man:
		blocks.loft([[0.0, 0.078, 0.07, 0, 0.034], [0.035, 0.114, 0.11, 0, 0.016], [0.11, 0.13, 0.134], [0.21, 0.134, 0.14], [0.27, 0.12, 0.128], [0.3, 0.08, 0.09]], skin)
	else:
		blocks.loft([[0.0, 0.048, 0.055, 0, 0.044], [0.035, 0.088, 0.1, 0, 0.02], [0.105, 0.124, 0.13, 0, 0.002], [0.21, 0.13, 0.137], [0.27, 0.117, 0.126], [0.3, 0.078, 0.088]], skin)
	for side in [-1.0, 1.0]:
		blocks.loft([[0.1, 0.014, 0.024], [0.165, 0.018, 0.034]], skin.darkened(0.08), Vector3(side * 0.137, 0.0, -0.005))
		if not is_far_off:
			_eye(blocks, side, look, mood, is_now == "blinks")
	if not is_far_off:
		look = Looks.filled(look)
		var nose := (1.0 if is_man else 0.78) * (1.45 if look.nose == "broad" else 1.0)
		var low := 0.07 if look.nose == "long" else 0.092
		blocks.loft([[low, 0.022 * nose, 0.022, 0, 0.142], [low + 0.023, 0.02 * nose, 0.02, 0, 0.142], [0.16, 0.011 * nose, 0.01, 0, 0.138]], skin.darkened(0.07))
		_mouth(blocks, look, "talks" if is_now == "talks" else Moods.ALL[mood].mouth)
		_glasses(blocks, look)
	_beard(blocks, look.beard, hair, skin)
	_hair(blocks, look.hair, hair, look.hat != "none", is_man)
	_hat(blocks, look.hat, PlainLook.shirt(look), is_far_off)
	return blocks


static func _eye(blocks: Blocks, side: float, look: Dictionary, mood: String, is_blinking: bool) -> void:
	var how: Dictionary = Moods.ALL[mood]
	var skin: Color = PlainLook.skin(look)
	var hair := PlainLook.hair(look).darkened(0.2)
	var is_man: bool = look.gender == "male"
	var eye := Vector3(side * 0.054, 0.148, 0.134)
	var eyes: String = how.eyes
	var high := (0.036 if is_man else 0.042) + (0.008 if look.get("eyes") == "round" else 0.0)
	var gaze: Vector2 = how.get("gaze", Vector2.ZERO)
	if eyes == "wide":
		high += 0.018
		eye.y += 0.004
	if is_blinking and eyes != "shut_up":
		blocks.box(eye - Vector3(0.0, 0.008, 0.0), Vector3(0.052, 0.01, 0.016), INK)
	elif eyes == "shut_up":
		# Two short strokes that meet at the top.
		for half in [-1.0, 1.0]:
			blocks.box(eye + Vector3(half * 0.014, -0.002, 0.004), Vector3(0.034, 0.013, 0.016), INK, Basis(Vector3.BACK, -half * 0.55))
	else:
		blocks.box(eye, Vector3(0.05, high, 0.014), TEETH)
		blocks.box(eye + Vector3(-side * 0.004 + gaze.x, -0.002 + gaze.y, 0.006), Vector3(0.026 if eyes != "wide" else 0.022, high if gaze.y == 0.0 and eyes != "wide" else high * 0.62, 0.01), INK)
		if eyes in ["half", "narrow"]:
			var shut := high * (0.52 if eyes == "half" else 0.34)
			blocks.box(eye + Vector3(0.0, (high - shut) / 2.0 + 0.002, 0.008), Vector3(0.056, shut + 0.004, 0.016), skin.darkened(LID))
		elif look.get("eyes") == "hooded":
			# A lid resting over the top of the eye.
			var lid := high * 0.3
			blocks.box(eye + Vector3(0.0, (high - lid) / 2.0 + 0.002, 0.008), Vector3(0.056, lid + 0.004, 0.016), skin.darkened(LID * 0.8))
		if not is_man:
			var lash := 0.024 if not eyes in ["half", "narrow"] else 0.006 if eyes == "half" else 0.012
			blocks.box(eye + Vector3(side * 0.003, lash + (0.009 if eyes == "wide" else 0.0), 0.004), Vector3(0.058, 0.011, 0.022), INK)
			blocks.box(eye + Vector3(side * 0.031, lash - 0.008, 0.0), Vector3(0.012, 0.014, 0.014), INK)
	# One of them can go up more than the other.
	var up: float = how.brows.x + (how.get("lifts", 0.0) if side < 0.0 else 0.0)
	if is_man:
		blocks.box(eye + Vector3(0.0, 0.042 + up, 0.002), Vector3(0.062, 0.018, 0.02), hair, Basis(Vector3.BACK, side * (how.brows.y - 0.1)))
	else:
		blocks.box(eye + Vector3(side * 0.004, 0.056 + up, 0.0), Vector3(0.05, 0.011, 0.018), hair, Basis(Vector3.BACK, side * (how.brows.y - 0.2)))


static func _mouth(blocks: Blocks, look: Dictionary, mouth: String) -> void:
	var is_man: bool = look.gender == "male"
	var lips: Color = PlainLook.skin(look).lerp(Color("a3473f"), 0.45 if is_man else 0.65)
	if look.beard == "full":
		lips = Color("a3564a")
	var z := (0.124 if is_man else 0.119) + (0.012 if look.beard == "full" else 0.003 if look.beard == "stubble" else 0.0)
	var at := Vector3(0.0, 0.056, z)
	var full: float = (0.013 if is_man else 0.018) * {"plain": 1.0, "full": 1.5, "thin": 0.6}[look.get("mouth", "plain")]
	# Full lips are a deeper red, and thin ones nearer the skin.
	if look.get("mouth") == "full":
		lips = lips.lerp(Color("8f3a34"), 0.3)
	elif look.get("mouth") == "thin":
		lips = lips.lerp(PlainLook.skin(look), 0.35)
	var corner := func(side: float, across: float, up: float) -> void:
		blocks.box(at + Vector3(side * across, up, -0.002), Vector3(0.018, 0.012, 0.018), lips.darkened(0.12))
	match mouth:
		"plain":
			var wide := 0.05 if is_man else 0.044
			blocks.box(at, Vector3(wide, full, 0.02), lips)
			for side in [-1.0, 1.0]:
				blocks.box(at + Vector3(side * wide * 0.6, 0.009, -0.002), Vector3(0.014, 0.012, 0.018), lips.darkened(0.12))
		"smile":
			blocks.box(at + Vector3(0.0, -0.004, 0.0), Vector3(0.056, full, 0.02), lips)
			for side in [-1.0, 1.0]:
				corner.call(side, 0.036, 0.008)
				corner.call(side, 0.045, 0.018)
		"grin":
			blocks.box(at + Vector3(0.0, -0.008, 0.0), Vector3(0.088, 0.044, 0.016), MOUTH_DARK)
			blocks.box(at + Vector3(0.0, 0.008, 0.002), Vector3(0.078, 0.013, 0.018), TEETH)
			blocks.box(at + Vector3(0.0, -0.023, 0.002), Vector3(0.042, 0.012, 0.018), Color("c9605c"))
			for side in [-1.0, 1.0]:
				corner.call(side, 0.048, 0.014)
		"oh":
			blocks.box(at + Vector3(0.0, -0.004, 0.0), Vector3(0.046, 0.054, 0.018), lips)
			blocks.box(at + Vector3(0.0, -0.004, 0.003), Vector3(0.028, 0.036, 0.018), MOUTH_DARK)
		"talks":
			blocks.box(at + Vector3(0.0, -0.003, 0.0), Vector3(0.058, 0.032, 0.018), lips)
			blocks.box(at + Vector3(0.0, -0.003, 0.003), Vector3(0.042, 0.018, 0.018), MOUTH_DARK)
		"frown":
			blocks.box(at + Vector3(0.0, 0.004, 0.0), Vector3(0.05, full, 0.02), lips)
			for side in [-1.0, 1.0]:
				corner.call(side, 0.033, -0.006)
				corner.call(side, 0.041, -0.015)
		"grit":
			blocks.box(at, Vector3(0.082, 0.034, 0.016), MOUTH_DARK)
			blocks.box(at + Vector3(0.0, 0.0, 0.002), Vector3(0.07, 0.02, 0.018), TEETH)
			for x in [-0.018, 0.0, 0.018]:
				blocks.box(at + Vector3(x, 0.0, 0.004), Vector3(0.004, 0.02, 0.018), MOUTH_DARK.lerp(TEETH, 0.4))
		"aside":
			blocks.box(at + Vector3(-0.018, 0.002, 0.0), Vector3(0.036, full, 0.02), lips)
			corner.call(-1.0, 0.04, 0.007)
		"smirk":
			blocks.box(at + Vector3(0.004, 0.0, 0.0), Vector3(0.052, full, 0.02), lips)
			corner.call(1.0, 0.036, 0.01)
			corner.call(1.0, 0.045, 0.021)
		"wobble":
			for i in 4:
				blocks.box(at + Vector3(-0.03 + i * 0.02, 0.006 * (1 if i % 2 == 0 else -1), 0.0), Vector3(0.022, 0.012, 0.02), lips)
		"flat":
			blocks.box(at + Vector3(0.0, 0.0, 0.0), Vector3(0.058, 0.011, 0.02), lips)


# Plain glasses are thin frames, with a bridge and arms back to the ears. Sunnies are dark lenses.
static func _glasses(blocks: Blocks, look: Dictionary) -> void:
	if not look.glasses in ["plain", "sunnies"]:
		return
	var color: Color = FarFace.FRAME if look.glasses == "plain" else FarFace.LENS.darkened(0.3)
	for side in [-1.0, 1.0]:
		var at := Vector3(side * 0.054, 0.15, 0.152)
		if look.glasses == "sunnies":
			blocks.box(at, Vector3(0.07, 0.054, 0.01), FarFace.LENS)
			blocks.box(at + Vector3(-0.018, 0.012, 0.004), Vector3(0.014, 0.01, 0.006), FarFace.GLINT)
			blocks.box(at + Vector3(0.0, 0.029, 0.0), Vector3(0.074, 0.008, 0.012), color)
		else:
			for edge in [-1.0, 1.0]:
				blocks.box(at + Vector3(0.0, edge * 0.029, 0.0), Vector3(0.074, 0.008, 0.008), color)
				blocks.box(at + Vector3(edge * 0.035, 0.0, 0.0), Vector3(0.008, 0.066, 0.008), color)
		# A hinge from the frame's edge back to the arm, so the arm doesn't float beside the face.
		blocks.box(Vector3(side * 0.1145, 0.165, 0.149), Vector3(0.055, 0.008, 0.008), color)
		blocks.box(Vector3(side * 0.138, 0.165, 0.09), Vector3(0.008, 0.008, 0.12), color)
	blocks.box(Vector3(0.0, 0.16, 0.154), Vector3(0.036, 0.008, 0.008), color)


static func _beard(blocks: Blocks, beard: String, hair: Color, skin: Color) -> void:
	var color := skin.lerp(hair, 0.38) if beard == "stubble" else hair
	if beard in ["stubble", "full"]:
		var more := 0.0 if beard == "stubble" else 0.01
		blocks.loft([[-0.006 - more * 2.6, 0.072, 0.068, 0, 0.036 + more], [0.034, 0.118 + more * 0.4, 0.112 + more, 0, 0.016], [0.05, 0.121 + more * 0.4, 0.115 + more, 0, 0.011]], color)
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(side * 0.112, 0.085, 0.045), Vector3(0.048 + more, 0.1, 0.1), color)
	if beard in ["mustache", "full"]:
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(side * 0.027, 0.079, 0.141), Vector3(0.058, 0.023, 0.026), hair, Basis(Vector3.BACK, -side * 0.22))


# Under a hat only what hangs below it shows.
static func _hair(blocks: Blocks, hair: String, color: Color, under_hat: bool, is_man := true) -> void:
	if hair == "none":
		return
	if hair == "buzz":
		blocks.loft([[0.12, 0.137, 0.09, 0, -0.054], [0.2, 0.14, 0.126, 0, -0.018], [0.215, 0.14, 0.128, 0, -0.016]], color)
		if not under_hat:
			blocks.loft([[0.215, 0.14, 0.143, 0, -0.001], [0.272, 0.128, 0.134], [0.308, 0.084, 0.094]], color)
		return
	if hair == "thinning":
		# Only a low band round the back and sides is left, hat or no hat.
		blocks.loft([[0.095, 0.131, 0.072, 0, -0.072], [0.155, 0.145, 0.1, 0, -0.05], [0.2, 0.145, 0.108, 0, -0.044]], color)
		return
	if hair == "short_curly":
		# Small curls close to the head, two rows of them, and a close cap on top.
		for row in (1 if under_hat else 2):
			for i in 10:
				var around := PI * 0.95 + PI * 1.1 * i / 9.0
				blocks.lump(Vector3(cos(around) * 0.134, 0.16 + row * 0.068, sin(around) * 0.128 - 0.014), Vector3(0.07, 0.07, 0.07), color.lightened(0.07 * ((i + row) % 2)), 6)
		if not under_hat:
			blocks.loft([[0.24, 0.142, 0.142, 0, -0.006], [0.29, 0.128, 0.13], [0.318, 0.088, 0.094]], color)
			for i in 6:
				var around := TAU * i / 6.0
				blocks.lump(Vector3(cos(around) * 0.075, 0.302, sin(around) * 0.08), Vector3(0.07, 0.055, 0.07), color.lightened(0.07 * (i % 2)), 6)
		return
	if hair == "curly":
		for i in 9:
			var around := PI * 0.97 + PI * 1.06 * i / 8.0
			for row in (1 if under_hat else 2):
				blocks.lump(Vector3(cos(around) * 0.14, 0.15 + row * 0.085, sin(around) * 0.135 - 0.01), Vector3(0.095, 0.1, 0.095), color.lightened(0.07 * ((i + row) % 2)), 6)
		if not under_hat:
			for i in 8:
				var around := TAU * i / 8.0
				blocks.lump(Vector3(cos(around) * 0.1, 0.292, sin(around) * 0.105), Vector3(0.115, 0.1, 0.115), color.lightened(0.07 * (i % 2)), 6)
			blocks.lump(Vector3(0.0, 0.325, 0.0), Vector3(0.17, 0.1, 0.17), color, 7)
		return
	if hair == "bob":
		_bob(blocks, color, under_hat)
		return
	var low := 0.1 if hair in ["short", "mullet"] else 0.07
	blocks.loft([[low, 0.132, 0.075, 0, -0.074], [low + 0.07, 0.147, 0.105, 0, -0.048], [0.23, 0.138 if under_hat else 0.148, 0.112 if under_hat else 0.122, 0, -0.03]], color)
	if not under_hat:
		blocks.loft([[0.228, 0.148, 0.146, 0, -0.004], [0.285, 0.138, 0.14, 0, -0.002], [0.328, 0.096, 0.1, 0, -0.006]], color)
		if hair == "pigtails":
			# Parted down the middle, with the fringe to either side.
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(side * 0.06, 0.24, 0.128), Vector3(0.11, 0.044, 0.032), color.lightened(0.07), Basis(Vector3.BACK, side * 0.22))
		else:
			# A parting, with the fringe swept to one side.
			blocks.box(Vector3(0.02, 0.238, 0.131), Vector3(0.2, 0.046, 0.032), color.lightened(0.07), Basis(Vector3.BACK, 0.17))
	match hair:
		"shoulder":
			# Straight, down to the shoulders, a little fuller at the ends.
			blocks.loft([[-0.075, 0.15, 0.05, 0, -0.12], [-0.05, 0.156, 0.056, 0, -0.118], [0.06, 0.152, 0.068, 0, -0.105], [0.16, 0.15, 0.078, 0, -0.08], [0.2, 0.15, 0.078, 0, -0.078]]
				+ ([] if under_hat else [[0.25, 0.144, 0.084, 0, -0.066], [0.295, 0.122, 0.076, 0, -0.05]]), color)
			for side in [-1.0, 1.0]:
				blocks.loft([[-0.07, 0.026, 0.046, 0, -0.026], [-0.04, 0.024, 0.05, 0, -0.018], [0.08, 0.02, 0.06, 0, -0.01], [0.2, 0.02, 0.068], [0.27, 0.01, 0.055, -side * 0.023]], color.lightened(0.05), Vector3(side * 0.142, 0.0, 0.0))
		"wavy":
			# Long, in waves: strands side by side down the back, swinging from side to side together, over a darker layer.
			_down_back(blocks, is_man, color.darkened(0.12), under_hat, 0.008)
			for i in 7:
				_wave(blocks, (i - 3) / 3.0, LONG_HAIR[0][0] - 0.02 * (i % 2), is_man, color.lightened(0.07 * (i % 2)), under_hat)
			_front_strands(blocks, is_man, color, under_hat, 0.008)
		"plait":
			# One plait down the back from the crown, its twists side to side, tied off at the end.
			var top := 0.12 if under_hat else 0.2
			blocks.lump(Vector3(0.0, top, -0.15), Vector3(0.1, 0.09, 0.07), color, 6)
			var i := 0
			var y := top - 0.04
			while y > -0.2:
				blocks.lump(Vector3(0.012 * (1 if i % 2 == 0 else -1), y, -0.16 - (top - y) * 0.02), Vector3(0.082 - (top - y) * 0.05, 0.062, 0.056), color.lightened(0.07 * (i % 2)), 6)
				y -= 0.038
				i += 1
			blocks.lump(Vector3(0.0, y + 0.01, -0.16 - (top - y) * 0.02), Vector3(0.03, 0.022, 0.03), Color("c4432b"), 6)
			blocks.lump(Vector3(0.0, y - 0.02, -0.16 - (top - y) * 0.02), Vector3(0.036, 0.05, 0.03), color, 6)
		"pigtails":
			# Two bunches, tied low behind the ears.
			for side in [-1.0, 1.0]:
				var tie := Vector3(side * 0.13, 0.1, -0.09)
				blocks.lump(tie, Vector3(0.04, 0.04, 0.04), Color("c4432b"), 6)
				blocks.loft([[-0.1, 0.018, 0.02, side * 0.03, 0.0], [0.0, 0.04, 0.04, side * 0.022, 0.0], [0.07, 0.042, 0.044, side * 0.01, 0.0], [0.1, 0.03, 0.032]], color, tie + Vector3.DOWN * 0.1)
		"mullet":
			# Short on top and at the sides, long at the back.
			blocks.loft([[-0.07, 0.066, 0.028, 0, -0.14], [-0.04, 0.076, 0.034, 0, -0.137], [0.06, 0.085, 0.046, 0, -0.125], [0.14, 0.096, 0.056, 0, -0.105]], color)
		"ponytail":
			blocks.loft([[0.2, 0.034, 0.034, 0, -0.17], [0.235, 0.034, 0.034, 0, -0.17]], Color("c4432b"))
			blocks.loft([[-0.14, 0.018, 0.02, 0, -0.205], [-0.04, 0.046, 0.044, 0, -0.215], [0.12, 0.054, 0.05, 0, -0.215], [0.24, 0.036, 0.034, 0, -0.18]], color)
		"long":
			# Straight, down past the shoulder blades, lying on the back, and over each shoulder onto the chest.
			_down_back(blocks, is_man, color, under_hat)
			_front_strands(blocks, is_man, color, under_hat)
		"bun":
			if under_hat:
				blocks.lump(Vector3(0.0, 0.07, -0.17), Vector3(0.13, 0.12, 0.12), color.lightened(0.06), 8)
			else:
				blocks.lump(Vector3(0.0, 0.345, -0.07), Vector3(0.16, 0.14, 0.16), color.lightened(0.06), 8)


# Hair hanging down the back from the crown, or from under a hat. Below the neck it lies on the back.
static func _down_back(blocks: Blocks, is_man: bool, color: Color, under_hat: bool, closer := 0.0) -> void:
	var out := []
	for row in LONG_HAIR.filter(func(row): return row[0] <= UNDER_HAT or not under_hat):
		var back := _back_at(row[0], is_man)
		out.append([row[0], row[1], back[1], 0, back[0] + closer])
	blocks.loft(out, color)


# One wavy strand from the crown to end, over the hair down the back. across is -1 to 1, from one side to the other. It lies
# straight on the head, then swings more and more, and the ones at the sides go round towards the ears.
static func _wave(blocks: Blocks, across: float, end: float, is_man: bool, color: Color, under_hat: bool) -> void:
	var rows := []
	var top: float = UNDER_HAT if under_hat else LONG_HAIR.back()[0]
	var steps := 18
	for i in steps + 1:
		var y := lerpf(end, top, float(i) / steps)
		var back := _back_at(y, is_man)
		var wide := _width_at(y)
		var swing := (0.011 - 0.005 * absf(across)) * sin((y - end) * TAU / 0.15) * clampf((0.24 - y) / (0.12 + 0.24 * absf(across)), 0.0, 1.0)
		var round_side := pow(absf(across), 5.0) * 0.034 * clampf((y + 0.16) / 0.2, 0.0, 1.0)
		rows.append([y, wide * (0.13 if i == 0 else 0.19), back[1], across * wide * 0.79 + swing, back[0] + round_side])
	blocks.loft(rows, color)


# The lock in front of each ear. sways is how far it swings from side to side on its way down.
static func _front_strands(blocks: Blocks, is_man: bool, color: Color, under_hat: bool, sways := 0.0) -> void:
	for side in [-1.0, 1.0]:
		var strand: Array = (FRONT_STRAND if is_man else FRONT_STRAND_F).duplicate(true)
		for i in strand.size() - 2:
			strand[i][3] = side * sways * (1 if i % 2 == 0 else -1)
		if under_hat:
			strand.pop_back()
		else:
			strand.back()[3] = -side * 0.018
		blocks.loft(strand, color.lightened(0.05), Vector3(side * 0.137, 0.0, 0.0))


# How far back the middle of hanging hair is at this height on the head, and how thick it is (half): just behind the head,
# then lying on the shoulders and back, which are further forward on a woman.
static func _back_at(y: float, is_man: bool) -> Array:
	var ring := ring_at(HANGS if is_man else HANGS_F, y)
	return [ring[1], ring[2]]


static func _width_at(y: float) -> float:
	return ring_at(LONG_HAIR.map(func(row): return [row[0], row[1], 0.0]), y)[1]


# Down to the chin all round, with a straight fringe, and the ends coming forward along the jaw.
static func _bob(blocks: Blocks, color: Color, under_hat: bool) -> void:
	blocks.loft([[0.0, 0.142, 0.096, 0, -0.05], [0.03, 0.154, 0.112, 0, -0.04], [0.12, 0.158, 0.128, 0, -0.03], [0.21 if under_hat else 0.235, 0.152, 0.13, 0, -0.024]], color)
	for side in [-1.0, 1.0]:
		blocks.loft([[0.0, 0.022, 0.04, 0, 0.0], [0.04, 0.024, 0.05, 0, 0.0], [0.22, 0.02, 0.06, 0, -0.01]], color.lightened(0.05), Vector3(side * 0.146, 0.0, 0.07))
	if not under_hat:
		blocks.loft([[0.228, 0.15, 0.148, 0, -0.004], [0.285, 0.14, 0.142, 0, -0.002], [0.33, 0.098, 0.102, 0, -0.006]], color)
		blocks.box(Vector3(0.0, 0.236, 0.13), Vector3(0.24, 0.05, 0.034), color.lightened(0.07))


# Out on the land we look down on people, so their hats are tipped back, or nobody would ever see a face.
static func _hat(blocks: Blocks, hat: String, shirt: Color, is_tipped := false) -> void:
	match hat:
		"cap":
			var color := shirt.darkened(0.28)
			blocks.loft([[0.2, 0.154, 0.16], [0.28, 0.15, 0.156], [0.34, 0.112, 0.118], [0.358, 0.05, 0.05]], color)
			if is_tipped:
				blocks.loft([[0.236, 0.118, 0.075, 0, 0.165], [0.258, 0.122, 0.075, 0, 0.155]], color.darkened(0.2))
			else:
				blocks.loft([[0.203, 0.118, 0.09, 0, 0.2], [0.222, 0.122, 0.09, 0, 0.19]], color.darkened(0.2))
			blocks.box(Vector3(0.0, 0.268, 0.158), Vector3(0.1, 0.062, 0.014), CREAM)
		"beanie":
			var color := shirt.darkened(0.22)
			blocks.loft([[0.245, 0.15, 0.156], [0.31, 0.14, 0.146], [0.37, 0.098, 0.104], [0.39, 0.04, 0.04]], color)
			blocks.loft([[0.195, 0.158, 0.164], [0.255, 0.158, 0.164]], CREAM)
			blocks.lump(Vector3(0.0, 0.41, 0.0), Vector3(0.1, 0.09, 0.1), CREAM, 7)
		"santa":
			# Only ever on at Christmas, in town: nobody's look has one. The point's flopped over to one side.
			blocks.loft([[0.24, 0.152, 0.158], [0.31, 0.138, 0.144], [0.38, 0.09, 0.096], [0.42, 0.055, 0.058]], SANTA)
			blocks.box(Vector3(0.05, 0.42, 0.0), Vector3(0.13, 0.075, 0.085), SANTA.darkened(0.08), Basis(Vector3.BACK, -0.5))
			blocks.loft([[0.195, 0.164, 0.17], [0.25, 0.164, 0.17]], CREAM)
			blocks.lump(Vector3(0.13, 0.375, 0.0), Vector3(0.09, 0.09, 0.09), CREAM, 7)
		"bucket":
			if is_tipped:
				blocks.loft([[0.212, 0.215, 0.2, 0, -0.012], [0.228, 0.212, 0.198, 0, -0.012], [0.255, 0.162, 0.168]], BUCKET)
			else:
				blocks.loft([[0.18, 0.235, 0.24], [0.2, 0.232, 0.237], [0.245, 0.162, 0.168]], BUCKET)
			blocks.loft([[0.245, 0.163, 0.169], [0.275, 0.16, 0.166]], BUCKET.darkened(0.3))
			blocks.loft([[0.275, 0.158, 0.164], [0.35, 0.13, 0.136]], BUCKET)
		"straw":
			if is_tipped:
				blocks.loft([[0.246, 0.26, 0.222, 0, -0.045], [0.262, 0.26, 0.222, 0, -0.045]], STRAW)
			else:
				blocks.loft([[0.205, 0.29, 0.3], [0.225, 0.29, 0.3]], STRAW)
			blocks.loft([[0.225, 0.158, 0.164], [0.268, 0.156, 0.162]], Color("8f2a36"))
			blocks.loft([[0.268, 0.155, 0.161], [0.34, 0.14, 0.146], [0.362, 0.1, 0.11]], STRAW)
		"widebrim":
			# Brown felt, with a wider brim than the straw hat and a pinched crown.
			if is_tipped:
				blocks.loft([[0.248, 0.29, 0.25, 0, -0.06], [0.264, 0.29, 0.25, 0, -0.06]], FELT)
			else:
				blocks.loft([[0.198, 0.34, 0.35], [0.216, 0.338, 0.348]], FELT)
			blocks.loft([[0.222, 0.16, 0.166], [0.258, 0.158, 0.164]], FELT.darkened(0.45))
			blocks.loft([[0.258, 0.157, 0.163], [0.33, 0.146, 0.15], [0.352, 0.118, 0.124], [0.358, 0.05, 0.06]], FELT)
			blocks.box(Vector3(0.0, 0.352, 0.045), Vector3(0.05, 0.03, 0.05), FELT.darkened(0.2))
