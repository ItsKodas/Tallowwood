class_name FryerLook
extends RefCounted

# The fryer's basket and the food in it, drawn from the fryer's stamps at a time on the cook clock, and whether it smokes or
# steams. BuildLook draws the cabinet. Its middle is 0, 0 and its front is -z, as every build's.
#
# The basket sits up over the oil until it's lowered; down in the oil, only its handle and the tops of the food show; lifted,
# it hangs at the back over the oil, tipped back to drain. On a station there's no mark or number: you read the food.

# Raw, cooked, overcooked and burnt, as Frying's stages.
const COLOURS := {
	"cut_chips": [Color("f2e3b0"), Color("e0a83a"), Color("9a5a24"), Color("2a2420")],
	"cut_sweet_chips": [Color("ffb890"), Color("f08434"), Color("8f4420"), Color("2a2420")],
	"wings": [Color("e9a3a0"), Color("b8642c"), Color("7a3a1c"), Color("2a2420")],
}
const ROTTEN := Color("6c7446")
const OIL := Color("b0832a")
const WIRE := Color("cfd6d2")
const MESH := Color("8a928e")
# The floor's paler, so burnt food shows on it.
const FLOOR := Color("b4bbb7")
const HANDLE := Color("1d1b1a")

# The top of the oil, and the well it's in.
const OIL_AT := 0.86
const WELL := Rect2(-0.26, -0.22, 0.52, 0.38)
# The basket: how wide, deep and high inside, and where its middle sits over the well.
const BASKET := Vector3(0.34, 0.12, 0.26)
const OVER := Vector3(0.0, 0.0, -0.03)
# Its bottom: up over the oil, down in it, and hanging at the back, tipped back by this much.
const UP_AT := 0.93
const DOWN_AT := OIL_AT - 0.13
const HANG_AT := Vector3(0.0, 1.02, 0.05)
const TIPPED := 0.2
# How many pieces a portion is, and how far towards the middle they bunch when chips want a shake.
const PIECES := 3
const BUNCHED := 0.4
# The cook clock on a PC can step back a little when the host's catches it up. Back by less than this, the view holds what it
# had, so no cue goes back and comes again; back by more, it's a new clock. A PC creeps up to two clock changes ahead (see
# Ages.creep) before the host's snaps it back, so a little more than that.
const STEPS_BACK := 2.0 * Homestead.CLOCK_SECONDS + 0.5


static func food_colour(food: String, stage: int) -> Color:
	return COLOURS.get(food, COLOURS.cut_chips)[clampi(stage, Frying.RAW, Frying.BURNT)]


# The cook clock as a view should read it, given what it read last.
static func steady(now: float, was: float) -> float:
	return was if now < was and now > was - STEPS_BACK else now


# "up", "down" or "hanging".
static func where(fryer: Dictionary) -> String:
	if fryer.get("hanging", {}).get("count", 0) > 0:
		return "hanging"
	return "down" if Frying.is_down(fryer.get("basket", {})) else "up"


# Smoke rises off the oil from overcooked until a while after it burns.
static func smokes(fryer: Dictionary, now: float) -> bool:
	return fryer.get("left", 0) <= 0 and Frying.smokes(fryer.get("basket", {}), now)


# Steam rises off busy oil, and off a hot dish hanging to drain until it's gone cold.
static func steams(fryer: Dictionary, now: float) -> bool:
	if fryer.get("left", 0) > 0:
		return false
	var hanging: Dictionary = fryer.get("hanging", {})
	if hanging.get("count", 0) > 0:
		return Dishes.is_hot(hanging.item) and float(hanging.get("cold_at", 0.0)) > now
	return Frying.cue(fryer.get("basket", {}), now) == "busy"


# Where the steam comes from: the oil, or over the hanging basket.
static func steam_at(fryer: Dictionary) -> Vector3:
	return HANG_AT + Vector3.UP * 0.2 if where(fryer) == "hanging" else Vector3(OVER.x, OIL_AT + 0.04, OVER.z)


# The food in it and its stage: [food, count, stage], food "" for none. What hangs is a dish, burnt food or rotten food.
static func _food(fryer: Dictionary, now: float) -> Array:
	var hanging: Dictionary = fryer.get("hanging", {})
	if hanging.get("count", 0) > 0:
		match hanging.item:
			Ages.BURNT:
				return ["cut_chips", hanging.count, Frying.BURNT]
			Ages.ROTTEN:
				return ["rotten", hanging.count, Frying.RAW]
		var made := "cut_chips"
		for food in Frying.FOODS:
			if Frying.FOODS[food].makes == hanging.item:
				made = food
		return [made, hanging.count, Frying.COOKED]
	var basket: Dictionary = fryer.get("basket", {})
	var count: int = basket.get("count", 0)
	if count <= 0 or not Frying.FOODS.has(basket.get("food", "")):
		return ["", 0, Frying.RAW]
	return [basket.food, mini(count, Frying.BASKET), Frying.stage(basket, now)]


