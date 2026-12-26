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
const TOOLS := {"axe": 0.68, "pickaxe": 0.68, "hammer": 0.66, "saw": 0.66, "scythe": 1.0, "hoe": 0.72, "tongs": 0.82, "watering_can": 0.8, "copper_can": 0.8, "knife": 0.5, "spanner": 0.55, "bellows": 1.0, "mallet": 0.62}
# A larger build is the same shapes made wider, side to side and front to back, so it needs no shapes of its own. The head
# stays as it is.
const LARGER := {"torso": 1.18, "limbs": 1.12, "boots": 1.05}
const REGULAR := {"torso": 1.0, "limbs": 1.0, "boots": 1.0}
# Height is the whole person, a little smaller or bigger.
const TALLER := {"middle": 1.0, "short": 0.95, "tall": 1.05}
# From the hip to the knee to the ankle, where the boot turns.
const THIGH := (Figure.HIP - Figure.KNEE) * SIZE
const SHIN := (Figure.KNEE - Figure.ANKLE) * SIZE


# Every part hangs from its own joint. shoulders is how far out those are and how far up from the hips, neck is how far up that
# is, and arms is how long the two halves of one are. The parts are shapes shared by everyone built alike: each person brings
# their own colours, from palette. Any shape not made yet is made now; see is_ready and make_one to spread that out.
static func body(look: Dictionary) -> Dictionary:
	look = Looks.filled(look)
	var build: Dictionary = Figure.BUILDS[look.gender]
	var wide := wide_of(look)
	var long: float = SIZE * (1.0 if look.gender == "male" else 0.93)
	var shapes := parts(look).map(func(part): return shape(part))
	return {
		"chest": shapes[0], "head": shapes[1], "arms": shapes.slice(2, 4), "legs": [shapes.slice(4, 7), shapes.slice(7, 10)],
		"shoulders": Vector2(build.arm.x * TRUNK.x * wide.limbs, (build.arm.y - Figure.HIP) * SIZE), "neck": (build.neck + 0.03 - Figure.HIP) * SIZE,
		"hips": Figure.LEGS_OUT[look.gender] * TRUNK.x * wide.limbs, "long": Vector2(-Figure.ELBOW, Figure.ELBOW - Figure.HAND) * long,
		"wide": wide, "tall": tall_of(look)}


# How much wider each part of someone is than a regular build.
static func wide_of(look: Dictionary) -> Dictionary:
	return LARGER if look.get("build") == "larger" else REGULAR


static func tall_of(look: Dictionary) -> float:
	return TALLER.get(look.get("height"), 1.0)


# Which of someone's choices change each part's shape. Their colours never do.
const SHAPED_BY := {
	"chest": ["gender", "top", "pants"], "head": ["gender", "hair", "beard", "hat"], "arm": ["gender", "top"], "leg": ["gender", "pants"],
	"boot": ["gender", "shoes", "shoe_color"],
}
# What every shared shape's name in Blocks.kept starts with.
const SHAPES := "person shape "
# Kept while what's been warmed is still kept.
const WARMING := "person shapes warming"
const BLACK := Color(0.0, 0.0, 0.0)
# Every shape made since the game started, so Main can tell when someone else has just made one.
static var made := 0
static var _every: Array = []
static var _warmed := 0
# How long the last shape took, so warm doesn't start one it hasn't time for.
static var _last_took := 0
# Microseconds a frame for warming behind the loading screen, and while playing.
const WARM_LOADING := 6000
const WARM_PLAYING := 2000
static var _is_warm := false
static var _made_seen := 0


# Someone's parts in order: chest, head, the arm's two halves, then each leg's thigh, shin and boot. Each is {name, by,
# make}: make builds it from this look, in its own colours or in PlainLook.probe's.
static func parts(look: Dictionary) -> Array:
	look = Looks.filled(look)
	var out := [
		_part("chest", look, TRUNK, func(): return Figure.trunk(look)),
		_part("head", look, HEAD, func(): return Figure.face(look, Moods.PLAIN, "", true)),
	]
	for half in ["upper", "lower"]:
		out.append(_part("arm", look, LIMBS, func(): return Figure.arm(look, half), half))
	for side in [-1.0, 1.0]:
		for half in ["thigh", "shin", "boot"]:
			out.append(_part("boot" if half == "boot" else "leg", look, LIMBS, func(): return Figure.leg(look, side, half), "%s %s" % [half, side]))
	return out


