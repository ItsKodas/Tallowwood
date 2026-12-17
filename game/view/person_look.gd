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
# The scythe's shaft, end to end, and how steeply it slopes down to the grass while mowing.
const SCYTHE_LONG := 1.18
const SCYTHE_SLOPE := 0.55
# Tools are made as big as they are on the ground and at the bench. In someone's hands they're smaller, to suit them.
# Steel tongs with darker tips.
const TONGS_TIPS := Color("5d666b")
const TOOLS := {"axe": 0.68, "pickaxe": 0.68, "hammer": 0.66, "saw": 0.66, "scythe": 1.0, "hoe": 0.72, "tongs": 0.82, "watering_can": 0.8}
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


# A small dark torch held in the fist, its lens to the front (z), pale when it's off and bright when it's on.
static func flashlight(lit: bool) -> Mesh:
	return Blocks.keep("flashlight %s" % lit, func():
		var blocks := Blocks.new()
		blocks.box(Vector3(0.0, 0.0, 0.06), Vector3(0.06, 0.06, 0.2), FLASHLIGHT_BODY)
		blocks.box(Vector3(0.0, 0.0, 0.17), Vector3(0.08, 0.08, 0.05), FLASHLIGHT_BODY)
		blocks.box(Vector3(0.0, 0.0, 0.2), Vector3(0.062, 0.062, 0.012), FLASHLIGHT_LIT if lit else FLASHLIGHT_LENS)
		return blocks.mesh(Blocks.person()))


static func handful(item: String, count: int) -> Mesh:
	return Blocks.keep("held %s %d" % [item, count], _make_handful.bind(item, count))


# An armful sits on the hands from y BOTTOM up, with its back against the chest at z BACK. Logs and boards lie across
# the arms, the rest stacks up from a row between the hands. Only so many show however many there are.
const FLASHLIGHT_BODY := Color("2a2438")
const FLASHLIGHT_LENS := Color("c3ccd6")
const FLASHLIGHT_LIT := Color("fff3d6")
const BOTTOM := -0.1
const BACK := -0.13
const MOST_HELD := 6
const HELD_RADIO := 0.5
const HELD_BELL := 0.8


static func _make_handful(item: String, count: int) -> Mesh:
	var blocks := Blocks.new()
	var many := mini(count, MOST_HELD)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(item)
	var across := Basis(Vector3.BACK, -PI / 2.0)
	# Each kind: the size of a piece, whether its rows run front to back, and how many fit along a row.
	var piece := Vector3(0.13, 0.13, 0.13)
	var is_deep := false
	var most := 3
	var is_one_row := false
	match item:
		"wood", "sticks":
			piece = Vector3(0.44, 0.11, 0.11) if item == "wood" else Vector3(0.44, 0.06, 0.07)
			is_deep = true
		"planks":
			piece = Vector3(0.48, 0.045, 0.14)
			is_deep = true
			most = 2
		"bricks":
			piece = Vector3(0.19, 0.075, 0.12)
			most = 2
		"glass":
			piece = Vector3(0.36, 0.22, 0.035)
			is_deep = true
			is_one_row = true
		"flowers":
			piece = Vector3(0.07, 0.24, 0.07)
			is_one_row = true
		"wireless":
			# Held out front, half size, aerial down.
			piece = GoodsLook.RADIO_FOLDED * HELD_RADIO
			most = 1
			many = 1
		"bell":
			# Held out front, a little smaller.
			piece = GoodsLook.BELL * HELD_BELL
			most = 1
			many = 1
		"pumpkins", "pineapples", "lettuces":
			piece = Vector3(0.19, 0.17, 0.19)
			most = 2
			many = mini(many, 4)
		_:
			# A stack of plates, no higher than the chest.
			if Dishes.is_dish(item) or item == Traffic.GRILLED:
				piece = Vector3(0.22, 0.08, 0.22)
				most = 1
				many = mini(many, 3)
	var number := 0
	var rows := [many] if is_one_row else held_rows(many, most)
	var middle: float = BACK + (rows.max() * piece.z if is_deep else piece.z) / 2.0
	for row in rows.size():
		var wide: int = rows[row]
		for i in wide:
			var along := (i - (wide - 1) / 2.0) * (piece.z if is_deep else piece.x)
			var at := Vector3(0.0 if is_deep else along, BOTTOM + (row + 0.5) * piece.y, middle + (along if is_deep else 0.0))
			match item:
				"wood", "sticks":
					GoodsLook._log(blocks, item, at + Vector3.LEFT * piece.x / 2.0 + Vector3.RIGHT * luck.randf_range(-0.02, 0.02), piece.x, piece.y * 1.05, across)
				"planks":
					blocks.box(at, piece - Vector3(luck.randf() * 0.04, 0.008, 0.012), [Paint.SLATS, Paint.CUT_WOOD, Paint.SLATS_SHADE][number % 3])
				"bricks":
					blocks.box(at, piece - Vector3(0.012, 0.012, 0.012), Paint.BRICKS[(number + row) % 3])
				"glass":
					blocks.box(at, piece - Vector3(0.0, 0.0, 0.012), GoodsLook.GLASS if number % 2 == 0 else GoodsLook.GLASS.darkened(0.18))
				"wireless":
					GoodsLook.radio(blocks, at + Vector3(0.0, -piece.y / 2.0, 0.0), HELD_RADIO, true, Basis(Vector3.UP, PI))
				"bell":
					GoodsLook.bell(blocks, at + Vector3(0.0, -piece.y / 2.0, 0.0), HELD_BELL)
				"flowers":
					GoodsLook._flower(blocks, at + Vector3(0.0, -piece.y / 2.0, 0.03 * (number % 2)), piece.y * luck.randf_range(0.8, 1.0), number)
				_:
					GoodsLook._lump(blocks, item, at, piece, luck, number)
			number += 1
	return blocks.mesh(Blocks.person())


