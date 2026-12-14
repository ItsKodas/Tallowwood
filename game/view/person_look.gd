class_name PersonLook
extends RefCounted

# The parts of a person, dressed the way they picked, and the tools they hold. Person puts them together and moves them.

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
const HEAD := 1.06
# Where the head turns from.
const NECK := 0.92
# From the shoulder to the elbow to the middle of the hand, and from the hip to the knee to the ground.
const UPPER_ARM := 0.2
const LOWER_ARM := 0.22
# The shin goes to the ankle, and the boot turns on that.
const THIGH := 0.17
const SHIN := 0.15


static func body(look: Dictionary, shirt: Variant) -> Dictionary:
	var color: Color = _lighter(PlainLook.PEOPLE[look.color], SHIRT_LIGHTER) if shirt == null else shirt
	var arm := [look.gender, look.skin, look.top, color]
	var leg := [look.gender, look.skin, look.pants, look.pants_color]
	var out := {
		"chest": Blocks.keep("chest %s" % [arm + leg], _make_torso.bind(look, color)),
		"head": Blocks.keep("head %s %s" % [look.values(), color], _make_head.bind(look, color)),
		"arm": Blocks.keep("arm %s" % [arm], _make_arm.bind(look, color)), "hand": Blocks.keep("hand %s" % [arm], _make_hand.bind(look, color)),
		"legs": [], "shins": [], "boot": Blocks.keep("boot %s" % look.gender, _make_boot.bind(look)), "shoulders": SHOULDERS[look.gender]}
	for side in [-1.0, 1.0]:
		out.legs.append(Blocks.keep("leg %s %s" % [leg, side], _make_leg.bind(look, side)))
		out.shins.append(Blocks.keep("shin %s %s" % [leg, side], _make_shin.bind(look, side)))
	return out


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
	var long: float = {"hammer": 0.42, "saw": 0.16, "scythe": 1.0}.get(what, 0.8)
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
		"scythe":
			# The grip for the right hand, and a blade out to the left.
			blocks.box(Vector3(-0.02, 0.42, -0.07), Vector3(0.06, 0.06, 0.12), Paint.TIMBER)
			blocks.box(Vector3(0.2, long - 0.02, 0.0), Vector3(0.42, 0.1, 0.05), Paint.STEEL)
			blocks.box(Vector3(0.5, long - 0.07, 0.0), Vector3(0.26, 0.07, 0.05), Paint.CHINA, Basis(Vector3.BACK, -0.35))
	return blocks.mesh(Blocks.person())


static func _lighter(color: Color, by := LIGHTER) -> Color:
	return Color(pow(color.r, by), pow(color.g, by), pow(color.b, by))


static func _make_leg(look: Dictionary, side: float) -> Mesh:
	var blocks := Blocks.new()
	var pants := _lighter(PlainLook.PANTS[look.pants_color])
	var wide := 0.19 if look.gender == "male" else 0.17
	blocks.box(Vector3(0.0, -0.085, 0.0), Vector3(wide + (0.02 if look.pants == "shorts" else 0.0), 0.21, 0.22), pants)
	if look.pants == "cargo":
		blocks.box(Vector3(side * wide / 2.0, -0.13, 0.0), Vector3(0.05, 0.13, 0.15), pants.darkened(0.2))
	elif look.pants == "track":
		blocks.box(Vector3(side * wide / 2.0, -0.1, 0.0), Vector3(0.03, 0.22, 0.07), Paint.CHINA)
	return blocks.mesh(Blocks.person())


static func _make_shin(look: Dictionary, side: float) -> Mesh:
	var blocks := Blocks.new()
	var pants := _lighter(PlainLook.PANTS[look.pants_color])
	var wide := 0.19 if look.gender == "male" else 0.17
	if look.pants == "shorts":
		blocks.box(Vector3(0.0, -0.07, 0.0), Vector3(wide - 0.03, 0.18, 0.16), _lighter(PlainLook.SKINS[look.skin]))
	else:
		blocks.box(Vector3(0.0, -0.07, 0.0), Vector3(wide - 0.005, 0.18, 0.2), pants)
	if look.pants == "track":
		blocks.box(Vector3(side * wide / 2.0, -0.07, 0.0), Vector3(0.03, 0.17, 0.07), Paint.CHINA)
	return blocks.mesh(Blocks.person())


# From the ankle.
static func _make_boot(look: Dictionary) -> Mesh:
	var blocks := Blocks.new()
	var wide := 0.2 if look.gender == "male" else 0.18
	blocks.box(Vector3(0.0, 0.06 - Gait.ANKLE, 0.03), Vector3(wide, 0.12, 0.3), BOOTS)
	return blocks.mesh(Blocks.person())


static func _make_arm(look: Dictionary, shirt: Color) -> Mesh:
	var blocks := Blocks.new()
	var wide := 0.14 if look.gender == "male" else 0.115
	blocks.box(Vector3(0.0, -0.08, 0.0), Vector3(wide, 0.25, wide + 0.03), _lighter(PlainLook.SKINS[look.skin]) if look.top == "singlet" else shirt.darkened(0.1))
	if look.top == "hivis":
		blocks.box(Vector3(0.0, -0.15, 0.0), Vector3(wide + 0.01, 0.05, wide + 0.04), SHINY)
	return blocks.mesh(Blocks.person())


# From the elbow down.
static func _make_hand(look: Dictionary, shirt: Color) -> Mesh:
	var blocks := Blocks.new()
	var skin := _lighter(PlainLook.SKINS[look.skin])
	var wide := 0.125 if look.gender == "male" else 0.1
	if not look.top in ["work", "tee", "singlet"]:
		blocks.box(Vector3(0.0, -0.07, 0.0), Vector3(wide + 0.005, 0.18, wide + 0.025), NAVY if look.top == "hivis" else shirt.darkened(0.2))
	blocks.box(Vector3(0.0, -0.1, 0.0), Vector3(wide - 0.005, 0.22, wide + 0.01), skin)
	blocks.box(Vector3(0.0, -LOWER_ARM, 0.0), Vector3(wide + 0.005, 0.11, wide + 0.02), skin)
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
	return blocks.mesh(Blocks.person())


static func _make_head(look: Dictionary, shirt: Color) -> Mesh:
	var blocks := Blocks.new()
	var skin := _lighter(PlainLook.SKINS[look.skin])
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