static func _part(kind: String, look: Dictionary, by: Vector3, make: Callable, which := "") -> Dictionary:
	var shaped := (SHAPED_BY[kind] as Array).map(func(field): return look[field])
	return {"name": "%s%s %s %s" % [SHAPES, kind, which, shaped], "by": by, "make": make}


# A part's shared shape, made if it isn't yet.
static func shape(part: Dictionary) -> Mesh:
	return Blocks.keep(part.name, _probed.bind(part))


# Someone's colours, as the person shader wants them.
static func palette(look: Dictionary) -> Dictionary:
	return {"skin": PlainLook.skin(look), "shirt": PlainLook.shirt(look), "pants": PlainLook.pants(look), "hair": PlainLook.hair(look)}


static func is_ready(look: Dictionary) -> bool:
	return parts(look).all(func(part): return Blocks.kept.has(part.name))


# The next shape this look needs, and only that one.
static func make_one(look: Dictionary) -> void:
	for part: Dictionary in parts(look):
		if not Blocks.kept.has(part.name):
			shape(part)
			return


# One of every shape anyone could need, by one look each.
static func every_shape() -> Array:
	if not _every.is_empty():
		return _every
	var seen := {}
	var plain := Looks.filled({})
	# Each part only over the choices that shape it: see SHAPED_BY. Warming goes in this order, so the few limb shapes every
	# body needs come first; and Male and Female take turns, so both plain bodies are early.
	for kind: String in ["boot", "leg", "arm", "chest", "head"]:
		var looks := [plain]
		var fields: Array = SHAPED_BY[kind].duplicate()
		fields.reverse()
		for field: String in fields:
			var more := []
			for look: Dictionary in looks:
				for choice: String in Looks.CHOICES[field]:
					more.append(look.merged({field: choice}, true))
			looks = more
		for look: Dictionary in looks:
			for part: Dictionary in parts(look):
				if part.name.begins_with("%s%s " % [SHAPES, kind]) and not seen.has(part.name):
					seen[part.name] = true
					_every.append(part)
	return _every


# Makes shapes nobody's needed yet, for about budget_usec, so nobody has to wait for theirs. It won't start one it hasn't time
# for, but always makes at least one. True once every shape is made.
static func warm(budget_usec: int) -> bool:
	_start_again_if_forgotten()
	var every := every_shape()
	var began := Time.get_ticks_usec()
	var is_first := true
	while _warmed < every.size():
		var part: Dictionary = every[_warmed]
		if Blocks.kept.has(part.name):
			_warmed += 1
			continue
		var spent := Time.get_ticks_usec() - began
		if not is_first and spent + _last_took > budget_usec:
			return false
		is_first = false
		shape(part)
		_warmed += 1
	return true


# Once a frame, from Main. Playing, it waits a frame after anyone else had to make a shape, so a frame never makes two.
static func keep_warm(is_loading: bool) -> void:
	_start_again_if_forgotten()
	if _is_warm:
		return
	if is_loading or made == _made_seen:
		_is_warm = warm(WARM_LOADING if is_loading else WARM_PLAYING)
	_made_seen = made


# Leaving a game forgets every shape (see Main), so warming starts again from the first.
static func _start_again_if_forgotten() -> void:
	if not Blocks.kept.has(WARMING):
		Blocks.kept[WARMING] = RefCounted.new()
		_warmed = 0
		_is_warm = false


