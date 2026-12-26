class_name PrepSteps
extends RefCounted

# What's happening on the prep board, with nothing drawn. Three places, left to right: the food, the bowl and the pile.
# 1 Chop: click each food a few times and it falls into pieces. 2 Put together: drag a piece of each kind into the bowl (a
# wrap is then rolled with a drag across it). 3 Stack: drag the finished one onto the pile, and a fresh bowl comes. Steps 2
# and 3 go round until the lot's all on the pile. A click does a drag's work: a click on a pile sends a piece to the bowl,
# a click on the finished one sends it to the pile, and clicks on a filled wrap roll it. Nothing can be lost: a piece or
# bowl let go in the wrong place, or clicked when the bowl can't take it, goes back.
# Spots on the board go from (0, 0) at the top left to (1, 1) at the bottom right. Each call says what happened, for the
# sounds and pictures: "cut", "pick" (once a drag gets going, so a click is heard just once), "drop", "nope" (the bowl won't
# take that yet), "miss" (it went back), "roll", "pack" (a serving's finished), "stack", "next" when the step changes, and
# "done". A cut also says how close it landed to its mark: "spot_on", "near_enough" or "bit_off".

const CUTS := 3
# A lot is built in at most this many servings, each a bowl's worth, whatever it makes, so a big lot is no longer to make.
const MOST := 4
# A press and let go with the mouse never further apart than this (of the board's width, up and down too) is a click, which
# sends what it picked up to where it goes.
const CLICK := 0.03
# Clicks on a filled wrap that roll it, for whoever doesn't drag.
const ROLL_CLICKS := 3
# What each serving takes, in the order a sandwich is stacked. The flat wrap and the bowl, plate and cup aren't cut.
const NEEDS := {
	"garden_salad": ["lettuces", "tomatoes", "radishes"],
	"salad_sandwich": ["loaves", "lettuces", "tomatoes", "loaves"],
	"pumpkin_wrap": ["pumpkins", "tomatoes"],
	"fruit_cup": ["strawberries", "pineapples"],
	"cut_chips": ["potatoes"],
	"beetroot_salad": ["lettuces", "radishes", "beetroot"],
	"corn_salad": ["sweet_corn", "tomatoes"],
	"beetroot_sandwich": ["loaves", "lettuces", "beetroot", "loaves"],
	"melon_cup": ["watermelons", "pineapples"],
	"cut_sweet_chips": ["sweet_potatoes"],
}
# The foods sit side by side across this much of the board, and anywhere up and down their slot is on them.
const FOOD_FROM := 0.02
const FOOD_TO := 0.5
const BOWL := Vector2(0.65, 0.62)
# How far either side of the bowl still drops into it, top to bottom.
const BOWL_REACH := 0.11
# Right of this is the pile.
const PILE_FROM := 0.8
# How far across a drag rolls a whole wrap.
const ROLL_SPAN := 0.16
# A cut this close to its mark, in shares of the gap between marks, is spot on, and this close near enough.
const SPOT_ON := 0.25
const NEAR_ENOUGH := 0.5
# How far either side of its middle a food reaches, when the board hasn't measured it.
const FOOD_HALF := 0.05

const CHOP := 0
const TOGETHER := 1
const STACK := 2
const DONE := 3

var dish: String
var plates: int
var step := CHOP
var foods: Array[String] = []
var cuts: Array[int] = []
# For each food, where its cuts should go and how far across it reaches, as the board draws it (see
# marks_of and span_of), and where each cut landed.
var marks: Array = []
var spans: Array = []
var cut_spots: Array = []
# How each cut went, in order, and what each is worth to care.
var ratings: Array[String] = []
const WORTH := {"spot_on": 1.0, "near_enough": 0.6, "bit_off": 0.0}
# The food last cut.
var last_cut := -1
var _used: Array = []
# What's in the bowl now, in the order it went in.
var in_bowl: Array[String] = []
# How far the wrap's rolled, from 0 to 1.
var rolled := 0.0
var stacked := 0
# What's being carried: a food, "bowl", or "roll" while a wrap's being rolled. Where it is.
var held := ""
var hand := Vector2.ZERO
# How high the board is for its width, so a click's wobble is measured the same up and down as across.
var shape := Vector2.ONE
var _picked_at := Vector2.ZERO
# The last let-go was a click, not the end of a drag.
var clicked := false
# The mouse has gone further than a click since the press.
var _wandered := false
var _roll_from := 0.0
var _rolled_before := 0.0