# The basket and its food as they are at now. One mesh a state, kept, so it's built once.
static func basket(fryer: Dictionary, now: float) -> Mesh:
	var at := where(fryer)
	var food := _food(fryer, now)
	var is_thick: bool = at == "down" and Frying.cue(fryer.get("basket", {}), now) == "thick"
	var key := "fryer basket %s %s %d %d %s" % [at, food[0], food[1], food[2], is_thick]
	return Blocks.keep(key, _make.bind(at, food[0], food[1], food[2], is_thick))


static func _make(at: String, food: String, count: int, stage: int, is_thick: bool) -> Mesh:
	var blocks := Blocks.new()
	var place := Transform3D(Basis.IDENTITY, Vector3(OVER.x, UP_AT, OVER.z))
	if at == "down":
		place.origin.y = DOWN_AT
	elif at == "hanging":
		place = Transform3D(Basis(Vector3.RIGHT, TIPPED), HANG_AT)
	_wires(blocks, place, at == "down")
	if food != "":
		var colour := ROTTEN if food == "rotten" else food_colour(food, stage)
		var shape := "wings" if food == "wings" else "cut_chips"
		for piece: Array in pieces(shape, count, is_thick):
			var middle: Vector3 = piece[0]
			# Down in the oil, only their tops show, just over it.
			if at == "down":
				middle.y = OIL_AT - place.origin.y - piece[2].y / 2.0 + 0.022 + middle.y * 0.15
			# Hanging, they're heaped up at the front, where they show over the low side.
			elif at == "hanging":
				middle.y += 0.05
			blocks.box(place * middle, piece[2], colour.lerp(colour.darkened(0.25), piece[3]), place.basis * Basis(Vector3.UP, piece[1]))
	return blocks.mesh(Blocks.vivid())


# The wire basket: a mesh floor and low sides, a bright rim, and a long black handle out the front. Down in the oil, only the
# handle shows.
static func _wires(blocks: Blocks, place: Transform3D, is_down: bool) -> void:
	var half := BASKET / 2.0
	var turn := place.basis
	if not is_down:
		blocks.box(place * Vector3(0.0, 0.006, 0.0), Vector3(BASKET.x, 0.012, BASKET.z), FLOOR, turn)
		for x in [-half.x, half.x]:
			blocks.box(place * Vector3(x, half.y, 0.0), Vector3(0.012, BASKET.y, BASKET.z), MESH, turn)
			blocks.box(place * Vector3(x, BASKET.y, 0.0), Vector3(0.03, 0.03, BASKET.z + 0.03), WIRE, turn)
		for z in [-half.z, half.z]:
			blocks.box(place * Vector3(0.0, half.y, z), Vector3(BASKET.x, BASKET.y, 0.012), MESH, turn)
			blocks.box(place * Vector3(0.0, BASKET.y, z), Vector3(BASKET.x + 0.03, 0.03, 0.03), WIRE, turn)
	# The handle: a steel stem up from the front rim, and a black grip out over the front.
	var lean := Basis(Vector3.RIGHT, 0.55)
	blocks.box(place * Vector3(0.0, BASKET.y + 0.05, -half.z - 0.05), Vector3(0.03, 0.03, 0.14), WIRE, turn * lean)
	blocks.box(place * Vector3(0.0, BASKET.y + 0.12, -half.z - 0.17), Vector3(0.045, 0.045, 0.14), HANDLE, turn * lean)


# Each piece of food in the basket, in its own space with its floor at 0: [middle, turn about y, size, how much darker].
# Chips are short sticks and wings are lumps, about 2 or 3 of the game's pixels. Wanting a shake, chips bunch to the middle.
static func pieces(food: String, count: int, is_thick: bool) -> Array:
	var out := []
	var many := clampi(count, 0, Frying.BASKET) * PIECES
	var room := Vector2(BASKET.x - 0.1, BASKET.z - 0.1) / 2.0
	var size := Vector3(0.11, 0.045, 0.045) if food != "wings" else Vector3(0.09, 0.065, 0.08)
	for i in many:
		var roll := _roll(i)
		var across := Vector2(roll.x * 2.0 - 1.0, roll.y * 2.0 - 1.0) * room
		var layer := float(i / 6)
		if is_thick:
			across *= BUNCHED
			layer *= 1.6
		var middle := Vector3(across.x, size.y / 2.0 + 0.012 + layer * size.y * 0.8, across.y)
		out.append([middle, roll.z * PI, size, fposmod(roll.x * 7.0, 1.0) * 0.6])
	return out


# How far the pieces lie from the middle, at most, across the floor.
static func spread(list: Array) -> float:
	var most := 0.0
	for piece: Array in list:
		most = maxf(most, Vector2(piece[0].x, piece[0].z).length())
	return most


# The same three numbers between 0 and 1 for each piece every time, so the food never jumps about.
static func _roll(i: int) -> Vector3:
	var a := fposmod(sin(i * 12.9898 + 4.1) * 43758.5453, 1.0)
	var b := fposmod(sin(i * 78.233 + 1.7) * 24634.6345, 1.0)
	var c := fposmod(sin(i * 39.425 + 9.3) * 12345.6789, 1.0)
	return Vector3(a, b, c)