# Builds the part three times in made-up colours: once with them all black, which leaves only the colours of its own, then in
# pure red, green and blue for skin, shirt and pants, and once with white hair. Each corner's colour is then its own colour
# plus a share of each of the person's, which the person shader adds up. The shares are read before the mesh is made, which
# would round them to 8 bits.
static func _probed(part: Dictionary) -> Mesh:
	var began := Time.get_ticks_usec()
	PlainLook.probe = {"skin": BLACK, "shirt": BLACK, "pants": BLACK, "hair": BLACK}
	var own: Blocks = part.make.call()
	PlainLook.probe = {"skin": Color(1.0, 0.0, 0.0), "shirt": Color(0.0, 1.0, 0.0), "pants": Color(0.0, 0.0, 1.0), "hair": BLACK}
	var clothes: Blocks = part.make.call()
	PlainLook.probe = {"skin": BLACK, "shirt": BLACK, "pants": BLACK, "hair": Color(1.0, 1.0, 1.0)}
	var hair: Blocks = part.make.call()
	PlainLook.probe = {}
	assert(own._colors.size() == clothes._colors.size() and own._colors.size() == hair._colors.size(), "a part's shape changed with its colours")
	var shares := PackedVector2Array()
	var more := PackedVector2Array()
	shares.resize(own._colors.size())
	more.resize(own._colors.size())
	for i in own._colors.size():
		var base := own._colors[i]
		var worn := clothes._colors[i]
		var haired := hair._colors[i]
		shares[i] = Vector2(worn.r - base.r, worn.g - base.g)
		more[i] = Vector2(worn.b - base.b, (haired.r + haired.g + haired.b - base.r - base.g - base.b) / 3.0)
	var out := own.mesh(Blocks.people(), part.by, shares, more)
	made += 1
	_last_took = Time.get_ticks_usec() - began
	return out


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
const HELD_BOTTLE := 0.8
const HELD_DRUM := 0.52
# A pair's no wider than the arms can hold.
const HELD_EGG := 0.68
const HELD_LANTERN := 0.7
const HELD_MOULD := 0.8
const BOX_CARD := Color("b98a55")
const BOX_TAPE := Color("d9c08f")
const BOX_CARD_ALT := Color("8a5f3a")
const BOX_SEAM := Color("2e2118")
# A bag of hot chips and a box of wings in someone's hands: each one's room, as a piece of an armful.
const HELD_CHIPS := Vector3(0.13, 0.17, 0.12)
const HELD_WINGS := Vector3(0.17, 0.11, 0.15)
# The box in hand is lighter card than the hotbox's, so it stands out against a shirt.
const WING_CARD := Color("d2b07a")
# Chips out of the top of the bag: across and front to back as shares of the bag, and how far each stands out.
const CHIPS_OUT := [Vector3(-0.3, 0.04, 0.15), Vector3(-0.08, 0.065, -0.2), Vector3(0.12, 0.05, 0.2), Vector3(0.3, 0.07, -0.1), Vector3(0.02, 0.08, 0.02)]
# Wings in the box: across and front to back as shares of it, and a little more height for some.
const WINGS_IN := [Vector3(-0.22, 0.0, 0.1), Vector3(0.2, 0.01, 0.12), Vector3(0.0, 0.015, -0.15)]