# How many go in each row of an armful, from the bottom up: a neat heap, with no more than most to a row.
static func held_rows(many: int, most: int) -> Array:
	var wide := 1
	while wide < most and wide * (wide + 1) / 2 < many:
		wide += 1
	var narrows := wide * (wide + 1) / 2 >= many
	var rows := []
	var left := many
	while left > 0:
		rows.append(mini(wide, left))
		left -= rows[-1]
		if narrows:
			wide = maxi(wide - 1, 1)
	return rows


# The handle goes up from 0, and it cuts towards z.
static func _make_tool(what: String) -> Mesh:
	var blocks := Blocks.new()
	if what == Things.WATERING_CAN:
		# Hanging from the hand by its handle, spout to the front: up the handle is forward and z is down.
		var turn := Basis(Vector3.RIGHT, -PI / 2.0)
		GoodsLook.watering_can(blocks, -(turn * GoodsLook.CAN_GRIP), 1.0, turn)
		return blocks.mesh(Blocks.person())
	if what == Things.SCYTHE:
		_scythe(blocks)
		return blocks.mesh(Blocks.person())
	var long: float = {"hammer": 0.42, "saw": 0.16, "hoe": 0.92, "tongs": 0.58}.get(what, 0.8)
	if what == "tongs":
		# Two steel arms from a grip, splitting into two dark prongs at the end.
		blocks.box(Vector3(0.0, 0.07, 0.0), Vector3(0.08, 0.14, 0.08), Paint.SLATS)
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(side * 0.022, long * 0.46, 0.0), Vector3(0.03, long * 0.68, 0.05), Paint.STEEL)
			blocks.box(Vector3(side * 0.05, long * 0.9, 0.0), Vector3(0.03, long * 0.22, 0.05), TONGS_TIPS, Basis(Vector3.BACK, -side * 0.3))
		return blocks.mesh(Blocks.person())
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
	return blocks.mesh(Blocks.person())


# A long shaft about as tall as whoever holds it, bent a little, with a handle near the top for one hand and one partway
# down for the other. At the far end a long blade curves out along z, set so it lies flat on the grass when the shaft
# slopes down to it at SCYTHE_SLOPE, its sharp edge on the inside of the curve.
static func _scythe(blocks: Blocks) -> void:
	var flat := Basis(Vector3.BACK, -SCYTHE_SLOPE)
	blocks.box(Vector3(0.0, 0.36, 0.0), Vector3(0.05, 0.72, 0.05), Paint.SLATS)
	blocks.box(Vector3(0.0, SCYTHE_LONG - 0.22, -0.015), Vector3(0.05, 0.46, 0.05), Paint.SLATS, Basis(Vector3.RIGHT, 0.07))
	for y in [Moves.BUTT, Moves.SCYTHE_HAND]:
		blocks.box(Vector3(0.05, y, 0.0), Vector3(0.1, 0.045, 0.045), Paint.TIMBER)
	blocks.box(Vector3(0.0, SCYTHE_LONG, 0.03), Vector3(0.07, 0.07, 0.1), Paint.STEEL.darkened(0.25))
	var bend := 0.0
	var at := Vector3(0.0, SCYTHE_LONG, 0.06)
	for i in 4:
		var piece := 0.17 - i * 0.015
		var wide := 0.1 - i * 0.018
		var turn := flat * Basis(Vector3.RIGHT, bend)
		var middle := at + turn * Vector3(0.0, 0.0, piece / 2.0)
		blocks.box(middle, Vector3(0.025, wide, piece), Paint.STEEL, turn)
		blocks.box(middle + turn * Vector3(0.0, -wide / 2.0, 0.0), Vector3(0.03, 0.025, piece), Paint.CHINA, turn)
		at += turn * Vector3(0.0, 0.0, piece)
		bend += 0.22
