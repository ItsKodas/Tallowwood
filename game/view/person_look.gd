class_name PersonLook
extends RefCounted

# The parts of a person, dressed the way they picked, and the tools they hold. Person puts them together and moves them.

# The same people as Figure, smaller, with a bigger head and thicker arms and legs, or there'd be nothing left of them from up
# there.
const SIZE := 0.72
const TRUNK := Vector3(1.1, 1.0, 1.1) * SIZE
const LIMBS := Vector3(1.2, 1.0, 1.2) * SIZE
const HEAD := Vector3.ONE * 1.35 * SIZE
const HIP := Figure.HIP * SIZE
# Tools are made as big as they are on the ground and at the bench. In someone's hands they're smaller, to suit them.
const TOOLS := {"axe": 0.68, "pickaxe": 0.68, "hammer": 0.66, "saw": 0.66, "scythe": 0.82, "hoe": 0.72}
# From the hip to the knee to the ankle, where the boot turns.
const THIGH := (Figure.HIP - Figure.KNEE) * SIZE
const SHIN := (Figure.KNEE - Figure.ANKLE) * SIZE


# Every part hangs from its own joint. shoulders is how far out those are and how far up from the hips, neck is how far up that
# is, and arms is how long the two halves of one are.
static func body(look: Dictionary) -> Dictionary:
	var build: Dictionary = Figure.BUILDS[look.gender]
	var arm := [look.gender, look.skin, look.top, look.color]
	var leg := [look.gender, look.skin, look.pants, look.pants_color]
	var face := Looks.CHOICES.keys().filter(func(field): return not field in ["top", "pants", "pants_color"]).map(func(field): return look[field])
	var long: float = SIZE * (1.0 if look.gender == "male" else 0.93)
	var out := {
		"chest": _keep("chest", arm + leg, TRUNK, func(): return Figure.trunk(look)), "head": _keep("head", face, HEAD, func(): return Figure.face(look, Moods.PLAIN, "", true)),
		"arms": [], "legs": [],
		"shoulders": Vector2(build.arm.x * TRUNK.x, (build.arm.y - Figure.HIP) * SIZE), "neck": (build.neck + 0.03 - Figure.HIP) * SIZE,
		"hips": Figure.LEGS_OUT[look.gender] * TRUNK.x, "long": Vector2(-Figure.ELBOW, Figure.ELBOW - Figure.HAND) * long}
	for half in ["upper", "lower"]:
		out.arms.append(_keep("arm " + half, arm, LIMBS, func(): return Figure.arm(look, half)))
	for side in [-1.0, 1.0]:
		out.legs.append(["thigh", "shin", "boot"].map(func(half): return _keep("%s %s" % [half, side], leg, LIMBS, func(): return Figure.leg(look, side, half))))
	return out


static func _keep(part: String, from: Array, by: Vector3, make: Callable) -> Mesh:
	return Blocks.keep("%s %s" % [part, from], func(): return make.call().mesh(Blocks.people(), by))


static func tool(what: String) -> Mesh:
	return Blocks.keep("tool " + what, _make_tool.bind(what))


static func handful(item: String, count: int) -> Mesh:
	return Blocks.keep("held %s %d" % [item, count], _make_handful.bind(item, count))


static func _make_handful(item: String, count: int) -> Mesh:
	var blocks := Blocks.new()
	GoodsLook.pile(blocks, item, mini(count, 6), AABB(Vector3(-0.26, -0.1, -0.14), Vector3(0.52, 0.8, 0.34)))
	return blocks.mesh(Blocks.person())


# The handle goes up from 0, and it cuts towards z.
static func _make_tool(what: String) -> Mesh:
	var blocks := Blocks.new()
	var long: float = {"hammer": 0.42, "saw": 0.16, "scythe": 1.0, "hoe": 0.92}.get(what, 0.8)
	blocks.box(Vector3(0.0, long / 2.0, 0.0), Vector3(0.07, long, 0.07), Paint.SLATS)
	match what:
		"hammer":
			blocks.box(Vector3(0.0, long, 0.03), Vector3(0.13, 0.14, 0.2), Paint.STEEL)
			blocks.box(Vector3(0.0, long, -0.11), Vector3(0.07, 0.07, 0.12), Paint.STEEL.darkened(0.25))
		"saw":
			blocks.box(Vector3(0.0, 0.06, 0.0), Vector3(0.09, 0.16, 0.18), Paint.BLANKET)
			blocks.box(Vector3(0.0, 0.4, 0.0), Vector3(0.03, 0.52, 0.17), Paint.STEEL)
			blocks.box(Vector3(0.0, 0.4, 0.09), Vector3(0.04, 0.52, 0.03), Paint.CHINA)
		"axe":
			blocks.box(Vector3(0.0, long - 0.07, 0.1), Vector3(0.07, 0.19, 0.2), Paint.STEEL)
			blocks.box(Vector3(0.0, long - 0.07, 0.22), Vector3(0.05, 0.28, 0.08), Paint.CHINA)
			blocks.box(Vector3(0.0, long - 0.07, -0.05), Vector3(0.09, 0.14, 0.1), Paint.BLANKET)
		"pickaxe":
			blocks.box(Vector3(0.0, long - 0.05, 0.0), Vector3(0.11, 0.13, 0.13), Paint.STEEL.darkened(0.2))
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(0.0, long - 0.04, side * 0.16), Vector3(0.08, 0.1, 0.24), Paint.STEEL, Basis(Vector3.RIGHT, side * 0.25))
				blocks.box(Vector3(0.0, long - 0.1, side * 0.32), Vector3(0.06, 0.07, 0.14), Paint.CHINA, Basis(Vector3.RIGHT, side * 0.55))
		"hoe":
			blocks.box(Vector3(0.0, long - 0.02, 0.03), Vector3(0.1, 0.1, 0.12), Paint.STEEL.darkened(0.2))
			blocks.box(Vector3(0.0, long - 0.04, 0.18), Vector3(0.28, 0.06, 0.2), Paint.STEEL)
			blocks.box(Vector3(0.0, long - 0.05, 0.3), Vector3(0.28, 0.05, 0.06), Paint.CHINA)
		"scythe":
			# The grip for the right hand, and a blade out to the left.
			blocks.box(Vector3(-0.02, 0.34, -0.07), Vector3(0.06, 0.06, 0.12), Paint.TIMBER)
			blocks.box(Vector3(0.2, long - 0.02, 0.0), Vector3(0.42, 0.1, 0.05), Paint.STEEL)
			blocks.box(Vector3(0.5, long - 0.07, 0.0), Vector3(0.26, 0.07, 0.05), Paint.CHINA, Basis(Vector3.BACK, -0.35))
	return blocks.mesh(Blocks.person())