static func _make_handful(item: String, count: int) -> Mesh:
	var blocks := Blocks.new()
	if item == "boxes":
		_boxes(blocks)
		return blocks.mesh(Blocks.person())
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
		"copper_bars", "iron_bars":
			piece = Vector3(0.21, 0.09, 0.11)
			most = 2
		"asphalt":
			# The drum, hugged out front.
			piece = GoodsLook.DRUM * HELD_DRUM
			most = 1
			many = 1
		"copper_sheets":
			piece = Vector3(0.36, 0.025, 0.26)
			most = 1
		_ when item in Things.MOULDS or item in Things.ROUGH:
			# Held out flat in both hands, tipped up a little so what it is can be seen.
			piece = Vector3(0.5, 0.2, 0.3)
			most = 1
			many = 1
		"glass":
			piece = Vector3(0.36, 0.22, 0.035)
			is_deep = true
			is_one_row = true
		Lanterns.ITEM:
			# One in each hand.
			piece = LanternLook.SIZE * HELD_LANTERN
			most = 2
			many = mini(many, 2)
		"flowers":
			piece = Vector3(0.07, 0.24, 0.07)
			is_one_row = true
		"wireless":
			# Held out front, half size, aerial down.
			piece = GoodsLook.RADIO_FOLDED * HELD_RADIO
			most = 1
			many = 1
		"valve_radio":
			# Held out front as the wireless is.
			piece = TownThingsLook.VALVE_SIZE * HELD_RADIO
			most = 1
			many = 1
		"bell":
			# Held out front, a little smaller.
			piece = GoodsLook.BELL * HELD_BELL
			most = 1
			many = 1
		Things.BOTTLE:
			# One in the hands, a little smaller.
			piece = GoodsLook.BOTTLE * HELD_BOTTLE
			most = 1
			many = 1
		"crockery", "tea_towels":
			# Held out front, a little smaller, as the bell is.
			piece = (GoodsLook.CROCKERY if item == "crockery" else GoodsLook.TEA_TOWELS) * HELD_BELL
			most = 1
			many = 1
		_ when not ThunderEggs.about(item).is_empty():
			# One held out front, with its bands to whoever's looking.
			piece = EggLook.size_of(item) * HELD_EGG
			most = 1
			many = 1
		"pumpkins", "pineapples", "lettuces", "watermelons":
			piece = Vector3(0.19, 0.17, 0.19)
			most = 2
			many = mini(many, 4)
		_:
			# Hot food side by side, one in each hand.
			if Dishes.is_hot(item):
				piece = HELD_CHIPS if GoodsLook.is_chips(item) else HELD_WINGS
				most = 2
				many = mini(many, Dishes.PLATES)
			# A stack of plates, no higher than the chest.
			elif Dishes.is_dish(item) or item == Traffic.GRILLED:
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
				"valve_radio":
					TownThingsLook.valve_radio(blocks, at + Vector3(0.0, -piece.y / 2.0, 0.0), HELD_RADIO, Basis(Vector3.UP, PI))
				"bell":
					GoodsLook.bell(blocks, at + Vector3(0.0, -piece.y / 2.0, 0.0), HELD_BELL)
				Things.BOTTLE:
					GoodsLook.water_bottle(blocks, at + Vector3(0.0, -piece.y / 2.0, 0.0), HELD_BOTTLE)
				"crockery", "tea_towels":
					GoodsLook.kitchen_piece(blocks, item, at + Vector3(0.0, -piece.y / 2.0, 0.0), HELD_BELL, Basis(Vector3.UP, PI))
				_ when item in Things.MOULDS:
					GoodsLook.mould(blocks, item, at, HELD_MOULD, Basis(Vector3.RIGHT, 0.6))
				_ when item in Things.ROUGH:
					GoodsLook.rough_tool(blocks, item, at, HELD_MOULD, Basis(Vector3.RIGHT, 0.6))
				_ when not ThunderEggs.about(item).is_empty():
					EggLook.put(blocks, item, at + Vector3(0.0, -piece.y / 2.0, 0.0), HELD_EGG, Basis(Vector3.UP, PI))
				"flowers":
					GoodsLook._flower(blocks, at + Vector3(0.0, -piece.y / 2.0, 0.03 * (number % 2)), piece.y * luck.randf_range(0.8, 1.0), number)
				_:
					if Dishes.is_hot(item):
						_held_hot(blocks, item, at, piece, number)
					else:
						GoodsLook._lump(blocks, item, at, piece, luck, number)
			number += 1
	return blocks.mesh(Blocks.person())