func _init(for_dish: String, many: int) -> void:
	dish = for_dish
	plates = many
	for food in NEEDS[dish]:
		if not food in foods:
			foods.append(food)
			cuts.append(0)
			cut_spots.append([])
			_used.append([])


# Built in layers, with bread at the bottom and the top.
static func is_sandwich(item: String) -> bool:
	return NEEDS[item][0] == "loaves"


func is_done() -> bool:
	return step == DONE


# The middle of food i.
func food_x(i: int) -> float:
	return FOOD_FROM + (i + 0.5) * (FOOD_TO - FOOD_FROM) / foods.size()


func food_at(at: Vector2) -> int:
	var half := (FOOD_TO - FOOD_FROM) * 0.5 / foods.size()
	for i in foods.size():
		if absf(at.x - food_x(i)) <= half:
			return i
	return -1


func is_cut(i: int) -> bool:
	return cuts[i] >= CUTS


# How far across food i reaches: what the board measured, or a guess.
func span_of(i: int) -> Vector2:
	if i < spans.size() and spans[i] is Vector2:
		return spans[i]
	return Vector2(food_x(i) - FOOD_HALF, food_x(i) + FOOD_HALF)


# Where food i's cuts should go, left to right: what the board measured, or evenly across it.
func marks_of(i: int) -> Array:
	if i < marks.size() and marks[i] is Array and marks[i].size() == CUTS:
		return marks[i]
	var span := span_of(i)
	var out := []
	for k in CUTS:
		out.append(span.x + (span.y - span.x) * (k + 1) / (CUTS + 1.0))
	return out


# How a cut at x on food i would go, against the nearest of its marks not cut yet.
func rate(i: int, x: float) -> String:
	var k := _nearest(i, x)
	var at: Array = marks_of(i)
	var gap: float = (at[CUTS - 1] - at[0]) / (CUTS - 1.0)
	var off: float = absf(x - at[k]) / maxf(gap, 0.0001)
	# One of the picture's dots off can be half the gap to a hair, either side of it.
	if off <= SPOT_ON + 0.001:
		return "spot_on"
	return "near_enough" if off <= NEAR_ENOUGH + 0.001 else "bit_off"


# How careful the cuts have been so far, from 0 to 1.
func care() -> float:
	return ratings.reduce(func(sum: float, rating: String) -> float: return sum + WORTH[rating], 0.0) / maxi(ratings.size(), 1)


# A cut's used up this mark of food i.
func is_mark_used(i: int, k: int) -> bool:
	return k in _used[i]


func _nearest(i: int, x: float) -> int:
	var at: Array = marks_of(i)
	var best := -1
	for k in CUTS:
		if k in _used[i]:
			continue
		if best < 0 or absf(x - at[k]) < absf(x - at[best]):
			best = k
	return best


# How many pieces of food are left on its pile, once it's chopped: what the lot takes, less what's in the bowl, on the pile
# of finished ones, and in hand.
func left_of(food: String) -> int:
	var each: int = NEEDS[dish].count(food)
	return each * (plates - stacked) - in_bowl.count(food) - (1 if held == food else 0)


func is_on_bowl(at: Vector2) -> bool:
	return absf(at.x - BOWL.x) <= BOWL_REACH and at.y >= 0.0 and at.y <= 1.0


# Everything's in. A wrap still has to be rolled.
func is_filled() -> bool:
	return in_bowl.size() == NEEDS[dish].size()


func can_take(food: String) -> bool:
	var left: Array = NEEDS[dish].duplicate()
	for had in in_bowl:
		left.erase(had)
	if not food in left:
		return false
	if is_sandwich(dish):
		# Bread on the bottom, the filling, then bread on top.
		return food == "loaves" if in_bowl.is_empty() else (food != "loaves" or left.size() == 1)
	return true


