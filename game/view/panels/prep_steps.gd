class_name PrepSteps
extends RefCounted

# What's happening on the prep board, with nothing drawn: chop, put it together, pack it. Every step is one click, one hold or
# one drag, with nothing to aim at and nothing to get wrong, so it's as easy on the three hundredth lot as on the first.
# Spots on the board go from (0, 0) at the top left to (1, 1) at the bottom right. Each call says what happened, for the
# sounds and pictures: "cut", "layer", "toss", "roll", "fill", "pack", "next" when a step's finished, and "done".

const CUTS := 4
const TOSS_SECONDS := 0.9
const GESTURES := {"garden_salad": "toss", "salad_sandwich": "stack", "pumpkin_wrap": "roll", "fruit_cup": "spoon"}
const LAYERS := ["bread", "lettuce", "tomato", "bread"]
# The plates, and the fruit cups, sit in a row along here.
const ROW_Y := 0.78
const ROW_FROM := 0.08
const ROW_TO := 0.92
# How far off the row still counts as on it.
const ROW_SLACK := 0.2
# How far up a drag rolls a whole wrap.
const ROLL_SPAN := 0.6

const CHOP := 0
const TOGETHER := 1
const PACK := 2
const DONE := 3

var dish: String
var plates: int
var step := CHOP
var cuts := 0
# How far through putting it together, from 0 to 1.
var together := 0.0
var filled: Array[bool] = []
var packed: Array[bool] = []
var _is_held := false
var _last := Vector2.ZERO
# Where a roll's drag started, and how far it had rolled then.
var _roll_from := 0.0
var _rolled_before := 0.0


func _init(for_dish: String, many: int) -> void:
	dish = for_dish
	plates = many
	filled.resize(many)
	filled.fill(false)
	packed.resize(many)
	packed.fill(false)


func gesture() -> String:
	return GESTURES[dish]


func is_done() -> bool:
	return step == DONE


# The middle of plate i along the row.
func plate_x(i: int) -> float:
	return ROW_FROM + (i + 0.5) * (ROW_TO - ROW_FROM) / plates


func press(at: Vector2) -> Array[String]:
	_is_held = true
	_last = at
	var said: Array[String] = []
	match step:
		CHOP:
			cuts += 1
			said.append("cut")
			if cuts >= CUTS:
				_next(said)
		TOGETHER:
			match gesture():
				"stack":
					together = minf(together + 1.0 / LAYERS.size(), 1.0)
					said.append("layer")
					if together >= 0.999:
						_next(said)
				"roll":
					_roll_from = at.y
					_rolled_before = together
				"spoon":
					_along(at, at, filled, "fill", said)
		PACK:
			_along(at, at, packed, "pack", said)
	return said


func drag_to(at: Vector2) -> Array[String]:
	var said: Array[String] = []
	if not _is_held:
		return said
	var from := _last
	_last = at
	if step == TOGETHER and gesture() == "roll":
		var now := clampf(_rolled_before + (_roll_from - at.y) / ROLL_SPAN, 0.0, 1.0)
		if now > together + 0.001:
			together = now
			said.append("roll")
			if together >= 0.999:
				_next(said)
	elif step == TOGETHER and gesture() == "spoon":
		_along(from, at, filled, "fill", said)
	elif step == PACK:
		_along(from, at, packed, "pack", said)
	return said


func release() -> void:
	_is_held = false


# Called every frame the button's down. Only a toss needs it.
func hold(seconds: float) -> Array[String]:
	var said: Array[String] = []
	if not _is_held or step != TOGETHER or gesture() != "toss":
		return said
	together = minf(together + seconds / TOSS_SECONDS, 1.0)
	said.append("toss")
	if together >= 0.999:
		_next(said)
	return said


# Every plate the pointer passed over between from and to, while near the row, gets done, once.
func _along(from: Vector2, to: Vector2, done: Array[bool], word: String, said: Array[String]) -> void:
	if absf(from.y - ROW_Y) > ROW_SLACK and absf(to.y - ROW_Y) > ROW_SLACK:
		return
	var half := (ROW_TO - ROW_FROM) * 0.5 / plates
	var low := minf(from.x, to.x)
	var high := maxf(from.x, to.x)
	for i in plates:
		if not done[i] and plate_x(i) + half >= low and plate_x(i) - half <= high:
			done[i] = true
			said.append(word)
	if not done.has(false):
		if step == PACK:
			step = DONE
			_is_held = false
			said.append("done")
		else:
			together = 1.0
			_next(said)


# A step's finished. The press that finished it ends with it, so a drag can't run on into the next step.
func _next(said: Array[String]) -> void:
	step += 1
	_is_held = false
	said.append("next")


# The line under the board: what to do now.
func words() -> String:
	match step:
		CHOP:
			return "Click to chop"
		TOGETHER:
			return {"toss": "Hold down to toss", "stack": "Click to stack it up", "roll": "Drag up to roll", "spoon": "Drag along to spoon it in"}[gesture()]
		PACK:
			return "Drag along to pack them"
	return "Into the fridge"