# A hot snack in the hand, in a piece's room centred on at: chips in their striped paper bag, as on its picture,
# with chips standing up out of it, or chicken wings heaped in an open cardboard box with its lid standing up behind them.
static func _held_hot(blocks: Blocks, item: String, at: Vector3, piece: Vector3, number: int) -> void:
	var colors: Array = GoodsLook.DISH_COLORS[item]
	if GoodsLook.is_chips(item):
		var bag := piece * Vector3(0.86, 0.66, 0.86)
		var middle := at + Vector3.DOWN * (piece.y - bag.y) / 2.0
		GoodsLook.chip_bag(blocks, item, middle, bag)
		var top := middle.y + bag.y / 2.0
		for i in CHIPS_OUT.size():
			var chip: Vector3 = CHIPS_OUT[i]
			var tall := piece.y - bag.y + chip.y
			blocks.box(Vector3(at.x + chip.x * bag.x, top + tall / 2.0 - 0.025, at.z + chip.z * bag.z), Vector3(0.02, tall, 0.02), colors[(i + number) % 2])
		return
	var tray := piece * Vector3(0.92, 0.42, 0.8)
	var floor_at := at + Vector3.DOWN * (piece.y - tray.y) / 2.0
	blocks.box(floor_at, tray, WING_CARD)
	# The lid, open, standing up at the back.
	var lid_tall := piece.y - tray.y * 0.5
	blocks.box(Vector3(at.x, floor_at.y + tray.y / 2.0 + lid_tall / 2.0 - 0.01, at.z - tray.z / 2.0 + 0.006), Vector3(tray.x, lid_tall, 0.012), WING_CARD.darkened(0.12))
	for i in WINGS_IN.size():
		var wing: Vector3 = WINGS_IN[i]
		blocks.lump(floor_at + Vector3(wing.x * tray.x, tray.y * 0.45, wing.z * tray.z), Vector3(0.06, 0.04 + wing.y, 0.045), colors[(i + number) % 2], 6)