func press(at: Vector2) -> Array[String]:
	# Nothing's carried between clicks, so anything still held lost its let-go: it goes back.
	held = ""
	hand = at
	_picked_at = at
	_wandered = false
	var said: Array[String] = []
	match step:
		CHOP:
			var i := food_at(at)
			if i >= 0 and not is_cut(i):
				var span := span_of(i)
				var x := clampf(at.x, span.x, span.y)
				var rating := rate(i, x)
				# A cut that's a bit off didn't hit any mark, so it leaves them all for the next.
				if rating != "bit_off":
					_used[i].append(_nearest(i, x))
				cut_spots[i].append(x)
				cuts[i] += 1
				last_cut = i
				said.append("cut")
				said.append(rating)
				ratings.append(rating)
				if not cuts.any(func(n): return n < CUTS):
					_next(TOGETHER, said)
		TOGETHER:
			if dish == "pumpkin_wrap" and is_filled() and is_on_bowl(at):
				held = "roll"
				_roll_from = at.x
				_rolled_before = rolled
			elif food_at(at) >= 0 and left_of(foods[food_at(at)]) > 0:
				held = foods[food_at(at)]
		STACK:
			if is_on_bowl(at):
				held = "bowl"
	return said


# The mouse moved, with the button down or not.
func drag_to(at: Vector2) -> Array[String]:
	hand = at
	var said: Array[String] = []
	if held != "" and held != "roll" and not _wandered and _is_far(at):
		said.append("pick")
	if held != "" and _is_far(at):
		_wandered = true
	if held == "roll":
		var now := clampf(_rolled_before + absf(at.x - _roll_from) / ROLL_SPAN, 0.0, 1.0)
		if now > rolled + 0.001:
			rolled = now
			said.append("roll")
			if rolled >= 0.999:
				held = ""
				said.append("pack")
				_next(STACK, said)
	return said


func release(at: Vector2) -> Array[String]:
	hand = at
	var said: Array[String] = []
	if held != "" and _is_far(at):
		_wandered = true
	clicked = held != "" and not _wandered
	if held == "roll":
		held = ""
		if not _wandered:
			rolled = minf(rolled + 1.0 / ROLL_CLICKS + 0.001, 1.0)
			said.append("roll")
			if rolled >= 0.999:
				said.append("pack")
				_next(STACK, said)
		return said
	if held != "" and not _wandered:
		# A click: it goes where it's needed, or back if it isn't.
		return _put(Vector2(PILE_FROM + 0.1, BOWL.y) if held == "bowl" else BOWL)
	return _put(at)


# Puts down what's held at at: onto the bowl or the pile if it goes there, or back where it came from.
func _put(at: Vector2) -> Array[String]:
	var said: Array[String] = []
	var was := held
	held = ""
	match was:
		"", "roll":
			pass
		"bowl":
			if at.x >= PILE_FROM:
				stacked += 1
				in_bowl.clear()
				rolled = 0.0
				said.append("stack")
				if stacked >= plates:
					step = DONE
					said.append("done")
				else:
					_next(TOGETHER, said)
			else:
				said.append("miss")
		_:
			if is_on_bowl(at) and can_take(was):
				in_bowl.append(was)
				said.append("drop")
				if is_filled() and dish != "pumpkin_wrap":
					said.append("pack")
					_next(STACK, said)
			else:
				said.append("nope" if is_on_bowl(at) else "miss")
	return said


# The mouse has gone (the window lost focus): whatever's held goes back.
func let_go() -> Array[String]:
	if held == "roll" or held == "":
		held = ""
		return [] as Array[String]
	held = ""
	return ["miss"] as Array[String]


# Further from the press than a click goes.
func _is_far(at: Vector2) -> bool:
	return ((at - _picked_at) * shape).length() >= CLICK


func _next(to: int, said: Array[String]) -> void:
	step = to
	said.append("next")


# The line under the board: what to do now.
func words() -> String:
	match step:
		CHOP:
			if Trades.of_item(dish) == "":
				return "Click to chop. How good is up to the fryer"
			return "Cut on the marks. The closer, the better"
		TOGETHER:
			if dish == "pumpkin_wrap" and is_filled():
				return "Click it or drag across to roll it"
			if is_sandwich(dish):
				if in_bowl.is_empty():
					return "Click or drag in a slice of bread"
				return "Bread on top" if can_take("loaves") else "Click or drag in the filling"
			return "Click or drag the pieces in"
		STACK:
			return "Click it or drag it onto the pile"
	return "Into the fridge"