# Three closed cardboard boxes, one on another, each a little off square, with a strip of tape along the lid. Whatever
# is in them stays inside, so this never reads Things.ITEMS.
static func _boxes(blocks: Blocks) -> void:
	# Wider than the chest and well above the shoulders, with a dark gap between boxes and the card colour alternating, so
	# it reads as a stack in their arms and never as a brown shirt. The top box is shorter and the stack not so deep, so it
	# stays clear of the nose.
	var tall := [0.12, 0.12, 0.09]
	var wide := 0.44
	var deep := 0.24
	var step := 0.14
	var slips := [-0.025, 0.025, -0.025]
	# The seam stays inside the cards top and bottom, so no two faces lie in one plane.
	var core := Vector3(wide - 0.06, step * 2.0 + tall[2] - 0.02, deep - 0.04)
	blocks.box(Vector3(0.0, BOTTOM + 0.01 + core.y / 2.0, BACK + deep / 2.0), core, BOX_SEAM)
	for i in 3:
		var at := Vector3(slips[i], BOTTOM + i * step + tall[i] / 2.0, BACK + deep / 2.0)
		blocks.box(at, Vector3(wide, tall[i], deep), BOX_CARD if i % 2 == 0 else BOX_CARD_ALT)
		blocks.box(at + Vector3(0.0, tall[i] / 2.0 - 0.005, 0.0), Vector3(0.06, 0.012, deep + 0.004), BOX_TAPE)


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
	if what in Things.CANS:
		# Hanging from the hand by its handle, spout to the front: up the handle is forward and z is down.
		var turn := Basis(Vector3.RIGHT, -PI / 2.0)
		GoodsLook.watering_can(blocks, -(turn * GoodsLook.CAN_GRIP), 1.0, turn, GoodsLook.COPPER if what == Things.COPPER_CAN else Paint.STEEL)
		return blocks.mesh(Blocks.person())
	if Things.kind_of(what) == Things.SCYTHE:
		_scythe(blocks, what)
		return blocks.mesh(Blocks.person())
	var long: float = {"hammer": 0.42, "saw": 0.16, "hoe": 0.92, "tongs": 0.58}.get(what, 0.8)
	if what == "knife":
		# A short dark handle and a broad blade, its sharp edge to the front.
		blocks.box(Vector3(0.0, 0.06, 0.0), Vector3(0.06, 0.13, 0.06), Paint.BLANKET)
		blocks.box(Vector3(0.0, 0.25, 0.02), Vector3(0.025, 0.26, 0.1), Paint.STEEL)
		blocks.box(Vector3(0.0, 0.25, 0.08), Vector3(0.03, 0.26, 0.025), Paint.CHINA)
		return blocks.mesh(Blocks.person())
	if what == "bellows":
		# They're the furnace's own, so there's only the handle across both hands.
		blocks.box(Vector3.ZERO, Vector3(0.3, 0.05, 0.05), Paint.SLATS)
		return blocks.mesh(Blocks.person())
	if what == "mallet":
		# A round stone tied to a short handle.
		blocks.box(Vector3(0.0, 0.2, 0.0), Vector3(0.06, 0.4, 0.06), Paint.SLATS)
		blocks.box(Vector3(0.0, 0.4, 0.01), Vector3(0.14, 0.15, 0.24), Paint.STONES[0])
		blocks.box(Vector3(0.0, 0.4, 0.01), Vector3(0.155, 0.165, 0.06), Paint.HAY)
		return blocks.mesh(Blocks.person())
	if what == "spanner":
		# All steel, with an open jaw at the end.
		blocks.box(Vector3(0.0, 0.19, 0.0), Vector3(0.05, 0.38, 0.07), Paint.STEEL)
		blocks.box(Vector3(0.0, 0.4, 0.0), Vector3(0.06, 0.08, 0.2), Paint.STEEL.darkened(0.2))
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(0.0, 0.48, side * 0.075), Vector3(0.06, 0.1, 0.05), Paint.CHINA)
		return blocks.mesh(Blocks.person())
	if what == "tongs":
		# Two steel arms from a grip, splitting into two dark prongs at the end.
		blocks.box(Vector3(0.0, 0.07, 0.0), Vector3(0.08, 0.14, 0.08), Paint.SLATS)
		for side in [-1.0, 1.0]:
			blocks.box(Vector3(side * 0.022, long * 0.46, 0.0), Vector3(0.03, long * 0.68, 0.05), Paint.STEEL)
			blocks.box(Vector3(side * 0.05, long * 0.9, 0.0), Vector3(0.03, long * 0.22, 0.05), TONGS_TIPS, Basis(Vector3.BACK, -side * 0.3))
		return blocks.mesh(Blocks.person())
	var metal := _metal_of(what)
	blocks.box(Vector3(0.0, long / 2.0, 0.0), Vector3(0.07, long, 0.07), metal.handle)
	if Things.BETTER.has(what):
		# A pale binding under the head.
		blocks.box(Vector3(0.0, long - 0.24, 0.0), Vector3(0.09, 0.07, 0.09), Paint.CHINA)
	match Things.kind_of(what):
		"hammer":
			blocks.box(Vector3(0.0, long, 0.03), Vector3(0.13, 0.14, 0.2), Paint.STEEL)
			blocks.box(Vector3(0.0, long, -0.11), Vector3(0.07, 0.07, 0.12), Paint.STEEL.darkened(0.25))
		"saw":
			blocks.box(Vector3(0.0, 0.06, 0.0), Vector3(0.09, 0.16, 0.18), Paint.BLANKET)
			blocks.box(Vector3(0.0, 0.4, 0.0), Vector3(0.03, 0.52, 0.17), Paint.STEEL)
			blocks.box(Vector3(0.0, 0.4, 0.09), Vector3(0.04, 0.52, 0.03), Paint.CHINA)
		"axe":
			blocks.box(Vector3(0.0, long - 0.07, 0.1 * metal.big), Vector3(0.07, 0.19, 0.2) * metal.big, metal.body)
			blocks.box(Vector3(0.0, long - 0.07, 0.22 * metal.big), Vector3(0.05, 0.28, 0.08) * metal.big, metal.edge)
			blocks.box(Vector3(0.0, long - 0.07, -0.05), Vector3(0.09, 0.14, 0.1), Paint.BLANKET)
		"pickaxe":
			blocks.box(Vector3(0.0, long - 0.05, 0.0), Vector3(0.11, 0.13, 0.13), metal.dark)
			for side in [-1.0, 1.0]:
				blocks.box(Vector3(0.0, long - 0.04, side * 0.16 * metal.big), Vector3(0.08, 0.1, 0.24) * metal.big, metal.body, Basis(Vector3.RIGHT, side * 0.25))
				blocks.box(Vector3(0.0, long - 0.04 - 0.06 * metal.big, side * 0.32 * metal.big), Vector3(0.06, 0.07, 0.14) * metal.big, metal.edge, Basis(Vector3.RIGHT, side * 0.55))
		"hoe":
			blocks.box(Vector3(0.0, long - 0.02, 0.03), Vector3(0.1, 0.1, 0.12), Paint.STEEL.darkened(0.2))
			blocks.box(Vector3(0.0, long - 0.04, 0.18), Vector3(0.28, 0.06, 0.2), Paint.STEEL)
			blocks.box(Vector3(0.0, long - 0.05, 0.3), Vector3(0.28, 0.05, 0.06), Paint.CHINA)
	return blocks.mesh(Blocks.person())


# In someone's hand a head's only a few dots, half of them behind their arm. So there a bronze one's yellower and a size bigger, on a
# near-black handle, and a copper one's edge is less pale.
const BRONZE_HEAD := Color("f4d04a")
const BRONZE_HANDLE := Color("3d3438")
const COPPER_EDGE := Color("ee9560")
# An iron one's blue, pale along its edge, on a red-brown handle.
const IRON_HEAD := Color("6f83b4")
const IRON_HANDLE := Color("6e3a2c")


# What a starting tool's head, or a bronze or iron one's, is painted with, and how big it is. Anything else isn't made of either.
static func _metal_of(what: String) -> Dictionary:
	if what == Metals.PICKAXE:
		return {"body": IRON_HEAD, "edge": GoodsLook.IRON_SHINE, "dark": GoodsLook.IRON_SHADE, "handle": IRON_HANDLE, "big": 1.35}
	if Things.BRONZE.has(what):
		return {"body": BRONZE_HEAD, "edge": GoodsLook.BRONZE_SHINE, "dark": GoodsLook.BRONZE, "handle": BRONZE_HANDLE, "big": 1.3}
	return {"body": GoodsLook.COPPER, "edge": COPPER_EDGE, "dark": GoodsLook.COPPER_SHADE, "handle": Paint.SLATS, "big": 1.0}


# A long shaft about as tall as whoever holds it, bent a little, with a handle near the top for one hand and one partway
# down for the other. At the far end a long blade curves out along z, set so it lies flat on the grass when the shaft
# slopes down to it at SCYTHE_SLOPE, its sharp edge on the inside of the curve.
static func _scythe(blocks: Blocks, what: String) -> void:
	var metal := _metal_of(what)
	var flat := Basis(Vector3.BACK, -SCYTHE_SLOPE)
	blocks.box(Vector3(0.0, 0.36, 0.0), Vector3(0.05, 0.72, 0.05), metal.handle)
	blocks.box(Vector3(0.0, SCYTHE_LONG - 0.22, -0.015), Vector3(0.05, 0.46, 0.05), metal.handle, Basis(Vector3.RIGHT, 0.07))
	for y in [Moves.BUTT, Moves.SCYTHE_HAND]:
		blocks.box(Vector3(0.05, y, 0.0), Vector3(0.1, 0.045, 0.045), Paint.TIMBER)
	blocks.box(Vector3(0.0, SCYTHE_LONG, 0.03), Vector3(0.07, 0.07, 0.1), metal.dark)
	var bend := 0.0
	var at := Vector3(0.0, SCYTHE_LONG, 0.06)
	for i in 4:
		var piece := 0.17 - i * 0.015
		var wide := 0.1 - i * 0.018
		var turn := flat * Basis(Vector3.RIGHT, bend)
		var middle := at + turn * Vector3(0.0, 0.0, piece / 2.0)
		blocks.box(middle, Vector3(0.025, wide, piece), metal.body, turn)
		blocks.box(middle + turn * Vector3(0.0, -wide / 2.0, 0.0), Vector3(0.03, 0.025, piece), metal.edge, turn)
		at += turn * Vector3(0.0, 0.0, piece)
		bend += 0.22
